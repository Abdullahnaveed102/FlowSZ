// U280 interface adapter for the FlowSZ compressor.
// This exposes 512-bit input and aligned 512-bit addressed output segments.
// AXI memory transport and completion-after-B-response belong above it.
module FlowSZCoreAligned (
    input  wire         clk,
    input  wire         rst,
    input  wire         cfg_valid,
    output wire         cfg_ready,
    input  wire [31:0]  cfg_n,
    input  wire [31:0]  cfg_eb_bits,
    input  wire [63:0]  cfg_capacity,
    input  wire         in_valid,
    output wire         in_ready,
    input  wire [511:0] in_data,
    input  wire [15:0]  in_keep,
    input  wire         in_last,
    output wire         seg_valid,
    input  wire         seg_ready,
    output wire [63:0]  seg_address,
    output wire [511:0] seg_data,
    output wire [63:0]  seg_strb,
    output wire         seg_last,
    output wire         result_valid,
    input  wire         result_ready,
    output wire         result_success,
    output wire [3:0]   result_error,
    output wire [63:0]  result_bytes,
    output wire [31:0]  result_accepted_values,
    output wire [63:0]  result_total_cycles,
    output wire [63:0]  result_first_input_to_done_cycles,
    output wire [63:0]  result_input_cycles,
    output wire [63:0]  result_source_stall_cycles,
    output wire [63:0]  result_input_backpressure_cycles,
    output wire [63:0]  result_padding_cycles,
    output wire [63:0]  result_finalizer_busy_cycles,
    output wire [63:0]  result_replay_busy_cycles,
    output wire [63:0]  result_packer_busy_cycles,
    output wire [63:0]  result_output_cycles,
    output wire [63:0]  result_output_stall_cycles,
    output wire [63:0]  result_tile_bank_stall_cycles,
    output wire [63:0]  result_group_bank_stall_cycles,
    output wire [24:0]  result_launched_tiles,
    output wire [63:0]  result_emitted_beats,
    output wire [63:0]  result_emitted_bytes,
    input  wire         abort,
    output wire         busy
);
  wire write_valid;
  wire write_ready;
  wire [63:0] write_address;
  wire [1023:0] write_data;
  wire [127:0] write_keep;
  wire core_result_valid;
  wire core_busy;
  wire aligner_busy;

  FlowSZCore core (
      .clock(clk),
      .reset(rst),
      .io_cfg_ready(cfg_ready),
      .io_cfg_valid(cfg_valid),
      .io_cfg_bits_n(cfg_n),
      .io_cfg_bits_ebBits(cfg_eb_bits),
      .io_cfg_bits_version(8'd2),
      .io_cfg_bits_outputCapacityBytes(cfg_capacity),
      .io_in_ready(in_ready),
      .io_in_valid(in_valid),
      .io_in_bits_values_0(in_data[31:0]),
      .io_in_bits_values_1(in_data[63:32]),
      .io_in_bits_values_2(in_data[95:64]),
      .io_in_bits_values_3(in_data[127:96]),
      .io_in_bits_values_4(in_data[159:128]),
      .io_in_bits_values_5(in_data[191:160]),
      .io_in_bits_values_6(in_data[223:192]),
      .io_in_bits_values_7(in_data[255:224]),
      .io_in_bits_values_8(in_data[287:256]),
      .io_in_bits_values_9(in_data[319:288]),
      .io_in_bits_values_10(in_data[351:320]),
      .io_in_bits_values_11(in_data[383:352]),
      .io_in_bits_values_12(in_data[415:384]),
      .io_in_bits_values_13(in_data[447:416]),
      .io_in_bits_values_14(in_data[479:448]),
      .io_in_bits_values_15(in_data[511:480]),
      .io_in_bits_keep(in_keep),
      .io_in_bits_last(in_last),
      .io_write_ready(write_ready),
      .io_write_valid(write_valid),
      .io_write_bits_address(write_address),
      .io_write_bits_data(write_data),
      .io_write_bits_keep(write_keep),
      .io_result_ready(result_ready && !aligner_busy),
      .io_result_valid(core_result_valid),
      .io_result_bits_success(result_success),
      .io_result_bits_error(result_error),
      .io_result_bits_compressedBytes(result_bytes),
      .io_result_bits_totalCycles(result_total_cycles),
      .io_result_bits_firstInputToDoneCycles(result_first_input_to_done_cycles),
      .io_result_bits_inputCycles(result_input_cycles),
      .io_result_bits_sourceStallCycles(result_source_stall_cycles),
      .io_result_bits_inputBackpressureCycles(result_input_backpressure_cycles),
      .io_result_bits_paddingCycles(result_padding_cycles),
      .io_result_bits_finalizerBusyCycles(result_finalizer_busy_cycles),
      .io_result_bits_replayBusyCycles(result_replay_busy_cycles),
      .io_result_bits_packerBusyCycles(result_packer_busy_cycles),
      .io_result_bits_outputCycles(result_output_cycles),
      .io_result_bits_outputStallCycles(result_output_stall_cycles),
      .io_result_bits_tileBankStallCycles(result_tile_bank_stall_cycles),
      .io_result_bits_groupBankStallCycles(result_group_bank_stall_cycles),
      .io_result_bits_acceptedValues(result_accepted_values),
      .io_result_bits_launchedTiles(result_launched_tiles),
      .io_result_bits_emittedBeats(result_emitted_beats),
      .io_result_bits_emittedBytes(result_emitted_bytes),
      .io_abort(abort),
      .io_busy(core_busy)
  );

  FlowSZWriteAligner aligner (
      .clk(clk), .rst(rst),
      .i_valid(write_valid), .i_ready(write_ready),
      .i_address(write_address), .i_data(write_data), .i_keep(write_keep),
      .o_valid(seg_valid), .o_ready(seg_ready),
      .o_address(seg_address), .o_data(seg_data), .o_strb(seg_strb),
      .o_last(seg_last), .busy(aligner_busy)
  );

  assign result_valid = core_result_valid && !aligner_busy;
  assign busy = core_busy || aligner_busy;
endmodule
