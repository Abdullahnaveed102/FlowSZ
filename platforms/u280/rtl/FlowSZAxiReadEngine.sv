// AXI4 burst reader for the U280 FSZ single-core kernel.
//
// Each 512-bit memory beat supplies sixteen binary32 values. The engine issues
// bursts of at most 64 beats, never crosses a 4 KiB boundary, and forwards the
// AXI R channel through a ready/valid interface.  A two-entry burst descriptor
// queue lets the next read be issued while the current burst is returning,
// hiding HBM command latency without adding a wide data buffer. Input buffers
// must be aligned to 64 bytes; the control block rejects unaligned launches.
module FlowSZAxiReadEngine (
    input  wire         clk,
    input  wire         rst,
    input  wire         start,
    input  wire         clear_error,
    input  wire [63:0]  input_base,
    input  wire [31:0]  value_count,

    output wire         out_valid,
    input  wire         out_ready,
    output wire [511:0] out_data,
    output wire [15:0]  out_keep,
    output wire         out_last,

    output wire         busy,
    output reg          done,
    output reg          read_error,

    output wire [63:0]  m_axi_araddr,
    output wire [7:0]   m_axi_arlen,
    output wire [2:0]   m_axi_arsize,
    output wire [1:0]   m_axi_arburst,
    output wire         m_axi_arvalid,
    input  wire         m_axi_arready,
    input  wire [511:0] m_axi_rdata,
    input  wire [1:0]   m_axi_rresp,
    input  wire         m_axi_rlast,
    input  wire         m_axi_rvalid,
    output wire         m_axi_rready
);
  reg active;
  reg [63:0] issue_address;
  reg [28:0] beats_unissued;
  reg [28:0] beats_remaining;
  reg [8:0] burst0_remaining;
  reg [8:0] burst1_length;
  reg [1:0] burst_count;
  reg [31:0] values_remaining;

  wire [32:0] start_beats = ({1'b0, value_count} + 33'd15) >> 4;
  wire [6:0] beats_to_4k = 7'd64 - {1'b0, issue_address[11:6]};
  wire [8:0] issue_beats_limit =
      (beats_unissued > 29'd64) ? 9'd64 : {1'b0, beats_unissued[7:0]};
  wire [8:0] issue_beats =
      (issue_beats_limit > {2'b0, beats_to_4k}) ?
          {2'b0, beats_to_4k} : issue_beats_limit;
  wire expected_rlast = burst0_remaining == 9'd1;
  wire response_ok = m_axi_rresp == 2'b00;
  wire framing_ok = m_axi_rlast == expected_rlast;
  wire forwardable = response_ok && framing_ok;
  wire ar_fire = m_axi_arvalid && m_axi_arready;
  wire r_fire = m_axi_rvalid && m_axi_rready;

  assign busy = active;
  assign m_axi_araddr = issue_address;
  assign m_axi_arlen = issue_beats[7:0] - 8'd1;
  assign m_axi_arsize = 3'd6; // 64 bytes per beat.
  assign m_axi_arburst = 2'b01; // INCR.
  assign m_axi_arvalid = active && !read_error &&
                         (beats_unissued != 0) && (burst_count < 2);

  assign out_valid = active && !read_error && (burst_count != 0) &&
                     m_axi_rvalid && forwardable && !read_error;
  assign out_data = m_axi_rdata;
  assign out_keep = (values_remaining >= 32'd16) ? 16'hffff :
                    (16'hffff >> (16 - values_remaining[3:0]));
  assign out_last = beats_remaining == 29'd1;

  // Consume an erroneous response immediately so the transaction cannot hang.
  // Correct data remains backpressured by the compressor input interface.
  assign m_axi_rready = active && (burst_count != 0) &&
                        (read_error ? 1'b1 :
                         (forwardable ? out_ready : 1'b1));

  always @(posedge clk) begin
    if (rst) begin
      active <= 1'b0;
      issue_address <= 64'd0;
      beats_unissued <= 29'd0;
      beats_remaining <= 29'd0;
      burst0_remaining <= 9'd0;
      burst1_length <= 9'd0;
      burst_count <= 2'd0;
      values_remaining <= 32'd0;
      done <= 1'b0;
      read_error <= 1'b0;
    end else begin
      done <= 1'b0;
      if (clear_error && !active) read_error <= 1'b0;

      if (start && !active) begin
        issue_address <= input_base;
        beats_unissued <= start_beats[28:0];
        beats_remaining <= start_beats[28:0];
        burst0_remaining <= 9'd0;
        burst1_length <= 9'd0;
        burst_count <= 2'd0;
        values_remaining <= value_count;
        active <= value_count != 0;
        done <= value_count == 0;
      end

      if (ar_fire) begin
        issue_address <= issue_address + {49'd0, issue_beats, 6'd0};
        beats_unissued <= beats_unissued - {20'd0, issue_beats};
      end

      // Maintain two ordered burst descriptors.  The simultaneous pop/push
      // case moves the newly issued burst directly into the active slot.
      case ({ar_fire, r_fire && expected_rlast})
        2'b10: begin
          if (burst_count == 0) begin
            burst0_remaining <= issue_beats;
            burst_count <= 2'd1;
          end else begin
            if (r_fire) burst0_remaining <= burst0_remaining - 1'b1;
            burst1_length <= issue_beats;
            burst_count <= 2'd2;
          end
        end
        2'b01: begin
          if (burst_count == 2) begin
            burst0_remaining <= burst1_length;
            burst_count <= 2'd1;
          end else begin
            burst0_remaining <= 9'd0;
            burst_count <= 2'd0;
          end
        end
        2'b11: begin
          burst0_remaining <= issue_beats;
          burst_count <= 2'd1;
        end
        default: begin
          if (r_fire) burst0_remaining <= burst0_remaining - 1'b1;
        end
      endcase

      if (r_fire) begin
        if (!forwardable) begin
          read_error <= 1'b1;
        end else begin
          if (!read_error) begin
            beats_remaining <= beats_remaining - 29'd1;
            values_remaining <= (values_remaining > 32'd16) ?
                                values_remaining - 32'd16 : 32'd0;
          end
          if (!read_error && (beats_remaining == 29'd1)) begin
            active <= 1'b0;
            done <= 1'b1;
          end
        end

        // After any error, consume all already-issued R traffic before
        // reporting completion so the AXI port is left quiescent.
        if ((read_error || !forwardable) && expected_rlast &&
            (burst_count == 1) && !ar_fire) begin
          active <= 1'b0;
          done <= 1'b1;
        end
      end
    end
  end
endmodule
