// Adapter from a FlowSZ addressed 128-byte write to
// aligned 64-byte AXI data beats. The output is a ready/valid segment stream;
// an AXI transaction engine must preserve its order and wait for B responses.
module FlowSZWriteAligner (
    input  wire          clk,
    input  wire          rst,
    input  wire          i_valid,
    output wire          i_ready,
    input  wire [63:0]   i_address,
    input  wire [1023:0] i_data,
    input  wire [127:0]  i_keep,
    output wire          o_valid,
    input  wire          o_ready,
    output wire [63:0]   o_address,
    output wire [511:0]  o_data,
    output wire [63:0]   o_strb,
    output wire          o_last,
    output wire          busy
);
  reg active;
  reg [63:0] base_address;
  reg [1:0] segment_index;
  reg [1:0] last_index;
  reg [1535:0] shifted_data;
  reg [191:0] shifted_keep;

  wire [1535:0] incoming_data = {512'b0, i_data} << {i_address[5:0], 3'b0};
  wire [191:0] incoming_keep = {64'b0, i_keep} << i_address[5:0];

  assign i_ready = !active;
  assign o_valid = active;
  assign o_address = base_address + {56'b0, segment_index, 6'b0};
  assign o_data = shifted_data[segment_index * 512 +: 512];
  assign o_strb = shifted_keep[segment_index * 64 +: 64];
  assign o_last = segment_index == last_index;
  assign busy = active;

  always @(posedge clk) begin
    if (rst) begin
      active <= 1'b0;
      base_address <= 64'b0;
      segment_index <= 2'b0;
      last_index <= 2'b0;
      shifted_data <= 1536'b0;
      shifted_keep <= 192'b0;
    end else if (i_valid && i_ready) begin
      active <= 1'b1;
      base_address <= {i_address[63:6], 6'b0};
      segment_index <= 2'b0;
      last_index <= (incoming_keep[191:128] != 0) ? 2'd2 :
                    (incoming_keep[127:64] != 0) ? 2'd1 : 2'd0;
      shifted_data <= incoming_data;
      shifted_keep <= incoming_keep;
    end else if (o_valid && o_ready) begin
      if (o_last) active <= 1'b0;
      else segment_index <= segment_index + 2'd1;
    end
  end
endmodule
