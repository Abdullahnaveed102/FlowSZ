// Block-buffered AXI4 writer for the U280 single-core kernel.
//
// The FlowSZ core emits byte-enabled updates and format backpatches.  Those
// updates are inexpensive in an on-chip byte-write RAM but inefficient as
// individual HBM transactions.  This engine captures one bounded output block,
// applies all updates in place, and drains the completed contiguous range as
// 64-beat AXI bursts.  Later writes to a byte retain normal "last write wins"
// semantics, so the emitted FSZ2 payload is byte-identical to the direct path.
//
// The 128-KiB block includes the 256-byte host status prefix.  Larger streams
// must be submitted as independent chunks; an out-of-range segment is rejected
// and reported through write_error instead of aliasing the buffer.
module FlowSZBufferedWriteEngine (
    input  wire         clk,
    input  wire         rst,
    input  wire         clear_error,
    input  wire         flush,
    input  wire [63:0]  output_base,
    input  wire         seg_valid,
    output wire         seg_ready,
    input  wire [63:0]  seg_address,
    input  wire [511:0] seg_data,
    input  wire [63:0]  seg_strb,
    output wire         drained,
    output reg          write_error,
    output wire [63:0]  m_axi_awaddr,
    output wire [7:0]   m_axi_awlen,
    output wire [2:0]   m_axi_awsize,
    output wire [1:0]   m_axi_awburst,
    output wire         m_axi_awvalid,
    input  wire         m_axi_awready,
    output wire [511:0] m_axi_wdata,
    output wire [63:0]  m_axi_wstrb,
    output wire         m_axi_wlast,
    output wire         m_axi_wvalid,
    input  wire         m_axi_wready,
    input  wire [1:0]   m_axi_bresp,
    input  wire         m_axi_bvalid,
    output wire         m_axi_bready
);
  localparam integer LINE_BITS = 11;
  localparam integer LINE_COUNT = 1 << LINE_BITS;
  localparam [6:0] MAX_BURST = 7'd64;
  localparam [5:0] MAX_OUTSTANDING = 6'd32;

  // Vivado infers byte-write block RAM banks from this simple dual-port form.
  // The memory deliberately has no reset; every byte enabled by the final
  // contiguous range is written by the compressor before the range is drained.
  (* ram_style = "block" *) reg [511:0] block_mem [0:LINE_COUNT-1];

  reg         stage_valid;
  reg [LINE_BITS-1:0] stage_line;
  reg [511:0] stage_data;
  reg [63:0]  stage_strb;
  reg [5:0]   stage_last_byte;
  reg         stage_good;

  reg         capture_valid;
  reg [LINE_BITS-1:0] min_line;
  reg [LINE_BITS-1:0] max_line;
  reg [5:0]   max_last_byte;
  reg         flush_pending;

  reg         drain_active;
  reg [LINE_BITS-1:0] drain_line;
  reg [LINE_BITS-1:0] drain_last_line;
  reg [63:0]  drain_last_strb;
  reg         all_data_sent;

  reg         burst_active;
  reg [LINE_BITS-1:0] burst_base_line;
  reg [6:0]   burst_length;
  reg [6:0]   fetch_index;
  reg         aw_sent;

  reg [511:0] wdata_q;
  reg [63:0]  wstrb_q;
  reg         wlast_q;
  reg         wvalid_q;
  reg [5:0]   outstanding_count;

  wire stage_consume = stage_valid && !drain_active && !write_error;
  wire seg_address_in_range =
      (seg_address[5:0] == 6'd0) &&
      (seg_address[63:LINE_BITS+6] == 0) &&
      (seg_strb != 64'd0);
  wire aw_fire = m_axi_awvalid && m_axi_awready;
  wire w_fire = m_axi_wvalid && m_axi_wready;
  wire b_fire = m_axi_bvalid && m_axi_bready;
  wire can_load_w = !wvalid_q || m_axi_wready;
  wire issue_read = burst_active && aw_sent &&
                    (fetch_index < burst_length) && can_load_w;

  wire [LINE_BITS:0] lines_remaining =
      {1'b0, drain_last_line} - {1'b0, drain_line} + 1'b1;
  wire [6:0] lines_to_4k = 7'd64 - {1'b0, drain_line[5:0]};
  wire [6:0] next_burst_length =
      (lines_remaining < {{(LINE_BITS-6){1'b0}}, lines_to_4k}) ?
          lines_remaining[6:0] :
      (lines_to_4k < MAX_BURST) ? lines_to_4k : MAX_BURST;
  wire can_launch_burst = drain_active && !all_data_sent &&
                          !burst_active && !wvalid_q &&
                          (outstanding_count < MAX_OUTSTANDING);
  wire [LINE_BITS:0] fetched_line =
      {1'b0, burst_base_line} +
      {{(LINE_BITS-6){1'b0}}, fetch_index};
  wire fetched_is_final =
      fetched_line[LINE_BITS-1:0] == drain_last_line;
  wire completed_final_burst =
      ({1'b0, burst_base_line} +
       {{(LINE_BITS-6){1'b0}}, burst_length}) >
      {1'b0, drain_last_line};

  function automatic [5:0] highest_byte(input [63:0] strb);
    integer index;
    begin
      highest_byte = 6'd0;
      for (index = 0; index < 64; index = index + 1)
        if (strb[index]) highest_byte = index[5:0];
    end
  endfunction

  function automatic [63:0] low_byte_mask(input [5:0] last_byte);
    begin
      low_byte_mask = 64'hffffffffffffffff >> (6'd63 - last_byte);
    end
  endfunction

  // Once flush is observed the capture port closes until every B response has
  // returned.  Before flush, the elastic stage accepts one segment per cycle.
  assign seg_ready = !write_error && !drain_active && !flush_pending &&
                     (!stage_valid || stage_consume);
  assign drained = !stage_valid && !capture_valid && !flush_pending &&
                   !drain_active && !burst_active && !wvalid_q &&
                   (outstanding_count == 0);

  assign m_axi_awaddr = output_base +
                        {{(58-LINE_BITS){1'b0}}, burst_base_line, 6'b0};
  assign m_axi_awlen = {1'b0, burst_length} - 8'd1;
  assign m_axi_awsize = 3'd6;
  assign m_axi_awburst = 2'b01;
  assign m_axi_awvalid = burst_active && !aw_sent;
  assign m_axi_wdata = wdata_q;
  assign m_axi_wstrb = wstrb_q;
  assign m_axi_wlast = wlast_q;
  assign m_axi_wvalid = wvalid_q;
  assign m_axi_bready = outstanding_count != 0;

  integer byte_index;
  always @(posedge clk) begin
    if (rst) begin
      stage_valid <= 1'b0;
      stage_line <= {LINE_BITS{1'b0}};
      stage_data <= 512'd0;
      stage_strb <= 64'd0;
      stage_last_byte <= 6'd0;
      stage_good <= 1'b0;
      capture_valid <= 1'b0;
      min_line <= {LINE_BITS{1'b0}};
      max_line <= {LINE_BITS{1'b0}};
      max_last_byte <= 6'd0;
      flush_pending <= 1'b0;
      drain_active <= 1'b0;
      drain_line <= {LINE_BITS{1'b0}};
      drain_last_line <= {LINE_BITS{1'b0}};
      drain_last_strb <= 64'd0;
      all_data_sent <= 1'b0;
      burst_active <= 1'b0;
      burst_base_line <= {LINE_BITS{1'b0}};
      burst_length <= 7'd0;
      fetch_index <= 7'd0;
      aw_sent <= 1'b0;
      wdata_q <= 512'd0;
      wstrb_q <= 64'd0;
      wlast_q <= 1'b0;
      wvalid_q <= 1'b0;
      outstanding_count <= 6'd0;
      write_error <= 1'b0;
    end else begin
      if (clear_error && drained) write_error <= 1'b0;
      if (b_fire && (m_axi_bresp != 2'b00)) write_error <= 1'b1;

      // Capture byte writes into the block RAM and retain only the contiguous
      // range needed by the later sequential drain.
      if (stage_consume) begin
        if (!stage_good) begin
          write_error <= 1'b1;
          capture_valid <= 1'b0;
          flush_pending <= 1'b0;
        end else begin
          for (byte_index = 0; byte_index < 64; byte_index = byte_index + 1)
            if (stage_strb[byte_index])
              block_mem[stage_line][byte_index * 8 +: 8] <=
                  stage_data[byte_index * 8 +: 8];
          if (!capture_valid) begin
            capture_valid <= 1'b1;
            min_line <= stage_line;
            max_line <= stage_line;
            max_last_byte <= stage_last_byte;
          end else begin
            if (stage_line < min_line) min_line <= stage_line;
            if (stage_line > max_line) begin
              max_line <= stage_line;
              max_last_byte <= stage_last_byte;
            end else if ((stage_line == max_line) &&
                         (stage_last_byte > max_last_byte)) begin
              max_last_byte <= stage_last_byte;
            end
          end
        end
      end

      // Elastic input stage.  Replacement on consume sustains one segment per
      // cycle without exposing block-RAM address logic to the compressor.
      if (stage_consume) begin
        if (seg_valid && seg_ready) begin
          stage_valid <= 1'b1;
          stage_line <= seg_address[LINE_BITS+5:6];
          stage_data <= seg_data;
          stage_strb <= seg_strb;
          stage_last_byte <= highest_byte(seg_strb);
          stage_good <= seg_address_in_range;
        end else begin
          stage_valid <= 1'b0;
        end
      end else if (!stage_valid && seg_valid && seg_ready) begin
        stage_valid <= 1'b1;
        stage_line <= seg_address[LINE_BITS+5:6];
        stage_data <= seg_data;
        stage_strb <= seg_strb;
        stage_last_byte <= highest_byte(seg_strb);
        stage_good <= seg_address_in_range;
      end

      if (flush && (capture_valid || stage_valid)) flush_pending <= 1'b1;

      // Start draining only after the elastic stage's final RAM write commits.
      if (flush_pending && capture_valid && !stage_valid && !drain_active) begin
        drain_active <= 1'b1;
        drain_line <= min_line;
        drain_last_line <= max_line;
        drain_last_strb <= low_byte_mask(max_last_byte);
        all_data_sent <= 1'b0;
      end

      if (can_launch_burst) begin
        burst_active <= 1'b1;
        burst_base_line <= drain_line;
        burst_length <= next_burst_length;
        fetch_index <= 7'd0;
        aw_sent <= 1'b0;
      end
      if (aw_fire) aw_sent <= 1'b1;

      // A registered synchronous RAM read directly feeds a one-entry AXI skid
      // register.  With WREADY asserted it produces one beat every cycle.
      if (issue_read) begin
        wdata_q <= block_mem[fetched_line[LINE_BITS-1:0]];
        wstrb_q <= fetched_is_final ? drain_last_strb :
                                      64'hffffffffffffffff;
        wlast_q <= fetch_index + 1'b1 == burst_length;
        wvalid_q <= 1'b1;
        fetch_index <= fetch_index + 1'b1;
      end else if (w_fire) begin
        wvalid_q <= 1'b0;
      end

      if (w_fire && wlast_q) begin
        burst_active <= 1'b0;
        aw_sent <= 1'b0;
        drain_line <= burst_base_line +
                      {{(LINE_BITS-7){1'b0}}, burst_length};
        if (completed_final_burst) all_data_sent <= 1'b1;
      end

      case ({w_fire && wlast_q, b_fire})
        2'b10: outstanding_count <= outstanding_count + 1'b1;
        2'b01: outstanding_count <= outstanding_count - 1'b1;
        default: outstanding_count <= outstanding_count;
      endcase

      // Finish the transaction only after all sequential writes are committed.
      if (all_data_sent && !burst_active && !wvalid_q &&
          (outstanding_count == 0)) begin
        capture_valid <= 1'b0;
        flush_pending <= 1'b0;
        drain_active <= 1'b0;
        all_data_sent <= 1'b0;
      end
    end
  end
endmodule
