// AXI4-Lite control/status block for the batched U280 kernel.
//
// Register map in byte offsets
//   0x000 control: ap_start/done/idle/ready/auto_restart
//   0x004 GIE, 0x008 IER, 0x00c ISR
//   0x010 input_even_base (64-bit)
//   0x018 input_odd_base  (64-bit)
//   0x020 output_base     (64-bit)
//   0x028 value_count, 0x02c error_bound_bits
//   0x030 output_capacity (64-bit payload capacity per frame)
//   0x038 frame_count
//   0x040 input_lane_stride (64-bit byte count)
//   0x048 output_stride     (64-bit byte count)
//   0x050 result: success bit 0, error bits 7:4
//   0x058 completed_frames
//   0x060 batch_cycles (64-bit)
module FlowSZControl (
    input  wire        clk,
    input  wire        rst,

    input  wire [11:0] s_axi_awaddr,
    input  wire        s_axi_awvalid,
    output wire        s_axi_awready,
    input  wire [31:0] s_axi_wdata,
    input  wire [3:0]  s_axi_wstrb,
    input  wire        s_axi_wvalid,
    output wire        s_axi_wready,
    output wire [1:0]  s_axi_bresp,
    output wire        s_axi_bvalid,
    input  wire        s_axi_bready,
    input  wire [11:0] s_axi_araddr,
    input  wire        s_axi_arvalid,
    output wire        s_axi_arready,
    output wire [31:0] s_axi_rdata,
    output wire [1:0]  s_axi_rresp,
    output wire        s_axi_rvalid,
    input  wire        s_axi_rready,

    output wire        ap_start,
    input  wire        ap_done,
    input  wire        ap_idle,
    input  wire        ap_ready,
    output wire        irq,

    output reg [63:0]  input_even_base,
    output reg [63:0]  input_odd_base,
    output reg [63:0]  output_base,
    output reg [31:0]  value_count,
    output reg [31:0]  error_bound_bits,
    output reg [63:0]  output_capacity,
    output reg [31:0]  frame_count,
    output reg [63:0]  input_lane_stride,
    output reg [63:0]  output_stride,

    input  wire        result_success,
    input  wire [3:0]  result_error,
    input  wire [31:0] result_completed_frames,
    input  wire [63:0] result_batch_cycles
);
  reg aw_hold;
  reg [11:0] awaddr_q;
  reg w_hold;
  reg [31:0] wdata_q;
  reg [3:0] wstrb_q;
  reg bvalid_q;
  reg ar_hold;
  reg [11:0] araddr_q;
  reg rvalid_q;
  reg [31:0] rdata_q;

  reg ap_start_q;
  reg ap_done_q;
  reg auto_restart_q;
  reg gie_q;
  reg [1:0] ier_q;
  reg [1:0] isr_q;
  reg result_success_q;
  reg [3:0] result_error_q;
  reg [31:0] result_completed_frames_q;
  reg [63:0] result_batch_cycles_q;

  function automatic [31:0] merge_wstrb;
    input [31:0] old_value;
    input [31:0] new_value;
    input [3:0] strobes;
    integer byte_index;
    begin
      merge_wstrb = old_value;
      for (byte_index = 0; byte_index < 4; byte_index = byte_index + 1)
        if (strobes[byte_index])
          merge_wstrb[byte_index * 8 +: 8] =
              new_value[byte_index * 8 +: 8];
    end
  endfunction

  wire write_commit = aw_hold && w_hold && !bvalid_q;
  wire control_read = ar_hold && !rvalid_q &&
                      (araddr_q[11:2] == 10'h000);

  assign s_axi_awready = !aw_hold && !bvalid_q;
  assign s_axi_wready = !w_hold && !bvalid_q;
  assign s_axi_bresp = 2'b00;
  assign s_axi_bvalid = bvalid_q;
  assign s_axi_arready = !ar_hold && !rvalid_q;
  assign s_axi_rdata = rdata_q;
  assign s_axi_rresp = 2'b00;
  assign s_axi_rvalid = rvalid_q;
  assign ap_start = ap_start_q;
  assign irq = gie_q && |isr_q;

  always @(posedge clk) begin
    if (rst) begin
      aw_hold <= 1'b0;
      awaddr_q <= 12'd0;
      w_hold <= 1'b0;
      wdata_q <= 32'd0;
      wstrb_q <= 4'd0;
      bvalid_q <= 1'b0;
      ar_hold <= 1'b0;
      araddr_q <= 12'd0;
      rvalid_q <= 1'b0;
      rdata_q <= 32'd0;
      ap_start_q <= 1'b0;
      ap_done_q <= 1'b0;
      auto_restart_q <= 1'b0;
      gie_q <= 1'b0;
      ier_q <= 2'b0;
      isr_q <= 2'b0;
      input_even_base <= 64'd0;
      input_odd_base <= 64'd0;
      output_base <= 64'd0;
      value_count <= 32'd0;
      error_bound_bits <= 32'd0;
      output_capacity <= 64'd0;
      frame_count <= 32'd0;
      input_lane_stride <= 64'd0;
      output_stride <= 64'd0;
      result_success_q <= 1'b0;
      result_error_q <= 4'd0;
      result_completed_frames_q <= 32'd0;
      result_batch_cycles_q <= 64'd0;
    end else begin
      if (s_axi_awvalid && s_axi_awready) begin
        aw_hold <= 1'b1;
        awaddr_q <= s_axi_awaddr;
      end
      if (s_axi_wvalid && s_axi_wready) begin
        w_hold <= 1'b1;
        wdata_q <= s_axi_wdata;
        wstrb_q <= s_axi_wstrb;
      end
      if (write_commit) begin
        aw_hold <= 1'b0;
        w_hold <= 1'b0;
        bvalid_q <= 1'b1;
        case (awaddr_q[11:2])
          10'h000: if (wstrb_q[0]) begin
            if (wdata_q[0]) ap_start_q <= 1'b1;
            auto_restart_q <= wdata_q[7];
          end
          10'h001: if (wstrb_q[0]) gie_q <= wdata_q[0];
          10'h002: if (wstrb_q[0]) ier_q <= wdata_q[1:0];
          10'h003: if (wstrb_q[0]) isr_q <= isr_q ^ wdata_q[1:0];
          10'h004: input_even_base[31:0] <=
                    merge_wstrb(input_even_base[31:0], wdata_q, wstrb_q);
          10'h005: input_even_base[63:32] <=
                    merge_wstrb(input_even_base[63:32], wdata_q, wstrb_q);
          10'h006: input_odd_base[31:0] <=
                    merge_wstrb(input_odd_base[31:0], wdata_q, wstrb_q);
          10'h007: input_odd_base[63:32] <=
                    merge_wstrb(input_odd_base[63:32], wdata_q, wstrb_q);
          10'h008: output_base[31:0] <=
                    merge_wstrb(output_base[31:0], wdata_q, wstrb_q);
          10'h009: output_base[63:32] <=
                    merge_wstrb(output_base[63:32], wdata_q, wstrb_q);
          10'h00a: value_count <= merge_wstrb(value_count, wdata_q, wstrb_q);
          10'h00b: error_bound_bits <=
                    merge_wstrb(error_bound_bits, wdata_q, wstrb_q);
          10'h00c: output_capacity[31:0] <=
                    merge_wstrb(output_capacity[31:0], wdata_q, wstrb_q);
          10'h00d: output_capacity[63:32] <=
                    merge_wstrb(output_capacity[63:32], wdata_q, wstrb_q);
          10'h00e: frame_count <= merge_wstrb(frame_count, wdata_q, wstrb_q);
          10'h010: input_lane_stride[31:0] <=
                    merge_wstrb(input_lane_stride[31:0], wdata_q, wstrb_q);
          10'h011: input_lane_stride[63:32] <=
                    merge_wstrb(input_lane_stride[63:32], wdata_q, wstrb_q);
          10'h012: output_stride[31:0] <=
                    merge_wstrb(output_stride[31:0], wdata_q, wstrb_q);
          10'h013: output_stride[63:32] <=
                    merge_wstrb(output_stride[63:32], wdata_q, wstrb_q);
          default: begin end
        endcase
      end
      if (s_axi_bvalid && s_axi_bready) bvalid_q <= 1'b0;

      if (s_axi_arvalid && s_axi_arready) begin
        ar_hold <= 1'b1;
        araddr_q <= s_axi_araddr;
      end
      if (ar_hold && !rvalid_q) begin
        ar_hold <= 1'b0;
        rvalid_q <= 1'b1;
        case (araddr_q[11:2])
          10'h000: rdata_q <= {24'd0, auto_restart_q, 3'd0,
                              ap_ready, ap_idle, ap_done_q, ap_start_q};
          10'h001: rdata_q <= {31'd0, gie_q};
          10'h002: rdata_q <= {30'd0, ier_q};
          10'h003: rdata_q <= {30'd0, isr_q};
          10'h004: rdata_q <= input_even_base[31:0];
          10'h005: rdata_q <= input_even_base[63:32];
          10'h006: rdata_q <= input_odd_base[31:0];
          10'h007: rdata_q <= input_odd_base[63:32];
          10'h008: rdata_q <= output_base[31:0];
          10'h009: rdata_q <= output_base[63:32];
          10'h00a: rdata_q <= value_count;
          10'h00b: rdata_q <= error_bound_bits;
          10'h00c: rdata_q <= output_capacity[31:0];
          10'h00d: rdata_q <= output_capacity[63:32];
          10'h00e: rdata_q <= frame_count;
          10'h010: rdata_q <= input_lane_stride[31:0];
          10'h011: rdata_q <= input_lane_stride[63:32];
          10'h012: rdata_q <= output_stride[31:0];
          10'h013: rdata_q <= output_stride[63:32];
          10'h014: rdata_q <= {24'd0, result_error_q, 3'd0,
                              result_success_q};
          10'h016: rdata_q <= result_completed_frames_q;
          10'h018: rdata_q <= result_batch_cycles_q[31:0];
          10'h019: rdata_q <= result_batch_cycles_q[63:32];
          default: rdata_q <= 32'd0;
        endcase
      end
      if (s_axi_rvalid && s_axi_rready) rvalid_q <= 1'b0;

      if (control_read) ap_done_q <= 1'b0;
      if (ap_ready) ap_start_q <= auto_restart_q;
      if (ap_done) begin
        ap_done_q <= 1'b1;
        result_success_q <= result_success;
        result_error_q <= result_error;
        result_completed_frames_q <= result_completed_frames;
        result_batch_cycles_q <= result_batch_cycles;
      end
      if (ap_done && ier_q[0]) isr_q[0] <= 1'b1;
      if (ap_ready && ier_q[1]) isr_q[1] <= 1'b1;
    end
  end
endmodule
