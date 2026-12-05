// Small block-RAM-backed elastic FIFO for one 512-bit HBM stream.
// The output register is fall-through for the first word; queued words are
// prefetched from the RAM on each pop.  It decouples complete HBM bursts from
// the alternating even/odd merger without adding a second compressor core.
module FlowSZWideFifo #(
    parameter integer ADDRESS_BITS = 6
) (
    input  wire         clk,
    input  wire         rst,
    input  wire         clear,
    input  wire         in_valid,
    output wire         in_ready,
    input  wire [511:0] in_data,
    output wire         out_valid,
    input  wire         out_ready,
    output wire [511:0] out_data
);
  localparam integer DEPTH = 1 << ADDRESS_BITS;
  localparam [ADDRESS_BITS:0] DEPTH_COUNT = DEPTH;
  (* ram_style = "block" *) reg [511:0] memory [0:DEPTH-1];
  reg [ADDRESS_BITS-1:0] write_pointer;
  reg [ADDRESS_BITS-1:0] read_pointer;
  reg [ADDRESS_BITS:0] memory_count;
  reg output_valid_q;
  reg [511:0] output_data_q;

  wire push = in_valid && in_ready;
  wire pop = output_valid_q && out_ready;
  assign in_ready = memory_count < DEPTH_COUNT;
  assign out_valid = output_valid_q;
  assign out_data = output_data_q;

  always @(posedge clk) begin
    if (rst || clear) begin
      write_pointer <= {ADDRESS_BITS{1'b0}};
      read_pointer <= {ADDRESS_BITS{1'b0}};
      memory_count <= {(ADDRESS_BITS+1){1'b0}};
      output_valid_q <= 1'b0;
      output_data_q <= 512'd0;
    end else begin
      case ({push, pop})
        2'b10: begin
          if (!output_valid_q) begin
            output_data_q <= in_data;
            output_valid_q <= 1'b1;
          end else begin
            memory[write_pointer] <= in_data;
            write_pointer <= write_pointer + 1'b1;
            memory_count <= memory_count + 1'b1;
          end
        end
        2'b01: begin
          if (memory_count != 0) begin
            output_data_q <= memory[read_pointer];
            read_pointer <= read_pointer + 1'b1;
            memory_count <= memory_count - 1'b1;
          end else begin
            output_valid_q <= 1'b0;
          end
        end
        2'b11: begin
          if (memory_count != 0) begin
            output_data_q <= memory[read_pointer];
            read_pointer <= read_pointer + 1'b1;
            memory[write_pointer] <= in_data;
            write_pointer <= write_pointer + 1'b1;
          end else begin
            output_data_q <= in_data;
            output_valid_q <= 1'b1;
          end
        end
        default: begin end
      endcase
    end
  end
endmodule
