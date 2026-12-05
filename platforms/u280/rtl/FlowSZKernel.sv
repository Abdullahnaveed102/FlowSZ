// Batched FlowSZ kernel with independent input readers for Alveo U280.
//
// Consecutive 512-bit input beats are packed into two independent HBM buffers:
// even-numbered beats in input_even and odd-numbered beats in input_odd.  Two
// AXI readers run concurrently and this wrapper restores the original order.
// Frames are independent byte-exact FSZ2 streams.  Two block writers alternate
// so frame N can drain to HBM while the unchanged compressor produces frame
// N+1.  No compressor datapath is replicated.
module FlowSZKernel (
    input  wire         ap_clk,
    input  wire         ap_rst_n,

    input  wire [11:0]  s_axi_control_awaddr,
    input  wire         s_axi_control_awvalid,
    output wire         s_axi_control_awready,
    input  wire [31:0]  s_axi_control_wdata,
    input  wire [3:0]   s_axi_control_wstrb,
    input  wire         s_axi_control_wvalid,
    output wire         s_axi_control_wready,
    output wire [1:0]   s_axi_control_bresp,
    output wire         s_axi_control_bvalid,
    input  wire         s_axi_control_bready,
    input  wire [11:0]  s_axi_control_araddr,
    input  wire         s_axi_control_arvalid,
    output wire         s_axi_control_arready,
    output wire [31:0]  s_axi_control_rdata,
    output wire [1:0]   s_axi_control_rresp,
    output wire         s_axi_control_rvalid,
    input  wire         s_axi_control_rready,
    output wire         interrupt,

    output wire [63:0]  m_axi_input_even_araddr,
    output wire [7:0]   m_axi_input_even_arlen,
    output wire [2:0]   m_axi_input_even_arsize,
    output wire [1:0]   m_axi_input_even_arburst,
    output wire         m_axi_input_even_arlock,
    output wire [3:0]   m_axi_input_even_arcache,
    output wire [2:0]   m_axi_input_even_arprot,
    output wire [3:0]   m_axi_input_even_arqos,
    output wire         m_axi_input_even_arvalid,
    input  wire         m_axi_input_even_arready,
    input  wire [511:0] m_axi_input_even_rdata,
    input  wire [1:0]   m_axi_input_even_rresp,
    input  wire         m_axi_input_even_rlast,
    input  wire         m_axi_input_even_rvalid,
    output wire         m_axi_input_even_rready,

    output wire [63:0]  m_axi_input_odd_araddr,
    output wire [7:0]   m_axi_input_odd_arlen,
    output wire [2:0]   m_axi_input_odd_arsize,
    output wire [1:0]   m_axi_input_odd_arburst,
    output wire         m_axi_input_odd_arlock,
    output wire [3:0]   m_axi_input_odd_arcache,
    output wire [2:0]   m_axi_input_odd_arprot,
    output wire [3:0]   m_axi_input_odd_arqos,
    output wire         m_axi_input_odd_arvalid,
    input  wire         m_axi_input_odd_arready,
    input  wire [511:0] m_axi_input_odd_rdata,
    input  wire [1:0]   m_axi_input_odd_rresp,
    input  wire         m_axi_input_odd_rlast,
    input  wire         m_axi_input_odd_rvalid,
    output wire         m_axi_input_odd_rready,

    output wire [63:0]  m_axi_output_awaddr,
    output wire [7:0]   m_axi_output_awlen,
    output wire [2:0]   m_axi_output_awsize,
    output wire [1:0]   m_axi_output_awburst,
    output wire         m_axi_output_awlock,
    output wire [3:0]   m_axi_output_awcache,
    output wire [2:0]   m_axi_output_awprot,
    output wire [3:0]   m_axi_output_awqos,
    output wire         m_axi_output_awvalid,
    input  wire         m_axi_output_awready,
    output wire [511:0] m_axi_output_wdata,
    output wire [63:0]  m_axi_output_wstrb,
    output wire         m_axi_output_wlast,
    output wire         m_axi_output_wvalid,
    input  wire         m_axi_output_wready,
    input  wire [1:0]   m_axi_output_bresp,
    input  wire         m_axi_output_bvalid,
    output wire         m_axi_output_bready
);
  localparam [3:0] ST_IDLE = 4'd0;
  localparam [3:0] ST_PREP = 4'd1;
  localparam [3:0] ST_CONFIGURE = 4'd2;
  localparam [3:0] ST_RUN = 4'd3;
  localparam [3:0] ST_STATUS0 = 4'd4;
  localparam [3:0] ST_STATUS1 = 4'd5;
  localparam [3:0] ST_STATUS2 = 4'd6;
  localparam [3:0] ST_WAIT_FLUSH = 4'd7;
  localparam [3:0] ST_WAIT_FINAL_DRAIN = 4'd8;
  localparam [3:0] ST_SUMMARY0 = 4'd9;
  localparam [3:0] ST_SUMMARY1 = 4'd10;
  localparam [3:0] ST_SUMMARY2 = 4'd11;
  localparam [3:0] ST_SUMMARY_FLUSH = 4'd12;
  localparam [3:0] ST_SUMMARY_DRAIN = 4'd13;
  localparam [3:0] ST_ERROR = 4'd14;

  localparam [63:0] STATUS_BYTES = 64'd256;
  localparam [63:0] WRITER_BYTES = 64'd131072;
  localparam [63:0] MAX_PAYLOAD_BYTES = 64'd130816;

  wire rst = !ap_rst_n;
  reg [3:0] state;
  reg [63:0] wall_cycles;
  reg [31:0] frame_index;
  reg [31:0] completed_frames;
  reg capture_bank;
  reg [63:0] frame_input_even_base;
  reg [63:0] frame_input_odd_base;
  reg [63:0] frame_output_base;
  reg [63:0] writer0_base;
  reg [63:0] writer1_base;
  reg axi_owner_valid;
  reg axi_owner;
  reg batch_success;
  reg [3:0] batch_error;

  wire control_start;
  wire control_irq;
  wire [63:0] input_even_base;
  wire [63:0] input_odd_base;
  wire [63:0] output_base;
  wire [31:0] value_count;
  wire [31:0] error_bound_bits;
  wire [63:0] output_capacity;
  wire [31:0] frame_count;
  wire [63:0] input_lane_stride;
  wire [63:0] output_stride;

  reg result_success_q;
  reg [3:0] result_error_q;
  reg [63:0] result_bytes_q;
  reg [31:0] result_accepted_values_q;
  reg [63:0] result_wall_cycles_q;
  reg [63:0] result_total_cycles_q;
  reg [63:0] result_first_input_to_done_cycles_q;
  reg [63:0] result_input_cycles_q;
  reg [63:0] result_source_stall_cycles_q;
  reg [63:0] result_input_backpressure_cycles_q;
  reg [63:0] result_padding_cycles_q;
  reg [63:0] result_finalizer_busy_cycles_q;
  reg [63:0] result_replay_busy_cycles_q;
  reg [63:0] result_packer_busy_cycles_q;
  reg [63:0] result_output_cycles_q;
  reg [63:0] result_output_stall_cycles_q;
  reg [63:0] result_tile_bank_stall_cycles_q;
  reg [63:0] result_group_bank_stall_cycles_q;
  reg [24:0] result_launched_tiles_q;
  reg [63:0] result_emitted_beats_q;
  reg [63:0] result_emitted_bytes_q;

  wire [32:0] total_beats_w = ({1'b0, value_count} + 33'd15) >> 4;
  wire [32:0] even_beats_w = (total_beats_w + 33'd1) >> 1;
  wire [32:0] odd_beats_w = total_beats_w >> 1;
  wire [31:0] even_reader_values = {even_beats_w[27:0], 4'b0000};
  wire [31:0] odd_reader_values = {odd_beats_w[27:0], 4'b0000};
  wire [63:0] required_lane_bytes = {25'd0, even_beats_w, 6'd0};

  wire launch_valid = (value_count != 0) && (frame_count != 0) &&
      (input_even_base[5:0] == 0) && (input_odd_base[5:0] == 0) &&
      (output_base[5:0] == 0) && (input_lane_stride[5:0] == 0) &&
      (output_stride[5:0] == 0) &&
      (input_lane_stride >= required_lane_bytes) &&
      (output_capacity != 0) && (output_capacity <= MAX_PAYLOAD_BYTES) &&
      (output_stride >= WRITER_BYTES);

  wire reader_start;
  wire reader_clear;
  wire reader0_valid;
  wire reader0_ready;
  wire [511:0] reader0_data;
  wire reader0_busy;
  wire reader0_error;
  wire reader1_valid;
  wire reader1_ready;
  wire [511:0] reader1_data;
  wire reader1_busy;
  wire reader1_error;

  wire fifo0_valid;
  wire fifo0_ready;
  wire [511:0] fifo0_data;
  wire fifo1_valid;
  wire fifo1_ready;
  wire [511:0] fifo1_data;

  reg [32:0] merge_beat_index;
  reg [31:0] merge_values_remaining;
  wire merge_select_odd = merge_beat_index[0];
  wire merge_valid = merge_select_odd ? fifo1_valid : fifo0_valid;
  wire [511:0] merge_data = merge_select_odd ? fifo1_data : fifo0_data;
  wire [15:0] merge_keep =
      (merge_values_remaining >= 32'd16) ? 16'hffff :
      (16'hffff >> (16 - merge_values_remaining[3:0]));
  wire merge_last = merge_beat_index + 1'b1 == total_beats_w;

  wire core_cfg_ready;
  wire core_in_ready;
  wire core_seg_valid;
  wire core_seg_ready;
  wire [63:0] core_seg_address;
  wire [511:0] core_seg_data;
  wire [63:0] core_seg_strb;
  wire core_result_valid;
  wire core_result_ready;
  wire core_result_success;
  wire [3:0] core_result_error;
  wire [63:0] core_result_bytes;
  wire [31:0] core_result_accepted_values;
  wire [63:0] core_result_total_cycles;
  wire [63:0] core_result_first_input_to_done_cycles;
  wire [63:0] core_result_input_cycles;
  wire [63:0] core_result_source_stall_cycles;
  wire [63:0] core_result_input_backpressure_cycles;
  wire [63:0] core_result_padding_cycles;
  wire [63:0] core_result_finalizer_busy_cycles;
  wire [63:0] core_result_replay_busy_cycles;
  wire [63:0] core_result_packer_busy_cycles;
  wire [63:0] core_result_output_cycles;
  wire [63:0] core_result_output_stall_cycles;
  wire [63:0] core_result_tile_bank_stall_cycles;
  wire [63:0] core_result_group_bank_stall_cycles;
  wire [24:0] core_result_launched_tiles;
  wire [63:0] core_result_emitted_beats;
  wire [63:0] core_result_emitted_bytes;
  wire core_busy;

  wire status_phase = (state == ST_STATUS0) || (state == ST_STATUS1) ||
                      (state == ST_STATUS2) || (state == ST_SUMMARY0) ||
                      (state == ST_SUMMARY1) || (state == ST_SUMMARY2);
  wire status0_phase = (state == ST_STATUS0) || (state == ST_SUMMARY0);
  wire status1_phase = (state == ST_STATUS1) || (state == ST_SUMMARY1);

  wire [511:0] status0_data = {
      result_input_cycles_q,
      result_first_input_to_done_cycles_q,
      result_total_cycles_q,
      result_wall_cycles_q,
      {7'd0, result_launched_tiles_q},
      result_accepted_values_q,
      result_bytes_q,
      {28'd0, result_error_q},
      {31'd0, result_success_q},
      32'd2,
      32'h555a5346
  };
  wire [511:0] status1_data = {
      result_output_stall_cycles_q,
      result_output_cycles_q,
      result_packer_busy_cycles_q,
      result_replay_busy_cycles_q,
      result_finalizer_busy_cycles_q,
      result_padding_cycles_q,
      result_input_backpressure_cycles_q,
      result_source_stall_cycles_q
  };
  wire [511:0] status2_data = {
      192'd0,
      {32'd0, frame_index},
      result_emitted_bytes_q,
      result_emitted_beats_q,
      result_group_bank_stall_cycles_q,
      result_tile_bank_stall_cycles_q
  };

  wire writer_seg_valid =
      ((state == ST_RUN) && core_seg_valid) || status_phase;
  wire [63:0] writer_seg_address =
      (state == ST_RUN) ? core_seg_address + STATUS_BYTES :
      status0_phase ? 64'd0 : status1_phase ? 64'd64 : 64'd128;
  wire [511:0] writer_seg_data =
      (state == ST_RUN) ? core_seg_data :
      status0_phase ? status0_data : status1_phase ? status1_data :
      status2_data;
  wire [63:0] writer_seg_strb =
      (state == ST_RUN) ? core_seg_strb : 64'hffffffffffffffff;

  wire writer0_seg_ready;
  wire writer1_seg_ready;
  wire writer0_drained;
  wire writer1_drained;
  wire writer0_error;
  wire writer1_error;
  wire writer0_flush =
      ((state == ST_WAIT_FLUSH) || (state == ST_SUMMARY_FLUSH)) &&
      !axi_owner_valid && !capture_bank;
  wire writer1_flush =
      ((state == ST_WAIT_FLUSH) || (state == ST_SUMMARY_FLUSH)) &&
      !axi_owner_valid && capture_bank;

  wire [63:0] writer0_awaddr;
  wire [7:0] writer0_awlen;
  wire [2:0] writer0_awsize;
  wire [1:0] writer0_awburst;
  wire writer0_awvalid;
  wire [511:0] writer0_wdata;
  wire [63:0] writer0_wstrb;
  wire writer0_wlast;
  wire writer0_wvalid;
  wire writer0_bready;
  wire [63:0] writer1_awaddr;
  wire [7:0] writer1_awlen;
  wire [2:0] writer1_awsize;
  wire [1:0] writer1_awburst;
  wire writer1_awvalid;
  wire [511:0] writer1_wdata;
  wire [63:0] writer1_wstrb;
  wire writer1_wlast;
  wire writer1_wvalid;
  wire writer1_bready;

  wire selected_writer_ready = capture_bank ? writer1_seg_ready :
                                                   writer0_seg_ready;
  wire transport_error = reader0_error || reader1_error ||
                         writer0_error || writer1_error;
  wire cfg_fire = (state == ST_CONFIGURE) && core_cfg_ready;
  wire merge_fire = merge_valid && core_in_ready && (state == ST_RUN);
  wire core_result_fire = core_result_valid && core_result_ready;
  wire writer_seg_fire = writer_seg_valid && selected_writer_ready;
  wire owner_drained = axi_owner ? writer1_drained : writer0_drained;
  wire completion_pulse =
      ((state == ST_SUMMARY_DRAIN) && !axi_owner_valid &&
       writer0_drained && writer1_drained) ||
      ((state == ST_ERROR) && !core_busy && !reader0_busy &&
       !reader1_busy && !axi_owner_valid);

  assign interrupt = control_irq;
  assign m_axi_input_even_arlock = 1'b0;
  assign m_axi_input_even_arcache = 4'b0011;
  assign m_axi_input_even_arprot = 3'b000;
  assign m_axi_input_even_arqos = 4'b0000;
  assign m_axi_input_odd_arlock = 1'b0;
  assign m_axi_input_odd_arcache = 4'b0011;
  assign m_axi_input_odd_arprot = 3'b000;
  assign m_axi_input_odd_arqos = 4'b0000;
  assign m_axi_output_awlock = 1'b0;
  assign m_axi_output_awcache = 4'b0011;
  assign m_axi_output_awprot = 3'b000;
  assign m_axi_output_awqos = 4'b0000;

  assign reader_start = cfg_fire;
  assign reader_clear = state == ST_PREP;
  assign reader0_ready = fifo0_ready;
  assign reader1_ready = fifo1_ready;
  assign core_seg_ready = (state == ST_RUN) && selected_writer_ready &&
                          !transport_error;
  assign core_result_ready = (state == ST_RUN) && !reader0_busy &&
                             !reader1_busy && !transport_error;

  assign m_axi_output_awaddr = !axi_owner_valid ? 64'd0 :
      (axi_owner ? writer1_awaddr : writer0_awaddr);
  assign m_axi_output_awlen = !axi_owner_valid ? 8'd0 :
      (axi_owner ? writer1_awlen : writer0_awlen);
  assign m_axi_output_awsize = !axi_owner_valid ? 3'd6 :
      (axi_owner ? writer1_awsize : writer0_awsize);
  assign m_axi_output_awburst = !axi_owner_valid ? 2'b01 :
      (axi_owner ? writer1_awburst : writer0_awburst);
  assign m_axi_output_awvalid = axi_owner_valid &&
      (axi_owner ? writer1_awvalid : writer0_awvalid);
  assign m_axi_output_wdata = !axi_owner_valid ? 512'd0 :
      (axi_owner ? writer1_wdata : writer0_wdata);
  assign m_axi_output_wstrb = !axi_owner_valid ? 64'd0 :
      (axi_owner ? writer1_wstrb : writer0_wstrb);
  assign m_axi_output_wlast = axi_owner_valid &&
      (axi_owner ? writer1_wlast : writer0_wlast);
  assign m_axi_output_wvalid = axi_owner_valid &&
      (axi_owner ? writer1_wvalid : writer0_wvalid);
  assign m_axi_output_bready = axi_owner_valid &&
      (axi_owner ? writer1_bready : writer0_bready);

  FlowSZControl control (
      .clk(ap_clk), .rst(rst),
      .s_axi_awaddr(s_axi_control_awaddr),
      .s_axi_awvalid(s_axi_control_awvalid),
      .s_axi_awready(s_axi_control_awready),
      .s_axi_wdata(s_axi_control_wdata),
      .s_axi_wstrb(s_axi_control_wstrb),
      .s_axi_wvalid(s_axi_control_wvalid),
      .s_axi_wready(s_axi_control_wready),
      .s_axi_bresp(s_axi_control_bresp),
      .s_axi_bvalid(s_axi_control_bvalid),
      .s_axi_bready(s_axi_control_bready),
      .s_axi_araddr(s_axi_control_araddr),
      .s_axi_arvalid(s_axi_control_arvalid),
      .s_axi_arready(s_axi_control_arready),
      .s_axi_rdata(s_axi_control_rdata),
      .s_axi_rresp(s_axi_control_rresp),
      .s_axi_rvalid(s_axi_control_rvalid),
      .s_axi_rready(s_axi_control_rready),
      .ap_start(control_start), .ap_done(completion_pulse),
      .ap_idle(state == ST_IDLE), .ap_ready(completion_pulse),
      .irq(control_irq),
      .input_even_base(input_even_base),
      .input_odd_base(input_odd_base), .output_base(output_base),
      .value_count(value_count), .error_bound_bits(error_bound_bits),
      .output_capacity(output_capacity), .frame_count(frame_count),
      .input_lane_stride(input_lane_stride),
      .output_stride(output_stride),
      .result_success(batch_success), .result_error(batch_error),
      .result_completed_frames(completed_frames),
      .result_batch_cycles(wall_cycles)
  );

  FlowSZAxiReadEngine reader_even (
      .clk(ap_clk), .rst(rst), .start(reader_start),
      .clear_error(reader_clear), .input_base(frame_input_even_base),
      .value_count(even_reader_values),
      .out_valid(reader0_valid), .out_ready(reader0_ready),
      .out_data(reader0_data), .out_keep(), .out_last(),
      .busy(reader0_busy), .done(), .read_error(reader0_error),
      .m_axi_araddr(m_axi_input_even_araddr),
      .m_axi_arlen(m_axi_input_even_arlen),
      .m_axi_arsize(m_axi_input_even_arsize),
      .m_axi_arburst(m_axi_input_even_arburst),
      .m_axi_arvalid(m_axi_input_even_arvalid),
      .m_axi_arready(m_axi_input_even_arready),
      .m_axi_rdata(m_axi_input_even_rdata),
      .m_axi_rresp(m_axi_input_even_rresp),
      .m_axi_rlast(m_axi_input_even_rlast),
      .m_axi_rvalid(m_axi_input_even_rvalid),
      .m_axi_rready(m_axi_input_even_rready)
  );

  FlowSZAxiReadEngine reader_odd (
      .clk(ap_clk), .rst(rst), .start(reader_start),
      .clear_error(reader_clear), .input_base(frame_input_odd_base),
      .value_count(odd_reader_values),
      .out_valid(reader1_valid), .out_ready(reader1_ready),
      .out_data(reader1_data), .out_keep(), .out_last(),
      .busy(reader1_busy), .done(), .read_error(reader1_error),
      .m_axi_araddr(m_axi_input_odd_araddr),
      .m_axi_arlen(m_axi_input_odd_arlen),
      .m_axi_arsize(m_axi_input_odd_arsize),
      .m_axi_arburst(m_axi_input_odd_arburst),
      .m_axi_arvalid(m_axi_input_odd_arvalid),
      .m_axi_arready(m_axi_input_odd_arready),
      .m_axi_rdata(m_axi_input_odd_rdata),
      .m_axi_rresp(m_axi_input_odd_rresp),
      .m_axi_rlast(m_axi_input_odd_rlast),
      .m_axi_rvalid(m_axi_input_odd_rvalid),
      .m_axi_rready(m_axi_input_odd_rready)
  );

  FlowSZWideFifo fifo_even (
      .clk(ap_clk), .rst(rst), .clear(state == ST_PREP),
      .in_valid(reader0_valid), .in_ready(fifo0_ready),
      .in_data(reader0_data), .out_valid(fifo0_valid),
      .out_ready((state == ST_RUN) && !merge_select_odd && core_in_ready &&
                 !transport_error),
      .out_data(fifo0_data)
  );

  FlowSZWideFifo fifo_odd (
      .clk(ap_clk), .rst(rst), .clear(state == ST_PREP),
      .in_valid(reader1_valid), .in_ready(fifo1_ready),
      .in_data(reader1_data), .out_valid(fifo1_valid),
      .out_ready((state == ST_RUN) && merge_select_odd && core_in_ready &&
                 !transport_error),
      .out_data(fifo1_data)
  );

  FlowSZCoreAligned core (
      .clk(ap_clk), .rst(rst),
      .cfg_valid(state == ST_CONFIGURE), .cfg_ready(core_cfg_ready),
      .cfg_n(value_count), .cfg_eb_bits(error_bound_bits),
      .cfg_capacity(output_capacity),
      .in_valid((state == ST_RUN) && merge_valid && !transport_error),
      .in_ready(core_in_ready), .in_data(merge_data),
      .in_keep(merge_keep), .in_last(merge_last),
      .seg_valid(core_seg_valid), .seg_ready(core_seg_ready),
      .seg_address(core_seg_address), .seg_data(core_seg_data),
      .seg_strb(core_seg_strb), .seg_last(),
      .result_valid(core_result_valid), .result_ready(core_result_ready),
      .result_success(core_result_success),
      .result_error(core_result_error), .result_bytes(core_result_bytes),
      .result_accepted_values(core_result_accepted_values),
      .result_total_cycles(core_result_total_cycles),
      .result_first_input_to_done_cycles(core_result_first_input_to_done_cycles),
      .result_input_cycles(core_result_input_cycles),
      .result_source_stall_cycles(core_result_source_stall_cycles),
      .result_input_backpressure_cycles(core_result_input_backpressure_cycles),
      .result_padding_cycles(core_result_padding_cycles),
      .result_finalizer_busy_cycles(core_result_finalizer_busy_cycles),
      .result_replay_busy_cycles(core_result_replay_busy_cycles),
      .result_packer_busy_cycles(core_result_packer_busy_cycles),
      .result_output_cycles(core_result_output_cycles),
      .result_output_stall_cycles(core_result_output_stall_cycles),
      .result_tile_bank_stall_cycles(core_result_tile_bank_stall_cycles),
      .result_group_bank_stall_cycles(core_result_group_bank_stall_cycles),
      .result_launched_tiles(core_result_launched_tiles),
      .result_emitted_beats(core_result_emitted_beats),
      .result_emitted_bytes(core_result_emitted_bytes),
      .abort((state == ST_ERROR) || transport_error), .busy(core_busy)
  );

  FlowSZBufferedWriteEngine writer0 (
      .clk(ap_clk), .rst(rst), .clear_error(state == ST_PREP),
      .flush(writer0_flush), .output_base(writer0_base),
      .seg_valid(writer_seg_valid && !capture_bank),
      .seg_ready(writer0_seg_ready), .seg_address(writer_seg_address),
      .seg_data(writer_seg_data), .seg_strb(writer_seg_strb),
      .drained(writer0_drained), .write_error(writer0_error),
      .m_axi_awaddr(writer0_awaddr), .m_axi_awlen(writer0_awlen),
      .m_axi_awsize(writer0_awsize), .m_axi_awburst(writer0_awburst),
      .m_axi_awvalid(writer0_awvalid),
      .m_axi_awready(axi_owner_valid && !axi_owner && m_axi_output_awready),
      .m_axi_wdata(writer0_wdata), .m_axi_wstrb(writer0_wstrb),
      .m_axi_wlast(writer0_wlast), .m_axi_wvalid(writer0_wvalid),
      .m_axi_wready(axi_owner_valid && !axi_owner && m_axi_output_wready),
      .m_axi_bresp(m_axi_output_bresp),
      .m_axi_bvalid(axi_owner_valid && !axi_owner && m_axi_output_bvalid),
      .m_axi_bready(writer0_bready)
  );

  FlowSZBufferedWriteEngine writer1 (
      .clk(ap_clk), .rst(rst), .clear_error(state == ST_PREP),
      .flush(writer1_flush), .output_base(writer1_base),
      .seg_valid(writer_seg_valid && capture_bank),
      .seg_ready(writer1_seg_ready), .seg_address(writer_seg_address),
      .seg_data(writer_seg_data), .seg_strb(writer_seg_strb),
      .drained(writer1_drained), .write_error(writer1_error),
      .m_axi_awaddr(writer1_awaddr), .m_axi_awlen(writer1_awlen),
      .m_axi_awsize(writer1_awsize), .m_axi_awburst(writer1_awburst),
      .m_axi_awvalid(writer1_awvalid),
      .m_axi_awready(axi_owner_valid && axi_owner && m_axi_output_awready),
      .m_axi_wdata(writer1_wdata), .m_axi_wstrb(writer1_wstrb),
      .m_axi_wlast(writer1_wlast), .m_axi_wvalid(writer1_wvalid),
      .m_axi_wready(axi_owner_valid && axi_owner && m_axi_output_wready),
      .m_axi_bresp(m_axi_output_bresp),
      .m_axi_bvalid(axi_owner_valid && axi_owner && m_axi_output_bvalid),
      .m_axi_bready(writer1_bready)
  );

  always @(posedge ap_clk) begin
    if (rst) begin
      state <= ST_IDLE;
      wall_cycles <= 64'd0;
      frame_index <= 32'd0;
      completed_frames <= 32'd0;
      capture_bank <= 1'b0;
      frame_input_even_base <= 64'd0;
      frame_input_odd_base <= 64'd0;
      frame_output_base <= 64'd0;
      writer0_base <= 64'd0;
      writer1_base <= 64'd0;
      axi_owner_valid <= 1'b0;
      axi_owner <= 1'b0;
      batch_success <= 1'b0;
      batch_error <= 4'd0;
      merge_beat_index <= 33'd0;
      merge_values_remaining <= 32'd0;
      result_success_q <= 1'b0;
      result_error_q <= 4'd0;
      result_bytes_q <= 64'd0;
      result_accepted_values_q <= 32'd0;
      result_wall_cycles_q <= 64'd0;
      result_total_cycles_q <= 64'd0;
      result_first_input_to_done_cycles_q <= 64'd0;
      result_input_cycles_q <= 64'd0;
      result_source_stall_cycles_q <= 64'd0;
      result_input_backpressure_cycles_q <= 64'd0;
      result_padding_cycles_q <= 64'd0;
      result_finalizer_busy_cycles_q <= 64'd0;
      result_replay_busy_cycles_q <= 64'd0;
      result_packer_busy_cycles_q <= 64'd0;
      result_output_cycles_q <= 64'd0;
      result_output_stall_cycles_q <= 64'd0;
      result_tile_bank_stall_cycles_q <= 64'd0;
      result_group_bank_stall_cycles_q <= 64'd0;
      result_launched_tiles_q <= 25'd0;
      result_emitted_beats_q <= 64'd0;
      result_emitted_bytes_q <= 64'd0;
    end else begin
      if (state != ST_IDLE) wall_cycles <= wall_cycles + 64'd1;

      if (axi_owner_valid && owner_drained) axi_owner_valid <= 1'b0;

      if (cfg_fire) begin
        merge_beat_index <= 33'd0;
        merge_values_remaining <= value_count;
      end else if (merge_fire) begin
        merge_beat_index <= merge_beat_index + 33'd1;
        merge_values_remaining <= (merge_values_remaining > 32'd16) ?
            merge_values_remaining - 32'd16 : 32'd0;
      end

      if ((state != ST_IDLE) && (state != ST_ERROR) && transport_error) begin
        batch_success <= 1'b0;
        batch_error <= reader0_error ? 4'd9 : reader1_error ? 4'd11 : 4'd10;
        state <= ST_ERROR;
      end else begin
        case (state)
          ST_IDLE: begin
            wall_cycles <= 64'd0;
            if (control_start) begin
              frame_index <= 32'd0;
              completed_frames <= 32'd0;
              capture_bank <= 1'b0;
              frame_input_even_base <= input_even_base;
              frame_input_odd_base <= input_odd_base;
              frame_output_base <= output_base;
              batch_success <= launch_valid;
              batch_error <= launch_valid ? 4'd0 : 4'd8;
              if (launch_valid) state <= ST_PREP;
              else state <= ST_ERROR;
            end
          end
          ST_PREP: begin
            if ((!capture_bank && writer0_drained) ||
                (capture_bank && writer1_drained)) begin
              if (capture_bank) writer1_base <= frame_output_base;
              else writer0_base <= frame_output_base;
              state <= ST_CONFIGURE;
            end
          end
          ST_CONFIGURE: if (cfg_fire) state <= ST_RUN;
          ST_RUN: begin
            if (core_result_fire) begin
              result_success_q <= core_result_success;
              result_error_q <= core_result_error;
              result_bytes_q <= core_result_bytes;
              result_accepted_values_q <= core_result_accepted_values;
              result_wall_cycles_q <= wall_cycles;
              result_total_cycles_q <= core_result_total_cycles;
              result_first_input_to_done_cycles_q <=
                  core_result_first_input_to_done_cycles;
              result_input_cycles_q <= core_result_input_cycles;
              result_source_stall_cycles_q <= core_result_source_stall_cycles;
              result_input_backpressure_cycles_q <=
                  core_result_input_backpressure_cycles;
              result_padding_cycles_q <= core_result_padding_cycles;
              result_finalizer_busy_cycles_q <=
                  core_result_finalizer_busy_cycles;
              result_replay_busy_cycles_q <= core_result_replay_busy_cycles;
              result_packer_busy_cycles_q <= core_result_packer_busy_cycles;
              result_output_cycles_q <= core_result_output_cycles;
              result_output_stall_cycles_q <=
                  core_result_output_stall_cycles;
              result_tile_bank_stall_cycles_q <=
                  core_result_tile_bank_stall_cycles;
              result_group_bank_stall_cycles_q <=
                  core_result_group_bank_stall_cycles;
              result_launched_tiles_q <= core_result_launched_tiles;
              result_emitted_beats_q <= core_result_emitted_beats;
              result_emitted_bytes_q <= core_result_emitted_bytes;
              if (!core_result_success) begin
                batch_success <= 1'b0;
                batch_error <= core_result_error;
              end
              state <= ST_STATUS0;
            end
          end
          ST_STATUS0: if (writer_seg_fire) state <= ST_STATUS1;
          ST_STATUS1: if (writer_seg_fire) state <= ST_STATUS2;
          ST_STATUS2: if (writer_seg_fire) state <= ST_WAIT_FLUSH;
          ST_WAIT_FLUSH: begin
            if (!axi_owner_valid) begin
              axi_owner_valid <= 1'b1;
              axi_owner <= capture_bank;
              completed_frames <= completed_frames + 32'd1;
              if (!result_success_q || (frame_index + 32'd1 == frame_count)) begin
                state <= ST_WAIT_FINAL_DRAIN;
              end else begin
                frame_index <= frame_index + 32'd1;
                capture_bank <= !capture_bank;
                frame_input_even_base <=
                    frame_input_even_base + input_lane_stride;
                frame_input_odd_base <=
                    frame_input_odd_base + input_lane_stride;
                frame_output_base <= frame_output_base + output_stride;
                state <= ST_PREP;
              end
            end
          end
          ST_WAIT_FINAL_DRAIN: begin
            if (!axi_owner_valid && writer0_drained && writer1_drained) begin
              result_wall_cycles_q <= wall_cycles;
              result_success_q <= batch_success;
              result_error_q <= batch_error;
              state <= ST_SUMMARY0;
            end
          end
          ST_SUMMARY0: if (writer_seg_fire) state <= ST_SUMMARY1;
          ST_SUMMARY1: if (writer_seg_fire) state <= ST_SUMMARY2;
          ST_SUMMARY2: if (writer_seg_fire) state <= ST_SUMMARY_FLUSH;
          ST_SUMMARY_FLUSH: begin
            if (!axi_owner_valid) begin
              axi_owner_valid <= 1'b1;
              axi_owner <= capture_bank;
              state <= ST_SUMMARY_DRAIN;
            end
          end
          ST_SUMMARY_DRAIN: begin
            if (!axi_owner_valid && writer0_drained && writer1_drained)
              state <= ST_IDLE;
          end
          ST_ERROR: begin
            if (!core_busy && !reader0_busy && !reader1_busy &&
                !axi_owner_valid)
              state <= ST_IDLE;
          end
          default: state <= ST_ERROR;
        endcase
      end
    end
  end
endmodule
