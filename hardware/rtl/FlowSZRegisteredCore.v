module FlowSZPowerOfTwoQuantizerPipeline(
  input         clock,
  input         reset,
  output        io_in_ready,
  input         io_in_valid,
  input  [31:0] io_in_bits_value,
  input  [8:0]  io_in_bits_stepExponentOffset,
  input  [30:0] io_in_bits_tag,
  input         io_out_ready,
  output        io_out_valid,
  output [31:0] io_out_bits_q,
  output        io_out_bits_invalid,
  output [30:0] io_out_bits_tag
);
`ifdef RANDOMIZE_REG_INIT
  reg [31:0] _RAND_0;
  reg [31:0] _RAND_1;
  reg [31:0] _RAND_2;
  reg [31:0] _RAND_3;
  reg [31:0] _RAND_4;
  reg [31:0] _RAND_5;
  reg [31:0] _RAND_6;
  reg [31:0] _RAND_7;
  reg [31:0] _RAND_8;
  reg [31:0] _RAND_9;
  reg [31:0] _RAND_10;
  reg [31:0] _RAND_11;
  reg [63:0] _RAND_12;
  reg [31:0] _RAND_13;
  reg [31:0] _RAND_14;
  reg [31:0] _RAND_15;
  reg [31:0] _RAND_16;
  reg [31:0] _RAND_17;
  reg [31:0] _RAND_18;
  reg [31:0] _RAND_19;
  reg [31:0] _RAND_20;
  reg [31:0] _RAND_21;
  reg [31:0] _RAND_22;
  reg [31:0] _RAND_23;
  reg [63:0] _RAND_24;
  reg [31:0] _RAND_25;
  reg [31:0] _RAND_26;
  reg [31:0] _RAND_27;
  reg [31:0] _RAND_28;
  reg [31:0] _RAND_29;
  reg [31:0] _RAND_30;
  reg [63:0] _RAND_31;
  reg [31:0] _RAND_32;
  reg [31:0] _RAND_33;
  reg [31:0] _RAND_34;
  reg [31:0] _RAND_35;
  reg [31:0] _RAND_36;
  reg [31:0] _RAND_37;
`endif // RANDOMIZE_REG_INIT
  reg  decodeValid;
  reg  shiftLowValid;
  reg  shiftValid;
  reg  roundValid;
  reg  resultValid;
  reg  decodeReg_sign;
  reg [23:0] decodeReg_significand;
  reg [9:0] decodeReg_shift;
  reg [8:0] decodeReg_stepExponentOffset;
  reg  decodeReg_invalid;
  reg [30:0] decodeReg_tag;
  reg  shiftLowReg_sign;
  reg [32:0] shiftLowReg_partialMagnitude;
  reg [4:0] shiftLowReg_remainingAmount;
  reg  shiftLowReg_shiftLeft;
  reg  shiftLowReg_leftTooFar;
  reg  shiftLowReg_rightTooFar;
  reg  shiftLowReg_significandNonzero;
  reg  shiftLowReg_guard;
  reg  shiftLowReg_sticky;
  reg [8:0] shiftLowReg_stepExponentOffset;
  reg  shiftLowReg_invalid;
  reg [30:0] shiftLowReg_tag;
  reg  shiftReg_sign;
  reg [32:0] shiftReg_magnitude;
  reg  shiftReg_guard;
  reg  shiftReg_sticky;
  reg [8:0] shiftReg_stepExponentOffset;
  reg  shiftReg_invalid;
  reg [30:0] shiftReg_tag;
  reg  roundReg_sign;
  reg [32:0] roundReg_magnitude;
  reg [8:0] roundReg_stepExponentOffset;
  reg  roundReg_invalid;
  reg [30:0] roundReg_tag;
  reg [31:0] resultReg_q;
  reg  resultReg_invalid;
  reg [30:0] resultReg_tag;
  wire  resultReady = ~resultValid | io_out_ready;
  wire  roundReady = ~roundValid | resultReady;
  wire  shiftReady = ~shiftValid | roundReady;
  wire  shiftLowReady = ~shiftLowValid | shiftReady;
  wire  decodeReady = ~decodeValid | shiftLowReady;
  wire [7:0] inputExponent = io_in_bits_value[30:23];
  wire [22:0] inputFraction = io_in_bits_value[22:0];
  wire  inputSubnormal = inputExponent == 8'h0;
  wire [23:0] _inputSignificand_T = {1'h0,inputFraction};
  wire [23:0] _inputSignificand_T_1 = {1'h1,inputFraction};
  wire [7:0] _inputValueExponentOffset_T_1 = inputExponent - 8'h1;
  wire [7:0] _inputValueExponentOffset_T_2 = inputSubnormal ? 8'h0 : _inputValueExponentOffset_T_1;
  wire [8:0] inputValueExponentOffset = {{1'd0}, _inputValueExponentOffset_T_2};
  wire [9:0] _inputShift_T = {1'b0,$signed(inputValueExponentOffset)};
  wire [9:0] _inputShift_T_1 = {1'b0,$signed(io_in_bits_stepExponentOffset)};
  wire [9:0] inputShift = $signed(_inputShift_T) - $signed(_inputShift_T_1);
  wire  _inputStepInvalid_T_1 = io_in_bits_stepExponentOffset > 9'h114;
  wire  inputStepInvalid = io_in_bits_stepExponentOffset < 9'h16 | _inputStepInvalid_T_1;
  wire  inputInvalid = &inputExponent | inputStepInvalid;
  wire  shiftLeft = $signed(decodeReg_shift) >= 10'sh0;
  wire [9:0] leftAmountWide = decodeReg_shift;
  wire  leftTooFar = decodeReg_shift > 10'h8;
  wire [3:0] leftAmount = leftAmountWide[3:0];
  wire [32:0] leftInput = {9'h0,decodeReg_significand};
  wire [9:0] rightAmountWide = 10'sh0 - $signed(decodeReg_shift);
  wire  rightTooFar = rightAmountWide > 10'h18;
  wire  _rightAmount_T = shiftLeft | rightTooFar;
  wire [4:0] rightAmount = _rightAmount_T ? 5'h1 : rightAmountWide[4:0];
  wire [1:0] leftLowAmount = leftAmount[1:0];
  wire [1:0] rightLowAmount = rightAmount[1:0];
  wire [35:0] _GEN_7 = {{3'd0}, leftInput};
  wire [35:0] _leftPartial_T = _GEN_7 << leftLowAmount;
  wire [32:0] leftPartial = _leftPartial_T[32:0];
  wire [23:0] rightPartial = decodeReg_significand >> rightLowAmount;
  wire [32:0] _partialMagnitude_T = {{9'd0}, rightPartial};
  wire [4:0] leftRemainingAmount = {1'h0,leftAmount[3:2],2'h0};
  wire [4:0] rightRemainingAmount = {rightAmount[4:2],2'h0};
  wire  _rightGuard_T_27 = 5'h2 == rightAmount ? decodeReg_significand[1] : 5'h1 == rightAmount & decodeReg_significand[
    0];
  wire  _rightGuard_T_29 = 5'h3 == rightAmount ? decodeReg_significand[2] : _rightGuard_T_27;
  wire  _rightGuard_T_31 = 5'h4 == rightAmount ? decodeReg_significand[3] : _rightGuard_T_29;
  wire  _rightGuard_T_33 = 5'h5 == rightAmount ? decodeReg_significand[4] : _rightGuard_T_31;
  wire  _rightGuard_T_35 = 5'h6 == rightAmount ? decodeReg_significand[5] : _rightGuard_T_33;
  wire  _rightGuard_T_37 = 5'h7 == rightAmount ? decodeReg_significand[6] : _rightGuard_T_35;
  wire  _rightGuard_T_39 = 5'h8 == rightAmount ? decodeReg_significand[7] : _rightGuard_T_37;
  wire  _rightGuard_T_41 = 5'h9 == rightAmount ? decodeReg_significand[8] : _rightGuard_T_39;
  wire  _rightGuard_T_43 = 5'ha == rightAmount ? decodeReg_significand[9] : _rightGuard_T_41;
  wire  _rightGuard_T_45 = 5'hb == rightAmount ? decodeReg_significand[10] : _rightGuard_T_43;
  wire  _rightGuard_T_47 = 5'hc == rightAmount ? decodeReg_significand[11] : _rightGuard_T_45;
  wire  _rightGuard_T_49 = 5'hd == rightAmount ? decodeReg_significand[12] : _rightGuard_T_47;
  wire  _rightGuard_T_51 = 5'he == rightAmount ? decodeReg_significand[13] : _rightGuard_T_49;
  wire  _rightGuard_T_53 = 5'hf == rightAmount ? decodeReg_significand[14] : _rightGuard_T_51;
  wire  _rightGuard_T_55 = 5'h10 == rightAmount ? decodeReg_significand[15] : _rightGuard_T_53;
  wire  _rightGuard_T_57 = 5'h11 == rightAmount ? decodeReg_significand[16] : _rightGuard_T_55;
  wire  _rightGuard_T_59 = 5'h12 == rightAmount ? decodeReg_significand[17] : _rightGuard_T_57;
  wire  _rightGuard_T_61 = 5'h13 == rightAmount ? decodeReg_significand[18] : _rightGuard_T_59;
  wire  _rightGuard_T_63 = 5'h14 == rightAmount ? decodeReg_significand[19] : _rightGuard_T_61;
  wire  _rightGuard_T_65 = 5'h15 == rightAmount ? decodeReg_significand[20] : _rightGuard_T_63;
  wire  _rightGuard_T_67 = 5'h16 == rightAmount ? decodeReg_significand[21] : _rightGuard_T_65;
  wire  _rightGuard_T_69 = 5'h17 == rightAmount ? decodeReg_significand[22] : _rightGuard_T_67;
  wire  rightGuard = 5'h18 == rightAmount ? decodeReg_significand[23] : _rightGuard_T_69;
  wire  _rightSticky_T_1 = |decodeReg_significand[0];
  wire  _rightSticky_T_3 = |decodeReg_significand[1:0];
  wire  _rightSticky_T_5 = |decodeReg_significand[2:0];
  wire  _rightSticky_T_7 = |decodeReg_significand[3:0];
  wire  _rightSticky_T_9 = |decodeReg_significand[4:0];
  wire  _rightSticky_T_11 = |decodeReg_significand[5:0];
  wire  _rightSticky_T_13 = |decodeReg_significand[6:0];
  wire  _rightSticky_T_15 = |decodeReg_significand[7:0];
  wire  _rightSticky_T_17 = |decodeReg_significand[8:0];
  wire  _rightSticky_T_19 = |decodeReg_significand[9:0];
  wire  _rightSticky_T_21 = |decodeReg_significand[10:0];
  wire  _rightSticky_T_23 = |decodeReg_significand[11:0];
  wire  _rightSticky_T_25 = |decodeReg_significand[12:0];
  wire  _rightSticky_T_27 = |decodeReg_significand[13:0];
  wire  _rightSticky_T_29 = |decodeReg_significand[14:0];
  wire  _rightSticky_T_31 = |decodeReg_significand[15:0];
  wire  _rightSticky_T_33 = |decodeReg_significand[16:0];
  wire  _rightSticky_T_35 = |decodeReg_significand[17:0];
  wire  _rightSticky_T_37 = |decodeReg_significand[18:0];
  wire  _rightSticky_T_39 = |decodeReg_significand[19:0];
  wire  _rightSticky_T_41 = |decodeReg_significand[20:0];
  wire  _rightSticky_T_43 = |decodeReg_significand[21:0];
  wire  _rightSticky_T_45 = |decodeReg_significand[22:0];
  wire  _rightSticky_T_51 = 5'h3 == rightAmount ? _rightSticky_T_3 : 5'h2 == rightAmount & _rightSticky_T_1;
  wire  _rightSticky_T_53 = 5'h4 == rightAmount ? _rightSticky_T_5 : _rightSticky_T_51;
  wire  _rightSticky_T_55 = 5'h5 == rightAmount ? _rightSticky_T_7 : _rightSticky_T_53;
  wire  _rightSticky_T_57 = 5'h6 == rightAmount ? _rightSticky_T_9 : _rightSticky_T_55;
  wire  _rightSticky_T_59 = 5'h7 == rightAmount ? _rightSticky_T_11 : _rightSticky_T_57;
  wire  _rightSticky_T_61 = 5'h8 == rightAmount ? _rightSticky_T_13 : _rightSticky_T_59;
  wire  _rightSticky_T_63 = 5'h9 == rightAmount ? _rightSticky_T_15 : _rightSticky_T_61;
  wire  _rightSticky_T_65 = 5'ha == rightAmount ? _rightSticky_T_17 : _rightSticky_T_63;
  wire  _rightSticky_T_67 = 5'hb == rightAmount ? _rightSticky_T_19 : _rightSticky_T_65;
  wire  _rightSticky_T_69 = 5'hc == rightAmount ? _rightSticky_T_21 : _rightSticky_T_67;
  wire  _rightSticky_T_71 = 5'hd == rightAmount ? _rightSticky_T_23 : _rightSticky_T_69;
  wire  _rightSticky_T_73 = 5'he == rightAmount ? _rightSticky_T_25 : _rightSticky_T_71;
  wire  _rightSticky_T_75 = 5'hf == rightAmount ? _rightSticky_T_27 : _rightSticky_T_73;
  wire  _rightSticky_T_77 = 5'h10 == rightAmount ? _rightSticky_T_29 : _rightSticky_T_75;
  wire  _rightSticky_T_79 = 5'h11 == rightAmount ? _rightSticky_T_31 : _rightSticky_T_77;
  wire  _rightSticky_T_81 = 5'h12 == rightAmount ? _rightSticky_T_33 : _rightSticky_T_79;
  wire  _rightSticky_T_83 = 5'h13 == rightAmount ? _rightSticky_T_35 : _rightSticky_T_81;
  wire  _rightSticky_T_85 = 5'h14 == rightAmount ? _rightSticky_T_37 : _rightSticky_T_83;
  wire  _rightSticky_T_87 = 5'h15 == rightAmount ? _rightSticky_T_39 : _rightSticky_T_85;
  wire  _rightSticky_T_89 = 5'h16 == rightAmount ? _rightSticky_T_41 : _rightSticky_T_87;
  wire  _rightSticky_T_91 = 5'h17 == rightAmount ? _rightSticky_T_43 : _rightSticky_T_89;
  wire  rightSticky = 5'h18 == rightAmount ? _rightSticky_T_45 : _rightSticky_T_91;
  wire  _shiftLowReg_guard_T_2 = ~shiftLeft & ~rightTooFar;
  wire [63:0] _GEN_8 = {{31'd0}, shiftLowReg_partialMagnitude};
  wire [63:0] _leftMagnitude_T = _GEN_8 << shiftLowReg_remainingAmount;
  wire [32:0] leftMagnitude = _leftMagnitude_T[32:0];
  wire [32:0] rightQuotient = shiftLowReg_partialMagnitude >> shiftLowReg_remainingAmount;
  wire  _shiftReg_invalid_T_1 = shiftLowReg_shiftLeft & shiftLowReg_leftTooFar & shiftLowReg_significandNonzero;
  wire  _roundUp_T_1 = shiftReg_sticky | shiftReg_magnitude[0];
  wire  roundUp = shiftReg_guard & _roundUp_T_1;
  wire [32:0] _GEN_71 = {{32'd0}, roundUp};
  wire [32:0] roundedMagnitude = shiftReg_magnitude + _GEN_71;
  wire  _positiveOverflow_T_1 = roundedMagnitude > 33'h7fffffff;
  wire  positiveOverflow = ~shiftReg_sign & _positiveOverflow_T_1;
  wire  _negativeOverflow_T = roundedMagnitude > 33'h80000000;
  wire  negativeOverflow = shiftReg_sign & _negativeOverflow_T;
  wire [9:0] _GEN_72 = {{1'd0}, roundReg_stepExponentOffset};
  wire [9:0] _reconstructionLimitExponent_T_1 = 10'h115 - _GEN_72;
  wire [4:0] reconstructionLimitExponent = _reconstructionLimitExponent_T_1[4:0];
  wire [63:0] _reconstructionLimit_T = 64'h1 << reconstructionLimitExponent;
  wire [32:0] reconstructionLimit = _reconstructionLimit_T[32:0];
  wire  _reconstructionOverflow_T = |roundReg_magnitude;
  wire  _reconstructionOverflow_T_1 = roundReg_stepExponentOffset > 9'hf5;
  wire  _reconstructionOverflow_T_2 = |roundReg_magnitude & _reconstructionOverflow_T_1;
  wire  _reconstructionOverflow_T_3 = roundReg_magnitude >= reconstructionLimit;
  wire  reconstructionOverflow = _reconstructionOverflow_T_2 & _reconstructionOverflow_T_3;
  wire [31:0] _negativeBits_T_1 = ~roundReg_magnitude[31:0];
  wire [31:0] negativeBits = _negativeBits_T_1 + 32'h1;
  wire  _signedBits_T_1 = roundReg_sign & _reconstructionOverflow_T;
  wire  finalInvalid = roundReg_invalid | reconstructionOverflow;
  wire [31:0] _resultReg_q_T = _signedBits_T_1 ? negativeBits : roundReg_magnitude[31:0];
  assign io_in_ready = ~decodeValid | shiftLowReady;
  assign io_out_valid = resultValid;
  assign io_out_bits_q = resultReg_q;
  assign io_out_bits_invalid = resultReg_invalid;
  assign io_out_bits_tag = resultReg_tag;
  always @(posedge clock) begin
    if (reset) begin
      decodeValid <= 1'h0;
    end else if (decodeReady) begin
      decodeValid <= io_in_valid;
    end
    if (reset) begin
      shiftLowValid <= 1'h0;
    end else if (shiftLowReady) begin
      shiftLowValid <= decodeValid;
    end
    if (reset) begin
      shiftValid <= 1'h0;
    end else if (shiftReady) begin
      shiftValid <= shiftLowValid;
    end
    if (reset) begin
      roundValid <= 1'h0;
    end else if (roundReady) begin
      roundValid <= shiftValid;
    end
    if (reset) begin
      resultValid <= 1'h0;
    end else if (resultReady) begin
      resultValid <= roundValid;
    end
    if (decodeReady) begin
      if (io_in_valid) begin
        decodeReg_sign <= io_in_bits_value[31];
      end
    end
    if (decodeReady) begin
      if (io_in_valid) begin
        if (inputSubnormal) begin
          decodeReg_significand <= _inputSignificand_T;
        end else begin
          decodeReg_significand <= _inputSignificand_T_1;
        end
      end
    end
    if (decodeReady) begin
      if (io_in_valid) begin
        decodeReg_shift <= inputShift;
      end
    end
    if (decodeReady) begin
      if (io_in_valid) begin
        decodeReg_stepExponentOffset <= io_in_bits_stepExponentOffset;
      end
    end
    if (decodeReady) begin
      if (io_in_valid) begin
        decodeReg_invalid <= inputInvalid;
      end
    end
    if (decodeReady) begin
      if (io_in_valid) begin
        decodeReg_tag <= io_in_bits_tag;
      end
    end
    if (shiftLowReady) begin
      if (decodeValid) begin
        shiftLowReg_sign <= decodeReg_sign;
      end
    end
    if (shiftLowReady) begin
      if (decodeValid) begin
        if (shiftLeft) begin
          shiftLowReg_partialMagnitude <= leftPartial;
        end else begin
          shiftLowReg_partialMagnitude <= _partialMagnitude_T;
        end
      end
    end
    if (shiftLowReady) begin
      if (decodeValid) begin
        if (shiftLeft) begin
          shiftLowReg_remainingAmount <= leftRemainingAmount;
        end else begin
          shiftLowReg_remainingAmount <= rightRemainingAmount;
        end
      end
    end
    if (shiftLowReady) begin
      if (decodeValid) begin
        shiftLowReg_shiftLeft <= shiftLeft;
      end
    end
    if (shiftLowReady) begin
      if (decodeValid) begin
        shiftLowReg_leftTooFar <= leftTooFar;
      end
    end
    if (shiftLowReady) begin
      if (decodeValid) begin
        shiftLowReg_rightTooFar <= rightTooFar;
      end
    end
    if (shiftLowReady) begin
      if (decodeValid) begin
        shiftLowReg_significandNonzero <= |decodeReg_significand;
      end
    end
    if (shiftLowReady) begin
      if (decodeValid) begin
        shiftLowReg_guard <= ~shiftLeft & ~rightTooFar & rightGuard;
      end
    end
    if (shiftLowReady) begin
      if (decodeValid) begin
        shiftLowReg_sticky <= _shiftLowReg_guard_T_2 & rightSticky;
      end
    end
    if (shiftLowReady) begin
      if (decodeValid) begin
        shiftLowReg_stepExponentOffset <= decodeReg_stepExponentOffset;
      end
    end
    if (shiftLowReady) begin
      if (decodeValid) begin
        shiftLowReg_invalid <= decodeReg_invalid;
      end
    end
    if (shiftLowReady) begin
      if (decodeValid) begin
        shiftLowReg_tag <= decodeReg_tag;
      end
    end
    if (shiftReady) begin
      if (shiftLowValid) begin
        shiftReg_sign <= shiftLowReg_sign;
      end
    end
    if (shiftReady) begin
      if (shiftLowValid) begin
        if (shiftLowReg_shiftLeft) begin
          shiftReg_magnitude <= leftMagnitude;
        end else if (shiftLowReg_rightTooFar) begin
          shiftReg_magnitude <= 33'h0;
        end else begin
          shiftReg_magnitude <= rightQuotient;
        end
      end
    end
    if (shiftReady) begin
      if (shiftLowValid) begin
        shiftReg_guard <= shiftLowReg_guard;
      end
    end
    if (shiftReady) begin
      if (shiftLowValid) begin
        shiftReg_sticky <= shiftLowReg_sticky;
      end
    end
    if (shiftReady) begin
      if (shiftLowValid) begin
        shiftReg_stepExponentOffset <= shiftLowReg_stepExponentOffset;
      end
    end
    if (shiftReady) begin
      if (shiftLowValid) begin
        shiftReg_invalid <= shiftLowReg_invalid | _shiftReg_invalid_T_1;
      end
    end
    if (shiftReady) begin
      if (shiftLowValid) begin
        shiftReg_tag <= shiftLowReg_tag;
      end
    end
    if (roundReady) begin
      if (shiftValid) begin
        roundReg_sign <= shiftReg_sign;
      end
    end
    if (roundReady) begin
      if (shiftValid) begin
        roundReg_magnitude <= roundedMagnitude;
      end
    end
    if (roundReady) begin
      if (shiftValid) begin
        roundReg_stepExponentOffset <= shiftReg_stepExponentOffset;
      end
    end
    if (roundReady) begin
      if (shiftValid) begin
        roundReg_invalid <= shiftReg_invalid | positiveOverflow | negativeOverflow;
      end
    end
    if (roundReady) begin
      if (shiftValid) begin
        roundReg_tag <= shiftReg_tag;
      end
    end
    if (resultReady) begin
      if (roundValid) begin
        resultReg_q <= _resultReg_q_T;
      end
    end
    if (resultReady) begin
      if (roundValid) begin
        resultReg_invalid <= finalInvalid;
      end
    end
    if (resultReady) begin
      if (roundValid) begin
        resultReg_tag <= roundReg_tag;
      end
    end
  end
// Register and memory initialization
`ifdef RANDOMIZE_GARBAGE_ASSIGN
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_INVALID_ASSIGN
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_REG_INIT
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_MEM_INIT
`define RANDOMIZE
`endif
`ifndef RANDOM
`define RANDOM $random
`endif
`ifdef RANDOMIZE_MEM_INIT
  integer initvar;
`endif
`ifndef SYNTHESIS
`ifdef FIRRTL_BEFORE_INITIAL
`FIRRTL_BEFORE_INITIAL
`endif
initial begin
  `ifdef RANDOMIZE
    `ifdef INIT_RANDOM
      `INIT_RANDOM
    `endif
    `ifndef VERILATOR
      `ifdef RANDOMIZE_DELAY
        #`RANDOMIZE_DELAY begin end
      `else
        #0.002 begin end
      `endif
    `endif
`ifdef RANDOMIZE_REG_INIT
  _RAND_0 = {1{`RANDOM}};
  decodeValid = _RAND_0[0:0];
  _RAND_1 = {1{`RANDOM}};
  shiftLowValid = _RAND_1[0:0];
  _RAND_2 = {1{`RANDOM}};
  shiftValid = _RAND_2[0:0];
  _RAND_3 = {1{`RANDOM}};
  roundValid = _RAND_3[0:0];
  _RAND_4 = {1{`RANDOM}};
  resultValid = _RAND_4[0:0];
  _RAND_5 = {1{`RANDOM}};
  decodeReg_sign = _RAND_5[0:0];
  _RAND_6 = {1{`RANDOM}};
  decodeReg_significand = _RAND_6[23:0];
  _RAND_7 = {1{`RANDOM}};
  decodeReg_shift = _RAND_7[9:0];
  _RAND_8 = {1{`RANDOM}};
  decodeReg_stepExponentOffset = _RAND_8[8:0];
  _RAND_9 = {1{`RANDOM}};
  decodeReg_invalid = _RAND_9[0:0];
  _RAND_10 = {1{`RANDOM}};
  decodeReg_tag = _RAND_10[30:0];
  _RAND_11 = {1{`RANDOM}};
  shiftLowReg_sign = _RAND_11[0:0];
  _RAND_12 = {2{`RANDOM}};
  shiftLowReg_partialMagnitude = _RAND_12[32:0];
  _RAND_13 = {1{`RANDOM}};
  shiftLowReg_remainingAmount = _RAND_13[4:0];
  _RAND_14 = {1{`RANDOM}};
  shiftLowReg_shiftLeft = _RAND_14[0:0];
  _RAND_15 = {1{`RANDOM}};
  shiftLowReg_leftTooFar = _RAND_15[0:0];
  _RAND_16 = {1{`RANDOM}};
  shiftLowReg_rightTooFar = _RAND_16[0:0];
  _RAND_17 = {1{`RANDOM}};
  shiftLowReg_significandNonzero = _RAND_17[0:0];
  _RAND_18 = {1{`RANDOM}};
  shiftLowReg_guard = _RAND_18[0:0];
  _RAND_19 = {1{`RANDOM}};
  shiftLowReg_sticky = _RAND_19[0:0];
  _RAND_20 = {1{`RANDOM}};
  shiftLowReg_stepExponentOffset = _RAND_20[8:0];
  _RAND_21 = {1{`RANDOM}};
  shiftLowReg_invalid = _RAND_21[0:0];
  _RAND_22 = {1{`RANDOM}};
  shiftLowReg_tag = _RAND_22[30:0];
  _RAND_23 = {1{`RANDOM}};
  shiftReg_sign = _RAND_23[0:0];
  _RAND_24 = {2{`RANDOM}};
  shiftReg_magnitude = _RAND_24[32:0];
  _RAND_25 = {1{`RANDOM}};
  shiftReg_guard = _RAND_25[0:0];
  _RAND_26 = {1{`RANDOM}};
  shiftReg_sticky = _RAND_26[0:0];
  _RAND_27 = {1{`RANDOM}};
  shiftReg_stepExponentOffset = _RAND_27[8:0];
  _RAND_28 = {1{`RANDOM}};
  shiftReg_invalid = _RAND_28[0:0];
  _RAND_29 = {1{`RANDOM}};
  shiftReg_tag = _RAND_29[30:0];
  _RAND_30 = {1{`RANDOM}};
  roundReg_sign = _RAND_30[0:0];
  _RAND_31 = {2{`RANDOM}};
  roundReg_magnitude = _RAND_31[32:0];
  _RAND_32 = {1{`RANDOM}};
  roundReg_stepExponentOffset = _RAND_32[8:0];
  _RAND_33 = {1{`RANDOM}};
  roundReg_invalid = _RAND_33[0:0];
  _RAND_34 = {1{`RANDOM}};
  roundReg_tag = _RAND_34[30:0];
  _RAND_35 = {1{`RANDOM}};
  resultReg_q = _RAND_35[31:0];
  _RAND_36 = {1{`RANDOM}};
  resultReg_invalid = _RAND_36[0:0];
  _RAND_37 = {1{`RANDOM}};
  resultReg_tag = _RAND_37[30:0];
`endif // RANDOMIZE_REG_INIT
  `endif // RANDOMIZE
end // initial
`ifdef FIRRTL_AFTER_INITIAL
`FIRRTL_AFTER_INITIAL
`endif
`endif // SYNTHESIS
endmodule
module FlowSZBlockAnalyzer(
  input         clock,
  input         reset,
  input         io_clear,
  input         io_start,
  input  [8:0]  io_stepExponentOffset,
  output        io_in_ready,
  input         io_in_valid,
  input  [31:0] io_in_bits_values_0,
  input  [31:0] io_in_bits_values_1,
  input  [31:0] io_in_bits_values_2,
  input  [31:0] io_in_bits_values_3,
  input  [31:0] io_in_bits_values_4,
  input  [31:0] io_in_bits_values_5,
  input  [31:0] io_in_bits_values_6,
  input  [31:0] io_in_bits_values_7,
  input  [31:0] io_in_bits_values_8,
  input  [31:0] io_in_bits_values_9,
  input  [31:0] io_in_bits_values_10,
  input  [31:0] io_in_bits_values_11,
  input  [31:0] io_in_bits_values_12,
  input  [31:0] io_in_bits_values_13,
  input  [31:0] io_in_bits_values_14,
  input  [31:0] io_in_bits_values_15,
  input  [15:0] io_in_bits_realMask,
  input  [3:0]  io_in_bits_row,
  input  [24:0] io_in_bits_tile,
  input         io_in_bits_lastFrameTile,
  input         io_block_ready,
  output        io_block_valid,
  output [31:0] io_block_bits_residuals_0,
  output [31:0] io_block_bits_residuals_1,
  output [31:0] io_block_bits_residuals_2,
  output [31:0] io_block_bits_residuals_3,
  output [31:0] io_block_bits_residuals_4,
  output [31:0] io_block_bits_residuals_5,
  output [31:0] io_block_bits_residuals_6,
  output [31:0] io_block_bits_residuals_7,
  output [31:0] io_block_bits_residuals_8,
  output [31:0] io_block_bits_residuals_9,
  output [31:0] io_block_bits_residuals_10,
  output [31:0] io_block_bits_residuals_11,
  output [31:0] io_block_bits_residuals_12,
  output [31:0] io_block_bits_residuals_13,
  output [31:0] io_block_bits_residuals_14,
  output [31:0] io_block_bits_residuals_15,
  output [31:0] io_block_bits_residuals_16,
  output [31:0] io_block_bits_residuals_17,
  output [31:0] io_block_bits_residuals_18,
  output [31:0] io_block_bits_residuals_19,
  output [31:0] io_block_bits_residuals_20,
  output [31:0] io_block_bits_residuals_21,
  output [31:0] io_block_bits_residuals_22,
  output [31:0] io_block_bits_residuals_23,
  output [31:0] io_block_bits_residuals_24,
  output [31:0] io_block_bits_residuals_25,
  output [31:0] io_block_bits_residuals_26,
  output [31:0] io_block_bits_residuals_27,
  output [31:0] io_block_bits_residuals_28,
  output [31:0] io_block_bits_residuals_29,
  output [31:0] io_block_bits_residuals_30,
  output [31:0] io_block_bits_residuals_31,
  output [4:0]  io_block_bits_rate,
  output [63:0] io_block_bits_address,
  input         io_tileHeader_ready,
  output        io_tileHeader_valid,
  output [63:0] io_tileHeader_bits_address,
  output [63:0] io_tileHeader_bits_endAddress,
  output [63:0] io_tileHeader_bits_descriptors,
  output [31:0] io_tileHeader_bits_anchor,
  output        io_tileHeader_bits_anchored,
  output        io_done_valid,
  output [63:0] io_done_bits_compressedBytes,
  output        io_quantizerError,
  output        io_selectedIntMin,
  output        io_busy
);
`ifdef RANDOMIZE_REG_INIT
  reg [31:0] _RAND_0;
  reg [31:0] _RAND_1;
  reg [31:0] _RAND_2;
  reg [31:0] _RAND_3;
  reg [31:0] _RAND_4;
  reg [31:0] _RAND_5;
  reg [31:0] _RAND_6;
  reg [31:0] _RAND_7;
  reg [31:0] _RAND_8;
  reg [31:0] _RAND_9;
  reg [31:0] _RAND_10;
  reg [31:0] _RAND_11;
  reg [31:0] _RAND_12;
  reg [31:0] _RAND_13;
  reg [31:0] _RAND_14;
  reg [31:0] _RAND_15;
  reg [31:0] _RAND_16;
  reg [31:0] _RAND_17;
  reg [31:0] _RAND_18;
  reg [31:0] _RAND_19;
  reg [31:0] _RAND_20;
  reg [31:0] _RAND_21;
  reg [31:0] _RAND_22;
  reg [31:0] _RAND_23;
  reg [31:0] _RAND_24;
  reg [31:0] _RAND_25;
  reg [31:0] _RAND_26;
  reg [31:0] _RAND_27;
  reg [31:0] _RAND_28;
  reg [31:0] _RAND_29;
  reg [31:0] _RAND_30;
  reg [31:0] _RAND_31;
  reg [31:0] _RAND_32;
  reg [31:0] _RAND_33;
  reg [31:0] _RAND_34;
  reg [31:0] _RAND_35;
  reg [31:0] _RAND_36;
  reg [31:0] _RAND_37;
  reg [31:0] _RAND_38;
  reg [31:0] _RAND_39;
  reg [31:0] _RAND_40;
  reg [31:0] _RAND_41;
  reg [31:0] _RAND_42;
  reg [31:0] _RAND_43;
  reg [31:0] _RAND_44;
  reg [31:0] _RAND_45;
  reg [31:0] _RAND_46;
  reg [31:0] _RAND_47;
  reg [31:0] _RAND_48;
  reg [31:0] _RAND_49;
  reg [31:0] _RAND_50;
  reg [31:0] _RAND_51;
  reg [31:0] _RAND_52;
  reg [31:0] _RAND_53;
  reg [31:0] _RAND_54;
  reg [31:0] _RAND_55;
  reg [31:0] _RAND_56;
  reg [31:0] _RAND_57;
  reg [31:0] _RAND_58;
  reg [31:0] _RAND_59;
  reg [31:0] _RAND_60;
  reg [31:0] _RAND_61;
  reg [31:0] _RAND_62;
  reg [31:0] _RAND_63;
  reg [31:0] _RAND_64;
  reg [31:0] _RAND_65;
  reg [31:0] _RAND_66;
  reg [31:0] _RAND_67;
  reg [31:0] _RAND_68;
  reg [31:0] _RAND_69;
  reg [31:0] _RAND_70;
  reg [31:0] _RAND_71;
  reg [31:0] _RAND_72;
  reg [31:0] _RAND_73;
  reg [31:0] _RAND_74;
  reg [31:0] _RAND_75;
  reg [31:0] _RAND_76;
  reg [31:0] _RAND_77;
  reg [31:0] _RAND_78;
  reg [31:0] _RAND_79;
  reg [31:0] _RAND_80;
  reg [31:0] _RAND_81;
  reg [31:0] _RAND_82;
  reg [31:0] _RAND_83;
  reg [31:0] _RAND_84;
  reg [31:0] _RAND_85;
  reg [31:0] _RAND_86;
  reg [31:0] _RAND_87;
  reg [31:0] _RAND_88;
  reg [31:0] _RAND_89;
  reg [31:0] _RAND_90;
  reg [31:0] _RAND_91;
  reg [31:0] _RAND_92;
  reg [31:0] _RAND_93;
  reg [31:0] _RAND_94;
  reg [31:0] _RAND_95;
  reg [31:0] _RAND_96;
  reg [31:0] _RAND_97;
  reg [31:0] _RAND_98;
  reg [31:0] _RAND_99;
  reg [31:0] _RAND_100;
  reg [31:0] _RAND_101;
  reg [31:0] _RAND_102;
  reg [31:0] _RAND_103;
  reg [31:0] _RAND_104;
  reg [31:0] _RAND_105;
  reg [31:0] _RAND_106;
  reg [31:0] _RAND_107;
  reg [31:0] _RAND_108;
  reg [31:0] _RAND_109;
  reg [31:0] _RAND_110;
  reg [31:0] _RAND_111;
  reg [31:0] _RAND_112;
  reg [31:0] _RAND_113;
  reg [31:0] _RAND_114;
  reg [31:0] _RAND_115;
  reg [31:0] _RAND_116;
  reg [31:0] _RAND_117;
  reg [31:0] _RAND_118;
  reg [31:0] _RAND_119;
  reg [31:0] _RAND_120;
  reg [31:0] _RAND_121;
  reg [31:0] _RAND_122;
  reg [31:0] _RAND_123;
  reg [31:0] _RAND_124;
  reg [31:0] _RAND_125;
  reg [31:0] _RAND_126;
  reg [31:0] _RAND_127;
  reg [31:0] _RAND_128;
  reg [31:0] _RAND_129;
  reg [31:0] _RAND_130;
  reg [31:0] _RAND_131;
  reg [31:0] _RAND_132;
  reg [31:0] _RAND_133;
  reg [31:0] _RAND_134;
  reg [31:0] _RAND_135;
  reg [31:0] _RAND_136;
  reg [31:0] _RAND_137;
  reg [31:0] _RAND_138;
  reg [31:0] _RAND_139;
  reg [31:0] _RAND_140;
  reg [31:0] _RAND_141;
  reg [31:0] _RAND_142;
  reg [31:0] _RAND_143;
  reg [31:0] _RAND_144;
  reg [31:0] _RAND_145;
  reg [31:0] _RAND_146;
  reg [31:0] _RAND_147;
  reg [31:0] _RAND_148;
  reg [31:0] _RAND_149;
  reg [31:0] _RAND_150;
  reg [31:0] _RAND_151;
  reg [31:0] _RAND_152;
  reg [31:0] _RAND_153;
  reg [31:0] _RAND_154;
  reg [31:0] _RAND_155;
  reg [31:0] _RAND_156;
  reg [31:0] _RAND_157;
  reg [31:0] _RAND_158;
  reg [31:0] _RAND_159;
  reg [31:0] _RAND_160;
  reg [31:0] _RAND_161;
  reg [31:0] _RAND_162;
  reg [31:0] _RAND_163;
  reg [31:0] _RAND_164;
  reg [31:0] _RAND_165;
  reg [31:0] _RAND_166;
  reg [31:0] _RAND_167;
  reg [31:0] _RAND_168;
  reg [31:0] _RAND_169;
  reg [31:0] _RAND_170;
  reg [31:0] _RAND_171;
  reg [31:0] _RAND_172;
  reg [31:0] _RAND_173;
  reg [31:0] _RAND_174;
  reg [31:0] _RAND_175;
  reg [31:0] _RAND_176;
  reg [31:0] _RAND_177;
  reg [31:0] _RAND_178;
  reg [31:0] _RAND_179;
  reg [31:0] _RAND_180;
  reg [31:0] _RAND_181;
  reg [31:0] _RAND_182;
  reg [31:0] _RAND_183;
  reg [31:0] _RAND_184;
  reg [31:0] _RAND_185;
  reg [31:0] _RAND_186;
  reg [31:0] _RAND_187;
  reg [31:0] _RAND_188;
  reg [31:0] _RAND_189;
  reg [31:0] _RAND_190;
  reg [31:0] _RAND_191;
  reg [31:0] _RAND_192;
  reg [31:0] _RAND_193;
  reg [31:0] _RAND_194;
  reg [31:0] _RAND_195;
  reg [31:0] _RAND_196;
  reg [31:0] _RAND_197;
  reg [31:0] _RAND_198;
  reg [31:0] _RAND_199;
  reg [31:0] _RAND_200;
  reg [31:0] _RAND_201;
  reg [31:0] _RAND_202;
  reg [31:0] _RAND_203;
  reg [31:0] _RAND_204;
  reg [31:0] _RAND_205;
  reg [31:0] _RAND_206;
  reg [31:0] _RAND_207;
  reg [31:0] _RAND_208;
  reg [31:0] _RAND_209;
  reg [31:0] _RAND_210;
  reg [31:0] _RAND_211;
  reg [31:0] _RAND_212;
  reg [31:0] _RAND_213;
  reg [31:0] _RAND_214;
  reg [31:0] _RAND_215;
  reg [31:0] _RAND_216;
  reg [31:0] _RAND_217;
  reg [31:0] _RAND_218;
  reg [31:0] _RAND_219;
  reg [31:0] _RAND_220;
  reg [31:0] _RAND_221;
  reg [31:0] _RAND_222;
  reg [31:0] _RAND_223;
  reg [31:0] _RAND_224;
  reg [31:0] _RAND_225;
  reg [31:0] _RAND_226;
  reg [31:0] _RAND_227;
  reg [31:0] _RAND_228;
  reg [31:0] _RAND_229;
  reg [31:0] _RAND_230;
  reg [31:0] _RAND_231;
  reg [31:0] _RAND_232;
  reg [31:0] _RAND_233;
  reg [31:0] _RAND_234;
  reg [31:0] _RAND_235;
  reg [31:0] _RAND_236;
  reg [31:0] _RAND_237;
  reg [31:0] _RAND_238;
  reg [31:0] _RAND_239;
  reg [31:0] _RAND_240;
  reg [31:0] _RAND_241;
  reg [31:0] _RAND_242;
  reg [31:0] _RAND_243;
  reg [31:0] _RAND_244;
  reg [31:0] _RAND_245;
  reg [31:0] _RAND_246;
  reg [31:0] _RAND_247;
  reg [31:0] _RAND_248;
  reg [31:0] _RAND_249;
  reg [31:0] _RAND_250;
  reg [31:0] _RAND_251;
  reg [31:0] _RAND_252;
  reg [31:0] _RAND_253;
  reg [31:0] _RAND_254;
  reg [31:0] _RAND_255;
  reg [31:0] _RAND_256;
  reg [31:0] _RAND_257;
  reg [31:0] _RAND_258;
  reg [31:0] _RAND_259;
  reg [31:0] _RAND_260;
  reg [31:0] _RAND_261;
  reg [31:0] _RAND_262;
  reg [31:0] _RAND_263;
  reg [31:0] _RAND_264;
  reg [31:0] _RAND_265;
  reg [31:0] _RAND_266;
  reg [31:0] _RAND_267;
  reg [31:0] _RAND_268;
  reg [31:0] _RAND_269;
  reg [31:0] _RAND_270;
  reg [31:0] _RAND_271;
  reg [31:0] _RAND_272;
  reg [31:0] _RAND_273;
  reg [31:0] _RAND_274;
  reg [31:0] _RAND_275;
  reg [31:0] _RAND_276;
  reg [31:0] _RAND_277;
  reg [31:0] _RAND_278;
  reg [31:0] _RAND_279;
  reg [31:0] _RAND_280;
  reg [31:0] _RAND_281;
  reg [31:0] _RAND_282;
  reg [31:0] _RAND_283;
  reg [31:0] _RAND_284;
  reg [31:0] _RAND_285;
  reg [31:0] _RAND_286;
  reg [31:0] _RAND_287;
  reg [31:0] _RAND_288;
  reg [31:0] _RAND_289;
  reg [31:0] _RAND_290;
  reg [31:0] _RAND_291;
  reg [31:0] _RAND_292;
  reg [31:0] _RAND_293;
  reg [31:0] _RAND_294;
  reg [31:0] _RAND_295;
  reg [31:0] _RAND_296;
  reg [31:0] _RAND_297;
  reg [31:0] _RAND_298;
  reg [31:0] _RAND_299;
  reg [31:0] _RAND_300;
  reg [31:0] _RAND_301;
  reg [31:0] _RAND_302;
  reg [31:0] _RAND_303;
  reg [31:0] _RAND_304;
  reg [31:0] _RAND_305;
  reg [31:0] _RAND_306;
  reg [31:0] _RAND_307;
  reg [31:0] _RAND_308;
  reg [31:0] _RAND_309;
  reg [31:0] _RAND_310;
  reg [31:0] _RAND_311;
  reg [31:0] _RAND_312;
  reg [31:0] _RAND_313;
  reg [31:0] _RAND_314;
  reg [31:0] _RAND_315;
  reg [31:0] _RAND_316;
  reg [31:0] _RAND_317;
  reg [31:0] _RAND_318;
  reg [31:0] _RAND_319;
  reg [31:0] _RAND_320;
  reg [31:0] _RAND_321;
  reg [31:0] _RAND_322;
  reg [31:0] _RAND_323;
  reg [31:0] _RAND_324;
  reg [31:0] _RAND_325;
  reg [31:0] _RAND_326;
  reg [31:0] _RAND_327;
  reg [31:0] _RAND_328;
  reg [31:0] _RAND_329;
  reg [31:0] _RAND_330;
  reg [31:0] _RAND_331;
  reg [31:0] _RAND_332;
  reg [31:0] _RAND_333;
  reg [31:0] _RAND_334;
  reg [31:0] _RAND_335;
  reg [31:0] _RAND_336;
  reg [31:0] _RAND_337;
  reg [31:0] _RAND_338;
  reg [31:0] _RAND_339;
  reg [31:0] _RAND_340;
  reg [31:0] _RAND_341;
  reg [31:0] _RAND_342;
  reg [31:0] _RAND_343;
  reg [31:0] _RAND_344;
  reg [31:0] _RAND_345;
  reg [31:0] _RAND_346;
  reg [31:0] _RAND_347;
  reg [31:0] _RAND_348;
  reg [31:0] _RAND_349;
  reg [31:0] _RAND_350;
  reg [31:0] _RAND_351;
  reg [31:0] _RAND_352;
  reg [31:0] _RAND_353;
  reg [31:0] _RAND_354;
  reg [31:0] _RAND_355;
  reg [31:0] _RAND_356;
  reg [31:0] _RAND_357;
  reg [31:0] _RAND_358;
  reg [31:0] _RAND_359;
  reg [31:0] _RAND_360;
  reg [31:0] _RAND_361;
  reg [31:0] _RAND_362;
  reg [31:0] _RAND_363;
  reg [31:0] _RAND_364;
  reg [31:0] _RAND_365;
  reg [31:0] _RAND_366;
  reg [31:0] _RAND_367;
  reg [31:0] _RAND_368;
  reg [31:0] _RAND_369;
  reg [31:0] _RAND_370;
  reg [31:0] _RAND_371;
  reg [31:0] _RAND_372;
  reg [31:0] _RAND_373;
  reg [31:0] _RAND_374;
  reg [31:0] _RAND_375;
  reg [31:0] _RAND_376;
  reg [31:0] _RAND_377;
  reg [31:0] _RAND_378;
  reg [31:0] _RAND_379;
  reg [31:0] _RAND_380;
  reg [31:0] _RAND_381;
  reg [31:0] _RAND_382;
  reg [31:0] _RAND_383;
  reg [31:0] _RAND_384;
  reg [31:0] _RAND_385;
  reg [31:0] _RAND_386;
  reg [31:0] _RAND_387;
  reg [31:0] _RAND_388;
  reg [31:0] _RAND_389;
  reg [31:0] _RAND_390;
  reg [31:0] _RAND_391;
  reg [31:0] _RAND_392;
  reg [31:0] _RAND_393;
  reg [31:0] _RAND_394;
  reg [31:0] _RAND_395;
  reg [31:0] _RAND_396;
  reg [31:0] _RAND_397;
  reg [31:0] _RAND_398;
  reg [31:0] _RAND_399;
  reg [31:0] _RAND_400;
  reg [31:0] _RAND_401;
  reg [31:0] _RAND_402;
  reg [31:0] _RAND_403;
  reg [31:0] _RAND_404;
  reg [31:0] _RAND_405;
  reg [31:0] _RAND_406;
  reg [31:0] _RAND_407;
  reg [31:0] _RAND_408;
  reg [31:0] _RAND_409;
  reg [31:0] _RAND_410;
  reg [31:0] _RAND_411;
  reg [31:0] _RAND_412;
  reg [31:0] _RAND_413;
  reg [31:0] _RAND_414;
  reg [31:0] _RAND_415;
  reg [31:0] _RAND_416;
  reg [31:0] _RAND_417;
  reg [31:0] _RAND_418;
  reg [31:0] _RAND_419;
  reg [31:0] _RAND_420;
  reg [31:0] _RAND_421;
  reg [31:0] _RAND_422;
  reg [31:0] _RAND_423;
  reg [31:0] _RAND_424;
  reg [31:0] _RAND_425;
  reg [31:0] _RAND_426;
  reg [31:0] _RAND_427;
  reg [31:0] _RAND_428;
  reg [31:0] _RAND_429;
  reg [31:0] _RAND_430;
  reg [31:0] _RAND_431;
  reg [31:0] _RAND_432;
  reg [31:0] _RAND_433;
  reg [31:0] _RAND_434;
  reg [31:0] _RAND_435;
  reg [31:0] _RAND_436;
  reg [31:0] _RAND_437;
  reg [31:0] _RAND_438;
  reg [31:0] _RAND_439;
  reg [31:0] _RAND_440;
  reg [31:0] _RAND_441;
  reg [31:0] _RAND_442;
  reg [31:0] _RAND_443;
  reg [31:0] _RAND_444;
  reg [31:0] _RAND_445;
  reg [31:0] _RAND_446;
  reg [31:0] _RAND_447;
  reg [31:0] _RAND_448;
  reg [31:0] _RAND_449;
  reg [31:0] _RAND_450;
  reg [31:0] _RAND_451;
  reg [31:0] _RAND_452;
  reg [31:0] _RAND_453;
  reg [31:0] _RAND_454;
  reg [31:0] _RAND_455;
  reg [31:0] _RAND_456;
  reg [31:0] _RAND_457;
  reg [31:0] _RAND_458;
  reg [31:0] _RAND_459;
  reg [31:0] _RAND_460;
  reg [31:0] _RAND_461;
  reg [31:0] _RAND_462;
  reg [31:0] _RAND_463;
  reg [31:0] _RAND_464;
  reg [31:0] _RAND_465;
  reg [31:0] _RAND_466;
  reg [31:0] _RAND_467;
  reg [31:0] _RAND_468;
  reg [31:0] _RAND_469;
  reg [31:0] _RAND_470;
  reg [31:0] _RAND_471;
  reg [31:0] _RAND_472;
  reg [31:0] _RAND_473;
  reg [31:0] _RAND_474;
  reg [31:0] _RAND_475;
  reg [31:0] _RAND_476;
  reg [31:0] _RAND_477;
  reg [31:0] _RAND_478;
  reg [31:0] _RAND_479;
  reg [31:0] _RAND_480;
  reg [31:0] _RAND_481;
  reg [31:0] _RAND_482;
  reg [31:0] _RAND_483;
  reg [31:0] _RAND_484;
  reg [31:0] _RAND_485;
  reg [31:0] _RAND_486;
  reg [31:0] _RAND_487;
  reg [31:0] _RAND_488;
  reg [31:0] _RAND_489;
  reg [31:0] _RAND_490;
  reg [31:0] _RAND_491;
  reg [31:0] _RAND_492;
  reg [31:0] _RAND_493;
  reg [31:0] _RAND_494;
  reg [31:0] _RAND_495;
  reg [31:0] _RAND_496;
  reg [31:0] _RAND_497;
  reg [31:0] _RAND_498;
  reg [31:0] _RAND_499;
  reg [31:0] _RAND_500;
  reg [31:0] _RAND_501;
  reg [31:0] _RAND_502;
  reg [31:0] _RAND_503;
  reg [31:0] _RAND_504;
  reg [31:0] _RAND_505;
  reg [31:0] _RAND_506;
  reg [31:0] _RAND_507;
  reg [31:0] _RAND_508;
  reg [31:0] _RAND_509;
  reg [31:0] _RAND_510;
  reg [31:0] _RAND_511;
  reg [31:0] _RAND_512;
  reg [31:0] _RAND_513;
  reg [31:0] _RAND_514;
  reg [31:0] _RAND_515;
  reg [31:0] _RAND_516;
  reg [31:0] _RAND_517;
  reg [31:0] _RAND_518;
  reg [31:0] _RAND_519;
  reg [31:0] _RAND_520;
  reg [31:0] _RAND_521;
  reg [31:0] _RAND_522;
  reg [31:0] _RAND_523;
  reg [31:0] _RAND_524;
  reg [31:0] _RAND_525;
  reg [31:0] _RAND_526;
  reg [31:0] _RAND_527;
  reg [31:0] _RAND_528;
  reg [31:0] _RAND_529;
  reg [31:0] _RAND_530;
  reg [31:0] _RAND_531;
  reg [31:0] _RAND_532;
  reg [31:0] _RAND_533;
  reg [31:0] _RAND_534;
  reg [31:0] _RAND_535;
  reg [31:0] _RAND_536;
  reg [31:0] _RAND_537;
  reg [31:0] _RAND_538;
  reg [31:0] _RAND_539;
  reg [31:0] _RAND_540;
  reg [31:0] _RAND_541;
  reg [31:0] _RAND_542;
  reg [31:0] _RAND_543;
  reg [31:0] _RAND_544;
  reg [31:0] _RAND_545;
  reg [31:0] _RAND_546;
  reg [31:0] _RAND_547;
  reg [31:0] _RAND_548;
  reg [31:0] _RAND_549;
  reg [31:0] _RAND_550;
  reg [31:0] _RAND_551;
  reg [31:0] _RAND_552;
  reg [31:0] _RAND_553;
  reg [31:0] _RAND_554;
  reg [31:0] _RAND_555;
  reg [31:0] _RAND_556;
  reg [31:0] _RAND_557;
  reg [31:0] _RAND_558;
  reg [31:0] _RAND_559;
  reg [31:0] _RAND_560;
  reg [31:0] _RAND_561;
  reg [31:0] _RAND_562;
  reg [31:0] _RAND_563;
  reg [31:0] _RAND_564;
  reg [31:0] _RAND_565;
  reg [31:0] _RAND_566;
  reg [31:0] _RAND_567;
  reg [31:0] _RAND_568;
  reg [31:0] _RAND_569;
  reg [31:0] _RAND_570;
  reg [31:0] _RAND_571;
  reg [31:0] _RAND_572;
  reg [31:0] _RAND_573;
  reg [31:0] _RAND_574;
  reg [31:0] _RAND_575;
  reg [31:0] _RAND_576;
  reg [31:0] _RAND_577;
  reg [31:0] _RAND_578;
  reg [31:0] _RAND_579;
  reg [31:0] _RAND_580;
  reg [31:0] _RAND_581;
  reg [31:0] _RAND_582;
  reg [31:0] _RAND_583;
  reg [31:0] _RAND_584;
  reg [31:0] _RAND_585;
  reg [31:0] _RAND_586;
  reg [31:0] _RAND_587;
  reg [31:0] _RAND_588;
  reg [31:0] _RAND_589;
  reg [31:0] _RAND_590;
  reg [31:0] _RAND_591;
  reg [31:0] _RAND_592;
  reg [31:0] _RAND_593;
  reg [31:0] _RAND_594;
  reg [31:0] _RAND_595;
  reg [31:0] _RAND_596;
  reg [31:0] _RAND_597;
  reg [31:0] _RAND_598;
  reg [31:0] _RAND_599;
  reg [31:0] _RAND_600;
  reg [31:0] _RAND_601;
  reg [31:0] _RAND_602;
  reg [31:0] _RAND_603;
  reg [31:0] _RAND_604;
  reg [31:0] _RAND_605;
  reg [31:0] _RAND_606;
  reg [31:0] _RAND_607;
  reg [31:0] _RAND_608;
  reg [31:0] _RAND_609;
  reg [31:0] _RAND_610;
  reg [31:0] _RAND_611;
  reg [31:0] _RAND_612;
  reg [31:0] _RAND_613;
  reg [31:0] _RAND_614;
  reg [31:0] _RAND_615;
  reg [31:0] _RAND_616;
  reg [31:0] _RAND_617;
  reg [31:0] _RAND_618;
  reg [31:0] _RAND_619;
  reg [31:0] _RAND_620;
  reg [31:0] _RAND_621;
  reg [31:0] _RAND_622;
  reg [31:0] _RAND_623;
  reg [31:0] _RAND_624;
  reg [31:0] _RAND_625;
  reg [31:0] _RAND_626;
  reg [31:0] _RAND_627;
  reg [31:0] _RAND_628;
  reg [31:0] _RAND_629;
  reg [31:0] _RAND_630;
  reg [31:0] _RAND_631;
  reg [31:0] _RAND_632;
  reg [31:0] _RAND_633;
  reg [31:0] _RAND_634;
  reg [31:0] _RAND_635;
  reg [31:0] _RAND_636;
  reg [31:0] _RAND_637;
  reg [31:0] _RAND_638;
  reg [31:0] _RAND_639;
  reg [31:0] _RAND_640;
  reg [31:0] _RAND_641;
  reg [31:0] _RAND_642;
  reg [31:0] _RAND_643;
  reg [31:0] _RAND_644;
  reg [31:0] _RAND_645;
  reg [31:0] _RAND_646;
  reg [31:0] _RAND_647;
  reg [31:0] _RAND_648;
  reg [31:0] _RAND_649;
  reg [31:0] _RAND_650;
  reg [31:0] _RAND_651;
  reg [31:0] _RAND_652;
  reg [31:0] _RAND_653;
  reg [31:0] _RAND_654;
  reg [31:0] _RAND_655;
  reg [31:0] _RAND_656;
  reg [31:0] _RAND_657;
  reg [31:0] _RAND_658;
  reg [63:0] _RAND_659;
  reg [63:0] _RAND_660;
  reg [63:0] _RAND_661;
  reg [31:0] _RAND_662;
  reg [63:0] _RAND_663;
  reg [31:0] _RAND_664;
  reg [63:0] _RAND_665;
`endif // RANDOMIZE_REG_INIT
  wire  quantizers_0_clock;
  wire  quantizers_0_reset;
  wire  quantizers_0_io_in_ready;
  wire  quantizers_0_io_in_valid;
  wire [31:0] quantizers_0_io_in_bits_value;
  wire [8:0] quantizers_0_io_in_bits_stepExponentOffset;
  wire [30:0] quantizers_0_io_in_bits_tag;
  wire  quantizers_0_io_out_ready;
  wire  quantizers_0_io_out_valid;
  wire [31:0] quantizers_0_io_out_bits_q;
  wire  quantizers_0_io_out_bits_invalid;
  wire [30:0] quantizers_0_io_out_bits_tag;
  wire  quantizers_1_clock;
  wire  quantizers_1_reset;
  wire  quantizers_1_io_in_ready;
  wire  quantizers_1_io_in_valid;
  wire [31:0] quantizers_1_io_in_bits_value;
  wire [8:0] quantizers_1_io_in_bits_stepExponentOffset;
  wire [30:0] quantizers_1_io_in_bits_tag;
  wire  quantizers_1_io_out_ready;
  wire  quantizers_1_io_out_valid;
  wire [31:0] quantizers_1_io_out_bits_q;
  wire  quantizers_1_io_out_bits_invalid;
  wire [30:0] quantizers_1_io_out_bits_tag;
  wire  quantizers_2_clock;
  wire  quantizers_2_reset;
  wire  quantizers_2_io_in_ready;
  wire  quantizers_2_io_in_valid;
  wire [31:0] quantizers_2_io_in_bits_value;
  wire [8:0] quantizers_2_io_in_bits_stepExponentOffset;
  wire [30:0] quantizers_2_io_in_bits_tag;
  wire  quantizers_2_io_out_ready;
  wire  quantizers_2_io_out_valid;
  wire [31:0] quantizers_2_io_out_bits_q;
  wire  quantizers_2_io_out_bits_invalid;
  wire [30:0] quantizers_2_io_out_bits_tag;
  wire  quantizers_3_clock;
  wire  quantizers_3_reset;
  wire  quantizers_3_io_in_ready;
  wire  quantizers_3_io_in_valid;
  wire [31:0] quantizers_3_io_in_bits_value;
  wire [8:0] quantizers_3_io_in_bits_stepExponentOffset;
  wire [30:0] quantizers_3_io_in_bits_tag;
  wire  quantizers_3_io_out_ready;
  wire  quantizers_3_io_out_valid;
  wire [31:0] quantizers_3_io_out_bits_q;
  wire  quantizers_3_io_out_bits_invalid;
  wire [30:0] quantizers_3_io_out_bits_tag;
  wire  quantizers_4_clock;
  wire  quantizers_4_reset;
  wire  quantizers_4_io_in_ready;
  wire  quantizers_4_io_in_valid;
  wire [31:0] quantizers_4_io_in_bits_value;
  wire [8:0] quantizers_4_io_in_bits_stepExponentOffset;
  wire [30:0] quantizers_4_io_in_bits_tag;
  wire  quantizers_4_io_out_ready;
  wire  quantizers_4_io_out_valid;
  wire [31:0] quantizers_4_io_out_bits_q;
  wire  quantizers_4_io_out_bits_invalid;
  wire [30:0] quantizers_4_io_out_bits_tag;
  wire  quantizers_5_clock;
  wire  quantizers_5_reset;
  wire  quantizers_5_io_in_ready;
  wire  quantizers_5_io_in_valid;
  wire [31:0] quantizers_5_io_in_bits_value;
  wire [8:0] quantizers_5_io_in_bits_stepExponentOffset;
  wire [30:0] quantizers_5_io_in_bits_tag;
  wire  quantizers_5_io_out_ready;
  wire  quantizers_5_io_out_valid;
  wire [31:0] quantizers_5_io_out_bits_q;
  wire  quantizers_5_io_out_bits_invalid;
  wire [30:0] quantizers_5_io_out_bits_tag;
  wire  quantizers_6_clock;
  wire  quantizers_6_reset;
  wire  quantizers_6_io_in_ready;
  wire  quantizers_6_io_in_valid;
  wire [31:0] quantizers_6_io_in_bits_value;
  wire [8:0] quantizers_6_io_in_bits_stepExponentOffset;
  wire [30:0] quantizers_6_io_in_bits_tag;
  wire  quantizers_6_io_out_ready;
  wire  quantizers_6_io_out_valid;
  wire [31:0] quantizers_6_io_out_bits_q;
  wire  quantizers_6_io_out_bits_invalid;
  wire [30:0] quantizers_6_io_out_bits_tag;
  wire  quantizers_7_clock;
  wire  quantizers_7_reset;
  wire  quantizers_7_io_in_ready;
  wire  quantizers_7_io_in_valid;
  wire [31:0] quantizers_7_io_in_bits_value;
  wire [8:0] quantizers_7_io_in_bits_stepExponentOffset;
  wire [30:0] quantizers_7_io_in_bits_tag;
  wire  quantizers_7_io_out_ready;
  wire  quantizers_7_io_out_valid;
  wire [31:0] quantizers_7_io_out_bits_q;
  wire  quantizers_7_io_out_bits_invalid;
  wire [30:0] quantizers_7_io_out_bits_tag;
  wire  quantizers_8_clock;
  wire  quantizers_8_reset;
  wire  quantizers_8_io_in_ready;
  wire  quantizers_8_io_in_valid;
  wire [31:0] quantizers_8_io_in_bits_value;
  wire [8:0] quantizers_8_io_in_bits_stepExponentOffset;
  wire [30:0] quantizers_8_io_in_bits_tag;
  wire  quantizers_8_io_out_ready;
  wire  quantizers_8_io_out_valid;
  wire [31:0] quantizers_8_io_out_bits_q;
  wire  quantizers_8_io_out_bits_invalid;
  wire [30:0] quantizers_8_io_out_bits_tag;
  wire  quantizers_9_clock;
  wire  quantizers_9_reset;
  wire  quantizers_9_io_in_ready;
  wire  quantizers_9_io_in_valid;
  wire [31:0] quantizers_9_io_in_bits_value;
  wire [8:0] quantizers_9_io_in_bits_stepExponentOffset;
  wire [30:0] quantizers_9_io_in_bits_tag;
  wire  quantizers_9_io_out_ready;
  wire  quantizers_9_io_out_valid;
  wire [31:0] quantizers_9_io_out_bits_q;
  wire  quantizers_9_io_out_bits_invalid;
  wire [30:0] quantizers_9_io_out_bits_tag;
  wire  quantizers_10_clock;
  wire  quantizers_10_reset;
  wire  quantizers_10_io_in_ready;
  wire  quantizers_10_io_in_valid;
  wire [31:0] quantizers_10_io_in_bits_value;
  wire [8:0] quantizers_10_io_in_bits_stepExponentOffset;
  wire [30:0] quantizers_10_io_in_bits_tag;
  wire  quantizers_10_io_out_ready;
  wire  quantizers_10_io_out_valid;
  wire [31:0] quantizers_10_io_out_bits_q;
  wire  quantizers_10_io_out_bits_invalid;
  wire [30:0] quantizers_10_io_out_bits_tag;
  wire  quantizers_11_clock;
  wire  quantizers_11_reset;
  wire  quantizers_11_io_in_ready;
  wire  quantizers_11_io_in_valid;
  wire [31:0] quantizers_11_io_in_bits_value;
  wire [8:0] quantizers_11_io_in_bits_stepExponentOffset;
  wire [30:0] quantizers_11_io_in_bits_tag;
  wire  quantizers_11_io_out_ready;
  wire  quantizers_11_io_out_valid;
  wire [31:0] quantizers_11_io_out_bits_q;
  wire  quantizers_11_io_out_bits_invalid;
  wire [30:0] quantizers_11_io_out_bits_tag;
  wire  quantizers_12_clock;
  wire  quantizers_12_reset;
  wire  quantizers_12_io_in_ready;
  wire  quantizers_12_io_in_valid;
  wire [31:0] quantizers_12_io_in_bits_value;
  wire [8:0] quantizers_12_io_in_bits_stepExponentOffset;
  wire [30:0] quantizers_12_io_in_bits_tag;
  wire  quantizers_12_io_out_ready;
  wire  quantizers_12_io_out_valid;
  wire [31:0] quantizers_12_io_out_bits_q;
  wire  quantizers_12_io_out_bits_invalid;
  wire [30:0] quantizers_12_io_out_bits_tag;
  wire  quantizers_13_clock;
  wire  quantizers_13_reset;
  wire  quantizers_13_io_in_ready;
  wire  quantizers_13_io_in_valid;
  wire [31:0] quantizers_13_io_in_bits_value;
  wire [8:0] quantizers_13_io_in_bits_stepExponentOffset;
  wire [30:0] quantizers_13_io_in_bits_tag;
  wire  quantizers_13_io_out_ready;
  wire  quantizers_13_io_out_valid;
  wire [31:0] quantizers_13_io_out_bits_q;
  wire  quantizers_13_io_out_bits_invalid;
  wire [30:0] quantizers_13_io_out_bits_tag;
  wire  quantizers_14_clock;
  wire  quantizers_14_reset;
  wire  quantizers_14_io_in_ready;
  wire  quantizers_14_io_in_valid;
  wire [31:0] quantizers_14_io_in_bits_value;
  wire [8:0] quantizers_14_io_in_bits_stepExponentOffset;
  wire [30:0] quantizers_14_io_in_bits_tag;
  wire  quantizers_14_io_out_ready;
  wire  quantizers_14_io_out_valid;
  wire [31:0] quantizers_14_io_out_bits_q;
  wire  quantizers_14_io_out_bits_invalid;
  wire [30:0] quantizers_14_io_out_bits_tag;
  wire  quantizers_15_clock;
  wire  quantizers_15_reset;
  wire  quantizers_15_io_in_ready;
  wire  quantizers_15_io_in_valid;
  wire [31:0] quantizers_15_io_in_bits_value;
  wire [8:0] quantizers_15_io_in_bits_stepExponentOffset;
  wire [30:0] quantizers_15_io_in_bits_tag;
  wire  quantizers_15_io_out_ready;
  wire  quantizers_15_io_out_valid;
  wire [31:0] quantizers_15_io_out_bits_q;
  wire  quantizers_15_io_out_bits_invalid;
  wire [30:0] quantizers_15_io_out_bits_tag;
  reg  quantizerClear_0;
  reg  quantizerClear_1;
  reg  quantizerClear_2;
  reg  quantizerClear_3;
  reg  quantizerClear_4;
  reg  quantizerClear_5;
  reg  quantizerClear_6;
  reg  quantizerClear_7;
  reg  quantizerClear_8;
  reg  quantizerClear_9;
  reg  quantizerClear_10;
  reg  quantizerClear_11;
  reg  quantizerClear_12;
  reg  quantizerClear_13;
  reg  quantizerClear_14;
  reg  quantizerClear_15;
  reg  residualValid;
  reg [3:0] residualReg_row;
  reg  residualReg_lastFrameTile;
  reg [31:0] residualReg_q0;
  reg [31:0] residualReg_q1;
  reg [31:0] residualReg_lz1_0;
  reg [31:0] residualReg_lz1_1;
  reg [31:0] residualReg_lz1_2;
  reg [31:0] residualReg_lz1_3;
  reg [31:0] residualReg_lz1_4;
  reg [31:0] residualReg_lz1_5;
  reg [31:0] residualReg_lz1_6;
  reg [31:0] residualReg_lz1_7;
  reg [31:0] residualReg_lz1_8;
  reg [31:0] residualReg_lz1_9;
  reg [31:0] residualReg_lz1_10;
  reg [31:0] residualReg_lz1_11;
  reg [31:0] residualReg_lz1_12;
  reg [31:0] residualReg_lz1_13;
  reg [31:0] residualReg_lz1_14;
  reg [31:0] residualReg_lz1_15;
  reg [31:0] residualReg_lz2_0;
  reg [31:0] residualReg_lz2_1;
  reg [31:0] residualReg_lz2_2;
  reg [31:0] residualReg_lz2_3;
  reg [31:0] residualReg_lz2_4;
  reg [31:0] residualReg_lz2_5;
  reg [31:0] residualReg_lz2_6;
  reg [31:0] residualReg_lz2_7;
  reg [31:0] residualReg_lz2_8;
  reg [31:0] residualReg_lz2_9;
  reg [31:0] residualReg_lz2_10;
  reg [31:0] residualReg_lz2_11;
  reg [31:0] residualReg_lz2_12;
  reg [31:0] residualReg_lz2_13;
  reg [31:0] residualReg_lz2_14;
  reg [31:0] residualReg_lz2_15;
  reg  laneRateValid;
  reg [3:0] laneRateReg_row;
  reg  laneRateReg_lastFrameTile;
  reg [31:0] laneRateReg_q0;
  reg [31:0] laneRateReg_q1;
  reg [31:0] laneRateReg_lz1_0;
  reg [31:0] laneRateReg_lz1_1;
  reg [31:0] laneRateReg_lz1_2;
  reg [31:0] laneRateReg_lz1_3;
  reg [31:0] laneRateReg_lz1_4;
  reg [31:0] laneRateReg_lz1_5;
  reg [31:0] laneRateReg_lz1_6;
  reg [31:0] laneRateReg_lz1_7;
  reg [31:0] laneRateReg_lz1_8;
  reg [31:0] laneRateReg_lz1_9;
  reg [31:0] laneRateReg_lz1_10;
  reg [31:0] laneRateReg_lz1_11;
  reg [31:0] laneRateReg_lz1_12;
  reg [31:0] laneRateReg_lz1_13;
  reg [31:0] laneRateReg_lz1_14;
  reg [31:0] laneRateReg_lz1_15;
  reg [31:0] laneRateReg_lz2_0;
  reg [31:0] laneRateReg_lz2_1;
  reg [31:0] laneRateReg_lz2_2;
  reg [31:0] laneRateReg_lz2_3;
  reg [31:0] laneRateReg_lz2_4;
  reg [31:0] laneRateReg_lz2_5;
  reg [31:0] laneRateReg_lz2_6;
  reg [31:0] laneRateReg_lz2_7;
  reg [31:0] laneRateReg_lz2_8;
  reg [31:0] laneRateReg_lz2_9;
  reg [31:0] laneRateReg_lz2_10;
  reg [31:0] laneRateReg_lz2_11;
  reg [31:0] laneRateReg_lz2_12;
  reg [31:0] laneRateReg_lz2_13;
  reg [31:0] laneRateReg_lz2_14;
  reg [31:0] laneRateReg_lz2_15;
  reg [31:0] laneRateReg_lz1GroupMagnitudes_0;
  reg [31:0] laneRateReg_lz1GroupMagnitudes_1;
  reg [31:0] laneRateReg_lz1GroupMagnitudes_2;
  reg [31:0] laneRateReg_lz1GroupMagnitudes_3;
  reg [31:0] laneRateReg_lz2GroupMagnitudes_0;
  reg [31:0] laneRateReg_lz2GroupMagnitudes_1;
  reg [31:0] laneRateReg_lz2GroupMagnitudes_2;
  reg [31:0] laneRateReg_lz2GroupMagnitudes_3;
  reg [31:0] laneRateReg_lz1TailGroupMagnitudes_0;
  reg [31:0] laneRateReg_lz1TailGroupMagnitudes_1;
  reg [31:0] laneRateReg_lz1TailGroupMagnitudes_2;
  reg [31:0] laneRateReg_lz1TailGroupMagnitudes_3;
  reg [31:0] laneRateReg_lz2TailGroupMagnitudes_0;
  reg [31:0] laneRateReg_lz2TailGroupMagnitudes_1;
  reg [31:0] laneRateReg_lz2TailGroupMagnitudes_2;
  reg [31:0] laneRateReg_lz2TailGroupMagnitudes_3;
  reg [3:0] laneRateReg_lz1GroupIntMin;
  reg [3:0] laneRateReg_lz2GroupIntMin;
  reg [3:0] laneRateReg_lz1TailGroupIntMin;
  reg [3:0] laneRateReg_lz2TailGroupIntMin;
  reg  groupRateValid;
  reg [3:0] groupRateReg_row;
  reg  groupRateReg_lastFrameTile;
  reg [31:0] groupRateReg_q0;
  reg [31:0] groupRateReg_q1;
  reg [31:0] groupRateReg_lz1_0;
  reg [31:0] groupRateReg_lz1_1;
  reg [31:0] groupRateReg_lz1_2;
  reg [31:0] groupRateReg_lz1_3;
  reg [31:0] groupRateReg_lz1_4;
  reg [31:0] groupRateReg_lz1_5;
  reg [31:0] groupRateReg_lz1_6;
  reg [31:0] groupRateReg_lz1_7;
  reg [31:0] groupRateReg_lz1_8;
  reg [31:0] groupRateReg_lz1_9;
  reg [31:0] groupRateReg_lz1_10;
  reg [31:0] groupRateReg_lz1_11;
  reg [31:0] groupRateReg_lz1_12;
  reg [31:0] groupRateReg_lz1_13;
  reg [31:0] groupRateReg_lz1_14;
  reg [31:0] groupRateReg_lz1_15;
  reg [31:0] groupRateReg_lz2_0;
  reg [31:0] groupRateReg_lz2_1;
  reg [31:0] groupRateReg_lz2_2;
  reg [31:0] groupRateReg_lz2_3;
  reg [31:0] groupRateReg_lz2_4;
  reg [31:0] groupRateReg_lz2_5;
  reg [31:0] groupRateReg_lz2_6;
  reg [31:0] groupRateReg_lz2_7;
  reg [31:0] groupRateReg_lz2_8;
  reg [31:0] groupRateReg_lz2_9;
  reg [31:0] groupRateReg_lz2_10;
  reg [31:0] groupRateReg_lz2_11;
  reg [31:0] groupRateReg_lz2_12;
  reg [31:0] groupRateReg_lz2_13;
  reg [31:0] groupRateReg_lz2_14;
  reg [31:0] groupRateReg_lz2_15;
  reg [31:0] groupRateReg_lz1Magnitude;
  reg [31:0] groupRateReg_lz2Magnitude;
  reg [31:0] groupRateReg_lz1TailMagnitude;
  reg [31:0] groupRateReg_lz2TailMagnitude;
  reg  groupRateReg_lz1IntMin;
  reg  groupRateReg_lz2IntMin;
  reg  groupRateReg_lz1TailIntMin;
  reg  groupRateReg_lz2TailIntMin;
  reg  rateValid;
  reg [3:0] rateReg_row;
  reg  rateReg_lastFrameTile;
  reg [31:0] rateReg_q0;
  reg [31:0] rateReg_q1;
  reg [31:0] rateReg_lz1_0;
  reg [31:0] rateReg_lz1_1;
  reg [31:0] rateReg_lz1_2;
  reg [31:0] rateReg_lz1_3;
  reg [31:0] rateReg_lz1_4;
  reg [31:0] rateReg_lz1_5;
  reg [31:0] rateReg_lz1_6;
  reg [31:0] rateReg_lz1_7;
  reg [31:0] rateReg_lz1_8;
  reg [31:0] rateReg_lz1_9;
  reg [31:0] rateReg_lz1_10;
  reg [31:0] rateReg_lz1_11;
  reg [31:0] rateReg_lz1_12;
  reg [31:0] rateReg_lz1_13;
  reg [31:0] rateReg_lz1_14;
  reg [31:0] rateReg_lz1_15;
  reg [31:0] rateReg_lz2_0;
  reg [31:0] rateReg_lz2_1;
  reg [31:0] rateReg_lz2_2;
  reg [31:0] rateReg_lz2_3;
  reg [31:0] rateReg_lz2_4;
  reg [31:0] rateReg_lz2_5;
  reg [31:0] rateReg_lz2_6;
  reg [31:0] rateReg_lz2_7;
  reg [31:0] rateReg_lz2_8;
  reg [31:0] rateReg_lz2_9;
  reg [31:0] rateReg_lz2_10;
  reg [31:0] rateReg_lz2_11;
  reg [31:0] rateReg_lz2_12;
  reg [31:0] rateReg_lz2_13;
  reg [31:0] rateReg_lz2_14;
  reg [31:0] rateReg_lz2_15;
  reg [4:0] rateReg_lz1Rate;
  reg [4:0] rateReg_lz2Rate;
  reg  rateReg_lz1IntMin;
  reg  rateReg_lz2IntMin;
  reg [4:0] rateReg_lz1TailRate;
  reg [4:0] rateReg_lz2TailRate;
  reg  rateReg_lz1TailIntMin;
  reg  rateReg_lz2TailIntMin;
  reg  summaryValid;
  reg [2:0] summaryReg_block;
  reg  summaryReg_lastFrameTile;
  reg [31:0] summaryReg_q0;
  reg [31:0] summaryReg_q1;
  reg [31:0] summaryReg_lz1_0;
  reg [31:0] summaryReg_lz1_1;
  reg [31:0] summaryReg_lz1_2;
  reg [31:0] summaryReg_lz1_3;
  reg [31:0] summaryReg_lz1_4;
  reg [31:0] summaryReg_lz1_5;
  reg [31:0] summaryReg_lz1_6;
  reg [31:0] summaryReg_lz1_7;
  reg [31:0] summaryReg_lz1_8;
  reg [31:0] summaryReg_lz1_9;
  reg [31:0] summaryReg_lz1_10;
  reg [31:0] summaryReg_lz1_11;
  reg [31:0] summaryReg_lz1_12;
  reg [31:0] summaryReg_lz1_13;
  reg [31:0] summaryReg_lz1_14;
  reg [31:0] summaryReg_lz1_15;
  reg [31:0] summaryReg_lz1_16;
  reg [31:0] summaryReg_lz1_17;
  reg [31:0] summaryReg_lz1_18;
  reg [31:0] summaryReg_lz1_19;
  reg [31:0] summaryReg_lz1_20;
  reg [31:0] summaryReg_lz1_21;
  reg [31:0] summaryReg_lz1_22;
  reg [31:0] summaryReg_lz1_23;
  reg [31:0] summaryReg_lz1_24;
  reg [31:0] summaryReg_lz1_25;
  reg [31:0] summaryReg_lz1_26;
  reg [31:0] summaryReg_lz1_27;
  reg [31:0] summaryReg_lz1_28;
  reg [31:0] summaryReg_lz1_29;
  reg [31:0] summaryReg_lz1_30;
  reg [31:0] summaryReg_lz1_31;
  reg [31:0] summaryReg_lz2_0;
  reg [31:0] summaryReg_lz2_1;
  reg [31:0] summaryReg_lz2_2;
  reg [31:0] summaryReg_lz2_3;
  reg [31:0] summaryReg_lz2_4;
  reg [31:0] summaryReg_lz2_5;
  reg [31:0] summaryReg_lz2_6;
  reg [31:0] summaryReg_lz2_7;
  reg [31:0] summaryReg_lz2_8;
  reg [31:0] summaryReg_lz2_9;
  reg [31:0] summaryReg_lz2_10;
  reg [31:0] summaryReg_lz2_11;
  reg [31:0] summaryReg_lz2_12;
  reg [31:0] summaryReg_lz2_13;
  reg [31:0] summaryReg_lz2_14;
  reg [31:0] summaryReg_lz2_15;
  reg [31:0] summaryReg_lz2_16;
  reg [31:0] summaryReg_lz2_17;
  reg [31:0] summaryReg_lz2_18;
  reg [31:0] summaryReg_lz2_19;
  reg [31:0] summaryReg_lz2_20;
  reg [31:0] summaryReg_lz2_21;
  reg [31:0] summaryReg_lz2_22;
  reg [31:0] summaryReg_lz2_23;
  reg [31:0] summaryReg_lz2_24;
  reg [31:0] summaryReg_lz2_25;
  reg [31:0] summaryReg_lz2_26;
  reg [31:0] summaryReg_lz2_27;
  reg [31:0] summaryReg_lz2_28;
  reg [31:0] summaryReg_lz2_29;
  reg [31:0] summaryReg_lz2_30;
  reg [31:0] summaryReg_lz2_31;
  reg [4:0] summaryReg_lz1Rate;
  reg [4:0] summaryReg_lz2Rate;
  reg  summaryReg_lz1IntMin;
  reg  summaryReg_lz2IntMin;
  reg [4:0] summaryReg_lz1TailRate;
  reg [4:0] summaryReg_lz2TailRate;
  reg  summaryReg_lz1TailIntMin;
  reg  summaryReg_lz2TailIntMin;
  reg  deltaValid;
  reg [31:0] deltaReg_q0;
  reg [31:0] deltaReg_balancedAnchorValue;
  reg [31:0] deltaReg_delta;
  reg [31:0] deltaReg_halfDelta;
  reg [31:0] deltaReg_otherHalf;
  reg  metricsValid;
  reg [2:0] metricsReg_block;
  reg  metricsReg_lastFrameTile;
  reg [31:0] metricsReg_lz1_0;
  reg [31:0] metricsReg_lz1_1;
  reg [31:0] metricsReg_lz1_2;
  reg [31:0] metricsReg_lz1_3;
  reg [31:0] metricsReg_lz1_4;
  reg [31:0] metricsReg_lz1_5;
  reg [31:0] metricsReg_lz1_6;
  reg [31:0] metricsReg_lz1_7;
  reg [31:0] metricsReg_lz1_8;
  reg [31:0] metricsReg_lz1_9;
  reg [31:0] metricsReg_lz1_10;
  reg [31:0] metricsReg_lz1_11;
  reg [31:0] metricsReg_lz1_12;
  reg [31:0] metricsReg_lz1_13;
  reg [31:0] metricsReg_lz1_14;
  reg [31:0] metricsReg_lz1_15;
  reg [31:0] metricsReg_lz1_16;
  reg [31:0] metricsReg_lz1_17;
  reg [31:0] metricsReg_lz1_18;
  reg [31:0] metricsReg_lz1_19;
  reg [31:0] metricsReg_lz1_20;
  reg [31:0] metricsReg_lz1_21;
  reg [31:0] metricsReg_lz1_22;
  reg [31:0] metricsReg_lz1_23;
  reg [31:0] metricsReg_lz1_24;
  reg [31:0] metricsReg_lz1_25;
  reg [31:0] metricsReg_lz1_26;
  reg [31:0] metricsReg_lz1_27;
  reg [31:0] metricsReg_lz1_28;
  reg [31:0] metricsReg_lz1_29;
  reg [31:0] metricsReg_lz1_30;
  reg [31:0] metricsReg_lz1_31;
  reg [31:0] metricsReg_lz2_0;
  reg [31:0] metricsReg_lz2_1;
  reg [31:0] metricsReg_lz2_2;
  reg [31:0] metricsReg_lz2_3;
  reg [31:0] metricsReg_lz2_4;
  reg [31:0] metricsReg_lz2_5;
  reg [31:0] metricsReg_lz2_6;
  reg [31:0] metricsReg_lz2_7;
  reg [31:0] metricsReg_lz2_8;
  reg [31:0] metricsReg_lz2_9;
  reg [31:0] metricsReg_lz2_10;
  reg [31:0] metricsReg_lz2_11;
  reg [31:0] metricsReg_lz2_12;
  reg [31:0] metricsReg_lz2_13;
  reg [31:0] metricsReg_lz2_14;
  reg [31:0] metricsReg_lz2_15;
  reg [31:0] metricsReg_lz2_16;
  reg [31:0] metricsReg_lz2_17;
  reg [31:0] metricsReg_lz2_18;
  reg [31:0] metricsReg_lz2_19;
  reg [31:0] metricsReg_lz2_20;
  reg [31:0] metricsReg_lz2_21;
  reg [31:0] metricsReg_lz2_22;
  reg [31:0] metricsReg_lz2_23;
  reg [31:0] metricsReg_lz2_24;
  reg [31:0] metricsReg_lz2_25;
  reg [31:0] metricsReg_lz2_26;
  reg [31:0] metricsReg_lz2_27;
  reg [31:0] metricsReg_lz2_28;
  reg [31:0] metricsReg_lz2_29;
  reg [31:0] metricsReg_lz2_30;
  reg [31:0] metricsReg_lz2_31;
  reg [4:0] metricsReg_lz1Rate;
  reg [4:0] metricsReg_lz2Rate;
  reg  metricsReg_lz1IntMin;
  reg  metricsReg_lz2IntMin;
  reg [4:0] metricsReg_lz1TailRate;
  reg [4:0] metricsReg_lz2TailRate;
  reg  metricsReg_lz1TailIntMin;
  reg  metricsReg_lz2TailIntMin;
  reg [31:0] metricsReg_q0;
  reg [31:0] metricsReg_balancedAnchorValue;
  reg [31:0] metricsReg_delta;
  reg [31:0] metricsReg_halfDelta;
  reg [31:0] metricsReg_otherHalf;
  reg [4:0] metricsReg_deltaRate;
  reg [4:0] metricsReg_halfRate;
  reg [4:0] metricsReg_otherHalfRate;
  reg  candidateValid;
  reg [2:0] candidateReg_block;
  reg  candidateReg_lastFrameTile;
  reg [31:0] candidateReg_lz1_0;
  reg [31:0] candidateReg_lz1_1;
  reg [31:0] candidateReg_lz1_2;
  reg [31:0] candidateReg_lz1_3;
  reg [31:0] candidateReg_lz1_4;
  reg [31:0] candidateReg_lz1_5;
  reg [31:0] candidateReg_lz1_6;
  reg [31:0] candidateReg_lz1_7;
  reg [31:0] candidateReg_lz1_8;
  reg [31:0] candidateReg_lz1_9;
  reg [31:0] candidateReg_lz1_10;
  reg [31:0] candidateReg_lz1_11;
  reg [31:0] candidateReg_lz1_12;
  reg [31:0] candidateReg_lz1_13;
  reg [31:0] candidateReg_lz1_14;
  reg [31:0] candidateReg_lz1_15;
  reg [31:0] candidateReg_lz1_16;
  reg [31:0] candidateReg_lz1_17;
  reg [31:0] candidateReg_lz1_18;
  reg [31:0] candidateReg_lz1_19;
  reg [31:0] candidateReg_lz1_20;
  reg [31:0] candidateReg_lz1_21;
  reg [31:0] candidateReg_lz1_22;
  reg [31:0] candidateReg_lz1_23;
  reg [31:0] candidateReg_lz1_24;
  reg [31:0] candidateReg_lz1_25;
  reg [31:0] candidateReg_lz1_26;
  reg [31:0] candidateReg_lz1_27;
  reg [31:0] candidateReg_lz1_28;
  reg [31:0] candidateReg_lz1_29;
  reg [31:0] candidateReg_lz1_30;
  reg [31:0] candidateReg_lz1_31;
  reg [31:0] candidateReg_lz2_0;
  reg [31:0] candidateReg_lz2_1;
  reg [31:0] candidateReg_lz2_2;
  reg [31:0] candidateReg_lz2_3;
  reg [31:0] candidateReg_lz2_4;
  reg [31:0] candidateReg_lz2_5;
  reg [31:0] candidateReg_lz2_6;
  reg [31:0] candidateReg_lz2_7;
  reg [31:0] candidateReg_lz2_8;
  reg [31:0] candidateReg_lz2_9;
  reg [31:0] candidateReg_lz2_10;
  reg [31:0] candidateReg_lz2_11;
  reg [31:0] candidateReg_lz2_12;
  reg [31:0] candidateReg_lz2_13;
  reg [31:0] candidateReg_lz2_14;
  reg [31:0] candidateReg_lz2_15;
  reg [31:0] candidateReg_lz2_16;
  reg [31:0] candidateReg_lz2_17;
  reg [31:0] candidateReg_lz2_18;
  reg [31:0] candidateReg_lz2_19;
  reg [31:0] candidateReg_lz2_20;
  reg [31:0] candidateReg_lz2_21;
  reg [31:0] candidateReg_lz2_22;
  reg [31:0] candidateReg_lz2_23;
  reg [31:0] candidateReg_lz2_24;
  reg [31:0] candidateReg_lz2_25;
  reg [31:0] candidateReg_lz2_26;
  reg [31:0] candidateReg_lz2_27;
  reg [31:0] candidateReg_lz2_28;
  reg [31:0] candidateReg_lz2_29;
  reg [31:0] candidateReg_lz2_30;
  reg [31:0] candidateReg_lz2_31;
  reg  candidateReg_plain_useLz2;
  reg [4:0] candidateReg_plain_rate;
  reg [5:0] candidateReg_plain_words;
  reg  candidateReg_plain_invalid;
  reg  candidateReg_q0Anchor_useLz2;
  reg [4:0] candidateReg_q0Anchor_rate;
  reg [5:0] candidateReg_q0Anchor_words;
  reg  candidateReg_q0Anchor_invalid;
  reg  candidateReg_balancedAnchor_useLz2;
  reg [4:0] candidateReg_balancedAnchor_rate;
  reg [5:0] candidateReg_balancedAnchor_words;
  reg  candidateReg_balancedAnchor_invalid;
  reg [31:0] candidateReg_q0;
  reg [31:0] candidateReg_balancedAnchorValue;
  reg [31:0] candidateReg_delta;
  reg [31:0] candidateReg_halfDelta;
  reg [31:0] candidateReg_otherHalf;
  reg  choiceValid;
  reg [2:0] choiceReg_block;
  reg  choiceReg_lastFrameTile;
  reg [31:0] choiceReg_lz1_0;
  reg [31:0] choiceReg_lz1_1;
  reg [31:0] choiceReg_lz1_2;
  reg [31:0] choiceReg_lz1_3;
  reg [31:0] choiceReg_lz1_4;
  reg [31:0] choiceReg_lz1_5;
  reg [31:0] choiceReg_lz1_6;
  reg [31:0] choiceReg_lz1_7;
  reg [31:0] choiceReg_lz1_8;
  reg [31:0] choiceReg_lz1_9;
  reg [31:0] choiceReg_lz1_10;
  reg [31:0] choiceReg_lz1_11;
  reg [31:0] choiceReg_lz1_12;
  reg [31:0] choiceReg_lz1_13;
  reg [31:0] choiceReg_lz1_14;
  reg [31:0] choiceReg_lz1_15;
  reg [31:0] choiceReg_lz1_16;
  reg [31:0] choiceReg_lz1_17;
  reg [31:0] choiceReg_lz1_18;
  reg [31:0] choiceReg_lz1_19;
  reg [31:0] choiceReg_lz1_20;
  reg [31:0] choiceReg_lz1_21;
  reg [31:0] choiceReg_lz1_22;
  reg [31:0] choiceReg_lz1_23;
  reg [31:0] choiceReg_lz1_24;
  reg [31:0] choiceReg_lz1_25;
  reg [31:0] choiceReg_lz1_26;
  reg [31:0] choiceReg_lz1_27;
  reg [31:0] choiceReg_lz1_28;
  reg [31:0] choiceReg_lz1_29;
  reg [31:0] choiceReg_lz1_30;
  reg [31:0] choiceReg_lz1_31;
  reg [31:0] choiceReg_lz2_0;
  reg [31:0] choiceReg_lz2_1;
  reg [31:0] choiceReg_lz2_2;
  reg [31:0] choiceReg_lz2_3;
  reg [31:0] choiceReg_lz2_4;
  reg [31:0] choiceReg_lz2_5;
  reg [31:0] choiceReg_lz2_6;
  reg [31:0] choiceReg_lz2_7;
  reg [31:0] choiceReg_lz2_8;
  reg [31:0] choiceReg_lz2_9;
  reg [31:0] choiceReg_lz2_10;
  reg [31:0] choiceReg_lz2_11;
  reg [31:0] choiceReg_lz2_12;
  reg [31:0] choiceReg_lz2_13;
  reg [31:0] choiceReg_lz2_14;
  reg [31:0] choiceReg_lz2_15;
  reg [31:0] choiceReg_lz2_16;
  reg [31:0] choiceReg_lz2_17;
  reg [31:0] choiceReg_lz2_18;
  reg [31:0] choiceReg_lz2_19;
  reg [31:0] choiceReg_lz2_20;
  reg [31:0] choiceReg_lz2_21;
  reg [31:0] choiceReg_lz2_22;
  reg [31:0] choiceReg_lz2_23;
  reg [31:0] choiceReg_lz2_24;
  reg [31:0] choiceReg_lz2_25;
  reg [31:0] choiceReg_lz2_26;
  reg [31:0] choiceReg_lz2_27;
  reg [31:0] choiceReg_lz2_28;
  reg [31:0] choiceReg_lz2_29;
  reg [31:0] choiceReg_lz2_30;
  reg [31:0] choiceReg_lz2_31;
  reg  choiceReg_plain_useLz2;
  reg [4:0] choiceReg_plain_rate;
  reg [5:0] choiceReg_plain_words;
  reg  choiceReg_plain_invalid;
  reg  choiceReg_anchor_useLz2;
  reg [4:0] choiceReg_anchor_rate;
  reg [5:0] choiceReg_anchor_words;
  reg  choiceReg_anchor_invalid;
  reg  choiceReg_balanced;
  reg [31:0] choiceReg_anchorValue;
  reg [31:0] choiceReg_delta;
  reg [31:0] choiceReg_halfDelta;
  reg [31:0] choiceReg_otherHalf;
  reg  decisionValid;
  reg [2:0] decisionReg_block;
  reg  decisionReg_lastFrameTile;
  reg [31:0] decisionReg_lz1_0;
  reg [31:0] decisionReg_lz1_1;
  reg [31:0] decisionReg_lz1_2;
  reg [31:0] decisionReg_lz1_3;
  reg [31:0] decisionReg_lz1_4;
  reg [31:0] decisionReg_lz1_5;
  reg [31:0] decisionReg_lz1_6;
  reg [31:0] decisionReg_lz1_7;
  reg [31:0] decisionReg_lz1_8;
  reg [31:0] decisionReg_lz1_9;
  reg [31:0] decisionReg_lz1_10;
  reg [31:0] decisionReg_lz1_11;
  reg [31:0] decisionReg_lz1_12;
  reg [31:0] decisionReg_lz1_13;
  reg [31:0] decisionReg_lz1_14;
  reg [31:0] decisionReg_lz1_15;
  reg [31:0] decisionReg_lz1_16;
  reg [31:0] decisionReg_lz1_17;
  reg [31:0] decisionReg_lz1_18;
  reg [31:0] decisionReg_lz1_19;
  reg [31:0] decisionReg_lz1_20;
  reg [31:0] decisionReg_lz1_21;
  reg [31:0] decisionReg_lz1_22;
  reg [31:0] decisionReg_lz1_23;
  reg [31:0] decisionReg_lz1_24;
  reg [31:0] decisionReg_lz1_25;
  reg [31:0] decisionReg_lz1_26;
  reg [31:0] decisionReg_lz1_27;
  reg [31:0] decisionReg_lz1_28;
  reg [31:0] decisionReg_lz1_29;
  reg [31:0] decisionReg_lz1_30;
  reg [31:0] decisionReg_lz1_31;
  reg [31:0] decisionReg_lz2_0;
  reg [31:0] decisionReg_lz2_1;
  reg [31:0] decisionReg_lz2_2;
  reg [31:0] decisionReg_lz2_3;
  reg [31:0] decisionReg_lz2_4;
  reg [31:0] decisionReg_lz2_5;
  reg [31:0] decisionReg_lz2_6;
  reg [31:0] decisionReg_lz2_7;
  reg [31:0] decisionReg_lz2_8;
  reg [31:0] decisionReg_lz2_9;
  reg [31:0] decisionReg_lz2_10;
  reg [31:0] decisionReg_lz2_11;
  reg [31:0] decisionReg_lz2_12;
  reg [31:0] decisionReg_lz2_13;
  reg [31:0] decisionReg_lz2_14;
  reg [31:0] decisionReg_lz2_15;
  reg [31:0] decisionReg_lz2_16;
  reg [31:0] decisionReg_lz2_17;
  reg [31:0] decisionReg_lz2_18;
  reg [31:0] decisionReg_lz2_19;
  reg [31:0] decisionReg_lz2_20;
  reg [31:0] decisionReg_lz2_21;
  reg [31:0] decisionReg_lz2_22;
  reg [31:0] decisionReg_lz2_23;
  reg [31:0] decisionReg_lz2_24;
  reg [31:0] decisionReg_lz2_25;
  reg [31:0] decisionReg_lz2_26;
  reg [31:0] decisionReg_lz2_27;
  reg [31:0] decisionReg_lz2_28;
  reg [31:0] decisionReg_lz2_29;
  reg [31:0] decisionReg_lz2_30;
  reg [31:0] decisionReg_lz2_31;
  reg  decisionReg_useLz2;
  reg [4:0] decisionReg_rate;
  reg  decisionReg_invalid;
  reg  decisionReg_anchored;
  reg [31:0] decisionReg_anchor;
  reg [31:0] decisionReg_anchoredResidual0;
  reg [31:0] decisionReg_anchoredResidual1;
  reg  quantizerErrorReg;
  reg [31:0] previous1;
  reg [31:0] previous2;
  reg [31:0] partialLz1_0;
  reg [31:0] partialLz1_1;
  reg [31:0] partialLz1_2;
  reg [31:0] partialLz1_3;
  reg [31:0] partialLz1_4;
  reg [31:0] partialLz1_5;
  reg [31:0] partialLz1_6;
  reg [31:0] partialLz1_7;
  reg [31:0] partialLz1_8;
  reg [31:0] partialLz1_9;
  reg [31:0] partialLz1_10;
  reg [31:0] partialLz1_11;
  reg [31:0] partialLz1_12;
  reg [31:0] partialLz1_13;
  reg [31:0] partialLz1_14;
  reg [31:0] partialLz1_15;
  reg [31:0] partialLz2_0;
  reg [31:0] partialLz2_1;
  reg [31:0] partialLz2_2;
  reg [31:0] partialLz2_3;
  reg [31:0] partialLz2_4;
  reg [31:0] partialLz2_5;
  reg [31:0] partialLz2_6;
  reg [31:0] partialLz2_7;
  reg [31:0] partialLz2_8;
  reg [31:0] partialLz2_9;
  reg [31:0] partialLz2_10;
  reg [31:0] partialLz2_11;
  reg [31:0] partialLz2_12;
  reg [31:0] partialLz2_13;
  reg [31:0] partialLz2_14;
  reg [31:0] partialLz2_15;
  reg [4:0] accumulatedLz1Rate;
  reg [4:0] accumulatedLz2Rate;
  reg  accumulatedLz1IntMin;
  reg  accumulatedLz2IntMin;
  reg [4:0] accumulatedLz1TailRate;
  reg [4:0] accumulatedLz2TailRate;
  reg  accumulatedLz1TailIntMin;
  reg  accumulatedLz2TailIntMin;
  reg [31:0] tileQ0;
  reg [31:0] tileQ1;
  reg [7:0] tileHeaderBytes_0;
  reg [7:0] tileHeaderBytes_1;
  reg [7:0] tileHeaderBytes_2;
  reg [7:0] tileHeaderBytes_3;
  reg [7:0] tileHeaderBytes_4;
  reg [7:0] tileHeaderBytes_5;
  reg [7:0] tileHeaderBytes_6;
  reg [7:0] tileHeaderBytes_7;
  reg [31:0] tileAnchor;
  reg  tileAnchored;
  reg [63:0] tileHeaderEndAddress;
  reg [63:0] tileBase;
  reg [63:0] payloadCursor;
  reg  addressValid;
  reg [63:0] addressReg;
  reg  doneValid;
  reg [63:0] doneBytes;
  wire  rateRowInBlock = rateReg_row[0];
  wire [2:0] rateBlock = rateReg_row[3:1];
  wire  firstRowOfBlock = ~rateRowInBlock;
  wire [4:0] _fullLz1Rate_T_1 = accumulatedLz1Rate > rateReg_lz1Rate ? accumulatedLz1Rate : rateReg_lz1Rate;
  wire [4:0] fullLz1Rate = firstRowOfBlock ? rateReg_lz1Rate : _fullLz1Rate_T_1;
  wire [4:0] _fullLz2Rate_T_1 = accumulatedLz2Rate > rateReg_lz2Rate ? accumulatedLz2Rate : rateReg_lz2Rate;
  wire [4:0] fullLz2Rate = firstRowOfBlock ? rateReg_lz2Rate : _fullLz2Rate_T_1;
  wire  _fullLz1IntMin_T = accumulatedLz1IntMin | rateReg_lz1IntMin;
  wire  fullLz1IntMin = firstRowOfBlock ? rateReg_lz1IntMin : _fullLz1IntMin_T;
  wire  _fullLz2IntMin_T = accumulatedLz2IntMin | rateReg_lz2IntMin;
  wire  fullLz2IntMin = firstRowOfBlock ? rateReg_lz2IntMin : _fullLz2IntMin_T;
  wire [4:0] _fullLz1TailRate_T_1 = accumulatedLz1TailRate > rateReg_lz1TailRate ? accumulatedLz1TailRate :
    rateReg_lz1TailRate;
  wire [4:0] fullLz1TailRate = firstRowOfBlock ? rateReg_lz1TailRate : _fullLz1TailRate_T_1;
  wire [4:0] _fullLz2TailRate_T_1 = accumulatedLz2TailRate > rateReg_lz2TailRate ? accumulatedLz2TailRate :
    rateReg_lz2TailRate;
  wire [4:0] fullLz2TailRate = firstRowOfBlock ? rateReg_lz2TailRate : _fullLz2TailRate_T_1;
  wire  _fullLz1TailIntMin_T = accumulatedLz1TailIntMin | rateReg_lz1TailIntMin;
  wire  fullLz1TailIntMin = firstRowOfBlock ? rateReg_lz1TailIntMin : _fullLz1TailIntMin_T;
  wire  _fullLz2TailIntMin_T = accumulatedLz2TailIntMin | rateReg_lz2TailIntMin;
  wire  fullLz2TailIntMin = firstRowOfBlock ? rateReg_lz2TailIntMin : _fullLz2TailIntMin_T;
  wire [31:0] summaryDelta = summaryReg_q1 - summaryReg_q0;
  wire [31:0] _summaryHalfDeltaSigned_T = summaryReg_q1 - summaryReg_q0;
  wire [30:0] _summaryHalfDeltaSigned_T_1 = _summaryHalfDeltaSigned_T[31:1];
  wire [31:0] summaryHalfDelta = {{1{_summaryHalfDeltaSigned_T_1[30]}},_summaryHalfDeltaSigned_T_1};
  wire [31:0] summaryOtherHalf = summaryDelta - summaryHalfDelta;
  wire  _deltaRate_T = deltaReg_delta == 32'h80000000;
  wire [31:0] _deltaRate_T_2 = ~deltaReg_delta;
  wire [31:0] _deltaRate_T_4 = _deltaRate_T_2 + 32'h1;
  wire [31:0] _deltaRate_T_6 = deltaReg_delta[31] ? _deltaRate_T_4 : deltaReg_delta;
  wire [31:0] _deltaRate_T_7 = _deltaRate_T ? 32'h0 : _deltaRate_T_6;
  wire [15:0] _GEN_2489 = {{8'd0}, _deltaRate_T_7[15:8]};
  wire [15:0] _deltaRate_rate_T_5 = _GEN_2489 & 16'hff;
  wire [15:0] _deltaRate_rate_T_7 = {_deltaRate_T_7[7:0], 8'h0};
  wire [15:0] _deltaRate_rate_T_9 = _deltaRate_rate_T_7 & 16'hff00;
  wire [15:0] _deltaRate_rate_T_10 = _deltaRate_rate_T_5 | _deltaRate_rate_T_9;
  wire [15:0] _GEN_2490 = {{4'd0}, _deltaRate_rate_T_10[15:4]};
  wire [15:0] _deltaRate_rate_T_15 = _GEN_2490 & 16'hf0f;
  wire [15:0] _deltaRate_rate_T_17 = {_deltaRate_rate_T_10[11:0], 4'h0};
  wire [15:0] _deltaRate_rate_T_19 = _deltaRate_rate_T_17 & 16'hf0f0;
  wire [15:0] _deltaRate_rate_T_20 = _deltaRate_rate_T_15 | _deltaRate_rate_T_19;
  wire [15:0] _GEN_2491 = {{2'd0}, _deltaRate_rate_T_20[15:2]};
  wire [15:0] _deltaRate_rate_T_25 = _GEN_2491 & 16'h3333;
  wire [15:0] _deltaRate_rate_T_27 = {_deltaRate_rate_T_20[13:0], 2'h0};
  wire [15:0] _deltaRate_rate_T_29 = _deltaRate_rate_T_27 & 16'hcccc;
  wire [15:0] _deltaRate_rate_T_30 = _deltaRate_rate_T_25 | _deltaRate_rate_T_29;
  wire [15:0] _GEN_2492 = {{1'd0}, _deltaRate_rate_T_30[15:1]};
  wire [15:0] _deltaRate_rate_T_35 = _GEN_2492 & 16'h5555;
  wire [15:0] _deltaRate_rate_T_37 = {_deltaRate_rate_T_30[14:0], 1'h0};
  wire [15:0] _deltaRate_rate_T_39 = _deltaRate_rate_T_37 & 16'haaaa;
  wire [15:0] _deltaRate_rate_T_40 = _deltaRate_rate_T_35 | _deltaRate_rate_T_39;
  wire [7:0] _GEN_2493 = {{4'd0}, _deltaRate_T_7[23:20]};
  wire [7:0] _deltaRate_rate_T_46 = _GEN_2493 & 8'hf;
  wire [7:0] _deltaRate_rate_T_48 = {_deltaRate_T_7[19:16], 4'h0};
  wire [7:0] _deltaRate_rate_T_50 = _deltaRate_rate_T_48 & 8'hf0;
  wire [7:0] _deltaRate_rate_T_51 = _deltaRate_rate_T_46 | _deltaRate_rate_T_50;
  wire [7:0] _GEN_2494 = {{2'd0}, _deltaRate_rate_T_51[7:2]};
  wire [7:0] _deltaRate_rate_T_56 = _GEN_2494 & 8'h33;
  wire [7:0] _deltaRate_rate_T_58 = {_deltaRate_rate_T_51[5:0], 2'h0};
  wire [7:0] _deltaRate_rate_T_60 = _deltaRate_rate_T_58 & 8'hcc;
  wire [7:0] _deltaRate_rate_T_61 = _deltaRate_rate_T_56 | _deltaRate_rate_T_60;
  wire [7:0] _GEN_2495 = {{1'd0}, _deltaRate_rate_T_61[7:1]};
  wire [7:0] _deltaRate_rate_T_66 = _GEN_2495 & 8'h55;
  wire [7:0] _deltaRate_rate_T_68 = {_deltaRate_rate_T_61[6:0], 1'h0};
  wire [7:0] _deltaRate_rate_T_70 = _deltaRate_rate_T_68 & 8'haa;
  wire [7:0] _deltaRate_rate_T_71 = _deltaRate_rate_T_66 | _deltaRate_rate_T_70;
  wire [30:0] _deltaRate_rate_T_92 = {_deltaRate_rate_T_40,_deltaRate_rate_T_71,_deltaRate_T_7[24],_deltaRate_T_7[25],
    _deltaRate_T_7[26],_deltaRate_T_7[27],_deltaRate_T_7[28],_deltaRate_T_7[29],_deltaRate_T_7[30]};
  wire [4:0] _deltaRate_rate_T_124 = _deltaRate_rate_T_92[29] ? 5'h1d : 5'h1e;
  wire [4:0] _deltaRate_rate_T_125 = _deltaRate_rate_T_92[28] ? 5'h1c : _deltaRate_rate_T_124;
  wire [4:0] _deltaRate_rate_T_126 = _deltaRate_rate_T_92[27] ? 5'h1b : _deltaRate_rate_T_125;
  wire [4:0] _deltaRate_rate_T_127 = _deltaRate_rate_T_92[26] ? 5'h1a : _deltaRate_rate_T_126;
  wire [4:0] _deltaRate_rate_T_128 = _deltaRate_rate_T_92[25] ? 5'h19 : _deltaRate_rate_T_127;
  wire [4:0] _deltaRate_rate_T_129 = _deltaRate_rate_T_92[24] ? 5'h18 : _deltaRate_rate_T_128;
  wire [4:0] _deltaRate_rate_T_130 = _deltaRate_rate_T_92[23] ? 5'h17 : _deltaRate_rate_T_129;
  wire [4:0] _deltaRate_rate_T_131 = _deltaRate_rate_T_92[22] ? 5'h16 : _deltaRate_rate_T_130;
  wire [4:0] _deltaRate_rate_T_132 = _deltaRate_rate_T_92[21] ? 5'h15 : _deltaRate_rate_T_131;
  wire [4:0] _deltaRate_rate_T_133 = _deltaRate_rate_T_92[20] ? 5'h14 : _deltaRate_rate_T_132;
  wire [4:0] _deltaRate_rate_T_134 = _deltaRate_rate_T_92[19] ? 5'h13 : _deltaRate_rate_T_133;
  wire [4:0] _deltaRate_rate_T_135 = _deltaRate_rate_T_92[18] ? 5'h12 : _deltaRate_rate_T_134;
  wire [4:0] _deltaRate_rate_T_136 = _deltaRate_rate_T_92[17] ? 5'h11 : _deltaRate_rate_T_135;
  wire [4:0] _deltaRate_rate_T_137 = _deltaRate_rate_T_92[16] ? 5'h10 : _deltaRate_rate_T_136;
  wire [4:0] _deltaRate_rate_T_138 = _deltaRate_rate_T_92[15] ? 5'hf : _deltaRate_rate_T_137;
  wire [4:0] _deltaRate_rate_T_139 = _deltaRate_rate_T_92[14] ? 5'he : _deltaRate_rate_T_138;
  wire [4:0] _deltaRate_rate_T_140 = _deltaRate_rate_T_92[13] ? 5'hd : _deltaRate_rate_T_139;
  wire [4:0] _deltaRate_rate_T_141 = _deltaRate_rate_T_92[12] ? 5'hc : _deltaRate_rate_T_140;
  wire [4:0] _deltaRate_rate_T_142 = _deltaRate_rate_T_92[11] ? 5'hb : _deltaRate_rate_T_141;
  wire [4:0] _deltaRate_rate_T_143 = _deltaRate_rate_T_92[10] ? 5'ha : _deltaRate_rate_T_142;
  wire [4:0] _deltaRate_rate_T_144 = _deltaRate_rate_T_92[9] ? 5'h9 : _deltaRate_rate_T_143;
  wire [4:0] _deltaRate_rate_T_145 = _deltaRate_rate_T_92[8] ? 5'h8 : _deltaRate_rate_T_144;
  wire [4:0] _deltaRate_rate_T_146 = _deltaRate_rate_T_92[7] ? 5'h7 : _deltaRate_rate_T_145;
  wire [4:0] _deltaRate_rate_T_147 = _deltaRate_rate_T_92[6] ? 5'h6 : _deltaRate_rate_T_146;
  wire [4:0] _deltaRate_rate_T_148 = _deltaRate_rate_T_92[5] ? 5'h5 : _deltaRate_rate_T_147;
  wire [4:0] _deltaRate_rate_T_149 = _deltaRate_rate_T_92[4] ? 5'h4 : _deltaRate_rate_T_148;
  wire [4:0] _deltaRate_rate_T_150 = _deltaRate_rate_T_92[3] ? 5'h3 : _deltaRate_rate_T_149;
  wire [4:0] _deltaRate_rate_T_151 = _deltaRate_rate_T_92[2] ? 5'h2 : _deltaRate_rate_T_150;
  wire [4:0] _deltaRate_rate_T_152 = _deltaRate_rate_T_92[1] ? 5'h1 : _deltaRate_rate_T_151;
  wire [4:0] _deltaRate_rate_T_153 = _deltaRate_rate_T_92[0] ? 5'h0 : _deltaRate_rate_T_152;
  wire [4:0] _deltaRate_rate_T_155 = 5'h1f - _deltaRate_rate_T_153;
  wire  _halfRate_T = deltaReg_halfDelta == 32'h80000000;
  wire [31:0] _halfRate_T_2 = ~deltaReg_halfDelta;
  wire [31:0] _halfRate_T_4 = _halfRate_T_2 + 32'h1;
  wire [31:0] _halfRate_T_6 = deltaReg_halfDelta[31] ? _halfRate_T_4 : deltaReg_halfDelta;
  wire [31:0] _halfRate_T_7 = _halfRate_T ? 32'h0 : _halfRate_T_6;
  wire [15:0] _GEN_2496 = {{8'd0}, _halfRate_T_7[15:8]};
  wire [15:0] _halfRate_rate_T_5 = _GEN_2496 & 16'hff;
  wire [15:0] _halfRate_rate_T_7 = {_halfRate_T_7[7:0], 8'h0};
  wire [15:0] _halfRate_rate_T_9 = _halfRate_rate_T_7 & 16'hff00;
  wire [15:0] _halfRate_rate_T_10 = _halfRate_rate_T_5 | _halfRate_rate_T_9;
  wire [15:0] _GEN_2497 = {{4'd0}, _halfRate_rate_T_10[15:4]};
  wire [15:0] _halfRate_rate_T_15 = _GEN_2497 & 16'hf0f;
  wire [15:0] _halfRate_rate_T_17 = {_halfRate_rate_T_10[11:0], 4'h0};
  wire [15:0] _halfRate_rate_T_19 = _halfRate_rate_T_17 & 16'hf0f0;
  wire [15:0] _halfRate_rate_T_20 = _halfRate_rate_T_15 | _halfRate_rate_T_19;
  wire [15:0] _GEN_2498 = {{2'd0}, _halfRate_rate_T_20[15:2]};
  wire [15:0] _halfRate_rate_T_25 = _GEN_2498 & 16'h3333;
  wire [15:0] _halfRate_rate_T_27 = {_halfRate_rate_T_20[13:0], 2'h0};
  wire [15:0] _halfRate_rate_T_29 = _halfRate_rate_T_27 & 16'hcccc;
  wire [15:0] _halfRate_rate_T_30 = _halfRate_rate_T_25 | _halfRate_rate_T_29;
  wire [15:0] _GEN_2499 = {{1'd0}, _halfRate_rate_T_30[15:1]};
  wire [15:0] _halfRate_rate_T_35 = _GEN_2499 & 16'h5555;
  wire [15:0] _halfRate_rate_T_37 = {_halfRate_rate_T_30[14:0], 1'h0};
  wire [15:0] _halfRate_rate_T_39 = _halfRate_rate_T_37 & 16'haaaa;
  wire [15:0] _halfRate_rate_T_40 = _halfRate_rate_T_35 | _halfRate_rate_T_39;
  wire [7:0] _GEN_2500 = {{4'd0}, _halfRate_T_7[23:20]};
  wire [7:0] _halfRate_rate_T_46 = _GEN_2500 & 8'hf;
  wire [7:0] _halfRate_rate_T_48 = {_halfRate_T_7[19:16], 4'h0};
  wire [7:0] _halfRate_rate_T_50 = _halfRate_rate_T_48 & 8'hf0;
  wire [7:0] _halfRate_rate_T_51 = _halfRate_rate_T_46 | _halfRate_rate_T_50;
  wire [7:0] _GEN_2501 = {{2'd0}, _halfRate_rate_T_51[7:2]};
  wire [7:0] _halfRate_rate_T_56 = _GEN_2501 & 8'h33;
  wire [7:0] _halfRate_rate_T_58 = {_halfRate_rate_T_51[5:0], 2'h0};
  wire [7:0] _halfRate_rate_T_60 = _halfRate_rate_T_58 & 8'hcc;
  wire [7:0] _halfRate_rate_T_61 = _halfRate_rate_T_56 | _halfRate_rate_T_60;
  wire [7:0] _GEN_2502 = {{1'd0}, _halfRate_rate_T_61[7:1]};
  wire [7:0] _halfRate_rate_T_66 = _GEN_2502 & 8'h55;
  wire [7:0] _halfRate_rate_T_68 = {_halfRate_rate_T_61[6:0], 1'h0};
  wire [7:0] _halfRate_rate_T_70 = _halfRate_rate_T_68 & 8'haa;
  wire [7:0] _halfRate_rate_T_71 = _halfRate_rate_T_66 | _halfRate_rate_T_70;
  wire [30:0] _halfRate_rate_T_92 = {_halfRate_rate_T_40,_halfRate_rate_T_71,_halfRate_T_7[24],_halfRate_T_7[25],
    _halfRate_T_7[26],_halfRate_T_7[27],_halfRate_T_7[28],_halfRate_T_7[29],_halfRate_T_7[30]};
  wire [4:0] _halfRate_rate_T_124 = _halfRate_rate_T_92[29] ? 5'h1d : 5'h1e;
  wire [4:0] _halfRate_rate_T_125 = _halfRate_rate_T_92[28] ? 5'h1c : _halfRate_rate_T_124;
  wire [4:0] _halfRate_rate_T_126 = _halfRate_rate_T_92[27] ? 5'h1b : _halfRate_rate_T_125;
  wire [4:0] _halfRate_rate_T_127 = _halfRate_rate_T_92[26] ? 5'h1a : _halfRate_rate_T_126;
  wire [4:0] _halfRate_rate_T_128 = _halfRate_rate_T_92[25] ? 5'h19 : _halfRate_rate_T_127;
  wire [4:0] _halfRate_rate_T_129 = _halfRate_rate_T_92[24] ? 5'h18 : _halfRate_rate_T_128;
  wire [4:0] _halfRate_rate_T_130 = _halfRate_rate_T_92[23] ? 5'h17 : _halfRate_rate_T_129;
  wire [4:0] _halfRate_rate_T_131 = _halfRate_rate_T_92[22] ? 5'h16 : _halfRate_rate_T_130;
  wire [4:0] _halfRate_rate_T_132 = _halfRate_rate_T_92[21] ? 5'h15 : _halfRate_rate_T_131;
  wire [4:0] _halfRate_rate_T_133 = _halfRate_rate_T_92[20] ? 5'h14 : _halfRate_rate_T_132;
  wire [4:0] _halfRate_rate_T_134 = _halfRate_rate_T_92[19] ? 5'h13 : _halfRate_rate_T_133;
  wire [4:0] _halfRate_rate_T_135 = _halfRate_rate_T_92[18] ? 5'h12 : _halfRate_rate_T_134;
  wire [4:0] _halfRate_rate_T_136 = _halfRate_rate_T_92[17] ? 5'h11 : _halfRate_rate_T_135;
  wire [4:0] _halfRate_rate_T_137 = _halfRate_rate_T_92[16] ? 5'h10 : _halfRate_rate_T_136;
  wire [4:0] _halfRate_rate_T_138 = _halfRate_rate_T_92[15] ? 5'hf : _halfRate_rate_T_137;
  wire [4:0] _halfRate_rate_T_139 = _halfRate_rate_T_92[14] ? 5'he : _halfRate_rate_T_138;
  wire [4:0] _halfRate_rate_T_140 = _halfRate_rate_T_92[13] ? 5'hd : _halfRate_rate_T_139;
  wire [4:0] _halfRate_rate_T_141 = _halfRate_rate_T_92[12] ? 5'hc : _halfRate_rate_T_140;
  wire [4:0] _halfRate_rate_T_142 = _halfRate_rate_T_92[11] ? 5'hb : _halfRate_rate_T_141;
  wire [4:0] _halfRate_rate_T_143 = _halfRate_rate_T_92[10] ? 5'ha : _halfRate_rate_T_142;
  wire [4:0] _halfRate_rate_T_144 = _halfRate_rate_T_92[9] ? 5'h9 : _halfRate_rate_T_143;
  wire [4:0] _halfRate_rate_T_145 = _halfRate_rate_T_92[8] ? 5'h8 : _halfRate_rate_T_144;
  wire [4:0] _halfRate_rate_T_146 = _halfRate_rate_T_92[7] ? 5'h7 : _halfRate_rate_T_145;
  wire [4:0] _halfRate_rate_T_147 = _halfRate_rate_T_92[6] ? 5'h6 : _halfRate_rate_T_146;
  wire [4:0] _halfRate_rate_T_148 = _halfRate_rate_T_92[5] ? 5'h5 : _halfRate_rate_T_147;
  wire [4:0] _halfRate_rate_T_149 = _halfRate_rate_T_92[4] ? 5'h4 : _halfRate_rate_T_148;
  wire [4:0] _halfRate_rate_T_150 = _halfRate_rate_T_92[3] ? 5'h3 : _halfRate_rate_T_149;
  wire [4:0] _halfRate_rate_T_151 = _halfRate_rate_T_92[2] ? 5'h2 : _halfRate_rate_T_150;
  wire [4:0] _halfRate_rate_T_152 = _halfRate_rate_T_92[1] ? 5'h1 : _halfRate_rate_T_151;
  wire [4:0] _halfRate_rate_T_153 = _halfRate_rate_T_92[0] ? 5'h0 : _halfRate_rate_T_152;
  wire [4:0] _halfRate_rate_T_155 = 5'h1f - _halfRate_rate_T_153;
  wire  _otherHalfRate_T = deltaReg_otherHalf == 32'h80000000;
  wire [31:0] _otherHalfRate_T_2 = ~deltaReg_otherHalf;
  wire [31:0] _otherHalfRate_T_4 = _otherHalfRate_T_2 + 32'h1;
  wire [31:0] _otherHalfRate_T_6 = deltaReg_otherHalf[31] ? _otherHalfRate_T_4 : deltaReg_otherHalf;
  wire [31:0] _otherHalfRate_T_7 = _otherHalfRate_T ? 32'h0 : _otherHalfRate_T_6;
  wire [15:0] _GEN_2503 = {{8'd0}, _otherHalfRate_T_7[15:8]};
  wire [15:0] _otherHalfRate_rate_T_5 = _GEN_2503 & 16'hff;
  wire [15:0] _otherHalfRate_rate_T_7 = {_otherHalfRate_T_7[7:0], 8'h0};
  wire [15:0] _otherHalfRate_rate_T_9 = _otherHalfRate_rate_T_7 & 16'hff00;
  wire [15:0] _otherHalfRate_rate_T_10 = _otherHalfRate_rate_T_5 | _otherHalfRate_rate_T_9;
  wire [15:0] _GEN_2504 = {{4'd0}, _otherHalfRate_rate_T_10[15:4]};
  wire [15:0] _otherHalfRate_rate_T_15 = _GEN_2504 & 16'hf0f;
  wire [15:0] _otherHalfRate_rate_T_17 = {_otherHalfRate_rate_T_10[11:0], 4'h0};
  wire [15:0] _otherHalfRate_rate_T_19 = _otherHalfRate_rate_T_17 & 16'hf0f0;
  wire [15:0] _otherHalfRate_rate_T_20 = _otherHalfRate_rate_T_15 | _otherHalfRate_rate_T_19;
  wire [15:0] _GEN_2505 = {{2'd0}, _otherHalfRate_rate_T_20[15:2]};
  wire [15:0] _otherHalfRate_rate_T_25 = _GEN_2505 & 16'h3333;
  wire [15:0] _otherHalfRate_rate_T_27 = {_otherHalfRate_rate_T_20[13:0], 2'h0};
  wire [15:0] _otherHalfRate_rate_T_29 = _otherHalfRate_rate_T_27 & 16'hcccc;
  wire [15:0] _otherHalfRate_rate_T_30 = _otherHalfRate_rate_T_25 | _otherHalfRate_rate_T_29;
  wire [15:0] _GEN_2506 = {{1'd0}, _otherHalfRate_rate_T_30[15:1]};
  wire [15:0] _otherHalfRate_rate_T_35 = _GEN_2506 & 16'h5555;
  wire [15:0] _otherHalfRate_rate_T_37 = {_otherHalfRate_rate_T_30[14:0], 1'h0};
  wire [15:0] _otherHalfRate_rate_T_39 = _otherHalfRate_rate_T_37 & 16'haaaa;
  wire [15:0] _otherHalfRate_rate_T_40 = _otherHalfRate_rate_T_35 | _otherHalfRate_rate_T_39;
  wire [7:0] _GEN_2507 = {{4'd0}, _otherHalfRate_T_7[23:20]};
  wire [7:0] _otherHalfRate_rate_T_46 = _GEN_2507 & 8'hf;
  wire [7:0] _otherHalfRate_rate_T_48 = {_otherHalfRate_T_7[19:16], 4'h0};
  wire [7:0] _otherHalfRate_rate_T_50 = _otherHalfRate_rate_T_48 & 8'hf0;
  wire [7:0] _otherHalfRate_rate_T_51 = _otherHalfRate_rate_T_46 | _otherHalfRate_rate_T_50;
  wire [7:0] _GEN_2508 = {{2'd0}, _otherHalfRate_rate_T_51[7:2]};
  wire [7:0] _otherHalfRate_rate_T_56 = _GEN_2508 & 8'h33;
  wire [7:0] _otherHalfRate_rate_T_58 = {_otherHalfRate_rate_T_51[5:0], 2'h0};
  wire [7:0] _otherHalfRate_rate_T_60 = _otherHalfRate_rate_T_58 & 8'hcc;
  wire [7:0] _otherHalfRate_rate_T_61 = _otherHalfRate_rate_T_56 | _otherHalfRate_rate_T_60;
  wire [7:0] _GEN_2509 = {{1'd0}, _otherHalfRate_rate_T_61[7:1]};
  wire [7:0] _otherHalfRate_rate_T_66 = _GEN_2509 & 8'h55;
  wire [7:0] _otherHalfRate_rate_T_68 = {_otherHalfRate_rate_T_61[6:0], 1'h0};
  wire [7:0] _otherHalfRate_rate_T_70 = _otherHalfRate_rate_T_68 & 8'haa;
  wire [7:0] _otherHalfRate_rate_T_71 = _otherHalfRate_rate_T_66 | _otherHalfRate_rate_T_70;
  wire [30:0] _otherHalfRate_rate_T_92 = {_otherHalfRate_rate_T_40,_otherHalfRate_rate_T_71,_otherHalfRate_T_7[24],
    _otherHalfRate_T_7[25],_otherHalfRate_T_7[26],_otherHalfRate_T_7[27],_otherHalfRate_T_7[28],_otherHalfRate_T_7[29],
    _otherHalfRate_T_7[30]};
  wire [4:0] _otherHalfRate_rate_T_124 = _otherHalfRate_rate_T_92[29] ? 5'h1d : 5'h1e;
  wire [4:0] _otherHalfRate_rate_T_125 = _otherHalfRate_rate_T_92[28] ? 5'h1c : _otherHalfRate_rate_T_124;
  wire [4:0] _otherHalfRate_rate_T_126 = _otherHalfRate_rate_T_92[27] ? 5'h1b : _otherHalfRate_rate_T_125;
  wire [4:0] _otherHalfRate_rate_T_127 = _otherHalfRate_rate_T_92[26] ? 5'h1a : _otherHalfRate_rate_T_126;
  wire [4:0] _otherHalfRate_rate_T_128 = _otherHalfRate_rate_T_92[25] ? 5'h19 : _otherHalfRate_rate_T_127;
  wire [4:0] _otherHalfRate_rate_T_129 = _otherHalfRate_rate_T_92[24] ? 5'h18 : _otherHalfRate_rate_T_128;
  wire [4:0] _otherHalfRate_rate_T_130 = _otherHalfRate_rate_T_92[23] ? 5'h17 : _otherHalfRate_rate_T_129;
  wire [4:0] _otherHalfRate_rate_T_131 = _otherHalfRate_rate_T_92[22] ? 5'h16 : _otherHalfRate_rate_T_130;
  wire [4:0] _otherHalfRate_rate_T_132 = _otherHalfRate_rate_T_92[21] ? 5'h15 : _otherHalfRate_rate_T_131;
  wire [4:0] _otherHalfRate_rate_T_133 = _otherHalfRate_rate_T_92[20] ? 5'h14 : _otherHalfRate_rate_T_132;
  wire [4:0] _otherHalfRate_rate_T_134 = _otherHalfRate_rate_T_92[19] ? 5'h13 : _otherHalfRate_rate_T_133;
  wire [4:0] _otherHalfRate_rate_T_135 = _otherHalfRate_rate_T_92[18] ? 5'h12 : _otherHalfRate_rate_T_134;
  wire [4:0] _otherHalfRate_rate_T_136 = _otherHalfRate_rate_T_92[17] ? 5'h11 : _otherHalfRate_rate_T_135;
  wire [4:0] _otherHalfRate_rate_T_137 = _otherHalfRate_rate_T_92[16] ? 5'h10 : _otherHalfRate_rate_T_136;
  wire [4:0] _otherHalfRate_rate_T_138 = _otherHalfRate_rate_T_92[15] ? 5'hf : _otherHalfRate_rate_T_137;
  wire [4:0] _otherHalfRate_rate_T_139 = _otherHalfRate_rate_T_92[14] ? 5'he : _otherHalfRate_rate_T_138;
  wire [4:0] _otherHalfRate_rate_T_140 = _otherHalfRate_rate_T_92[13] ? 5'hd : _otherHalfRate_rate_T_139;
  wire [4:0] _otherHalfRate_rate_T_141 = _otherHalfRate_rate_T_92[12] ? 5'hc : _otherHalfRate_rate_T_140;
  wire [4:0] _otherHalfRate_rate_T_142 = _otherHalfRate_rate_T_92[11] ? 5'hb : _otherHalfRate_rate_T_141;
  wire [4:0] _otherHalfRate_rate_T_143 = _otherHalfRate_rate_T_92[10] ? 5'ha : _otherHalfRate_rate_T_142;
  wire [4:0] _otherHalfRate_rate_T_144 = _otherHalfRate_rate_T_92[9] ? 5'h9 : _otherHalfRate_rate_T_143;
  wire [4:0] _otherHalfRate_rate_T_145 = _otherHalfRate_rate_T_92[8] ? 5'h8 : _otherHalfRate_rate_T_144;
  wire [4:0] _otherHalfRate_rate_T_146 = _otherHalfRate_rate_T_92[7] ? 5'h7 : _otherHalfRate_rate_T_145;
  wire [4:0] _otherHalfRate_rate_T_147 = _otherHalfRate_rate_T_92[6] ? 5'h6 : _otherHalfRate_rate_T_146;
  wire [4:0] _otherHalfRate_rate_T_148 = _otherHalfRate_rate_T_92[5] ? 5'h5 : _otherHalfRate_rate_T_147;
  wire [4:0] _otherHalfRate_rate_T_149 = _otherHalfRate_rate_T_92[4] ? 5'h4 : _otherHalfRate_rate_T_148;
  wire [4:0] _otherHalfRate_rate_T_150 = _otherHalfRate_rate_T_92[3] ? 5'h3 : _otherHalfRate_rate_T_149;
  wire [4:0] _otherHalfRate_rate_T_151 = _otherHalfRate_rate_T_92[2] ? 5'h2 : _otherHalfRate_rate_T_150;
  wire [4:0] _otherHalfRate_rate_T_152 = _otherHalfRate_rate_T_92[1] ? 5'h1 : _otherHalfRate_rate_T_151;
  wire [4:0] _otherHalfRate_rate_T_153 = _otherHalfRate_rate_T_92[0] ? 5'h0 : _otherHalfRate_rate_T_152;
  wire [4:0] _otherHalfRate_rate_T_155 = 5'h1f - _otherHalfRate_rate_T_153;
  wire [5:0] _words1_T_1 = {{1'd0}, metricsReg_lz1Rate};
  wire [5:0] _words1_T_3 = _words1_T_1 + 6'h1;
  wire [5:0] words1 = metricsReg_lz1Rate == 5'h0 ? 6'h0 : _words1_T_3;
  wire [5:0] _words2_T_1 = {{1'd0}, metricsReg_lz2Rate};
  wire [5:0] _words2_T_3 = _words2_T_1 + 6'h1;
  wire [5:0] words2 = metricsReg_lz2Rate == 5'h0 ? 6'h0 : _words2_T_3;
  wire  choose2 = ~metricsReg_lz2IntMin & (metricsReg_lz1IntMin | words2 < words1);
  wire  invalid = metricsReg_lz1IntMin & metricsReg_lz2IntMin;
  wire [4:0] _T_33 = metricsReg_lz2TailRate > metricsReg_deltaRate ? metricsReg_lz2TailRate : metricsReg_deltaRate;
  wire  _T_34 = metricsReg_delta == 32'h80000000;
  wire  _T_35 = metricsReg_lz2TailIntMin | _T_34;
  wire [5:0] _words1_T_5 = {{1'd0}, metricsReg_lz1TailRate};
  wire [5:0] _words1_T_7 = _words1_T_5 + 6'h1;
  wire [5:0] words1_1 = metricsReg_lz1TailRate == 5'h0 ? 6'h0 : _words1_T_7;
  wire [5:0] _words2_T_5 = {{1'd0}, _T_33};
  wire [5:0] _words2_T_7 = _words2_T_5 + 6'h1;
  wire [5:0] words2_1 = _T_33 == 5'h0 ? 6'h0 : _words2_T_7;
  wire  choose2_1 = ~_T_35 & (metricsReg_lz1TailIntMin | words2_1 < words1_1);
  wire  invalid_1 = metricsReg_lz1TailIntMin & _T_35;
  wire [4:0] _T_37 = metricsReg_lz1TailRate > metricsReg_halfRate ? metricsReg_lz1TailRate : metricsReg_halfRate;
  wire  _T_38 = metricsReg_halfDelta == 32'h80000000;
  wire  _T_39 = metricsReg_lz1TailIntMin | _T_38;
  wire [4:0] _T_41 = metricsReg_halfRate > metricsReg_otherHalfRate ? metricsReg_halfRate : metricsReg_otherHalfRate;
  wire [4:0] _T_43 = metricsReg_lz2TailRate > _T_41 ? metricsReg_lz2TailRate : _T_41;
  wire  _T_46 = metricsReg_otherHalf == 32'h80000000;
  wire  _T_47 = metricsReg_lz2TailIntMin | _T_38 | _T_46;
  wire [5:0] _words1_T_9 = {{1'd0}, _T_37};
  wire [5:0] _words1_T_11 = _words1_T_9 + 6'h1;
  wire [5:0] words1_2 = _T_37 == 5'h0 ? 6'h0 : _words1_T_11;
  wire [5:0] _words2_T_9 = {{1'd0}, _T_43};
  wire [5:0] _words2_T_11 = _words2_T_9 + 6'h1;
  wire [5:0] words2_2 = _T_43 == 5'h0 ? 6'h0 : _words2_T_11;
  wire  choose2_2 = ~_T_47 & (_T_39 | words2_2 < words1_2);
  wire  invalid_2 = _T_39 & _T_47;
  wire  _chooseBalanced_T_1 = candidateReg_balancedAnchor_words < candidateReg_q0Anchor_words;
  wire  _chooseBalanced_T_2 = candidateReg_q0Anchor_invalid | _chooseBalanced_T_1;
  wire  chooseBalanced = ~candidateReg_balancedAnchor_invalid & _chooseBalanced_T_2;
  wire [5:0] _chooseAnchor_T_2 = choiceReg_anchor_words + 6'h1;
  wire  _chooseAnchor_T_4 = choiceReg_plain_invalid | _chooseAnchor_T_2 < choiceReg_plain_words;
  wire  chooseAnchor = ~choiceReg_anchor_invalid & _chooseAnchor_T_4;
  wire  isChoiceBlockZero = choiceReg_block == 3'h0;
  wire  _chosenLz2_T = isChoiceBlockZero & chooseAnchor;
  wire  chosenLz2 = _chosenLz2_T ? choiceReg_anchor_useLz2 : choiceReg_plain_useLz2;
  wire  chosenInvalid = _chosenLz2_T ? choiceReg_anchor_invalid : choiceReg_plain_invalid;
  wire  isDecisionBlockZero = decisionReg_block == 3'h0;
  wire [31:0] ordinary = decisionReg_useLz2 ? decisionReg_lz2_0 : decisionReg_lz1_0;
  wire [31:0] ordinary_1 = decisionReg_useLz2 ? decisionReg_lz2_1 : decisionReg_lz1_1;
  wire  anchoredForTile = isDecisionBlockZero ? decisionReg_anchored : tileAnchored;
  wire [3:0] headerBytesThisTile = anchoredForTile ? 4'hc : 4'h8;
  wire [63:0] _GEN_2510 = {{60'd0}, headerBytesThisTile};
  wire [63:0] _nextRecordAddress_T_1 = tileBase + _GEN_2510;
  wire [5:0] _chosenWords_T_1 = {{1'd0}, decisionReg_rate};
  wire [5:0] _chosenWords_T_3 = _chosenWords_T_1 + 6'h1;
  wire [5:0] chosenWords = decisionReg_rate == 5'h0 ? 6'h0 : _chosenWords_T_3;
  wire [63:0] _recordEnd_T = {{58'd0}, chosenWords};
  wire [65:0] _recordEnd_T_1 = {_recordEnd_T, 2'h0};
  wire [65:0] _GEN_2511 = {{2'd0}, addressReg};
  wire [65:0] recordEnd = _GEN_2511 + _recordEnd_T_1;
  wire [7:0] _descriptor_T = {{3'd0}, decisionReg_rate};
  wire [7:0] _descriptor_T_1 = decisionReg_useLz2 ? 8'h80 : 8'h0;
  wire [7:0] _descriptor_T_2 = _descriptor_T | _descriptor_T_1;
  wire [7:0] _descriptor_T_3 = decisionReg_anchored ? 8'h40 : 8'h0;
  wire [7:0] descriptor = _descriptor_T_2 | _descriptor_T_3;
  wire [7:0] completedHeaderBytes_0 = isDecisionBlockZero ? descriptor : tileHeaderBytes_0;
  wire  _completedHeaderBytes_1_T = decisionReg_block == 3'h1;
  wire [7:0] completedHeaderBytes_1 = _completedHeaderBytes_1_T ? descriptor : tileHeaderBytes_1;
  wire  _completedHeaderBytes_2_T = decisionReg_block == 3'h2;
  wire [7:0] completedHeaderBytes_2 = _completedHeaderBytes_2_T ? descriptor : tileHeaderBytes_2;
  wire  _completedHeaderBytes_3_T = decisionReg_block == 3'h3;
  wire [7:0] completedHeaderBytes_3 = _completedHeaderBytes_3_T ? descriptor : tileHeaderBytes_3;
  wire  _completedHeaderBytes_4_T = decisionReg_block == 3'h4;
  wire [7:0] completedHeaderBytes_4 = _completedHeaderBytes_4_T ? descriptor : tileHeaderBytes_4;
  wire  _completedHeaderBytes_5_T = decisionReg_block == 3'h5;
  wire [7:0] completedHeaderBytes_5 = _completedHeaderBytes_5_T ? descriptor : tileHeaderBytes_5;
  wire  _completedHeaderBytes_6_T = decisionReg_block == 3'h6;
  wire [7:0] completedHeaderBytes_6 = _completedHeaderBytes_6_T ? descriptor : tileHeaderBytes_6;
  wire  _completedHeaderBytes_7_T = decisionReg_block == 3'h7;
  wire [7:0] completedHeaderBytes_7 = _completedHeaderBytes_7_T ? descriptor : tileHeaderBytes_7;
  wire [31:0] completedHeader_lo = {completedHeaderBytes_3,completedHeaderBytes_2,completedHeaderBytes_1,
    completedHeaderBytes_0};
  wire [31:0] completedHeader_hi = {completedHeaderBytes_7,completedHeaderBytes_6,completedHeaderBytes_5,
    completedHeaderBytes_4};
  wire  _needsRecord_T = ~decisionReg_invalid;
  wire  _needsRecord_T_1 = decisionValid & ~decisionReg_invalid;
  wire  needsRecord = decisionValid & ~decisionReg_invalid & decisionReg_rate != 5'h0;
  wire  completesTile = decisionValid & _completedHeaderBytes_7_T;
  wire  _commitReady_T = ~decisionValid;
  wire  _commitReady_T_3 = ~needsRecord | io_block_ready;
  wire  _commitReady_T_6 = ~completesTile | io_tileHeader_ready;
  wire  _commitReady_T_7 = addressValid & (~needsRecord | io_block_ready) & _commitReady_T_6;
  wire  commitReady = ~decisionValid | decisionReg_invalid | _commitReady_T_7;
  wire  commitFire = decisionValid & commitReady;
  wire  decisionStageReady = _commitReady_T | commitReady;
  wire  choiceStageReady = ~choiceValid | decisionStageReady;
  wire  candidateStageReady = ~candidateValid | choiceStageReady;
  wire  metricsStageReady = ~metricsValid | candidateStageReady;
  wire  summaryTransfer = summaryValid & deltaValid & metricsStageReady;
  wire  summaryStageReady = ~summaryValid | summaryTransfer;
  wire  rateConsumeReady = firstRowOfBlock | summaryStageReady;
  wire  rateFire = rateValid & rateConsumeReady;
  wire  rateStageReady = ~rateValid | rateConsumeReady;
  wire  groupRateStageReady = ~groupRateValid | rateStageReady;
  wire  laneRateStageReady = ~laneRateValid | groupRateStageReady;
  wire  residualStageReady = ~residualValid | laneRateStageReady;
  wire  _anyQuantizerInvalid_WIRE_1 = quantizers_1_io_out_bits_invalid;
  wire  _anyQuantizerInvalid_WIRE_0 = quantizers_0_io_out_bits_invalid;
  wire  _anyQuantizerInvalid_WIRE_3 = quantizers_3_io_out_bits_invalid;
  wire  _anyQuantizerInvalid_WIRE_2 = quantizers_2_io_out_bits_invalid;
  wire  _anyQuantizerInvalid_WIRE_5 = quantizers_5_io_out_bits_invalid;
  wire  _anyQuantizerInvalid_WIRE_4 = quantizers_4_io_out_bits_invalid;
  wire  _anyQuantizerInvalid_WIRE_7 = quantizers_7_io_out_bits_invalid;
  wire  _anyQuantizerInvalid_WIRE_6 = quantizers_6_io_out_bits_invalid;
  wire [7:0] anyQuantizerInvalid_lo = {_anyQuantizerInvalid_WIRE_7,_anyQuantizerInvalid_WIRE_6,
    _anyQuantizerInvalid_WIRE_5,_anyQuantizerInvalid_WIRE_4,_anyQuantizerInvalid_WIRE_3,_anyQuantizerInvalid_WIRE_2,
    _anyQuantizerInvalid_WIRE_1,_anyQuantizerInvalid_WIRE_0};
  wire  _anyQuantizerInvalid_WIRE_9 = quantizers_9_io_out_bits_invalid;
  wire  _anyQuantizerInvalid_WIRE_8 = quantizers_8_io_out_bits_invalid;
  wire  _anyQuantizerInvalid_WIRE_11 = quantizers_11_io_out_bits_invalid;
  wire  _anyQuantizerInvalid_WIRE_10 = quantizers_10_io_out_bits_invalid;
  wire  _anyQuantizerInvalid_WIRE_13 = quantizers_13_io_out_bits_invalid;
  wire  _anyQuantizerInvalid_WIRE_12 = quantizers_12_io_out_bits_invalid;
  wire  _anyQuantizerInvalid_WIRE_15 = quantizers_15_io_out_bits_invalid;
  wire  _anyQuantizerInvalid_WIRE_14 = quantizers_14_io_out_bits_invalid;
  wire [15:0] _anyQuantizerInvalid_T = {_anyQuantizerInvalid_WIRE_15,_anyQuantizerInvalid_WIRE_14,
    _anyQuantizerInvalid_WIRE_13,_anyQuantizerInvalid_WIRE_12,_anyQuantizerInvalid_WIRE_11,_anyQuantizerInvalid_WIRE_10,
    _anyQuantizerInvalid_WIRE_9,_anyQuantizerInvalid_WIRE_8,anyQuantizerInvalid_lo};
  wire  anyQuantizerInvalid = |_anyQuantizerInvalid_T;
  wire [31:0] quantized_0 = quantizers_0_io_out_bits_q;
  wire [31:0] quantized_1 = quantizers_1_io_out_bits_q;
  wire [31:0] quantized_2 = quantizers_2_io_out_bits_q;
  wire [31:0] quantized_3 = quantizers_3_io_out_bits_q;
  wire [31:0] quantized_4 = quantizers_4_io_out_bits_q;
  wire [31:0] quantized_5 = quantizers_5_io_out_bits_q;
  wire [31:0] quantized_6 = quantizers_6_io_out_bits_q;
  wire [31:0] quantized_7 = quantizers_7_io_out_bits_q;
  wire [31:0] quantized_8 = quantizers_8_io_out_bits_q;
  wire [31:0] quantized_9 = quantizers_9_io_out_bits_q;
  wire [31:0] quantized_10 = quantizers_10_io_out_bits_q;
  wire [31:0] quantized_11 = quantizers_11_io_out_bits_q;
  wire [31:0] quantized_12 = quantizers_12_io_out_bits_q;
  wire [31:0] quantized_13 = quantizers_13_io_out_bits_q;
  wire [31:0] quantized_14 = quantizers_14_io_out_bits_q;
  wire [31:0] quantized_15 = quantizers_15_io_out_bits_q;
  wire [3:0] quantRow = quantizers_0_io_out_bits_tag[3:0];
  wire  quantLastFrameTile = quantizers_0_io_out_bits_tag[29];
  wire  quantizerFire = quantizers_0_io_out_valid & residualStageReady;
  wire  successfulQuantizerFire = quantizerFire & ~anyQuantizerInvalid;
  wire  quantizerValids_1 = quantizers_1_io_out_valid;
  wire  _T_53 = quantizers_1_io_out_bits_tag[29:0] == quantizers_0_io_out_bits_tag[29:0];
  wire  quantizerValids_2 = quantizers_2_io_out_valid;
  wire  _T_62 = quantizers_2_io_out_bits_tag[29:0] == quantizers_0_io_out_bits_tag[29:0];
  wire  quantizerValids_3 = quantizers_3_io_out_valid;
  wire  _T_71 = quantizers_3_io_out_bits_tag[29:0] == quantizers_0_io_out_bits_tag[29:0];
  wire  quantizerValids_4 = quantizers_4_io_out_valid;
  wire  _T_80 = quantizers_4_io_out_bits_tag[29:0] == quantizers_0_io_out_bits_tag[29:0];
  wire  quantizerValids_5 = quantizers_5_io_out_valid;
  wire  _T_89 = quantizers_5_io_out_bits_tag[29:0] == quantizers_0_io_out_bits_tag[29:0];
  wire  quantizerValids_6 = quantizers_6_io_out_valid;
  wire  _T_98 = quantizers_6_io_out_bits_tag[29:0] == quantizers_0_io_out_bits_tag[29:0];
  wire  quantizerValids_7 = quantizers_7_io_out_valid;
  wire  _T_107 = quantizers_7_io_out_bits_tag[29:0] == quantizers_0_io_out_bits_tag[29:0];
  wire  quantizerValids_8 = quantizers_8_io_out_valid;
  wire  _T_116 = quantizers_8_io_out_bits_tag[29:0] == quantizers_0_io_out_bits_tag[29:0];
  wire  quantizerValids_9 = quantizers_9_io_out_valid;
  wire  _T_125 = quantizers_9_io_out_bits_tag[29:0] == quantizers_0_io_out_bits_tag[29:0];
  wire  quantizerValids_10 = quantizers_10_io_out_valid;
  wire  _T_134 = quantizers_10_io_out_bits_tag[29:0] == quantizers_0_io_out_bits_tag[29:0];
  wire  quantizerValids_11 = quantizers_11_io_out_valid;
  wire  _T_143 = quantizers_11_io_out_bits_tag[29:0] == quantizers_0_io_out_bits_tag[29:0];
  wire  quantizerValids_12 = quantizers_12_io_out_valid;
  wire  _T_152 = quantizers_12_io_out_bits_tag[29:0] == quantizers_0_io_out_bits_tag[29:0];
  wire  quantizerValids_13 = quantizers_13_io_out_valid;
  wire  _T_161 = quantizers_13_io_out_bits_tag[29:0] == quantizers_0_io_out_bits_tag[29:0];
  wire  quantizerValids_14 = quantizers_14_io_out_valid;
  wire  _T_170 = quantizers_14_io_out_bits_tag[29:0] == quantizers_0_io_out_bits_tag[29:0];
  wire  quantizerValids_15 = quantizers_15_io_out_valid;
  wire  _T_179 = quantizers_15_io_out_bits_tag[29:0] == quantizers_0_io_out_bits_tag[29:0];
  wire  firstQRow = quantRow == 4'h0;
  wire [31:0] prior1 = firstQRow ? 32'h0 : previous1;
  wire [31:0] prior2 = firstQRow ? 32'h0 : previous2;
  wire [31:0] nextLz1_0 = quantizers_0_io_out_bits_q - prior1;
  wire [32:0] _nextLz2_0_T = {prior1, 1'h0};
  wire [32:0] _GEN_2512 = {{1'd0}, prior2};
  wire [32:0] _nextLz2_0_T_2 = _nextLz2_0_T - _GEN_2512;
  wire [32:0] _GEN_2513 = {{1'd0}, quantized_0};
  wire [32:0] _nextLz2_0_T_4 = _GEN_2513 - _nextLz2_0_T_2;
  wire [31:0] nextLz2_0 = _nextLz2_0_T_4[31:0];
  wire [31:0] nextLz1_1 = quantizers_1_io_out_bits_q - quantizers_0_io_out_bits_q;
  wire [32:0] _nextLz2_1_T = {quantizers_0_io_out_bits_q, 1'h0};
  wire [32:0] _GEN_2514 = {{1'd0}, prior1};
  wire [32:0] _nextLz2_1_T_2 = _nextLz2_1_T - _GEN_2514;
  wire [32:0] _GEN_2515 = {{1'd0}, quantized_1};
  wire [32:0] _nextLz2_1_T_4 = _GEN_2515 - _nextLz2_1_T_2;
  wire [31:0] nextLz2_1 = _nextLz2_1_T_4[31:0];
  wire [31:0] nextLz1_2 = quantizers_2_io_out_bits_q - quantizers_1_io_out_bits_q;
  wire [32:0] _nextLz2_2_T = {quantizers_1_io_out_bits_q, 1'h0};
  wire [32:0] _nextLz2_2_T_2 = _nextLz2_2_T - _GEN_2513;
  wire [32:0] _GEN_2517 = {{1'd0}, quantized_2};
  wire [32:0] _nextLz2_2_T_4 = _GEN_2517 - _nextLz2_2_T_2;
  wire [31:0] nextLz2_2 = _nextLz2_2_T_4[31:0];
  wire [31:0] nextLz1_3 = quantizers_3_io_out_bits_q - quantizers_2_io_out_bits_q;
  wire [32:0] _nextLz2_3_T = {quantizers_2_io_out_bits_q, 1'h0};
  wire [32:0] _nextLz2_3_T_2 = _nextLz2_3_T - _GEN_2515;
  wire [32:0] _GEN_2519 = {{1'd0}, quantized_3};
  wire [32:0] _nextLz2_3_T_4 = _GEN_2519 - _nextLz2_3_T_2;
  wire [31:0] nextLz2_3 = _nextLz2_3_T_4[31:0];
  wire [31:0] nextLz1_4 = quantizers_4_io_out_bits_q - quantizers_3_io_out_bits_q;
  wire [32:0] _nextLz2_4_T = {quantizers_3_io_out_bits_q, 1'h0};
  wire [32:0] _nextLz2_4_T_2 = _nextLz2_4_T - _GEN_2517;
  wire [32:0] _GEN_2521 = {{1'd0}, quantized_4};
  wire [32:0] _nextLz2_4_T_4 = _GEN_2521 - _nextLz2_4_T_2;
  wire [31:0] nextLz2_4 = _nextLz2_4_T_4[31:0];
  wire [31:0] nextLz1_5 = quantizers_5_io_out_bits_q - quantizers_4_io_out_bits_q;
  wire [32:0] _nextLz2_5_T = {quantizers_4_io_out_bits_q, 1'h0};
  wire [32:0] _nextLz2_5_T_2 = _nextLz2_5_T - _GEN_2519;
  wire [32:0] _GEN_2523 = {{1'd0}, quantized_5};
  wire [32:0] _nextLz2_5_T_4 = _GEN_2523 - _nextLz2_5_T_2;
  wire [31:0] nextLz2_5 = _nextLz2_5_T_4[31:0];
  wire [31:0] nextLz1_6 = quantizers_6_io_out_bits_q - quantizers_5_io_out_bits_q;
  wire [32:0] _nextLz2_6_T = {quantizers_5_io_out_bits_q, 1'h0};
  wire [32:0] _nextLz2_6_T_2 = _nextLz2_6_T - _GEN_2521;
  wire [32:0] _GEN_2525 = {{1'd0}, quantized_6};
  wire [32:0] _nextLz2_6_T_4 = _GEN_2525 - _nextLz2_6_T_2;
  wire [31:0] nextLz2_6 = _nextLz2_6_T_4[31:0];
  wire [31:0] nextLz1_7 = quantizers_7_io_out_bits_q - quantizers_6_io_out_bits_q;
  wire [32:0] _nextLz2_7_T = {quantizers_6_io_out_bits_q, 1'h0};
  wire [32:0] _nextLz2_7_T_2 = _nextLz2_7_T - _GEN_2523;
  wire [32:0] _GEN_2527 = {{1'd0}, quantized_7};
  wire [32:0] _nextLz2_7_T_4 = _GEN_2527 - _nextLz2_7_T_2;
  wire [31:0] nextLz2_7 = _nextLz2_7_T_4[31:0];
  wire [31:0] nextLz1_8 = quantizers_8_io_out_bits_q - quantizers_7_io_out_bits_q;
  wire [32:0] _nextLz2_8_T = {quantizers_7_io_out_bits_q, 1'h0};
  wire [32:0] _nextLz2_8_T_2 = _nextLz2_8_T - _GEN_2525;
  wire [32:0] _GEN_2529 = {{1'd0}, quantized_8};
  wire [32:0] _nextLz2_8_T_4 = _GEN_2529 - _nextLz2_8_T_2;
  wire [31:0] nextLz2_8 = _nextLz2_8_T_4[31:0];
  wire [31:0] nextLz1_9 = quantizers_9_io_out_bits_q - quantizers_8_io_out_bits_q;
  wire [32:0] _nextLz2_9_T = {quantizers_8_io_out_bits_q, 1'h0};
  wire [32:0] _nextLz2_9_T_2 = _nextLz2_9_T - _GEN_2527;
  wire [32:0] _GEN_2531 = {{1'd0}, quantized_9};
  wire [32:0] _nextLz2_9_T_4 = _GEN_2531 - _nextLz2_9_T_2;
  wire [31:0] nextLz2_9 = _nextLz2_9_T_4[31:0];
  wire [31:0] nextLz1_10 = quantizers_10_io_out_bits_q - quantizers_9_io_out_bits_q;
  wire [32:0] _nextLz2_10_T = {quantizers_9_io_out_bits_q, 1'h0};
  wire [32:0] _nextLz2_10_T_2 = _nextLz2_10_T - _GEN_2529;
  wire [32:0] _GEN_2533 = {{1'd0}, quantized_10};
  wire [32:0] _nextLz2_10_T_4 = _GEN_2533 - _nextLz2_10_T_2;
  wire [31:0] nextLz2_10 = _nextLz2_10_T_4[31:0];
  wire [31:0] nextLz1_11 = quantizers_11_io_out_bits_q - quantizers_10_io_out_bits_q;
  wire [32:0] _nextLz2_11_T = {quantizers_10_io_out_bits_q, 1'h0};
  wire [32:0] _nextLz2_11_T_2 = _nextLz2_11_T - _GEN_2531;
  wire [32:0] _GEN_2535 = {{1'd0}, quantized_11};
  wire [32:0] _nextLz2_11_T_4 = _GEN_2535 - _nextLz2_11_T_2;
  wire [31:0] nextLz2_11 = _nextLz2_11_T_4[31:0];
  wire [31:0] nextLz1_12 = quantizers_12_io_out_bits_q - quantizers_11_io_out_bits_q;
  wire [32:0] _nextLz2_12_T = {quantizers_11_io_out_bits_q, 1'h0};
  wire [32:0] _nextLz2_12_T_2 = _nextLz2_12_T - _GEN_2533;
  wire [32:0] _GEN_2537 = {{1'd0}, quantized_12};
  wire [32:0] _nextLz2_12_T_4 = _GEN_2537 - _nextLz2_12_T_2;
  wire [31:0] nextLz2_12 = _nextLz2_12_T_4[31:0];
  wire [31:0] nextLz1_13 = quantizers_13_io_out_bits_q - quantizers_12_io_out_bits_q;
  wire [32:0] _nextLz2_13_T = {quantizers_12_io_out_bits_q, 1'h0};
  wire [32:0] _nextLz2_13_T_2 = _nextLz2_13_T - _GEN_2535;
  wire [32:0] _GEN_2539 = {{1'd0}, quantized_13};
  wire [32:0] _nextLz2_13_T_4 = _GEN_2539 - _nextLz2_13_T_2;
  wire [31:0] nextLz2_13 = _nextLz2_13_T_4[31:0];
  wire [31:0] nextLz1_14 = quantizers_14_io_out_bits_q - quantizers_13_io_out_bits_q;
  wire [32:0] _nextLz2_14_T = {quantizers_13_io_out_bits_q, 1'h0};
  wire [32:0] _nextLz2_14_T_2 = _nextLz2_14_T - _GEN_2537;
  wire [32:0] _GEN_2541 = {{1'd0}, quantized_14};
  wire [32:0] _nextLz2_14_T_4 = _GEN_2541 - _nextLz2_14_T_2;
  wire [31:0] nextLz2_14 = _nextLz2_14_T_4[31:0];
  wire [31:0] nextLz1_15 = quantizers_15_io_out_bits_q - quantizers_14_io_out_bits_q;
  wire [32:0] _nextLz2_15_T = {quantizers_14_io_out_bits_q, 1'h0};
  wire [32:0] _nextLz2_15_T_2 = _nextLz2_15_T - _GEN_2539;
  wire [32:0] _GEN_2543 = {{1'd0}, quantized_15};
  wire [32:0] _nextLz2_15_T_4 = _GEN_2543 - _nextLz2_15_T_2;
  wire [31:0] nextLz2_15 = _nextLz2_15_T_4[31:0];
  wire  residualRowZero = residualReg_row == 4'h0;
  wire  _lz1LaneMagnitudes_T = residualReg_lz1_0 == 32'h80000000;
  wire [31:0] _lz1LaneMagnitudes_T_2 = ~residualReg_lz1_0;
  wire [31:0] _lz1LaneMagnitudes_T_4 = _lz1LaneMagnitudes_T_2 + 32'h1;
  wire [31:0] _lz1LaneMagnitudes_T_6 = residualReg_lz1_0[31] ? _lz1LaneMagnitudes_T_4 : residualReg_lz1_0;
  wire [31:0] lz1LaneMagnitudes_0 = _lz1LaneMagnitudes_T ? 32'h0 : _lz1LaneMagnitudes_T_6;
  wire  _lz1LaneMagnitudes_T_7 = residualReg_lz1_1 == 32'h80000000;
  wire [31:0] _lz1LaneMagnitudes_T_9 = ~residualReg_lz1_1;
  wire [31:0] _lz1LaneMagnitudes_T_11 = _lz1LaneMagnitudes_T_9 + 32'h1;
  wire [31:0] _lz1LaneMagnitudes_T_13 = residualReg_lz1_1[31] ? _lz1LaneMagnitudes_T_11 : residualReg_lz1_1;
  wire [31:0] lz1LaneMagnitudes_1 = _lz1LaneMagnitudes_T_7 ? 32'h0 : _lz1LaneMagnitudes_T_13;
  wire  _lz1LaneMagnitudes_T_14 = residualReg_lz1_2 == 32'h80000000;
  wire [31:0] _lz1LaneMagnitudes_T_16 = ~residualReg_lz1_2;
  wire [31:0] _lz1LaneMagnitudes_T_18 = _lz1LaneMagnitudes_T_16 + 32'h1;
  wire [31:0] _lz1LaneMagnitudes_T_20 = residualReg_lz1_2[31] ? _lz1LaneMagnitudes_T_18 : residualReg_lz1_2;
  wire [31:0] lz1LaneMagnitudes_2 = _lz1LaneMagnitudes_T_14 ? 32'h0 : _lz1LaneMagnitudes_T_20;
  wire  _lz1LaneMagnitudes_T_21 = residualReg_lz1_3 == 32'h80000000;
  wire [31:0] _lz1LaneMagnitudes_T_23 = ~residualReg_lz1_3;
  wire [31:0] _lz1LaneMagnitudes_T_25 = _lz1LaneMagnitudes_T_23 + 32'h1;
  wire [31:0] _lz1LaneMagnitudes_T_27 = residualReg_lz1_3[31] ? _lz1LaneMagnitudes_T_25 : residualReg_lz1_3;
  wire [31:0] lz1LaneMagnitudes_3 = _lz1LaneMagnitudes_T_21 ? 32'h0 : _lz1LaneMagnitudes_T_27;
  wire  _lz1LaneMagnitudes_T_28 = residualReg_lz1_4 == 32'h80000000;
  wire [31:0] _lz1LaneMagnitudes_T_30 = ~residualReg_lz1_4;
  wire [31:0] _lz1LaneMagnitudes_T_32 = _lz1LaneMagnitudes_T_30 + 32'h1;
  wire [31:0] _lz1LaneMagnitudes_T_34 = residualReg_lz1_4[31] ? _lz1LaneMagnitudes_T_32 : residualReg_lz1_4;
  wire [31:0] lz1LaneMagnitudes_4 = _lz1LaneMagnitudes_T_28 ? 32'h0 : _lz1LaneMagnitudes_T_34;
  wire  _lz1LaneMagnitudes_T_35 = residualReg_lz1_5 == 32'h80000000;
  wire [31:0] _lz1LaneMagnitudes_T_37 = ~residualReg_lz1_5;
  wire [31:0] _lz1LaneMagnitudes_T_39 = _lz1LaneMagnitudes_T_37 + 32'h1;
  wire [31:0] _lz1LaneMagnitudes_T_41 = residualReg_lz1_5[31] ? _lz1LaneMagnitudes_T_39 : residualReg_lz1_5;
  wire [31:0] lz1LaneMagnitudes_5 = _lz1LaneMagnitudes_T_35 ? 32'h0 : _lz1LaneMagnitudes_T_41;
  wire  _lz1LaneMagnitudes_T_42 = residualReg_lz1_6 == 32'h80000000;
  wire [31:0] _lz1LaneMagnitudes_T_44 = ~residualReg_lz1_6;
  wire [31:0] _lz1LaneMagnitudes_T_46 = _lz1LaneMagnitudes_T_44 + 32'h1;
  wire [31:0] _lz1LaneMagnitudes_T_48 = residualReg_lz1_6[31] ? _lz1LaneMagnitudes_T_46 : residualReg_lz1_6;
  wire [31:0] lz1LaneMagnitudes_6 = _lz1LaneMagnitudes_T_42 ? 32'h0 : _lz1LaneMagnitudes_T_48;
  wire  _lz1LaneMagnitudes_T_49 = residualReg_lz1_7 == 32'h80000000;
  wire [31:0] _lz1LaneMagnitudes_T_51 = ~residualReg_lz1_7;
  wire [31:0] _lz1LaneMagnitudes_T_53 = _lz1LaneMagnitudes_T_51 + 32'h1;
  wire [31:0] _lz1LaneMagnitudes_T_55 = residualReg_lz1_7[31] ? _lz1LaneMagnitudes_T_53 : residualReg_lz1_7;
  wire [31:0] lz1LaneMagnitudes_7 = _lz1LaneMagnitudes_T_49 ? 32'h0 : _lz1LaneMagnitudes_T_55;
  wire  _lz1LaneMagnitudes_T_56 = residualReg_lz1_8 == 32'h80000000;
  wire [31:0] _lz1LaneMagnitudes_T_58 = ~residualReg_lz1_8;
  wire [31:0] _lz1LaneMagnitudes_T_60 = _lz1LaneMagnitudes_T_58 + 32'h1;
  wire [31:0] _lz1LaneMagnitudes_T_62 = residualReg_lz1_8[31] ? _lz1LaneMagnitudes_T_60 : residualReg_lz1_8;
  wire [31:0] lz1LaneMagnitudes_8 = _lz1LaneMagnitudes_T_56 ? 32'h0 : _lz1LaneMagnitudes_T_62;
  wire  _lz1LaneMagnitudes_T_63 = residualReg_lz1_9 == 32'h80000000;
  wire [31:0] _lz1LaneMagnitudes_T_65 = ~residualReg_lz1_9;
  wire [31:0] _lz1LaneMagnitudes_T_67 = _lz1LaneMagnitudes_T_65 + 32'h1;
  wire [31:0] _lz1LaneMagnitudes_T_69 = residualReg_lz1_9[31] ? _lz1LaneMagnitudes_T_67 : residualReg_lz1_9;
  wire [31:0] lz1LaneMagnitudes_9 = _lz1LaneMagnitudes_T_63 ? 32'h0 : _lz1LaneMagnitudes_T_69;
  wire  _lz1LaneMagnitudes_T_70 = residualReg_lz1_10 == 32'h80000000;
  wire [31:0] _lz1LaneMagnitudes_T_72 = ~residualReg_lz1_10;
  wire [31:0] _lz1LaneMagnitudes_T_74 = _lz1LaneMagnitudes_T_72 + 32'h1;
  wire [31:0] _lz1LaneMagnitudes_T_76 = residualReg_lz1_10[31] ? _lz1LaneMagnitudes_T_74 : residualReg_lz1_10;
  wire [31:0] lz1LaneMagnitudes_10 = _lz1LaneMagnitudes_T_70 ? 32'h0 : _lz1LaneMagnitudes_T_76;
  wire  _lz1LaneMagnitudes_T_77 = residualReg_lz1_11 == 32'h80000000;
  wire [31:0] _lz1LaneMagnitudes_T_79 = ~residualReg_lz1_11;
  wire [31:0] _lz1LaneMagnitudes_T_81 = _lz1LaneMagnitudes_T_79 + 32'h1;
  wire [31:0] _lz1LaneMagnitudes_T_83 = residualReg_lz1_11[31] ? _lz1LaneMagnitudes_T_81 : residualReg_lz1_11;
  wire [31:0] lz1LaneMagnitudes_11 = _lz1LaneMagnitudes_T_77 ? 32'h0 : _lz1LaneMagnitudes_T_83;
  wire  _lz1LaneMagnitudes_T_84 = residualReg_lz1_12 == 32'h80000000;
  wire [31:0] _lz1LaneMagnitudes_T_86 = ~residualReg_lz1_12;
  wire [31:0] _lz1LaneMagnitudes_T_88 = _lz1LaneMagnitudes_T_86 + 32'h1;
  wire [31:0] _lz1LaneMagnitudes_T_90 = residualReg_lz1_12[31] ? _lz1LaneMagnitudes_T_88 : residualReg_lz1_12;
  wire [31:0] lz1LaneMagnitudes_12 = _lz1LaneMagnitudes_T_84 ? 32'h0 : _lz1LaneMagnitudes_T_90;
  wire  _lz1LaneMagnitudes_T_91 = residualReg_lz1_13 == 32'h80000000;
  wire [31:0] _lz1LaneMagnitudes_T_93 = ~residualReg_lz1_13;
  wire [31:0] _lz1LaneMagnitudes_T_95 = _lz1LaneMagnitudes_T_93 + 32'h1;
  wire [31:0] _lz1LaneMagnitudes_T_97 = residualReg_lz1_13[31] ? _lz1LaneMagnitudes_T_95 : residualReg_lz1_13;
  wire [31:0] lz1LaneMagnitudes_13 = _lz1LaneMagnitudes_T_91 ? 32'h0 : _lz1LaneMagnitudes_T_97;
  wire  _lz1LaneMagnitudes_T_98 = residualReg_lz1_14 == 32'h80000000;
  wire [31:0] _lz1LaneMagnitudes_T_100 = ~residualReg_lz1_14;
  wire [31:0] _lz1LaneMagnitudes_T_102 = _lz1LaneMagnitudes_T_100 + 32'h1;
  wire [31:0] _lz1LaneMagnitudes_T_104 = residualReg_lz1_14[31] ? _lz1LaneMagnitudes_T_102 : residualReg_lz1_14;
  wire [31:0] lz1LaneMagnitudes_14 = _lz1LaneMagnitudes_T_98 ? 32'h0 : _lz1LaneMagnitudes_T_104;
  wire  _lz1LaneMagnitudes_T_105 = residualReg_lz1_15 == 32'h80000000;
  wire [31:0] _lz1LaneMagnitudes_T_107 = ~residualReg_lz1_15;
  wire [31:0] _lz1LaneMagnitudes_T_109 = _lz1LaneMagnitudes_T_107 + 32'h1;
  wire [31:0] _lz1LaneMagnitudes_T_111 = residualReg_lz1_15[31] ? _lz1LaneMagnitudes_T_109 : residualReg_lz1_15;
  wire [31:0] lz1LaneMagnitudes_15 = _lz1LaneMagnitudes_T_105 ? 32'h0 : _lz1LaneMagnitudes_T_111;
  wire  _lz2LaneMagnitudes_T = residualReg_lz2_0 == 32'h80000000;
  wire [31:0] _lz2LaneMagnitudes_T_2 = ~residualReg_lz2_0;
  wire [31:0] _lz2LaneMagnitudes_T_4 = _lz2LaneMagnitudes_T_2 + 32'h1;
  wire [31:0] _lz2LaneMagnitudes_T_6 = residualReg_lz2_0[31] ? _lz2LaneMagnitudes_T_4 : residualReg_lz2_0;
  wire [31:0] lz2LaneMagnitudes_0 = _lz2LaneMagnitudes_T ? 32'h0 : _lz2LaneMagnitudes_T_6;
  wire  _lz2LaneMagnitudes_T_7 = residualReg_lz2_1 == 32'h80000000;
  wire [31:0] _lz2LaneMagnitudes_T_9 = ~residualReg_lz2_1;
  wire [31:0] _lz2LaneMagnitudes_T_11 = _lz2LaneMagnitudes_T_9 + 32'h1;
  wire [31:0] _lz2LaneMagnitudes_T_13 = residualReg_lz2_1[31] ? _lz2LaneMagnitudes_T_11 : residualReg_lz2_1;
  wire [31:0] lz2LaneMagnitudes_1 = _lz2LaneMagnitudes_T_7 ? 32'h0 : _lz2LaneMagnitudes_T_13;
  wire  _lz2LaneMagnitudes_T_14 = residualReg_lz2_2 == 32'h80000000;
  wire [31:0] _lz2LaneMagnitudes_T_16 = ~residualReg_lz2_2;
  wire [31:0] _lz2LaneMagnitudes_T_18 = _lz2LaneMagnitudes_T_16 + 32'h1;
  wire [31:0] _lz2LaneMagnitudes_T_20 = residualReg_lz2_2[31] ? _lz2LaneMagnitudes_T_18 : residualReg_lz2_2;
  wire [31:0] lz2LaneMagnitudes_2 = _lz2LaneMagnitudes_T_14 ? 32'h0 : _lz2LaneMagnitudes_T_20;
  wire  _lz2LaneMagnitudes_T_21 = residualReg_lz2_3 == 32'h80000000;
  wire [31:0] _lz2LaneMagnitudes_T_23 = ~residualReg_lz2_3;
  wire [31:0] _lz2LaneMagnitudes_T_25 = _lz2LaneMagnitudes_T_23 + 32'h1;
  wire [31:0] _lz2LaneMagnitudes_T_27 = residualReg_lz2_3[31] ? _lz2LaneMagnitudes_T_25 : residualReg_lz2_3;
  wire [31:0] lz2LaneMagnitudes_3 = _lz2LaneMagnitudes_T_21 ? 32'h0 : _lz2LaneMagnitudes_T_27;
  wire  _lz2LaneMagnitudes_T_28 = residualReg_lz2_4 == 32'h80000000;
  wire [31:0] _lz2LaneMagnitudes_T_30 = ~residualReg_lz2_4;
  wire [31:0] _lz2LaneMagnitudes_T_32 = _lz2LaneMagnitudes_T_30 + 32'h1;
  wire [31:0] _lz2LaneMagnitudes_T_34 = residualReg_lz2_4[31] ? _lz2LaneMagnitudes_T_32 : residualReg_lz2_4;
  wire [31:0] lz2LaneMagnitudes_4 = _lz2LaneMagnitudes_T_28 ? 32'h0 : _lz2LaneMagnitudes_T_34;
  wire  _lz2LaneMagnitudes_T_35 = residualReg_lz2_5 == 32'h80000000;
  wire [31:0] _lz2LaneMagnitudes_T_37 = ~residualReg_lz2_5;
  wire [31:0] _lz2LaneMagnitudes_T_39 = _lz2LaneMagnitudes_T_37 + 32'h1;
  wire [31:0] _lz2LaneMagnitudes_T_41 = residualReg_lz2_5[31] ? _lz2LaneMagnitudes_T_39 : residualReg_lz2_5;
  wire [31:0] lz2LaneMagnitudes_5 = _lz2LaneMagnitudes_T_35 ? 32'h0 : _lz2LaneMagnitudes_T_41;
  wire  _lz2LaneMagnitudes_T_42 = residualReg_lz2_6 == 32'h80000000;
  wire [31:0] _lz2LaneMagnitudes_T_44 = ~residualReg_lz2_6;
  wire [31:0] _lz2LaneMagnitudes_T_46 = _lz2LaneMagnitudes_T_44 + 32'h1;
  wire [31:0] _lz2LaneMagnitudes_T_48 = residualReg_lz2_6[31] ? _lz2LaneMagnitudes_T_46 : residualReg_lz2_6;
  wire [31:0] lz2LaneMagnitudes_6 = _lz2LaneMagnitudes_T_42 ? 32'h0 : _lz2LaneMagnitudes_T_48;
  wire  _lz2LaneMagnitudes_T_49 = residualReg_lz2_7 == 32'h80000000;
  wire [31:0] _lz2LaneMagnitudes_T_51 = ~residualReg_lz2_7;
  wire [31:0] _lz2LaneMagnitudes_T_53 = _lz2LaneMagnitudes_T_51 + 32'h1;
  wire [31:0] _lz2LaneMagnitudes_T_55 = residualReg_lz2_7[31] ? _lz2LaneMagnitudes_T_53 : residualReg_lz2_7;
  wire [31:0] lz2LaneMagnitudes_7 = _lz2LaneMagnitudes_T_49 ? 32'h0 : _lz2LaneMagnitudes_T_55;
  wire  _lz2LaneMagnitudes_T_56 = residualReg_lz2_8 == 32'h80000000;
  wire [31:0] _lz2LaneMagnitudes_T_58 = ~residualReg_lz2_8;
  wire [31:0] _lz2LaneMagnitudes_T_60 = _lz2LaneMagnitudes_T_58 + 32'h1;
  wire [31:0] _lz2LaneMagnitudes_T_62 = residualReg_lz2_8[31] ? _lz2LaneMagnitudes_T_60 : residualReg_lz2_8;
  wire [31:0] lz2LaneMagnitudes_8 = _lz2LaneMagnitudes_T_56 ? 32'h0 : _lz2LaneMagnitudes_T_62;
  wire  _lz2LaneMagnitudes_T_63 = residualReg_lz2_9 == 32'h80000000;
  wire [31:0] _lz2LaneMagnitudes_T_65 = ~residualReg_lz2_9;
  wire [31:0] _lz2LaneMagnitudes_T_67 = _lz2LaneMagnitudes_T_65 + 32'h1;
  wire [31:0] _lz2LaneMagnitudes_T_69 = residualReg_lz2_9[31] ? _lz2LaneMagnitudes_T_67 : residualReg_lz2_9;
  wire [31:0] lz2LaneMagnitudes_9 = _lz2LaneMagnitudes_T_63 ? 32'h0 : _lz2LaneMagnitudes_T_69;
  wire  _lz2LaneMagnitudes_T_70 = residualReg_lz2_10 == 32'h80000000;
  wire [31:0] _lz2LaneMagnitudes_T_72 = ~residualReg_lz2_10;
  wire [31:0] _lz2LaneMagnitudes_T_74 = _lz2LaneMagnitudes_T_72 + 32'h1;
  wire [31:0] _lz2LaneMagnitudes_T_76 = residualReg_lz2_10[31] ? _lz2LaneMagnitudes_T_74 : residualReg_lz2_10;
  wire [31:0] lz2LaneMagnitudes_10 = _lz2LaneMagnitudes_T_70 ? 32'h0 : _lz2LaneMagnitudes_T_76;
  wire  _lz2LaneMagnitudes_T_77 = residualReg_lz2_11 == 32'h80000000;
  wire [31:0] _lz2LaneMagnitudes_T_79 = ~residualReg_lz2_11;
  wire [31:0] _lz2LaneMagnitudes_T_81 = _lz2LaneMagnitudes_T_79 + 32'h1;
  wire [31:0] _lz2LaneMagnitudes_T_83 = residualReg_lz2_11[31] ? _lz2LaneMagnitudes_T_81 : residualReg_lz2_11;
  wire [31:0] lz2LaneMagnitudes_11 = _lz2LaneMagnitudes_T_77 ? 32'h0 : _lz2LaneMagnitudes_T_83;
  wire  _lz2LaneMagnitudes_T_84 = residualReg_lz2_12 == 32'h80000000;
  wire [31:0] _lz2LaneMagnitudes_T_86 = ~residualReg_lz2_12;
  wire [31:0] _lz2LaneMagnitudes_T_88 = _lz2LaneMagnitudes_T_86 + 32'h1;
  wire [31:0] _lz2LaneMagnitudes_T_90 = residualReg_lz2_12[31] ? _lz2LaneMagnitudes_T_88 : residualReg_lz2_12;
  wire [31:0] lz2LaneMagnitudes_12 = _lz2LaneMagnitudes_T_84 ? 32'h0 : _lz2LaneMagnitudes_T_90;
  wire  _lz2LaneMagnitudes_T_91 = residualReg_lz2_13 == 32'h80000000;
  wire [31:0] _lz2LaneMagnitudes_T_93 = ~residualReg_lz2_13;
  wire [31:0] _lz2LaneMagnitudes_T_95 = _lz2LaneMagnitudes_T_93 + 32'h1;
  wire [31:0] _lz2LaneMagnitudes_T_97 = residualReg_lz2_13[31] ? _lz2LaneMagnitudes_T_95 : residualReg_lz2_13;
  wire [31:0] lz2LaneMagnitudes_13 = _lz2LaneMagnitudes_T_91 ? 32'h0 : _lz2LaneMagnitudes_T_97;
  wire  _lz2LaneMagnitudes_T_98 = residualReg_lz2_14 == 32'h80000000;
  wire [31:0] _lz2LaneMagnitudes_T_100 = ~residualReg_lz2_14;
  wire [31:0] _lz2LaneMagnitudes_T_102 = _lz2LaneMagnitudes_T_100 + 32'h1;
  wire [31:0] _lz2LaneMagnitudes_T_104 = residualReg_lz2_14[31] ? _lz2LaneMagnitudes_T_102 : residualReg_lz2_14;
  wire [31:0] lz2LaneMagnitudes_14 = _lz2LaneMagnitudes_T_98 ? 32'h0 : _lz2LaneMagnitudes_T_104;
  wire  _lz2LaneMagnitudes_T_105 = residualReg_lz2_15 == 32'h80000000;
  wire [31:0] _lz2LaneMagnitudes_T_107 = ~residualReg_lz2_15;
  wire [31:0] _lz2LaneMagnitudes_T_109 = _lz2LaneMagnitudes_T_107 + 32'h1;
  wire [31:0] _lz2LaneMagnitudes_T_111 = residualReg_lz2_15[31] ? _lz2LaneMagnitudes_T_109 : residualReg_lz2_15;
  wire [31:0] lz2LaneMagnitudes_15 = _lz2LaneMagnitudes_T_105 ? 32'h0 : _lz2LaneMagnitudes_T_111;
  wire [31:0] lz1TailLaneMagnitudes_0 = residualRowZero ? 32'h0 : lz1LaneMagnitudes_0;
  wire [31:0] lz2TailLaneMagnitudes_0 = residualRowZero ? 32'h0 : lz2LaneMagnitudes_0;
  wire  _lz1TailLaneIntMin_0_T_3 = ~residualRowZero;
  wire  lz1TailLaneIntMin_0 = _lz1LaneMagnitudes_T & _lz1TailLaneIntMin_0_T_3;
  wire  lz2TailLaneIntMin_0 = _lz2LaneMagnitudes_T & _lz1TailLaneIntMin_0_T_3;
  wire [31:0] lz2TailLaneMagnitudes_1 = residualRowZero ? 32'h0 : lz2LaneMagnitudes_1;
  wire  lz2TailLaneIntMin_1 = _lz2LaneMagnitudes_T_7 & _lz1TailLaneIntMin_0_T_3;
  wire [31:0] _lz1GroupMagnitudes_T = lz1LaneMagnitudes_0 | lz1LaneMagnitudes_1;
  wire [31:0] _lz1GroupMagnitudes_T_1 = lz1LaneMagnitudes_2 | lz1LaneMagnitudes_3;
  wire [31:0] lz1GroupMagnitudes_0 = _lz1GroupMagnitudes_T | _lz1GroupMagnitudes_T_1;
  wire [31:0] _lz1GroupMagnitudes_T_3 = lz1LaneMagnitudes_4 | lz1LaneMagnitudes_5;
  wire [31:0] _lz1GroupMagnitudes_T_4 = lz1LaneMagnitudes_6 | lz1LaneMagnitudes_7;
  wire [31:0] lz1GroupMagnitudes_1 = _lz1GroupMagnitudes_T_3 | _lz1GroupMagnitudes_T_4;
  wire [31:0] _lz1GroupMagnitudes_T_6 = lz1LaneMagnitudes_8 | lz1LaneMagnitudes_9;
  wire [31:0] _lz1GroupMagnitudes_T_7 = lz1LaneMagnitudes_10 | lz1LaneMagnitudes_11;
  wire [31:0] lz1GroupMagnitudes_2 = _lz1GroupMagnitudes_T_6 | _lz1GroupMagnitudes_T_7;
  wire [31:0] _lz1GroupMagnitudes_T_9 = lz1LaneMagnitudes_12 | lz1LaneMagnitudes_13;
  wire [31:0] _lz1GroupMagnitudes_T_10 = lz1LaneMagnitudes_14 | lz1LaneMagnitudes_15;
  wire [31:0] lz1GroupMagnitudes_3 = _lz1GroupMagnitudes_T_9 | _lz1GroupMagnitudes_T_10;
  wire [31:0] _lz2GroupMagnitudes_T = lz2LaneMagnitudes_0 | lz2LaneMagnitudes_1;
  wire [31:0] _lz2GroupMagnitudes_T_1 = lz2LaneMagnitudes_2 | lz2LaneMagnitudes_3;
  wire [31:0] lz2GroupMagnitudes_0 = _lz2GroupMagnitudes_T | _lz2GroupMagnitudes_T_1;
  wire [31:0] _lz2GroupMagnitudes_T_3 = lz2LaneMagnitudes_4 | lz2LaneMagnitudes_5;
  wire [31:0] _lz2GroupMagnitudes_T_4 = lz2LaneMagnitudes_6 | lz2LaneMagnitudes_7;
  wire [31:0] lz2GroupMagnitudes_1 = _lz2GroupMagnitudes_T_3 | _lz2GroupMagnitudes_T_4;
  wire [31:0] _lz2GroupMagnitudes_T_6 = lz2LaneMagnitudes_8 | lz2LaneMagnitudes_9;
  wire [31:0] _lz2GroupMagnitudes_T_7 = lz2LaneMagnitudes_10 | lz2LaneMagnitudes_11;
  wire [31:0] lz2GroupMagnitudes_2 = _lz2GroupMagnitudes_T_6 | _lz2GroupMagnitudes_T_7;
  wire [31:0] _lz2GroupMagnitudes_T_9 = lz2LaneMagnitudes_12 | lz2LaneMagnitudes_13;
  wire [31:0] _lz2GroupMagnitudes_T_10 = lz2LaneMagnitudes_14 | lz2LaneMagnitudes_15;
  wire [31:0] lz2GroupMagnitudes_3 = _lz2GroupMagnitudes_T_9 | _lz2GroupMagnitudes_T_10;
  wire [31:0] _lz1TailGroupMagnitudes_T = lz1TailLaneMagnitudes_0 | lz1LaneMagnitudes_1;
  wire [31:0] lz1TailGroupMagnitudes_0 = _lz1TailGroupMagnitudes_T | _lz1GroupMagnitudes_T_1;
  wire [31:0] _lz2TailGroupMagnitudes_T = lz2TailLaneMagnitudes_0 | lz2TailLaneMagnitudes_1;
  wire [31:0] lz2TailGroupMagnitudes_0 = _lz2TailGroupMagnitudes_T | _lz2GroupMagnitudes_T_1;
  wire [3:0] _lz1GroupIntMin_T_4 = {_lz1LaneMagnitudes_T_21,_lz1LaneMagnitudes_T_14,_lz1LaneMagnitudes_T_7,
    _lz1LaneMagnitudes_T};
  wire  _lz1GroupIntMin_T_5 = |_lz1GroupIntMin_T_4;
  wire [3:0] _lz1GroupIntMin_T_10 = {_lz1LaneMagnitudes_T_49,_lz1LaneMagnitudes_T_42,_lz1LaneMagnitudes_T_35,
    _lz1LaneMagnitudes_T_28};
  wire  _lz1GroupIntMin_T_11 = |_lz1GroupIntMin_T_10;
  wire [3:0] _lz1GroupIntMin_T_16 = {_lz1LaneMagnitudes_T_77,_lz1LaneMagnitudes_T_70,_lz1LaneMagnitudes_T_63,
    _lz1LaneMagnitudes_T_56};
  wire  _lz1GroupIntMin_T_17 = |_lz1GroupIntMin_T_16;
  wire [3:0] _lz1GroupIntMin_T_22 = {_lz1LaneMagnitudes_T_105,_lz1LaneMagnitudes_T_98,_lz1LaneMagnitudes_T_91,
    _lz1LaneMagnitudes_T_84};
  wire  _lz1GroupIntMin_T_23 = |_lz1GroupIntMin_T_22;
  wire [3:0] lz1GroupIntMin = {_lz1GroupIntMin_T_23,_lz1GroupIntMin_T_17,_lz1GroupIntMin_T_11,_lz1GroupIntMin_T_5};
  wire [3:0] _lz2GroupIntMin_T_4 = {_lz2LaneMagnitudes_T_21,_lz2LaneMagnitudes_T_14,_lz2LaneMagnitudes_T_7,
    _lz2LaneMagnitudes_T};
  wire  _lz2GroupIntMin_T_5 = |_lz2GroupIntMin_T_4;
  wire [3:0] _lz2GroupIntMin_T_10 = {_lz2LaneMagnitudes_T_49,_lz2LaneMagnitudes_T_42,_lz2LaneMagnitudes_T_35,
    _lz2LaneMagnitudes_T_28};
  wire  _lz2GroupIntMin_T_11 = |_lz2GroupIntMin_T_10;
  wire [3:0] _lz2GroupIntMin_T_16 = {_lz2LaneMagnitudes_T_77,_lz2LaneMagnitudes_T_70,_lz2LaneMagnitudes_T_63,
    _lz2LaneMagnitudes_T_56};
  wire  _lz2GroupIntMin_T_17 = |_lz2GroupIntMin_T_16;
  wire [3:0] _lz2GroupIntMin_T_22 = {_lz2LaneMagnitudes_T_105,_lz2LaneMagnitudes_T_98,_lz2LaneMagnitudes_T_91,
    _lz2LaneMagnitudes_T_84};
  wire  _lz2GroupIntMin_T_23 = |_lz2GroupIntMin_T_22;
  wire [3:0] lz2GroupIntMin = {_lz2GroupIntMin_T_23,_lz2GroupIntMin_T_17,_lz2GroupIntMin_T_11,_lz2GroupIntMin_T_5};
  wire  _lz1TailGroupIntMin_T_2 = lz1TailLaneIntMin_0 | _lz1LaneMagnitudes_T_7 | _lz1LaneMagnitudes_T_14 |
    _lz1LaneMagnitudes_T_21;
  wire  _lz1TailGroupIntMin_T_5 = _lz1LaneMagnitudes_T_28 | _lz1LaneMagnitudes_T_35 | _lz1LaneMagnitudes_T_42 |
    _lz1LaneMagnitudes_T_49;
  wire  _lz1TailGroupIntMin_T_8 = _lz1LaneMagnitudes_T_56 | _lz1LaneMagnitudes_T_63 | _lz1LaneMagnitudes_T_70 |
    _lz1LaneMagnitudes_T_77;
  wire  _lz1TailGroupIntMin_T_11 = _lz1LaneMagnitudes_T_84 | _lz1LaneMagnitudes_T_91 | _lz1LaneMagnitudes_T_98 |
    _lz1LaneMagnitudes_T_105;
  wire [3:0] lz1TailGroupIntMin = {_lz1TailGroupIntMin_T_11,_lz1TailGroupIntMin_T_8,_lz1TailGroupIntMin_T_5,
    _lz1TailGroupIntMin_T_2};
  wire  _lz2TailGroupIntMin_T_2 = lz2TailLaneIntMin_0 | lz2TailLaneIntMin_1 | _lz2LaneMagnitudes_T_14 |
    _lz2LaneMagnitudes_T_21;
  wire  _lz2TailGroupIntMin_T_5 = _lz2LaneMagnitudes_T_28 | _lz2LaneMagnitudes_T_35 | _lz2LaneMagnitudes_T_42 |
    _lz2LaneMagnitudes_T_49;
  wire  _lz2TailGroupIntMin_T_8 = _lz2LaneMagnitudes_T_56 | _lz2LaneMagnitudes_T_63 | _lz2LaneMagnitudes_T_70 |
    _lz2LaneMagnitudes_T_77;
  wire  _lz2TailGroupIntMin_T_11 = _lz2LaneMagnitudes_T_84 | _lz2LaneMagnitudes_T_91 | _lz2LaneMagnitudes_T_98 |
    _lz2LaneMagnitudes_T_105;
  wire [3:0] lz2TailGroupIntMin = {_lz2TailGroupIntMin_T_11,_lz2TailGroupIntMin_T_8,_lz2TailGroupIntMin_T_5,
    _lz2TailGroupIntMin_T_2};
  wire [31:0] _combinedLz1Magnitude_T = laneRateReg_lz1GroupMagnitudes_0 | laneRateReg_lz1GroupMagnitudes_1;
  wire [31:0] _combinedLz1Magnitude_T_1 = laneRateReg_lz1GroupMagnitudes_2 | laneRateReg_lz1GroupMagnitudes_3;
  wire [31:0] combinedLz1Magnitude = _combinedLz1Magnitude_T | _combinedLz1Magnitude_T_1;
  wire [31:0] _combinedLz2Magnitude_T = laneRateReg_lz2GroupMagnitudes_0 | laneRateReg_lz2GroupMagnitudes_1;
  wire [31:0] _combinedLz2Magnitude_T_1 = laneRateReg_lz2GroupMagnitudes_2 | laneRateReg_lz2GroupMagnitudes_3;
  wire [31:0] combinedLz2Magnitude = _combinedLz2Magnitude_T | _combinedLz2Magnitude_T_1;
  wire [31:0] _combinedLz1TailMagnitude_T = laneRateReg_lz1TailGroupMagnitudes_0 | laneRateReg_lz1TailGroupMagnitudes_1;
  wire [31:0] _combinedLz1TailMagnitude_T_1 = laneRateReg_lz1TailGroupMagnitudes_2 |
    laneRateReg_lz1TailGroupMagnitudes_3;
  wire [31:0] combinedLz1TailMagnitude = _combinedLz1TailMagnitude_T | _combinedLz1TailMagnitude_T_1;
  wire [31:0] _combinedLz2TailMagnitude_T = laneRateReg_lz2TailGroupMagnitudes_0 | laneRateReg_lz2TailGroupMagnitudes_1;
  wire [31:0] _combinedLz2TailMagnitude_T_1 = laneRateReg_lz2TailGroupMagnitudes_2 |
    laneRateReg_lz2TailGroupMagnitudes_3;
  wire [31:0] combinedLz2TailMagnitude = _combinedLz2TailMagnitude_T | _combinedLz2TailMagnitude_T_1;
  wire [15:0] _GEN_2544 = {{8'd0}, groupRateReg_lz1Magnitude[15:8]};
  wire [15:0] _beatLz1Rate_rate_T_5 = _GEN_2544 & 16'hff;
  wire [15:0] _beatLz1Rate_rate_T_7 = {groupRateReg_lz1Magnitude[7:0], 8'h0};
  wire [15:0] _beatLz1Rate_rate_T_9 = _beatLz1Rate_rate_T_7 & 16'hff00;
  wire [15:0] _beatLz1Rate_rate_T_10 = _beatLz1Rate_rate_T_5 | _beatLz1Rate_rate_T_9;
  wire [15:0] _GEN_2545 = {{4'd0}, _beatLz1Rate_rate_T_10[15:4]};
  wire [15:0] _beatLz1Rate_rate_T_15 = _GEN_2545 & 16'hf0f;
  wire [15:0] _beatLz1Rate_rate_T_17 = {_beatLz1Rate_rate_T_10[11:0], 4'h0};
  wire [15:0] _beatLz1Rate_rate_T_19 = _beatLz1Rate_rate_T_17 & 16'hf0f0;
  wire [15:0] _beatLz1Rate_rate_T_20 = _beatLz1Rate_rate_T_15 | _beatLz1Rate_rate_T_19;
  wire [15:0] _GEN_2546 = {{2'd0}, _beatLz1Rate_rate_T_20[15:2]};
  wire [15:0] _beatLz1Rate_rate_T_25 = _GEN_2546 & 16'h3333;
  wire [15:0] _beatLz1Rate_rate_T_27 = {_beatLz1Rate_rate_T_20[13:0], 2'h0};
  wire [15:0] _beatLz1Rate_rate_T_29 = _beatLz1Rate_rate_T_27 & 16'hcccc;
  wire [15:0] _beatLz1Rate_rate_T_30 = _beatLz1Rate_rate_T_25 | _beatLz1Rate_rate_T_29;
  wire [15:0] _GEN_2547 = {{1'd0}, _beatLz1Rate_rate_T_30[15:1]};
  wire [15:0] _beatLz1Rate_rate_T_35 = _GEN_2547 & 16'h5555;
  wire [15:0] _beatLz1Rate_rate_T_37 = {_beatLz1Rate_rate_T_30[14:0], 1'h0};
  wire [15:0] _beatLz1Rate_rate_T_39 = _beatLz1Rate_rate_T_37 & 16'haaaa;
  wire [15:0] _beatLz1Rate_rate_T_40 = _beatLz1Rate_rate_T_35 | _beatLz1Rate_rate_T_39;
  wire [7:0] _GEN_2548 = {{4'd0}, groupRateReg_lz1Magnitude[23:20]};
  wire [7:0] _beatLz1Rate_rate_T_46 = _GEN_2548 & 8'hf;
  wire [7:0] _beatLz1Rate_rate_T_48 = {groupRateReg_lz1Magnitude[19:16], 4'h0};
  wire [7:0] _beatLz1Rate_rate_T_50 = _beatLz1Rate_rate_T_48 & 8'hf0;
  wire [7:0] _beatLz1Rate_rate_T_51 = _beatLz1Rate_rate_T_46 | _beatLz1Rate_rate_T_50;
  wire [7:0] _GEN_2549 = {{2'd0}, _beatLz1Rate_rate_T_51[7:2]};
  wire [7:0] _beatLz1Rate_rate_T_56 = _GEN_2549 & 8'h33;
  wire [7:0] _beatLz1Rate_rate_T_58 = {_beatLz1Rate_rate_T_51[5:0], 2'h0};
  wire [7:0] _beatLz1Rate_rate_T_60 = _beatLz1Rate_rate_T_58 & 8'hcc;
  wire [7:0] _beatLz1Rate_rate_T_61 = _beatLz1Rate_rate_T_56 | _beatLz1Rate_rate_T_60;
  wire [7:0] _GEN_2550 = {{1'd0}, _beatLz1Rate_rate_T_61[7:1]};
  wire [7:0] _beatLz1Rate_rate_T_66 = _GEN_2550 & 8'h55;
  wire [7:0] _beatLz1Rate_rate_T_68 = {_beatLz1Rate_rate_T_61[6:0], 1'h0};
  wire [7:0] _beatLz1Rate_rate_T_70 = _beatLz1Rate_rate_T_68 & 8'haa;
  wire [7:0] _beatLz1Rate_rate_T_71 = _beatLz1Rate_rate_T_66 | _beatLz1Rate_rate_T_70;
  wire [30:0] _beatLz1Rate_rate_T_92 = {_beatLz1Rate_rate_T_40,_beatLz1Rate_rate_T_71,groupRateReg_lz1Magnitude[24],
    groupRateReg_lz1Magnitude[25],groupRateReg_lz1Magnitude[26],groupRateReg_lz1Magnitude[27],groupRateReg_lz1Magnitude[
    28],groupRateReg_lz1Magnitude[29],groupRateReg_lz1Magnitude[30]};
  wire [4:0] _beatLz1Rate_rate_T_124 = _beatLz1Rate_rate_T_92[29] ? 5'h1d : 5'h1e;
  wire [4:0] _beatLz1Rate_rate_T_125 = _beatLz1Rate_rate_T_92[28] ? 5'h1c : _beatLz1Rate_rate_T_124;
  wire [4:0] _beatLz1Rate_rate_T_126 = _beatLz1Rate_rate_T_92[27] ? 5'h1b : _beatLz1Rate_rate_T_125;
  wire [4:0] _beatLz1Rate_rate_T_127 = _beatLz1Rate_rate_T_92[26] ? 5'h1a : _beatLz1Rate_rate_T_126;
  wire [4:0] _beatLz1Rate_rate_T_128 = _beatLz1Rate_rate_T_92[25] ? 5'h19 : _beatLz1Rate_rate_T_127;
  wire [4:0] _beatLz1Rate_rate_T_129 = _beatLz1Rate_rate_T_92[24] ? 5'h18 : _beatLz1Rate_rate_T_128;
  wire [4:0] _beatLz1Rate_rate_T_130 = _beatLz1Rate_rate_T_92[23] ? 5'h17 : _beatLz1Rate_rate_T_129;
  wire [4:0] _beatLz1Rate_rate_T_131 = _beatLz1Rate_rate_T_92[22] ? 5'h16 : _beatLz1Rate_rate_T_130;
  wire [4:0] _beatLz1Rate_rate_T_132 = _beatLz1Rate_rate_T_92[21] ? 5'h15 : _beatLz1Rate_rate_T_131;
  wire [4:0] _beatLz1Rate_rate_T_133 = _beatLz1Rate_rate_T_92[20] ? 5'h14 : _beatLz1Rate_rate_T_132;
  wire [4:0] _beatLz1Rate_rate_T_134 = _beatLz1Rate_rate_T_92[19] ? 5'h13 : _beatLz1Rate_rate_T_133;
  wire [4:0] _beatLz1Rate_rate_T_135 = _beatLz1Rate_rate_T_92[18] ? 5'h12 : _beatLz1Rate_rate_T_134;
  wire [4:0] _beatLz1Rate_rate_T_136 = _beatLz1Rate_rate_T_92[17] ? 5'h11 : _beatLz1Rate_rate_T_135;
  wire [4:0] _beatLz1Rate_rate_T_137 = _beatLz1Rate_rate_T_92[16] ? 5'h10 : _beatLz1Rate_rate_T_136;
  wire [4:0] _beatLz1Rate_rate_T_138 = _beatLz1Rate_rate_T_92[15] ? 5'hf : _beatLz1Rate_rate_T_137;
  wire [4:0] _beatLz1Rate_rate_T_139 = _beatLz1Rate_rate_T_92[14] ? 5'he : _beatLz1Rate_rate_T_138;
  wire [4:0] _beatLz1Rate_rate_T_140 = _beatLz1Rate_rate_T_92[13] ? 5'hd : _beatLz1Rate_rate_T_139;
  wire [4:0] _beatLz1Rate_rate_T_141 = _beatLz1Rate_rate_T_92[12] ? 5'hc : _beatLz1Rate_rate_T_140;
  wire [4:0] _beatLz1Rate_rate_T_142 = _beatLz1Rate_rate_T_92[11] ? 5'hb : _beatLz1Rate_rate_T_141;
  wire [4:0] _beatLz1Rate_rate_T_143 = _beatLz1Rate_rate_T_92[10] ? 5'ha : _beatLz1Rate_rate_T_142;
  wire [4:0] _beatLz1Rate_rate_T_144 = _beatLz1Rate_rate_T_92[9] ? 5'h9 : _beatLz1Rate_rate_T_143;
  wire [4:0] _beatLz1Rate_rate_T_145 = _beatLz1Rate_rate_T_92[8] ? 5'h8 : _beatLz1Rate_rate_T_144;
  wire [4:0] _beatLz1Rate_rate_T_146 = _beatLz1Rate_rate_T_92[7] ? 5'h7 : _beatLz1Rate_rate_T_145;
  wire [4:0] _beatLz1Rate_rate_T_147 = _beatLz1Rate_rate_T_92[6] ? 5'h6 : _beatLz1Rate_rate_T_146;
  wire [4:0] _beatLz1Rate_rate_T_148 = _beatLz1Rate_rate_T_92[5] ? 5'h5 : _beatLz1Rate_rate_T_147;
  wire [4:0] _beatLz1Rate_rate_T_149 = _beatLz1Rate_rate_T_92[4] ? 5'h4 : _beatLz1Rate_rate_T_148;
  wire [4:0] _beatLz1Rate_rate_T_150 = _beatLz1Rate_rate_T_92[3] ? 5'h3 : _beatLz1Rate_rate_T_149;
  wire [4:0] _beatLz1Rate_rate_T_151 = _beatLz1Rate_rate_T_92[2] ? 5'h2 : _beatLz1Rate_rate_T_150;
  wire [4:0] _beatLz1Rate_rate_T_152 = _beatLz1Rate_rate_T_92[1] ? 5'h1 : _beatLz1Rate_rate_T_151;
  wire [4:0] _beatLz1Rate_rate_T_153 = _beatLz1Rate_rate_T_92[0] ? 5'h0 : _beatLz1Rate_rate_T_152;
  wire [4:0] _beatLz1Rate_rate_T_155 = 5'h1f - _beatLz1Rate_rate_T_153;
  wire [15:0] _GEN_2551 = {{8'd0}, groupRateReg_lz2Magnitude[15:8]};
  wire [15:0] _beatLz2Rate_rate_T_5 = _GEN_2551 & 16'hff;
  wire [15:0] _beatLz2Rate_rate_T_7 = {groupRateReg_lz2Magnitude[7:0], 8'h0};
  wire [15:0] _beatLz2Rate_rate_T_9 = _beatLz2Rate_rate_T_7 & 16'hff00;
  wire [15:0] _beatLz2Rate_rate_T_10 = _beatLz2Rate_rate_T_5 | _beatLz2Rate_rate_T_9;
  wire [15:0] _GEN_2552 = {{4'd0}, _beatLz2Rate_rate_T_10[15:4]};
  wire [15:0] _beatLz2Rate_rate_T_15 = _GEN_2552 & 16'hf0f;
  wire [15:0] _beatLz2Rate_rate_T_17 = {_beatLz2Rate_rate_T_10[11:0], 4'h0};
  wire [15:0] _beatLz2Rate_rate_T_19 = _beatLz2Rate_rate_T_17 & 16'hf0f0;
  wire [15:0] _beatLz2Rate_rate_T_20 = _beatLz2Rate_rate_T_15 | _beatLz2Rate_rate_T_19;
  wire [15:0] _GEN_2553 = {{2'd0}, _beatLz2Rate_rate_T_20[15:2]};
  wire [15:0] _beatLz2Rate_rate_T_25 = _GEN_2553 & 16'h3333;
  wire [15:0] _beatLz2Rate_rate_T_27 = {_beatLz2Rate_rate_T_20[13:0], 2'h0};
  wire [15:0] _beatLz2Rate_rate_T_29 = _beatLz2Rate_rate_T_27 & 16'hcccc;
  wire [15:0] _beatLz2Rate_rate_T_30 = _beatLz2Rate_rate_T_25 | _beatLz2Rate_rate_T_29;
  wire [15:0] _GEN_2554 = {{1'd0}, _beatLz2Rate_rate_T_30[15:1]};
  wire [15:0] _beatLz2Rate_rate_T_35 = _GEN_2554 & 16'h5555;
  wire [15:0] _beatLz2Rate_rate_T_37 = {_beatLz2Rate_rate_T_30[14:0], 1'h0};
  wire [15:0] _beatLz2Rate_rate_T_39 = _beatLz2Rate_rate_T_37 & 16'haaaa;
  wire [15:0] _beatLz2Rate_rate_T_40 = _beatLz2Rate_rate_T_35 | _beatLz2Rate_rate_T_39;
  wire [7:0] _GEN_2555 = {{4'd0}, groupRateReg_lz2Magnitude[23:20]};
  wire [7:0] _beatLz2Rate_rate_T_46 = _GEN_2555 & 8'hf;
  wire [7:0] _beatLz2Rate_rate_T_48 = {groupRateReg_lz2Magnitude[19:16], 4'h0};
  wire [7:0] _beatLz2Rate_rate_T_50 = _beatLz2Rate_rate_T_48 & 8'hf0;
  wire [7:0] _beatLz2Rate_rate_T_51 = _beatLz2Rate_rate_T_46 | _beatLz2Rate_rate_T_50;
  wire [7:0] _GEN_2556 = {{2'd0}, _beatLz2Rate_rate_T_51[7:2]};
  wire [7:0] _beatLz2Rate_rate_T_56 = _GEN_2556 & 8'h33;
  wire [7:0] _beatLz2Rate_rate_T_58 = {_beatLz2Rate_rate_T_51[5:0], 2'h0};
  wire [7:0] _beatLz2Rate_rate_T_60 = _beatLz2Rate_rate_T_58 & 8'hcc;
  wire [7:0] _beatLz2Rate_rate_T_61 = _beatLz2Rate_rate_T_56 | _beatLz2Rate_rate_T_60;
  wire [7:0] _GEN_2557 = {{1'd0}, _beatLz2Rate_rate_T_61[7:1]};
  wire [7:0] _beatLz2Rate_rate_T_66 = _GEN_2557 & 8'h55;
  wire [7:0] _beatLz2Rate_rate_T_68 = {_beatLz2Rate_rate_T_61[6:0], 1'h0};
  wire [7:0] _beatLz2Rate_rate_T_70 = _beatLz2Rate_rate_T_68 & 8'haa;
  wire [7:0] _beatLz2Rate_rate_T_71 = _beatLz2Rate_rate_T_66 | _beatLz2Rate_rate_T_70;
  wire [30:0] _beatLz2Rate_rate_T_92 = {_beatLz2Rate_rate_T_40,_beatLz2Rate_rate_T_71,groupRateReg_lz2Magnitude[24],
    groupRateReg_lz2Magnitude[25],groupRateReg_lz2Magnitude[26],groupRateReg_lz2Magnitude[27],groupRateReg_lz2Magnitude[
    28],groupRateReg_lz2Magnitude[29],groupRateReg_lz2Magnitude[30]};
  wire [4:0] _beatLz2Rate_rate_T_124 = _beatLz2Rate_rate_T_92[29] ? 5'h1d : 5'h1e;
  wire [4:0] _beatLz2Rate_rate_T_125 = _beatLz2Rate_rate_T_92[28] ? 5'h1c : _beatLz2Rate_rate_T_124;
  wire [4:0] _beatLz2Rate_rate_T_126 = _beatLz2Rate_rate_T_92[27] ? 5'h1b : _beatLz2Rate_rate_T_125;
  wire [4:0] _beatLz2Rate_rate_T_127 = _beatLz2Rate_rate_T_92[26] ? 5'h1a : _beatLz2Rate_rate_T_126;
  wire [4:0] _beatLz2Rate_rate_T_128 = _beatLz2Rate_rate_T_92[25] ? 5'h19 : _beatLz2Rate_rate_T_127;
  wire [4:0] _beatLz2Rate_rate_T_129 = _beatLz2Rate_rate_T_92[24] ? 5'h18 : _beatLz2Rate_rate_T_128;
  wire [4:0] _beatLz2Rate_rate_T_130 = _beatLz2Rate_rate_T_92[23] ? 5'h17 : _beatLz2Rate_rate_T_129;
  wire [4:0] _beatLz2Rate_rate_T_131 = _beatLz2Rate_rate_T_92[22] ? 5'h16 : _beatLz2Rate_rate_T_130;
  wire [4:0] _beatLz2Rate_rate_T_132 = _beatLz2Rate_rate_T_92[21] ? 5'h15 : _beatLz2Rate_rate_T_131;
  wire [4:0] _beatLz2Rate_rate_T_133 = _beatLz2Rate_rate_T_92[20] ? 5'h14 : _beatLz2Rate_rate_T_132;
  wire [4:0] _beatLz2Rate_rate_T_134 = _beatLz2Rate_rate_T_92[19] ? 5'h13 : _beatLz2Rate_rate_T_133;
  wire [4:0] _beatLz2Rate_rate_T_135 = _beatLz2Rate_rate_T_92[18] ? 5'h12 : _beatLz2Rate_rate_T_134;
  wire [4:0] _beatLz2Rate_rate_T_136 = _beatLz2Rate_rate_T_92[17] ? 5'h11 : _beatLz2Rate_rate_T_135;
  wire [4:0] _beatLz2Rate_rate_T_137 = _beatLz2Rate_rate_T_92[16] ? 5'h10 : _beatLz2Rate_rate_T_136;
  wire [4:0] _beatLz2Rate_rate_T_138 = _beatLz2Rate_rate_T_92[15] ? 5'hf : _beatLz2Rate_rate_T_137;
  wire [4:0] _beatLz2Rate_rate_T_139 = _beatLz2Rate_rate_T_92[14] ? 5'he : _beatLz2Rate_rate_T_138;
  wire [4:0] _beatLz2Rate_rate_T_140 = _beatLz2Rate_rate_T_92[13] ? 5'hd : _beatLz2Rate_rate_T_139;
  wire [4:0] _beatLz2Rate_rate_T_141 = _beatLz2Rate_rate_T_92[12] ? 5'hc : _beatLz2Rate_rate_T_140;
  wire [4:0] _beatLz2Rate_rate_T_142 = _beatLz2Rate_rate_T_92[11] ? 5'hb : _beatLz2Rate_rate_T_141;
  wire [4:0] _beatLz2Rate_rate_T_143 = _beatLz2Rate_rate_T_92[10] ? 5'ha : _beatLz2Rate_rate_T_142;
  wire [4:0] _beatLz2Rate_rate_T_144 = _beatLz2Rate_rate_T_92[9] ? 5'h9 : _beatLz2Rate_rate_T_143;
  wire [4:0] _beatLz2Rate_rate_T_145 = _beatLz2Rate_rate_T_92[8] ? 5'h8 : _beatLz2Rate_rate_T_144;
  wire [4:0] _beatLz2Rate_rate_T_146 = _beatLz2Rate_rate_T_92[7] ? 5'h7 : _beatLz2Rate_rate_T_145;
  wire [4:0] _beatLz2Rate_rate_T_147 = _beatLz2Rate_rate_T_92[6] ? 5'h6 : _beatLz2Rate_rate_T_146;
  wire [4:0] _beatLz2Rate_rate_T_148 = _beatLz2Rate_rate_T_92[5] ? 5'h5 : _beatLz2Rate_rate_T_147;
  wire [4:0] _beatLz2Rate_rate_T_149 = _beatLz2Rate_rate_T_92[4] ? 5'h4 : _beatLz2Rate_rate_T_148;
  wire [4:0] _beatLz2Rate_rate_T_150 = _beatLz2Rate_rate_T_92[3] ? 5'h3 : _beatLz2Rate_rate_T_149;
  wire [4:0] _beatLz2Rate_rate_T_151 = _beatLz2Rate_rate_T_92[2] ? 5'h2 : _beatLz2Rate_rate_T_150;
  wire [4:0] _beatLz2Rate_rate_T_152 = _beatLz2Rate_rate_T_92[1] ? 5'h1 : _beatLz2Rate_rate_T_151;
  wire [4:0] _beatLz2Rate_rate_T_153 = _beatLz2Rate_rate_T_92[0] ? 5'h0 : _beatLz2Rate_rate_T_152;
  wire [4:0] _beatLz2Rate_rate_T_155 = 5'h1f - _beatLz2Rate_rate_T_153;
  wire [15:0] _GEN_2558 = {{8'd0}, groupRateReg_lz1TailMagnitude[15:8]};
  wire [15:0] _beatLz1TailRate_rate_T_5 = _GEN_2558 & 16'hff;
  wire [15:0] _beatLz1TailRate_rate_T_7 = {groupRateReg_lz1TailMagnitude[7:0], 8'h0};
  wire [15:0] _beatLz1TailRate_rate_T_9 = _beatLz1TailRate_rate_T_7 & 16'hff00;
  wire [15:0] _beatLz1TailRate_rate_T_10 = _beatLz1TailRate_rate_T_5 | _beatLz1TailRate_rate_T_9;
  wire [15:0] _GEN_2559 = {{4'd0}, _beatLz1TailRate_rate_T_10[15:4]};
  wire [15:0] _beatLz1TailRate_rate_T_15 = _GEN_2559 & 16'hf0f;
  wire [15:0] _beatLz1TailRate_rate_T_17 = {_beatLz1TailRate_rate_T_10[11:0], 4'h0};
  wire [15:0] _beatLz1TailRate_rate_T_19 = _beatLz1TailRate_rate_T_17 & 16'hf0f0;
  wire [15:0] _beatLz1TailRate_rate_T_20 = _beatLz1TailRate_rate_T_15 | _beatLz1TailRate_rate_T_19;
  wire [15:0] _GEN_2560 = {{2'd0}, _beatLz1TailRate_rate_T_20[15:2]};
  wire [15:0] _beatLz1TailRate_rate_T_25 = _GEN_2560 & 16'h3333;
  wire [15:0] _beatLz1TailRate_rate_T_27 = {_beatLz1TailRate_rate_T_20[13:0], 2'h0};
  wire [15:0] _beatLz1TailRate_rate_T_29 = _beatLz1TailRate_rate_T_27 & 16'hcccc;
  wire [15:0] _beatLz1TailRate_rate_T_30 = _beatLz1TailRate_rate_T_25 | _beatLz1TailRate_rate_T_29;
  wire [15:0] _GEN_2561 = {{1'd0}, _beatLz1TailRate_rate_T_30[15:1]};
  wire [15:0] _beatLz1TailRate_rate_T_35 = _GEN_2561 & 16'h5555;
  wire [15:0] _beatLz1TailRate_rate_T_37 = {_beatLz1TailRate_rate_T_30[14:0], 1'h0};
  wire [15:0] _beatLz1TailRate_rate_T_39 = _beatLz1TailRate_rate_T_37 & 16'haaaa;
  wire [15:0] _beatLz1TailRate_rate_T_40 = _beatLz1TailRate_rate_T_35 | _beatLz1TailRate_rate_T_39;
  wire [7:0] _GEN_2562 = {{4'd0}, groupRateReg_lz1TailMagnitude[23:20]};
  wire [7:0] _beatLz1TailRate_rate_T_46 = _GEN_2562 & 8'hf;
  wire [7:0] _beatLz1TailRate_rate_T_48 = {groupRateReg_lz1TailMagnitude[19:16], 4'h0};
  wire [7:0] _beatLz1TailRate_rate_T_50 = _beatLz1TailRate_rate_T_48 & 8'hf0;
  wire [7:0] _beatLz1TailRate_rate_T_51 = _beatLz1TailRate_rate_T_46 | _beatLz1TailRate_rate_T_50;
  wire [7:0] _GEN_2563 = {{2'd0}, _beatLz1TailRate_rate_T_51[7:2]};
  wire [7:0] _beatLz1TailRate_rate_T_56 = _GEN_2563 & 8'h33;
  wire [7:0] _beatLz1TailRate_rate_T_58 = {_beatLz1TailRate_rate_T_51[5:0], 2'h0};
  wire [7:0] _beatLz1TailRate_rate_T_60 = _beatLz1TailRate_rate_T_58 & 8'hcc;
  wire [7:0] _beatLz1TailRate_rate_T_61 = _beatLz1TailRate_rate_T_56 | _beatLz1TailRate_rate_T_60;
  wire [7:0] _GEN_2564 = {{1'd0}, _beatLz1TailRate_rate_T_61[7:1]};
  wire [7:0] _beatLz1TailRate_rate_T_66 = _GEN_2564 & 8'h55;
  wire [7:0] _beatLz1TailRate_rate_T_68 = {_beatLz1TailRate_rate_T_61[6:0], 1'h0};
  wire [7:0] _beatLz1TailRate_rate_T_70 = _beatLz1TailRate_rate_T_68 & 8'haa;
  wire [7:0] _beatLz1TailRate_rate_T_71 = _beatLz1TailRate_rate_T_66 | _beatLz1TailRate_rate_T_70;
  wire [30:0] _beatLz1TailRate_rate_T_92 = {_beatLz1TailRate_rate_T_40,_beatLz1TailRate_rate_T_71,
    groupRateReg_lz1TailMagnitude[24],groupRateReg_lz1TailMagnitude[25],groupRateReg_lz1TailMagnitude[26],
    groupRateReg_lz1TailMagnitude[27],groupRateReg_lz1TailMagnitude[28],groupRateReg_lz1TailMagnitude[29],
    groupRateReg_lz1TailMagnitude[30]};
  wire [4:0] _beatLz1TailRate_rate_T_124 = _beatLz1TailRate_rate_T_92[29] ? 5'h1d : 5'h1e;
  wire [4:0] _beatLz1TailRate_rate_T_125 = _beatLz1TailRate_rate_T_92[28] ? 5'h1c : _beatLz1TailRate_rate_T_124;
  wire [4:0] _beatLz1TailRate_rate_T_126 = _beatLz1TailRate_rate_T_92[27] ? 5'h1b : _beatLz1TailRate_rate_T_125;
  wire [4:0] _beatLz1TailRate_rate_T_127 = _beatLz1TailRate_rate_T_92[26] ? 5'h1a : _beatLz1TailRate_rate_T_126;
  wire [4:0] _beatLz1TailRate_rate_T_128 = _beatLz1TailRate_rate_T_92[25] ? 5'h19 : _beatLz1TailRate_rate_T_127;
  wire [4:0] _beatLz1TailRate_rate_T_129 = _beatLz1TailRate_rate_T_92[24] ? 5'h18 : _beatLz1TailRate_rate_T_128;
  wire [4:0] _beatLz1TailRate_rate_T_130 = _beatLz1TailRate_rate_T_92[23] ? 5'h17 : _beatLz1TailRate_rate_T_129;
  wire [4:0] _beatLz1TailRate_rate_T_131 = _beatLz1TailRate_rate_T_92[22] ? 5'h16 : _beatLz1TailRate_rate_T_130;
  wire [4:0] _beatLz1TailRate_rate_T_132 = _beatLz1TailRate_rate_T_92[21] ? 5'h15 : _beatLz1TailRate_rate_T_131;
  wire [4:0] _beatLz1TailRate_rate_T_133 = _beatLz1TailRate_rate_T_92[20] ? 5'h14 : _beatLz1TailRate_rate_T_132;
  wire [4:0] _beatLz1TailRate_rate_T_134 = _beatLz1TailRate_rate_T_92[19] ? 5'h13 : _beatLz1TailRate_rate_T_133;
  wire [4:0] _beatLz1TailRate_rate_T_135 = _beatLz1TailRate_rate_T_92[18] ? 5'h12 : _beatLz1TailRate_rate_T_134;
  wire [4:0] _beatLz1TailRate_rate_T_136 = _beatLz1TailRate_rate_T_92[17] ? 5'h11 : _beatLz1TailRate_rate_T_135;
  wire [4:0] _beatLz1TailRate_rate_T_137 = _beatLz1TailRate_rate_T_92[16] ? 5'h10 : _beatLz1TailRate_rate_T_136;
  wire [4:0] _beatLz1TailRate_rate_T_138 = _beatLz1TailRate_rate_T_92[15] ? 5'hf : _beatLz1TailRate_rate_T_137;
  wire [4:0] _beatLz1TailRate_rate_T_139 = _beatLz1TailRate_rate_T_92[14] ? 5'he : _beatLz1TailRate_rate_T_138;
  wire [4:0] _beatLz1TailRate_rate_T_140 = _beatLz1TailRate_rate_T_92[13] ? 5'hd : _beatLz1TailRate_rate_T_139;
  wire [4:0] _beatLz1TailRate_rate_T_141 = _beatLz1TailRate_rate_T_92[12] ? 5'hc : _beatLz1TailRate_rate_T_140;
  wire [4:0] _beatLz1TailRate_rate_T_142 = _beatLz1TailRate_rate_T_92[11] ? 5'hb : _beatLz1TailRate_rate_T_141;
  wire [4:0] _beatLz1TailRate_rate_T_143 = _beatLz1TailRate_rate_T_92[10] ? 5'ha : _beatLz1TailRate_rate_T_142;
  wire [4:0] _beatLz1TailRate_rate_T_144 = _beatLz1TailRate_rate_T_92[9] ? 5'h9 : _beatLz1TailRate_rate_T_143;
  wire [4:0] _beatLz1TailRate_rate_T_145 = _beatLz1TailRate_rate_T_92[8] ? 5'h8 : _beatLz1TailRate_rate_T_144;
  wire [4:0] _beatLz1TailRate_rate_T_146 = _beatLz1TailRate_rate_T_92[7] ? 5'h7 : _beatLz1TailRate_rate_T_145;
  wire [4:0] _beatLz1TailRate_rate_T_147 = _beatLz1TailRate_rate_T_92[6] ? 5'h6 : _beatLz1TailRate_rate_T_146;
  wire [4:0] _beatLz1TailRate_rate_T_148 = _beatLz1TailRate_rate_T_92[5] ? 5'h5 : _beatLz1TailRate_rate_T_147;
  wire [4:0] _beatLz1TailRate_rate_T_149 = _beatLz1TailRate_rate_T_92[4] ? 5'h4 : _beatLz1TailRate_rate_T_148;
  wire [4:0] _beatLz1TailRate_rate_T_150 = _beatLz1TailRate_rate_T_92[3] ? 5'h3 : _beatLz1TailRate_rate_T_149;
  wire [4:0] _beatLz1TailRate_rate_T_151 = _beatLz1TailRate_rate_T_92[2] ? 5'h2 : _beatLz1TailRate_rate_T_150;
  wire [4:0] _beatLz1TailRate_rate_T_152 = _beatLz1TailRate_rate_T_92[1] ? 5'h1 : _beatLz1TailRate_rate_T_151;
  wire [4:0] _beatLz1TailRate_rate_T_153 = _beatLz1TailRate_rate_T_92[0] ? 5'h0 : _beatLz1TailRate_rate_T_152;
  wire [4:0] _beatLz1TailRate_rate_T_155 = 5'h1f - _beatLz1TailRate_rate_T_153;
  wire [15:0] _GEN_2565 = {{8'd0}, groupRateReg_lz2TailMagnitude[15:8]};
  wire [15:0] _beatLz2TailRate_rate_T_5 = _GEN_2565 & 16'hff;
  wire [15:0] _beatLz2TailRate_rate_T_7 = {groupRateReg_lz2TailMagnitude[7:0], 8'h0};
  wire [15:0] _beatLz2TailRate_rate_T_9 = _beatLz2TailRate_rate_T_7 & 16'hff00;
  wire [15:0] _beatLz2TailRate_rate_T_10 = _beatLz2TailRate_rate_T_5 | _beatLz2TailRate_rate_T_9;
  wire [15:0] _GEN_2566 = {{4'd0}, _beatLz2TailRate_rate_T_10[15:4]};
  wire [15:0] _beatLz2TailRate_rate_T_15 = _GEN_2566 & 16'hf0f;
  wire [15:0] _beatLz2TailRate_rate_T_17 = {_beatLz2TailRate_rate_T_10[11:0], 4'h0};
  wire [15:0] _beatLz2TailRate_rate_T_19 = _beatLz2TailRate_rate_T_17 & 16'hf0f0;
  wire [15:0] _beatLz2TailRate_rate_T_20 = _beatLz2TailRate_rate_T_15 | _beatLz2TailRate_rate_T_19;
  wire [15:0] _GEN_2567 = {{2'd0}, _beatLz2TailRate_rate_T_20[15:2]};
  wire [15:0] _beatLz2TailRate_rate_T_25 = _GEN_2567 & 16'h3333;
  wire [15:0] _beatLz2TailRate_rate_T_27 = {_beatLz2TailRate_rate_T_20[13:0], 2'h0};
  wire [15:0] _beatLz2TailRate_rate_T_29 = _beatLz2TailRate_rate_T_27 & 16'hcccc;
  wire [15:0] _beatLz2TailRate_rate_T_30 = _beatLz2TailRate_rate_T_25 | _beatLz2TailRate_rate_T_29;
  wire [15:0] _GEN_2568 = {{1'd0}, _beatLz2TailRate_rate_T_30[15:1]};
  wire [15:0] _beatLz2TailRate_rate_T_35 = _GEN_2568 & 16'h5555;
  wire [15:0] _beatLz2TailRate_rate_T_37 = {_beatLz2TailRate_rate_T_30[14:0], 1'h0};
  wire [15:0] _beatLz2TailRate_rate_T_39 = _beatLz2TailRate_rate_T_37 & 16'haaaa;
  wire [15:0] _beatLz2TailRate_rate_T_40 = _beatLz2TailRate_rate_T_35 | _beatLz2TailRate_rate_T_39;
  wire [7:0] _GEN_2569 = {{4'd0}, groupRateReg_lz2TailMagnitude[23:20]};
  wire [7:0] _beatLz2TailRate_rate_T_46 = _GEN_2569 & 8'hf;
  wire [7:0] _beatLz2TailRate_rate_T_48 = {groupRateReg_lz2TailMagnitude[19:16], 4'h0};
  wire [7:0] _beatLz2TailRate_rate_T_50 = _beatLz2TailRate_rate_T_48 & 8'hf0;
  wire [7:0] _beatLz2TailRate_rate_T_51 = _beatLz2TailRate_rate_T_46 | _beatLz2TailRate_rate_T_50;
  wire [7:0] _GEN_2570 = {{2'd0}, _beatLz2TailRate_rate_T_51[7:2]};
  wire [7:0] _beatLz2TailRate_rate_T_56 = _GEN_2570 & 8'h33;
  wire [7:0] _beatLz2TailRate_rate_T_58 = {_beatLz2TailRate_rate_T_51[5:0], 2'h0};
  wire [7:0] _beatLz2TailRate_rate_T_60 = _beatLz2TailRate_rate_T_58 & 8'hcc;
  wire [7:0] _beatLz2TailRate_rate_T_61 = _beatLz2TailRate_rate_T_56 | _beatLz2TailRate_rate_T_60;
  wire [7:0] _GEN_2571 = {{1'd0}, _beatLz2TailRate_rate_T_61[7:1]};
  wire [7:0] _beatLz2TailRate_rate_T_66 = _GEN_2571 & 8'h55;
  wire [7:0] _beatLz2TailRate_rate_T_68 = {_beatLz2TailRate_rate_T_61[6:0], 1'h0};
  wire [7:0] _beatLz2TailRate_rate_T_70 = _beatLz2TailRate_rate_T_68 & 8'haa;
  wire [7:0] _beatLz2TailRate_rate_T_71 = _beatLz2TailRate_rate_T_66 | _beatLz2TailRate_rate_T_70;
  wire [30:0] _beatLz2TailRate_rate_T_92 = {_beatLz2TailRate_rate_T_40,_beatLz2TailRate_rate_T_71,
    groupRateReg_lz2TailMagnitude[24],groupRateReg_lz2TailMagnitude[25],groupRateReg_lz2TailMagnitude[26],
    groupRateReg_lz2TailMagnitude[27],groupRateReg_lz2TailMagnitude[28],groupRateReg_lz2TailMagnitude[29],
    groupRateReg_lz2TailMagnitude[30]};
  wire [4:0] _beatLz2TailRate_rate_T_124 = _beatLz2TailRate_rate_T_92[29] ? 5'h1d : 5'h1e;
  wire [4:0] _beatLz2TailRate_rate_T_125 = _beatLz2TailRate_rate_T_92[28] ? 5'h1c : _beatLz2TailRate_rate_T_124;
  wire [4:0] _beatLz2TailRate_rate_T_126 = _beatLz2TailRate_rate_T_92[27] ? 5'h1b : _beatLz2TailRate_rate_T_125;
  wire [4:0] _beatLz2TailRate_rate_T_127 = _beatLz2TailRate_rate_T_92[26] ? 5'h1a : _beatLz2TailRate_rate_T_126;
  wire [4:0] _beatLz2TailRate_rate_T_128 = _beatLz2TailRate_rate_T_92[25] ? 5'h19 : _beatLz2TailRate_rate_T_127;
  wire [4:0] _beatLz2TailRate_rate_T_129 = _beatLz2TailRate_rate_T_92[24] ? 5'h18 : _beatLz2TailRate_rate_T_128;
  wire [4:0] _beatLz2TailRate_rate_T_130 = _beatLz2TailRate_rate_T_92[23] ? 5'h17 : _beatLz2TailRate_rate_T_129;
  wire [4:0] _beatLz2TailRate_rate_T_131 = _beatLz2TailRate_rate_T_92[22] ? 5'h16 : _beatLz2TailRate_rate_T_130;
  wire [4:0] _beatLz2TailRate_rate_T_132 = _beatLz2TailRate_rate_T_92[21] ? 5'h15 : _beatLz2TailRate_rate_T_131;
  wire [4:0] _beatLz2TailRate_rate_T_133 = _beatLz2TailRate_rate_T_92[20] ? 5'h14 : _beatLz2TailRate_rate_T_132;
  wire [4:0] _beatLz2TailRate_rate_T_134 = _beatLz2TailRate_rate_T_92[19] ? 5'h13 : _beatLz2TailRate_rate_T_133;
  wire [4:0] _beatLz2TailRate_rate_T_135 = _beatLz2TailRate_rate_T_92[18] ? 5'h12 : _beatLz2TailRate_rate_T_134;
  wire [4:0] _beatLz2TailRate_rate_T_136 = _beatLz2TailRate_rate_T_92[17] ? 5'h11 : _beatLz2TailRate_rate_T_135;
  wire [4:0] _beatLz2TailRate_rate_T_137 = _beatLz2TailRate_rate_T_92[16] ? 5'h10 : _beatLz2TailRate_rate_T_136;
  wire [4:0] _beatLz2TailRate_rate_T_138 = _beatLz2TailRate_rate_T_92[15] ? 5'hf : _beatLz2TailRate_rate_T_137;
  wire [4:0] _beatLz2TailRate_rate_T_139 = _beatLz2TailRate_rate_T_92[14] ? 5'he : _beatLz2TailRate_rate_T_138;
  wire [4:0] _beatLz2TailRate_rate_T_140 = _beatLz2TailRate_rate_T_92[13] ? 5'hd : _beatLz2TailRate_rate_T_139;
  wire [4:0] _beatLz2TailRate_rate_T_141 = _beatLz2TailRate_rate_T_92[12] ? 5'hc : _beatLz2TailRate_rate_T_140;
  wire [4:0] _beatLz2TailRate_rate_T_142 = _beatLz2TailRate_rate_T_92[11] ? 5'hb : _beatLz2TailRate_rate_T_141;
  wire [4:0] _beatLz2TailRate_rate_T_143 = _beatLz2TailRate_rate_T_92[10] ? 5'ha : _beatLz2TailRate_rate_T_142;
  wire [4:0] _beatLz2TailRate_rate_T_144 = _beatLz2TailRate_rate_T_92[9] ? 5'h9 : _beatLz2TailRate_rate_T_143;
  wire [4:0] _beatLz2TailRate_rate_T_145 = _beatLz2TailRate_rate_T_92[8] ? 5'h8 : _beatLz2TailRate_rate_T_144;
  wire [4:0] _beatLz2TailRate_rate_T_146 = _beatLz2TailRate_rate_T_92[7] ? 5'h7 : _beatLz2TailRate_rate_T_145;
  wire [4:0] _beatLz2TailRate_rate_T_147 = _beatLz2TailRate_rate_T_92[6] ? 5'h6 : _beatLz2TailRate_rate_T_146;
  wire [4:0] _beatLz2TailRate_rate_T_148 = _beatLz2TailRate_rate_T_92[5] ? 5'h5 : _beatLz2TailRate_rate_T_147;
  wire [4:0] _beatLz2TailRate_rate_T_149 = _beatLz2TailRate_rate_T_92[4] ? 5'h4 : _beatLz2TailRate_rate_T_148;
  wire [4:0] _beatLz2TailRate_rate_T_150 = _beatLz2TailRate_rate_T_92[3] ? 5'h3 : _beatLz2TailRate_rate_T_149;
  wire [4:0] _beatLz2TailRate_rate_T_151 = _beatLz2TailRate_rate_T_92[2] ? 5'h2 : _beatLz2TailRate_rate_T_150;
  wire [4:0] _beatLz2TailRate_rate_T_152 = _beatLz2TailRate_rate_T_92[1] ? 5'h1 : _beatLz2TailRate_rate_T_151;
  wire [4:0] _beatLz2TailRate_rate_T_153 = _beatLz2TailRate_rate_T_92[0] ? 5'h0 : _beatLz2TailRate_rate_T_152;
  wire [4:0] _beatLz2TailRate_rate_T_155 = 5'h1f - _beatLz2TailRate_rate_T_153;
  wire [28:0] quantizers_0_io_in_bits_tag_lo = {io_in_bits_tile,io_in_bits_row};
  wire [1:0] quantizers_0_io_in_bits_tag_hi = {io_in_bits_realMask[0],io_in_bits_lastFrameTile};
  wire [1:0] quantizers_1_io_in_bits_tag_hi = {io_in_bits_realMask[1],io_in_bits_lastFrameTile};
  wire [1:0] quantizers_2_io_in_bits_tag_hi = {io_in_bits_realMask[2],io_in_bits_lastFrameTile};
  wire [1:0] quantizers_3_io_in_bits_tag_hi = {io_in_bits_realMask[3],io_in_bits_lastFrameTile};
  wire [1:0] quantizers_4_io_in_bits_tag_hi = {io_in_bits_realMask[4],io_in_bits_lastFrameTile};
  wire [1:0] quantizers_5_io_in_bits_tag_hi = {io_in_bits_realMask[5],io_in_bits_lastFrameTile};
  wire [1:0] quantizers_6_io_in_bits_tag_hi = {io_in_bits_realMask[6],io_in_bits_lastFrameTile};
  wire [1:0] quantizers_7_io_in_bits_tag_hi = {io_in_bits_realMask[7],io_in_bits_lastFrameTile};
  wire [1:0] quantizers_8_io_in_bits_tag_hi = {io_in_bits_realMask[8],io_in_bits_lastFrameTile};
  wire [1:0] quantizers_9_io_in_bits_tag_hi = {io_in_bits_realMask[9],io_in_bits_lastFrameTile};
  wire [1:0] quantizers_10_io_in_bits_tag_hi = {io_in_bits_realMask[10],io_in_bits_lastFrameTile};
  wire [1:0] quantizers_11_io_in_bits_tag_hi = {io_in_bits_realMask[11],io_in_bits_lastFrameTile};
  wire [1:0] quantizers_12_io_in_bits_tag_hi = {io_in_bits_realMask[12],io_in_bits_lastFrameTile};
  wire [1:0] quantizers_13_io_in_bits_tag_hi = {io_in_bits_realMask[13],io_in_bits_lastFrameTile};
  wire [1:0] quantizers_14_io_in_bits_tag_hi = {io_in_bits_realMask[14],io_in_bits_lastFrameTile};
  wire [1:0] quantizers_15_io_in_bits_tag_hi = {io_in_bits_realMask[15],io_in_bits_lastFrameTile};
  wire  _GEN_7 = commitFire ? 1'h0 : addressValid;
  wire  _GEN_11 = _needsRecord_T_1 & ~addressValid | _GEN_7;
  wire  _summaryValid_T = rateFire & rateRowInBlock;
  wire [31:0] _deltaReg_balancedAnchorValue_T_1 = summaryReg_q0 - summaryHalfDelta;
  wire  _GEN_541 = summaryValid | deltaValid;
  wire  _metricsValid_T = deltaValid & summaryValid;
  wire [31:0] _decisionReg_anchoredResidual1_T = choiceReg_balanced ? choiceReg_otherHalf : choiceReg_delta;
  wire [5:0] base = rateRowInBlock * 5'h10;
  wire [6:0] _T_193 = {{1'd0}, base};
  wire [31:0] _GEN_1202 = 4'h0 == _T_193[3:0] ? rateReg_lz1_0 : partialLz1_0;
  wire [31:0] _GEN_1203 = 4'h1 == _T_193[3:0] ? rateReg_lz1_0 : partialLz1_1;
  wire [31:0] _GEN_1204 = 4'h2 == _T_193[3:0] ? rateReg_lz1_0 : partialLz1_2;
  wire [31:0] _GEN_1205 = 4'h3 == _T_193[3:0] ? rateReg_lz1_0 : partialLz1_3;
  wire [31:0] _GEN_1206 = 4'h4 == _T_193[3:0] ? rateReg_lz1_0 : partialLz1_4;
  wire [31:0] _GEN_1207 = 4'h5 == _T_193[3:0] ? rateReg_lz1_0 : partialLz1_5;
  wire [31:0] _GEN_1208 = 4'h6 == _T_193[3:0] ? rateReg_lz1_0 : partialLz1_6;
  wire [31:0] _GEN_1209 = 4'h7 == _T_193[3:0] ? rateReg_lz1_0 : partialLz1_7;
  wire [31:0] _GEN_1210 = 4'h8 == _T_193[3:0] ? rateReg_lz1_0 : partialLz1_8;
  wire [31:0] _GEN_1211 = 4'h9 == _T_193[3:0] ? rateReg_lz1_0 : partialLz1_9;
  wire [31:0] _GEN_1212 = 4'ha == _T_193[3:0] ? rateReg_lz1_0 : partialLz1_10;
  wire [31:0] _GEN_1213 = 4'hb == _T_193[3:0] ? rateReg_lz1_0 : partialLz1_11;
  wire [31:0] _GEN_1214 = 4'hc == _T_193[3:0] ? rateReg_lz1_0 : partialLz1_12;
  wire [31:0] _GEN_1215 = 4'hd == _T_193[3:0] ? rateReg_lz1_0 : partialLz1_13;
  wire [31:0] _GEN_1216 = 4'he == _T_193[3:0] ? rateReg_lz1_0 : partialLz1_14;
  wire [31:0] _GEN_1217 = 4'hf == _T_193[3:0] ? rateReg_lz1_0 : partialLz1_15;
  wire [31:0] _GEN_1218 = 4'h0 == _T_193[3:0] ? rateReg_lz2_0 : partialLz2_0;
  wire [31:0] _GEN_1219 = 4'h1 == _T_193[3:0] ? rateReg_lz2_0 : partialLz2_1;
  wire [31:0] _GEN_1220 = 4'h2 == _T_193[3:0] ? rateReg_lz2_0 : partialLz2_2;
  wire [31:0] _GEN_1221 = 4'h3 == _T_193[3:0] ? rateReg_lz2_0 : partialLz2_3;
  wire [31:0] _GEN_1222 = 4'h4 == _T_193[3:0] ? rateReg_lz2_0 : partialLz2_4;
  wire [31:0] _GEN_1223 = 4'h5 == _T_193[3:0] ? rateReg_lz2_0 : partialLz2_5;
  wire [31:0] _GEN_1224 = 4'h6 == _T_193[3:0] ? rateReg_lz2_0 : partialLz2_6;
  wire [31:0] _GEN_1225 = 4'h7 == _T_193[3:0] ? rateReg_lz2_0 : partialLz2_7;
  wire [31:0] _GEN_1226 = 4'h8 == _T_193[3:0] ? rateReg_lz2_0 : partialLz2_8;
  wire [31:0] _GEN_1227 = 4'h9 == _T_193[3:0] ? rateReg_lz2_0 : partialLz2_9;
  wire [31:0] _GEN_1228 = 4'ha == _T_193[3:0] ? rateReg_lz2_0 : partialLz2_10;
  wire [31:0] _GEN_1229 = 4'hb == _T_193[3:0] ? rateReg_lz2_0 : partialLz2_11;
  wire [31:0] _GEN_1230 = 4'hc == _T_193[3:0] ? rateReg_lz2_0 : partialLz2_12;
  wire [31:0] _GEN_1231 = 4'hd == _T_193[3:0] ? rateReg_lz2_0 : partialLz2_13;
  wire [31:0] _GEN_1232 = 4'he == _T_193[3:0] ? rateReg_lz2_0 : partialLz2_14;
  wire [31:0] _GEN_1233 = 4'hf == _T_193[3:0] ? rateReg_lz2_0 : partialLz2_15;
  wire [5:0] _T_200 = base + 6'h1;
  wire [31:0] _GEN_1234 = 4'h0 == _T_200[3:0] ? rateReg_lz1_1 : _GEN_1202;
  wire [31:0] _GEN_1235 = 4'h1 == _T_200[3:0] ? rateReg_lz1_1 : _GEN_1203;
  wire [31:0] _GEN_1236 = 4'h2 == _T_200[3:0] ? rateReg_lz1_1 : _GEN_1204;
  wire [31:0] _GEN_1237 = 4'h3 == _T_200[3:0] ? rateReg_lz1_1 : _GEN_1205;
  wire [31:0] _GEN_1238 = 4'h4 == _T_200[3:0] ? rateReg_lz1_1 : _GEN_1206;
  wire [31:0] _GEN_1239 = 4'h5 == _T_200[3:0] ? rateReg_lz1_1 : _GEN_1207;
  wire [31:0] _GEN_1240 = 4'h6 == _T_200[3:0] ? rateReg_lz1_1 : _GEN_1208;
  wire [31:0] _GEN_1241 = 4'h7 == _T_200[3:0] ? rateReg_lz1_1 : _GEN_1209;
  wire [31:0] _GEN_1242 = 4'h8 == _T_200[3:0] ? rateReg_lz1_1 : _GEN_1210;
  wire [31:0] _GEN_1243 = 4'h9 == _T_200[3:0] ? rateReg_lz1_1 : _GEN_1211;
  wire [31:0] _GEN_1244 = 4'ha == _T_200[3:0] ? rateReg_lz1_1 : _GEN_1212;
  wire [31:0] _GEN_1245 = 4'hb == _T_200[3:0] ? rateReg_lz1_1 : _GEN_1213;
  wire [31:0] _GEN_1246 = 4'hc == _T_200[3:0] ? rateReg_lz1_1 : _GEN_1214;
  wire [31:0] _GEN_1247 = 4'hd == _T_200[3:0] ? rateReg_lz1_1 : _GEN_1215;
  wire [31:0] _GEN_1248 = 4'he == _T_200[3:0] ? rateReg_lz1_1 : _GEN_1216;
  wire [31:0] _GEN_1249 = 4'hf == _T_200[3:0] ? rateReg_lz1_1 : _GEN_1217;
  wire [31:0] _GEN_1250 = 4'h0 == _T_200[3:0] ? rateReg_lz2_1 : _GEN_1218;
  wire [31:0] _GEN_1251 = 4'h1 == _T_200[3:0] ? rateReg_lz2_1 : _GEN_1219;
  wire [31:0] _GEN_1252 = 4'h2 == _T_200[3:0] ? rateReg_lz2_1 : _GEN_1220;
  wire [31:0] _GEN_1253 = 4'h3 == _T_200[3:0] ? rateReg_lz2_1 : _GEN_1221;
  wire [31:0] _GEN_1254 = 4'h4 == _T_200[3:0] ? rateReg_lz2_1 : _GEN_1222;
  wire [31:0] _GEN_1255 = 4'h5 == _T_200[3:0] ? rateReg_lz2_1 : _GEN_1223;
  wire [31:0] _GEN_1256 = 4'h6 == _T_200[3:0] ? rateReg_lz2_1 : _GEN_1224;
  wire [31:0] _GEN_1257 = 4'h7 == _T_200[3:0] ? rateReg_lz2_1 : _GEN_1225;
  wire [31:0] _GEN_1258 = 4'h8 == _T_200[3:0] ? rateReg_lz2_1 : _GEN_1226;
  wire [31:0] _GEN_1259 = 4'h9 == _T_200[3:0] ? rateReg_lz2_1 : _GEN_1227;
  wire [31:0] _GEN_1260 = 4'ha == _T_200[3:0] ? rateReg_lz2_1 : _GEN_1228;
  wire [31:0] _GEN_1261 = 4'hb == _T_200[3:0] ? rateReg_lz2_1 : _GEN_1229;
  wire [31:0] _GEN_1262 = 4'hc == _T_200[3:0] ? rateReg_lz2_1 : _GEN_1230;
  wire [31:0] _GEN_1263 = 4'hd == _T_200[3:0] ? rateReg_lz2_1 : _GEN_1231;
  wire [31:0] _GEN_1264 = 4'he == _T_200[3:0] ? rateReg_lz2_1 : _GEN_1232;
  wire [31:0] _GEN_1265 = 4'hf == _T_200[3:0] ? rateReg_lz2_1 : _GEN_1233;
  wire [5:0] _T_206 = base + 6'h2;
  wire [31:0] _GEN_1266 = 4'h0 == _T_206[3:0] ? rateReg_lz1_2 : _GEN_1234;
  wire [31:0] _GEN_1267 = 4'h1 == _T_206[3:0] ? rateReg_lz1_2 : _GEN_1235;
  wire [31:0] _GEN_1268 = 4'h2 == _T_206[3:0] ? rateReg_lz1_2 : _GEN_1236;
  wire [31:0] _GEN_1269 = 4'h3 == _T_206[3:0] ? rateReg_lz1_2 : _GEN_1237;
  wire [31:0] _GEN_1270 = 4'h4 == _T_206[3:0] ? rateReg_lz1_2 : _GEN_1238;
  wire [31:0] _GEN_1271 = 4'h5 == _T_206[3:0] ? rateReg_lz1_2 : _GEN_1239;
  wire [31:0] _GEN_1272 = 4'h6 == _T_206[3:0] ? rateReg_lz1_2 : _GEN_1240;
  wire [31:0] _GEN_1273 = 4'h7 == _T_206[3:0] ? rateReg_lz1_2 : _GEN_1241;
  wire [31:0] _GEN_1274 = 4'h8 == _T_206[3:0] ? rateReg_lz1_2 : _GEN_1242;
  wire [31:0] _GEN_1275 = 4'h9 == _T_206[3:0] ? rateReg_lz1_2 : _GEN_1243;
  wire [31:0] _GEN_1276 = 4'ha == _T_206[3:0] ? rateReg_lz1_2 : _GEN_1244;
  wire [31:0] _GEN_1277 = 4'hb == _T_206[3:0] ? rateReg_lz1_2 : _GEN_1245;
  wire [31:0] _GEN_1278 = 4'hc == _T_206[3:0] ? rateReg_lz1_2 : _GEN_1246;
  wire [31:0] _GEN_1279 = 4'hd == _T_206[3:0] ? rateReg_lz1_2 : _GEN_1247;
  wire [31:0] _GEN_1280 = 4'he == _T_206[3:0] ? rateReg_lz1_2 : _GEN_1248;
  wire [31:0] _GEN_1281 = 4'hf == _T_206[3:0] ? rateReg_lz1_2 : _GEN_1249;
  wire [31:0] _GEN_1282 = 4'h0 == _T_206[3:0] ? rateReg_lz2_2 : _GEN_1250;
  wire [31:0] _GEN_1283 = 4'h1 == _T_206[3:0] ? rateReg_lz2_2 : _GEN_1251;
  wire [31:0] _GEN_1284 = 4'h2 == _T_206[3:0] ? rateReg_lz2_2 : _GEN_1252;
  wire [31:0] _GEN_1285 = 4'h3 == _T_206[3:0] ? rateReg_lz2_2 : _GEN_1253;
  wire [31:0] _GEN_1286 = 4'h4 == _T_206[3:0] ? rateReg_lz2_2 : _GEN_1254;
  wire [31:0] _GEN_1287 = 4'h5 == _T_206[3:0] ? rateReg_lz2_2 : _GEN_1255;
  wire [31:0] _GEN_1288 = 4'h6 == _T_206[3:0] ? rateReg_lz2_2 : _GEN_1256;
  wire [31:0] _GEN_1289 = 4'h7 == _T_206[3:0] ? rateReg_lz2_2 : _GEN_1257;
  wire [31:0] _GEN_1290 = 4'h8 == _T_206[3:0] ? rateReg_lz2_2 : _GEN_1258;
  wire [31:0] _GEN_1291 = 4'h9 == _T_206[3:0] ? rateReg_lz2_2 : _GEN_1259;
  wire [31:0] _GEN_1292 = 4'ha == _T_206[3:0] ? rateReg_lz2_2 : _GEN_1260;
  wire [31:0] _GEN_1293 = 4'hb == _T_206[3:0] ? rateReg_lz2_2 : _GEN_1261;
  wire [31:0] _GEN_1294 = 4'hc == _T_206[3:0] ? rateReg_lz2_2 : _GEN_1262;
  wire [31:0] _GEN_1295 = 4'hd == _T_206[3:0] ? rateReg_lz2_2 : _GEN_1263;
  wire [31:0] _GEN_1296 = 4'he == _T_206[3:0] ? rateReg_lz2_2 : _GEN_1264;
  wire [31:0] _GEN_1297 = 4'hf == _T_206[3:0] ? rateReg_lz2_2 : _GEN_1265;
  wire [5:0] _T_212 = base + 6'h3;
  wire [31:0] _GEN_1298 = 4'h0 == _T_212[3:0] ? rateReg_lz1_3 : _GEN_1266;
  wire [31:0] _GEN_1299 = 4'h1 == _T_212[3:0] ? rateReg_lz1_3 : _GEN_1267;
  wire [31:0] _GEN_1300 = 4'h2 == _T_212[3:0] ? rateReg_lz1_3 : _GEN_1268;
  wire [31:0] _GEN_1301 = 4'h3 == _T_212[3:0] ? rateReg_lz1_3 : _GEN_1269;
  wire [31:0] _GEN_1302 = 4'h4 == _T_212[3:0] ? rateReg_lz1_3 : _GEN_1270;
  wire [31:0] _GEN_1303 = 4'h5 == _T_212[3:0] ? rateReg_lz1_3 : _GEN_1271;
  wire [31:0] _GEN_1304 = 4'h6 == _T_212[3:0] ? rateReg_lz1_3 : _GEN_1272;
  wire [31:0] _GEN_1305 = 4'h7 == _T_212[3:0] ? rateReg_lz1_3 : _GEN_1273;
  wire [31:0] _GEN_1306 = 4'h8 == _T_212[3:0] ? rateReg_lz1_3 : _GEN_1274;
  wire [31:0] _GEN_1307 = 4'h9 == _T_212[3:0] ? rateReg_lz1_3 : _GEN_1275;
  wire [31:0] _GEN_1308 = 4'ha == _T_212[3:0] ? rateReg_lz1_3 : _GEN_1276;
  wire [31:0] _GEN_1309 = 4'hb == _T_212[3:0] ? rateReg_lz1_3 : _GEN_1277;
  wire [31:0] _GEN_1310 = 4'hc == _T_212[3:0] ? rateReg_lz1_3 : _GEN_1278;
  wire [31:0] _GEN_1311 = 4'hd == _T_212[3:0] ? rateReg_lz1_3 : _GEN_1279;
  wire [31:0] _GEN_1312 = 4'he == _T_212[3:0] ? rateReg_lz1_3 : _GEN_1280;
  wire [31:0] _GEN_1313 = 4'hf == _T_212[3:0] ? rateReg_lz1_3 : _GEN_1281;
  wire [31:0] _GEN_1314 = 4'h0 == _T_212[3:0] ? rateReg_lz2_3 : _GEN_1282;
  wire [31:0] _GEN_1315 = 4'h1 == _T_212[3:0] ? rateReg_lz2_3 : _GEN_1283;
  wire [31:0] _GEN_1316 = 4'h2 == _T_212[3:0] ? rateReg_lz2_3 : _GEN_1284;
  wire [31:0] _GEN_1317 = 4'h3 == _T_212[3:0] ? rateReg_lz2_3 : _GEN_1285;
  wire [31:0] _GEN_1318 = 4'h4 == _T_212[3:0] ? rateReg_lz2_3 : _GEN_1286;
  wire [31:0] _GEN_1319 = 4'h5 == _T_212[3:0] ? rateReg_lz2_3 : _GEN_1287;
  wire [31:0] _GEN_1320 = 4'h6 == _T_212[3:0] ? rateReg_lz2_3 : _GEN_1288;
  wire [31:0] _GEN_1321 = 4'h7 == _T_212[3:0] ? rateReg_lz2_3 : _GEN_1289;
  wire [31:0] _GEN_1322 = 4'h8 == _T_212[3:0] ? rateReg_lz2_3 : _GEN_1290;
  wire [31:0] _GEN_1323 = 4'h9 == _T_212[3:0] ? rateReg_lz2_3 : _GEN_1291;
  wire [31:0] _GEN_1324 = 4'ha == _T_212[3:0] ? rateReg_lz2_3 : _GEN_1292;
  wire [31:0] _GEN_1325 = 4'hb == _T_212[3:0] ? rateReg_lz2_3 : _GEN_1293;
  wire [31:0] _GEN_1326 = 4'hc == _T_212[3:0] ? rateReg_lz2_3 : _GEN_1294;
  wire [31:0] _GEN_1327 = 4'hd == _T_212[3:0] ? rateReg_lz2_3 : _GEN_1295;
  wire [31:0] _GEN_1328 = 4'he == _T_212[3:0] ? rateReg_lz2_3 : _GEN_1296;
  wire [31:0] _GEN_1329 = 4'hf == _T_212[3:0] ? rateReg_lz2_3 : _GEN_1297;
  wire [5:0] _T_218 = base + 6'h4;
  wire [31:0] _GEN_1330 = 4'h0 == _T_218[3:0] ? rateReg_lz1_4 : _GEN_1298;
  wire [31:0] _GEN_1331 = 4'h1 == _T_218[3:0] ? rateReg_lz1_4 : _GEN_1299;
  wire [31:0] _GEN_1332 = 4'h2 == _T_218[3:0] ? rateReg_lz1_4 : _GEN_1300;
  wire [31:0] _GEN_1333 = 4'h3 == _T_218[3:0] ? rateReg_lz1_4 : _GEN_1301;
  wire [31:0] _GEN_1334 = 4'h4 == _T_218[3:0] ? rateReg_lz1_4 : _GEN_1302;
  wire [31:0] _GEN_1335 = 4'h5 == _T_218[3:0] ? rateReg_lz1_4 : _GEN_1303;
  wire [31:0] _GEN_1336 = 4'h6 == _T_218[3:0] ? rateReg_lz1_4 : _GEN_1304;
  wire [31:0] _GEN_1337 = 4'h7 == _T_218[3:0] ? rateReg_lz1_4 : _GEN_1305;
  wire [31:0] _GEN_1338 = 4'h8 == _T_218[3:0] ? rateReg_lz1_4 : _GEN_1306;
  wire [31:0] _GEN_1339 = 4'h9 == _T_218[3:0] ? rateReg_lz1_4 : _GEN_1307;
  wire [31:0] _GEN_1340 = 4'ha == _T_218[3:0] ? rateReg_lz1_4 : _GEN_1308;
  wire [31:0] _GEN_1341 = 4'hb == _T_218[3:0] ? rateReg_lz1_4 : _GEN_1309;
  wire [31:0] _GEN_1342 = 4'hc == _T_218[3:0] ? rateReg_lz1_4 : _GEN_1310;
  wire [31:0] _GEN_1343 = 4'hd == _T_218[3:0] ? rateReg_lz1_4 : _GEN_1311;
  wire [31:0] _GEN_1344 = 4'he == _T_218[3:0] ? rateReg_lz1_4 : _GEN_1312;
  wire [31:0] _GEN_1345 = 4'hf == _T_218[3:0] ? rateReg_lz1_4 : _GEN_1313;
  wire [31:0] _GEN_1346 = 4'h0 == _T_218[3:0] ? rateReg_lz2_4 : _GEN_1314;
  wire [31:0] _GEN_1347 = 4'h1 == _T_218[3:0] ? rateReg_lz2_4 : _GEN_1315;
  wire [31:0] _GEN_1348 = 4'h2 == _T_218[3:0] ? rateReg_lz2_4 : _GEN_1316;
  wire [31:0] _GEN_1349 = 4'h3 == _T_218[3:0] ? rateReg_lz2_4 : _GEN_1317;
  wire [31:0] _GEN_1350 = 4'h4 == _T_218[3:0] ? rateReg_lz2_4 : _GEN_1318;
  wire [31:0] _GEN_1351 = 4'h5 == _T_218[3:0] ? rateReg_lz2_4 : _GEN_1319;
  wire [31:0] _GEN_1352 = 4'h6 == _T_218[3:0] ? rateReg_lz2_4 : _GEN_1320;
  wire [31:0] _GEN_1353 = 4'h7 == _T_218[3:0] ? rateReg_lz2_4 : _GEN_1321;
  wire [31:0] _GEN_1354 = 4'h8 == _T_218[3:0] ? rateReg_lz2_4 : _GEN_1322;
  wire [31:0] _GEN_1355 = 4'h9 == _T_218[3:0] ? rateReg_lz2_4 : _GEN_1323;
  wire [31:0] _GEN_1356 = 4'ha == _T_218[3:0] ? rateReg_lz2_4 : _GEN_1324;
  wire [31:0] _GEN_1357 = 4'hb == _T_218[3:0] ? rateReg_lz2_4 : _GEN_1325;
  wire [31:0] _GEN_1358 = 4'hc == _T_218[3:0] ? rateReg_lz2_4 : _GEN_1326;
  wire [31:0] _GEN_1359 = 4'hd == _T_218[3:0] ? rateReg_lz2_4 : _GEN_1327;
  wire [31:0] _GEN_1360 = 4'he == _T_218[3:0] ? rateReg_lz2_4 : _GEN_1328;
  wire [31:0] _GEN_1361 = 4'hf == _T_218[3:0] ? rateReg_lz2_4 : _GEN_1329;
  wire [5:0] _T_224 = base + 6'h5;
  wire [31:0] _GEN_1362 = 4'h0 == _T_224[3:0] ? rateReg_lz1_5 : _GEN_1330;
  wire [31:0] _GEN_1363 = 4'h1 == _T_224[3:0] ? rateReg_lz1_5 : _GEN_1331;
  wire [31:0] _GEN_1364 = 4'h2 == _T_224[3:0] ? rateReg_lz1_5 : _GEN_1332;
  wire [31:0] _GEN_1365 = 4'h3 == _T_224[3:0] ? rateReg_lz1_5 : _GEN_1333;
  wire [31:0] _GEN_1366 = 4'h4 == _T_224[3:0] ? rateReg_lz1_5 : _GEN_1334;
  wire [31:0] _GEN_1367 = 4'h5 == _T_224[3:0] ? rateReg_lz1_5 : _GEN_1335;
  wire [31:0] _GEN_1368 = 4'h6 == _T_224[3:0] ? rateReg_lz1_5 : _GEN_1336;
  wire [31:0] _GEN_1369 = 4'h7 == _T_224[3:0] ? rateReg_lz1_5 : _GEN_1337;
  wire [31:0] _GEN_1370 = 4'h8 == _T_224[3:0] ? rateReg_lz1_5 : _GEN_1338;
  wire [31:0] _GEN_1371 = 4'h9 == _T_224[3:0] ? rateReg_lz1_5 : _GEN_1339;
  wire [31:0] _GEN_1372 = 4'ha == _T_224[3:0] ? rateReg_lz1_5 : _GEN_1340;
  wire [31:0] _GEN_1373 = 4'hb == _T_224[3:0] ? rateReg_lz1_5 : _GEN_1341;
  wire [31:0] _GEN_1374 = 4'hc == _T_224[3:0] ? rateReg_lz1_5 : _GEN_1342;
  wire [31:0] _GEN_1375 = 4'hd == _T_224[3:0] ? rateReg_lz1_5 : _GEN_1343;
  wire [31:0] _GEN_1376 = 4'he == _T_224[3:0] ? rateReg_lz1_5 : _GEN_1344;
  wire [31:0] _GEN_1377 = 4'hf == _T_224[3:0] ? rateReg_lz1_5 : _GEN_1345;
  wire [31:0] _GEN_1378 = 4'h0 == _T_224[3:0] ? rateReg_lz2_5 : _GEN_1346;
  wire [31:0] _GEN_1379 = 4'h1 == _T_224[3:0] ? rateReg_lz2_5 : _GEN_1347;
  wire [31:0] _GEN_1380 = 4'h2 == _T_224[3:0] ? rateReg_lz2_5 : _GEN_1348;
  wire [31:0] _GEN_1381 = 4'h3 == _T_224[3:0] ? rateReg_lz2_5 : _GEN_1349;
  wire [31:0] _GEN_1382 = 4'h4 == _T_224[3:0] ? rateReg_lz2_5 : _GEN_1350;
  wire [31:0] _GEN_1383 = 4'h5 == _T_224[3:0] ? rateReg_lz2_5 : _GEN_1351;
  wire [31:0] _GEN_1384 = 4'h6 == _T_224[3:0] ? rateReg_lz2_5 : _GEN_1352;
  wire [31:0] _GEN_1385 = 4'h7 == _T_224[3:0] ? rateReg_lz2_5 : _GEN_1353;
  wire [31:0] _GEN_1386 = 4'h8 == _T_224[3:0] ? rateReg_lz2_5 : _GEN_1354;
  wire [31:0] _GEN_1387 = 4'h9 == _T_224[3:0] ? rateReg_lz2_5 : _GEN_1355;
  wire [31:0] _GEN_1388 = 4'ha == _T_224[3:0] ? rateReg_lz2_5 : _GEN_1356;
  wire [31:0] _GEN_1389 = 4'hb == _T_224[3:0] ? rateReg_lz2_5 : _GEN_1357;
  wire [31:0] _GEN_1390 = 4'hc == _T_224[3:0] ? rateReg_lz2_5 : _GEN_1358;
  wire [31:0] _GEN_1391 = 4'hd == _T_224[3:0] ? rateReg_lz2_5 : _GEN_1359;
  wire [31:0] _GEN_1392 = 4'he == _T_224[3:0] ? rateReg_lz2_5 : _GEN_1360;
  wire [31:0] _GEN_1393 = 4'hf == _T_224[3:0] ? rateReg_lz2_5 : _GEN_1361;
  wire [5:0] _T_230 = base + 6'h6;
  wire [31:0] _GEN_1394 = 4'h0 == _T_230[3:0] ? rateReg_lz1_6 : _GEN_1362;
  wire [31:0] _GEN_1395 = 4'h1 == _T_230[3:0] ? rateReg_lz1_6 : _GEN_1363;
  wire [31:0] _GEN_1396 = 4'h2 == _T_230[3:0] ? rateReg_lz1_6 : _GEN_1364;
  wire [31:0] _GEN_1397 = 4'h3 == _T_230[3:0] ? rateReg_lz1_6 : _GEN_1365;
  wire [31:0] _GEN_1398 = 4'h4 == _T_230[3:0] ? rateReg_lz1_6 : _GEN_1366;
  wire [31:0] _GEN_1399 = 4'h5 == _T_230[3:0] ? rateReg_lz1_6 : _GEN_1367;
  wire [31:0] _GEN_1400 = 4'h6 == _T_230[3:0] ? rateReg_lz1_6 : _GEN_1368;
  wire [31:0] _GEN_1401 = 4'h7 == _T_230[3:0] ? rateReg_lz1_6 : _GEN_1369;
  wire [31:0] _GEN_1402 = 4'h8 == _T_230[3:0] ? rateReg_lz1_6 : _GEN_1370;
  wire [31:0] _GEN_1403 = 4'h9 == _T_230[3:0] ? rateReg_lz1_6 : _GEN_1371;
  wire [31:0] _GEN_1404 = 4'ha == _T_230[3:0] ? rateReg_lz1_6 : _GEN_1372;
  wire [31:0] _GEN_1405 = 4'hb == _T_230[3:0] ? rateReg_lz1_6 : _GEN_1373;
  wire [31:0] _GEN_1406 = 4'hc == _T_230[3:0] ? rateReg_lz1_6 : _GEN_1374;
  wire [31:0] _GEN_1407 = 4'hd == _T_230[3:0] ? rateReg_lz1_6 : _GEN_1375;
  wire [31:0] _GEN_1408 = 4'he == _T_230[3:0] ? rateReg_lz1_6 : _GEN_1376;
  wire [31:0] _GEN_1409 = 4'hf == _T_230[3:0] ? rateReg_lz1_6 : _GEN_1377;
  wire [31:0] _GEN_1410 = 4'h0 == _T_230[3:0] ? rateReg_lz2_6 : _GEN_1378;
  wire [31:0] _GEN_1411 = 4'h1 == _T_230[3:0] ? rateReg_lz2_6 : _GEN_1379;
  wire [31:0] _GEN_1412 = 4'h2 == _T_230[3:0] ? rateReg_lz2_6 : _GEN_1380;
  wire [31:0] _GEN_1413 = 4'h3 == _T_230[3:0] ? rateReg_lz2_6 : _GEN_1381;
  wire [31:0] _GEN_1414 = 4'h4 == _T_230[3:0] ? rateReg_lz2_6 : _GEN_1382;
  wire [31:0] _GEN_1415 = 4'h5 == _T_230[3:0] ? rateReg_lz2_6 : _GEN_1383;
  wire [31:0] _GEN_1416 = 4'h6 == _T_230[3:0] ? rateReg_lz2_6 : _GEN_1384;
  wire [31:0] _GEN_1417 = 4'h7 == _T_230[3:0] ? rateReg_lz2_6 : _GEN_1385;
  wire [31:0] _GEN_1418 = 4'h8 == _T_230[3:0] ? rateReg_lz2_6 : _GEN_1386;
  wire [31:0] _GEN_1419 = 4'h9 == _T_230[3:0] ? rateReg_lz2_6 : _GEN_1387;
  wire [31:0] _GEN_1420 = 4'ha == _T_230[3:0] ? rateReg_lz2_6 : _GEN_1388;
  wire [31:0] _GEN_1421 = 4'hb == _T_230[3:0] ? rateReg_lz2_6 : _GEN_1389;
  wire [31:0] _GEN_1422 = 4'hc == _T_230[3:0] ? rateReg_lz2_6 : _GEN_1390;
  wire [31:0] _GEN_1423 = 4'hd == _T_230[3:0] ? rateReg_lz2_6 : _GEN_1391;
  wire [31:0] _GEN_1424 = 4'he == _T_230[3:0] ? rateReg_lz2_6 : _GEN_1392;
  wire [31:0] _GEN_1425 = 4'hf == _T_230[3:0] ? rateReg_lz2_6 : _GEN_1393;
  wire [5:0] _T_236 = base + 6'h7;
  wire [31:0] _GEN_1426 = 4'h0 == _T_236[3:0] ? rateReg_lz1_7 : _GEN_1394;
  wire [31:0] _GEN_1427 = 4'h1 == _T_236[3:0] ? rateReg_lz1_7 : _GEN_1395;
  wire [31:0] _GEN_1428 = 4'h2 == _T_236[3:0] ? rateReg_lz1_7 : _GEN_1396;
  wire [31:0] _GEN_1429 = 4'h3 == _T_236[3:0] ? rateReg_lz1_7 : _GEN_1397;
  wire [31:0] _GEN_1430 = 4'h4 == _T_236[3:0] ? rateReg_lz1_7 : _GEN_1398;
  wire [31:0] _GEN_1431 = 4'h5 == _T_236[3:0] ? rateReg_lz1_7 : _GEN_1399;
  wire [31:0] _GEN_1432 = 4'h6 == _T_236[3:0] ? rateReg_lz1_7 : _GEN_1400;
  wire [31:0] _GEN_1433 = 4'h7 == _T_236[3:0] ? rateReg_lz1_7 : _GEN_1401;
  wire [31:0] _GEN_1434 = 4'h8 == _T_236[3:0] ? rateReg_lz1_7 : _GEN_1402;
  wire [31:0] _GEN_1435 = 4'h9 == _T_236[3:0] ? rateReg_lz1_7 : _GEN_1403;
  wire [31:0] _GEN_1436 = 4'ha == _T_236[3:0] ? rateReg_lz1_7 : _GEN_1404;
  wire [31:0] _GEN_1437 = 4'hb == _T_236[3:0] ? rateReg_lz1_7 : _GEN_1405;
  wire [31:0] _GEN_1438 = 4'hc == _T_236[3:0] ? rateReg_lz1_7 : _GEN_1406;
  wire [31:0] _GEN_1439 = 4'hd == _T_236[3:0] ? rateReg_lz1_7 : _GEN_1407;
  wire [31:0] _GEN_1440 = 4'he == _T_236[3:0] ? rateReg_lz1_7 : _GEN_1408;
  wire [31:0] _GEN_1441 = 4'hf == _T_236[3:0] ? rateReg_lz1_7 : _GEN_1409;
  wire [31:0] _GEN_1442 = 4'h0 == _T_236[3:0] ? rateReg_lz2_7 : _GEN_1410;
  wire [31:0] _GEN_1443 = 4'h1 == _T_236[3:0] ? rateReg_lz2_7 : _GEN_1411;
  wire [31:0] _GEN_1444 = 4'h2 == _T_236[3:0] ? rateReg_lz2_7 : _GEN_1412;
  wire [31:0] _GEN_1445 = 4'h3 == _T_236[3:0] ? rateReg_lz2_7 : _GEN_1413;
  wire [31:0] _GEN_1446 = 4'h4 == _T_236[3:0] ? rateReg_lz2_7 : _GEN_1414;
  wire [31:0] _GEN_1447 = 4'h5 == _T_236[3:0] ? rateReg_lz2_7 : _GEN_1415;
  wire [31:0] _GEN_1448 = 4'h6 == _T_236[3:0] ? rateReg_lz2_7 : _GEN_1416;
  wire [31:0] _GEN_1449 = 4'h7 == _T_236[3:0] ? rateReg_lz2_7 : _GEN_1417;
  wire [31:0] _GEN_1450 = 4'h8 == _T_236[3:0] ? rateReg_lz2_7 : _GEN_1418;
  wire [31:0] _GEN_1451 = 4'h9 == _T_236[3:0] ? rateReg_lz2_7 : _GEN_1419;
  wire [31:0] _GEN_1452 = 4'ha == _T_236[3:0] ? rateReg_lz2_7 : _GEN_1420;
  wire [31:0] _GEN_1453 = 4'hb == _T_236[3:0] ? rateReg_lz2_7 : _GEN_1421;
  wire [31:0] _GEN_1454 = 4'hc == _T_236[3:0] ? rateReg_lz2_7 : _GEN_1422;
  wire [31:0] _GEN_1455 = 4'hd == _T_236[3:0] ? rateReg_lz2_7 : _GEN_1423;
  wire [31:0] _GEN_1456 = 4'he == _T_236[3:0] ? rateReg_lz2_7 : _GEN_1424;
  wire [31:0] _GEN_1457 = 4'hf == _T_236[3:0] ? rateReg_lz2_7 : _GEN_1425;
  wire [5:0] _T_242 = base + 6'h8;
  wire [31:0] _GEN_1458 = 4'h0 == _T_242[3:0] ? rateReg_lz1_8 : _GEN_1426;
  wire [31:0] _GEN_1459 = 4'h1 == _T_242[3:0] ? rateReg_lz1_8 : _GEN_1427;
  wire [31:0] _GEN_1460 = 4'h2 == _T_242[3:0] ? rateReg_lz1_8 : _GEN_1428;
  wire [31:0] _GEN_1461 = 4'h3 == _T_242[3:0] ? rateReg_lz1_8 : _GEN_1429;
  wire [31:0] _GEN_1462 = 4'h4 == _T_242[3:0] ? rateReg_lz1_8 : _GEN_1430;
  wire [31:0] _GEN_1463 = 4'h5 == _T_242[3:0] ? rateReg_lz1_8 : _GEN_1431;
  wire [31:0] _GEN_1464 = 4'h6 == _T_242[3:0] ? rateReg_lz1_8 : _GEN_1432;
  wire [31:0] _GEN_1465 = 4'h7 == _T_242[3:0] ? rateReg_lz1_8 : _GEN_1433;
  wire [31:0] _GEN_1466 = 4'h8 == _T_242[3:0] ? rateReg_lz1_8 : _GEN_1434;
  wire [31:0] _GEN_1467 = 4'h9 == _T_242[3:0] ? rateReg_lz1_8 : _GEN_1435;
  wire [31:0] _GEN_1468 = 4'ha == _T_242[3:0] ? rateReg_lz1_8 : _GEN_1436;
  wire [31:0] _GEN_1469 = 4'hb == _T_242[3:0] ? rateReg_lz1_8 : _GEN_1437;
  wire [31:0] _GEN_1470 = 4'hc == _T_242[3:0] ? rateReg_lz1_8 : _GEN_1438;
  wire [31:0] _GEN_1471 = 4'hd == _T_242[3:0] ? rateReg_lz1_8 : _GEN_1439;
  wire [31:0] _GEN_1472 = 4'he == _T_242[3:0] ? rateReg_lz1_8 : _GEN_1440;
  wire [31:0] _GEN_1473 = 4'hf == _T_242[3:0] ? rateReg_lz1_8 : _GEN_1441;
  wire [31:0] _GEN_1474 = 4'h0 == _T_242[3:0] ? rateReg_lz2_8 : _GEN_1442;
  wire [31:0] _GEN_1475 = 4'h1 == _T_242[3:0] ? rateReg_lz2_8 : _GEN_1443;
  wire [31:0] _GEN_1476 = 4'h2 == _T_242[3:0] ? rateReg_lz2_8 : _GEN_1444;
  wire [31:0] _GEN_1477 = 4'h3 == _T_242[3:0] ? rateReg_lz2_8 : _GEN_1445;
  wire [31:0] _GEN_1478 = 4'h4 == _T_242[3:0] ? rateReg_lz2_8 : _GEN_1446;
  wire [31:0] _GEN_1479 = 4'h5 == _T_242[3:0] ? rateReg_lz2_8 : _GEN_1447;
  wire [31:0] _GEN_1480 = 4'h6 == _T_242[3:0] ? rateReg_lz2_8 : _GEN_1448;
  wire [31:0] _GEN_1481 = 4'h7 == _T_242[3:0] ? rateReg_lz2_8 : _GEN_1449;
  wire [31:0] _GEN_1482 = 4'h8 == _T_242[3:0] ? rateReg_lz2_8 : _GEN_1450;
  wire [31:0] _GEN_1483 = 4'h9 == _T_242[3:0] ? rateReg_lz2_8 : _GEN_1451;
  wire [31:0] _GEN_1484 = 4'ha == _T_242[3:0] ? rateReg_lz2_8 : _GEN_1452;
  wire [31:0] _GEN_1485 = 4'hb == _T_242[3:0] ? rateReg_lz2_8 : _GEN_1453;
  wire [31:0] _GEN_1486 = 4'hc == _T_242[3:0] ? rateReg_lz2_8 : _GEN_1454;
  wire [31:0] _GEN_1487 = 4'hd == _T_242[3:0] ? rateReg_lz2_8 : _GEN_1455;
  wire [31:0] _GEN_1488 = 4'he == _T_242[3:0] ? rateReg_lz2_8 : _GEN_1456;
  wire [31:0] _GEN_1489 = 4'hf == _T_242[3:0] ? rateReg_lz2_8 : _GEN_1457;
  wire [5:0] _T_248 = base + 6'h9;
  wire [31:0] _GEN_1490 = 4'h0 == _T_248[3:0] ? rateReg_lz1_9 : _GEN_1458;
  wire [31:0] _GEN_1491 = 4'h1 == _T_248[3:0] ? rateReg_lz1_9 : _GEN_1459;
  wire [31:0] _GEN_1492 = 4'h2 == _T_248[3:0] ? rateReg_lz1_9 : _GEN_1460;
  wire [31:0] _GEN_1493 = 4'h3 == _T_248[3:0] ? rateReg_lz1_9 : _GEN_1461;
  wire [31:0] _GEN_1494 = 4'h4 == _T_248[3:0] ? rateReg_lz1_9 : _GEN_1462;
  wire [31:0] _GEN_1495 = 4'h5 == _T_248[3:0] ? rateReg_lz1_9 : _GEN_1463;
  wire [31:0] _GEN_1496 = 4'h6 == _T_248[3:0] ? rateReg_lz1_9 : _GEN_1464;
  wire [31:0] _GEN_1497 = 4'h7 == _T_248[3:0] ? rateReg_lz1_9 : _GEN_1465;
  wire [31:0] _GEN_1498 = 4'h8 == _T_248[3:0] ? rateReg_lz1_9 : _GEN_1466;
  wire [31:0] _GEN_1499 = 4'h9 == _T_248[3:0] ? rateReg_lz1_9 : _GEN_1467;
  wire [31:0] _GEN_1500 = 4'ha == _T_248[3:0] ? rateReg_lz1_9 : _GEN_1468;
  wire [31:0] _GEN_1501 = 4'hb == _T_248[3:0] ? rateReg_lz1_9 : _GEN_1469;
  wire [31:0] _GEN_1502 = 4'hc == _T_248[3:0] ? rateReg_lz1_9 : _GEN_1470;
  wire [31:0] _GEN_1503 = 4'hd == _T_248[3:0] ? rateReg_lz1_9 : _GEN_1471;
  wire [31:0] _GEN_1504 = 4'he == _T_248[3:0] ? rateReg_lz1_9 : _GEN_1472;
  wire [31:0] _GEN_1505 = 4'hf == _T_248[3:0] ? rateReg_lz1_9 : _GEN_1473;
  wire [31:0] _GEN_1506 = 4'h0 == _T_248[3:0] ? rateReg_lz2_9 : _GEN_1474;
  wire [31:0] _GEN_1507 = 4'h1 == _T_248[3:0] ? rateReg_lz2_9 : _GEN_1475;
  wire [31:0] _GEN_1508 = 4'h2 == _T_248[3:0] ? rateReg_lz2_9 : _GEN_1476;
  wire [31:0] _GEN_1509 = 4'h3 == _T_248[3:0] ? rateReg_lz2_9 : _GEN_1477;
  wire [31:0] _GEN_1510 = 4'h4 == _T_248[3:0] ? rateReg_lz2_9 : _GEN_1478;
  wire [31:0] _GEN_1511 = 4'h5 == _T_248[3:0] ? rateReg_lz2_9 : _GEN_1479;
  wire [31:0] _GEN_1512 = 4'h6 == _T_248[3:0] ? rateReg_lz2_9 : _GEN_1480;
  wire [31:0] _GEN_1513 = 4'h7 == _T_248[3:0] ? rateReg_lz2_9 : _GEN_1481;
  wire [31:0] _GEN_1514 = 4'h8 == _T_248[3:0] ? rateReg_lz2_9 : _GEN_1482;
  wire [31:0] _GEN_1515 = 4'h9 == _T_248[3:0] ? rateReg_lz2_9 : _GEN_1483;
  wire [31:0] _GEN_1516 = 4'ha == _T_248[3:0] ? rateReg_lz2_9 : _GEN_1484;
  wire [31:0] _GEN_1517 = 4'hb == _T_248[3:0] ? rateReg_lz2_9 : _GEN_1485;
  wire [31:0] _GEN_1518 = 4'hc == _T_248[3:0] ? rateReg_lz2_9 : _GEN_1486;
  wire [31:0] _GEN_1519 = 4'hd == _T_248[3:0] ? rateReg_lz2_9 : _GEN_1487;
  wire [31:0] _GEN_1520 = 4'he == _T_248[3:0] ? rateReg_lz2_9 : _GEN_1488;
  wire [31:0] _GEN_1521 = 4'hf == _T_248[3:0] ? rateReg_lz2_9 : _GEN_1489;
  wire [5:0] _T_254 = base + 6'ha;
  wire [31:0] _GEN_1522 = 4'h0 == _T_254[3:0] ? rateReg_lz1_10 : _GEN_1490;
  wire [31:0] _GEN_1523 = 4'h1 == _T_254[3:0] ? rateReg_lz1_10 : _GEN_1491;
  wire [31:0] _GEN_1524 = 4'h2 == _T_254[3:0] ? rateReg_lz1_10 : _GEN_1492;
  wire [31:0] _GEN_1525 = 4'h3 == _T_254[3:0] ? rateReg_lz1_10 : _GEN_1493;
  wire [31:0] _GEN_1526 = 4'h4 == _T_254[3:0] ? rateReg_lz1_10 : _GEN_1494;
  wire [31:0] _GEN_1527 = 4'h5 == _T_254[3:0] ? rateReg_lz1_10 : _GEN_1495;
  wire [31:0] _GEN_1528 = 4'h6 == _T_254[3:0] ? rateReg_lz1_10 : _GEN_1496;
  wire [31:0] _GEN_1529 = 4'h7 == _T_254[3:0] ? rateReg_lz1_10 : _GEN_1497;
  wire [31:0] _GEN_1530 = 4'h8 == _T_254[3:0] ? rateReg_lz1_10 : _GEN_1498;
  wire [31:0] _GEN_1531 = 4'h9 == _T_254[3:0] ? rateReg_lz1_10 : _GEN_1499;
  wire [31:0] _GEN_1532 = 4'ha == _T_254[3:0] ? rateReg_lz1_10 : _GEN_1500;
  wire [31:0] _GEN_1533 = 4'hb == _T_254[3:0] ? rateReg_lz1_10 : _GEN_1501;
  wire [31:0] _GEN_1534 = 4'hc == _T_254[3:0] ? rateReg_lz1_10 : _GEN_1502;
  wire [31:0] _GEN_1535 = 4'hd == _T_254[3:0] ? rateReg_lz1_10 : _GEN_1503;
  wire [31:0] _GEN_1536 = 4'he == _T_254[3:0] ? rateReg_lz1_10 : _GEN_1504;
  wire [31:0] _GEN_1537 = 4'hf == _T_254[3:0] ? rateReg_lz1_10 : _GEN_1505;
  wire [31:0] _GEN_1538 = 4'h0 == _T_254[3:0] ? rateReg_lz2_10 : _GEN_1506;
  wire [31:0] _GEN_1539 = 4'h1 == _T_254[3:0] ? rateReg_lz2_10 : _GEN_1507;
  wire [31:0] _GEN_1540 = 4'h2 == _T_254[3:0] ? rateReg_lz2_10 : _GEN_1508;
  wire [31:0] _GEN_1541 = 4'h3 == _T_254[3:0] ? rateReg_lz2_10 : _GEN_1509;
  wire [31:0] _GEN_1542 = 4'h4 == _T_254[3:0] ? rateReg_lz2_10 : _GEN_1510;
  wire [31:0] _GEN_1543 = 4'h5 == _T_254[3:0] ? rateReg_lz2_10 : _GEN_1511;
  wire [31:0] _GEN_1544 = 4'h6 == _T_254[3:0] ? rateReg_lz2_10 : _GEN_1512;
  wire [31:0] _GEN_1545 = 4'h7 == _T_254[3:0] ? rateReg_lz2_10 : _GEN_1513;
  wire [31:0] _GEN_1546 = 4'h8 == _T_254[3:0] ? rateReg_lz2_10 : _GEN_1514;
  wire [31:0] _GEN_1547 = 4'h9 == _T_254[3:0] ? rateReg_lz2_10 : _GEN_1515;
  wire [31:0] _GEN_1548 = 4'ha == _T_254[3:0] ? rateReg_lz2_10 : _GEN_1516;
  wire [31:0] _GEN_1549 = 4'hb == _T_254[3:0] ? rateReg_lz2_10 : _GEN_1517;
  wire [31:0] _GEN_1550 = 4'hc == _T_254[3:0] ? rateReg_lz2_10 : _GEN_1518;
  wire [31:0] _GEN_1551 = 4'hd == _T_254[3:0] ? rateReg_lz2_10 : _GEN_1519;
  wire [31:0] _GEN_1552 = 4'he == _T_254[3:0] ? rateReg_lz2_10 : _GEN_1520;
  wire [31:0] _GEN_1553 = 4'hf == _T_254[3:0] ? rateReg_lz2_10 : _GEN_1521;
  wire [5:0] _T_260 = base + 6'hb;
  wire [31:0] _GEN_1554 = 4'h0 == _T_260[3:0] ? rateReg_lz1_11 : _GEN_1522;
  wire [31:0] _GEN_1555 = 4'h1 == _T_260[3:0] ? rateReg_lz1_11 : _GEN_1523;
  wire [31:0] _GEN_1556 = 4'h2 == _T_260[3:0] ? rateReg_lz1_11 : _GEN_1524;
  wire [31:0] _GEN_1557 = 4'h3 == _T_260[3:0] ? rateReg_lz1_11 : _GEN_1525;
  wire [31:0] _GEN_1558 = 4'h4 == _T_260[3:0] ? rateReg_lz1_11 : _GEN_1526;
  wire [31:0] _GEN_1559 = 4'h5 == _T_260[3:0] ? rateReg_lz1_11 : _GEN_1527;
  wire [31:0] _GEN_1560 = 4'h6 == _T_260[3:0] ? rateReg_lz1_11 : _GEN_1528;
  wire [31:0] _GEN_1561 = 4'h7 == _T_260[3:0] ? rateReg_lz1_11 : _GEN_1529;
  wire [31:0] _GEN_1562 = 4'h8 == _T_260[3:0] ? rateReg_lz1_11 : _GEN_1530;
  wire [31:0] _GEN_1563 = 4'h9 == _T_260[3:0] ? rateReg_lz1_11 : _GEN_1531;
  wire [31:0] _GEN_1564 = 4'ha == _T_260[3:0] ? rateReg_lz1_11 : _GEN_1532;
  wire [31:0] _GEN_1565 = 4'hb == _T_260[3:0] ? rateReg_lz1_11 : _GEN_1533;
  wire [31:0] _GEN_1566 = 4'hc == _T_260[3:0] ? rateReg_lz1_11 : _GEN_1534;
  wire [31:0] _GEN_1567 = 4'hd == _T_260[3:0] ? rateReg_lz1_11 : _GEN_1535;
  wire [31:0] _GEN_1568 = 4'he == _T_260[3:0] ? rateReg_lz1_11 : _GEN_1536;
  wire [31:0] _GEN_1569 = 4'hf == _T_260[3:0] ? rateReg_lz1_11 : _GEN_1537;
  wire [31:0] _GEN_1570 = 4'h0 == _T_260[3:0] ? rateReg_lz2_11 : _GEN_1538;
  wire [31:0] _GEN_1571 = 4'h1 == _T_260[3:0] ? rateReg_lz2_11 : _GEN_1539;
  wire [31:0] _GEN_1572 = 4'h2 == _T_260[3:0] ? rateReg_lz2_11 : _GEN_1540;
  wire [31:0] _GEN_1573 = 4'h3 == _T_260[3:0] ? rateReg_lz2_11 : _GEN_1541;
  wire [31:0] _GEN_1574 = 4'h4 == _T_260[3:0] ? rateReg_lz2_11 : _GEN_1542;
  wire [31:0] _GEN_1575 = 4'h5 == _T_260[3:0] ? rateReg_lz2_11 : _GEN_1543;
  wire [31:0] _GEN_1576 = 4'h6 == _T_260[3:0] ? rateReg_lz2_11 : _GEN_1544;
  wire [31:0] _GEN_1577 = 4'h7 == _T_260[3:0] ? rateReg_lz2_11 : _GEN_1545;
  wire [31:0] _GEN_1578 = 4'h8 == _T_260[3:0] ? rateReg_lz2_11 : _GEN_1546;
  wire [31:0] _GEN_1579 = 4'h9 == _T_260[3:0] ? rateReg_lz2_11 : _GEN_1547;
  wire [31:0] _GEN_1580 = 4'ha == _T_260[3:0] ? rateReg_lz2_11 : _GEN_1548;
  wire [31:0] _GEN_1581 = 4'hb == _T_260[3:0] ? rateReg_lz2_11 : _GEN_1549;
  wire [31:0] _GEN_1582 = 4'hc == _T_260[3:0] ? rateReg_lz2_11 : _GEN_1550;
  wire [31:0] _GEN_1583 = 4'hd == _T_260[3:0] ? rateReg_lz2_11 : _GEN_1551;
  wire [31:0] _GEN_1584 = 4'he == _T_260[3:0] ? rateReg_lz2_11 : _GEN_1552;
  wire [31:0] _GEN_1585 = 4'hf == _T_260[3:0] ? rateReg_lz2_11 : _GEN_1553;
  wire [5:0] _T_266 = base + 6'hc;
  wire [31:0] _GEN_1586 = 4'h0 == _T_266[3:0] ? rateReg_lz1_12 : _GEN_1554;
  wire [31:0] _GEN_1587 = 4'h1 == _T_266[3:0] ? rateReg_lz1_12 : _GEN_1555;
  wire [31:0] _GEN_1588 = 4'h2 == _T_266[3:0] ? rateReg_lz1_12 : _GEN_1556;
  wire [31:0] _GEN_1589 = 4'h3 == _T_266[3:0] ? rateReg_lz1_12 : _GEN_1557;
  wire [31:0] _GEN_1590 = 4'h4 == _T_266[3:0] ? rateReg_lz1_12 : _GEN_1558;
  wire [31:0] _GEN_1591 = 4'h5 == _T_266[3:0] ? rateReg_lz1_12 : _GEN_1559;
  wire [31:0] _GEN_1592 = 4'h6 == _T_266[3:0] ? rateReg_lz1_12 : _GEN_1560;
  wire [31:0] _GEN_1593 = 4'h7 == _T_266[3:0] ? rateReg_lz1_12 : _GEN_1561;
  wire [31:0] _GEN_1594 = 4'h8 == _T_266[3:0] ? rateReg_lz1_12 : _GEN_1562;
  wire [31:0] _GEN_1595 = 4'h9 == _T_266[3:0] ? rateReg_lz1_12 : _GEN_1563;
  wire [31:0] _GEN_1596 = 4'ha == _T_266[3:0] ? rateReg_lz1_12 : _GEN_1564;
  wire [31:0] _GEN_1597 = 4'hb == _T_266[3:0] ? rateReg_lz1_12 : _GEN_1565;
  wire [31:0] _GEN_1598 = 4'hc == _T_266[3:0] ? rateReg_lz1_12 : _GEN_1566;
  wire [31:0] _GEN_1599 = 4'hd == _T_266[3:0] ? rateReg_lz1_12 : _GEN_1567;
  wire [31:0] _GEN_1600 = 4'he == _T_266[3:0] ? rateReg_lz1_12 : _GEN_1568;
  wire [31:0] _GEN_1601 = 4'hf == _T_266[3:0] ? rateReg_lz1_12 : _GEN_1569;
  wire [31:0] _GEN_1602 = 4'h0 == _T_266[3:0] ? rateReg_lz2_12 : _GEN_1570;
  wire [31:0] _GEN_1603 = 4'h1 == _T_266[3:0] ? rateReg_lz2_12 : _GEN_1571;
  wire [31:0] _GEN_1604 = 4'h2 == _T_266[3:0] ? rateReg_lz2_12 : _GEN_1572;
  wire [31:0] _GEN_1605 = 4'h3 == _T_266[3:0] ? rateReg_lz2_12 : _GEN_1573;
  wire [31:0] _GEN_1606 = 4'h4 == _T_266[3:0] ? rateReg_lz2_12 : _GEN_1574;
  wire [31:0] _GEN_1607 = 4'h5 == _T_266[3:0] ? rateReg_lz2_12 : _GEN_1575;
  wire [31:0] _GEN_1608 = 4'h6 == _T_266[3:0] ? rateReg_lz2_12 : _GEN_1576;
  wire [31:0] _GEN_1609 = 4'h7 == _T_266[3:0] ? rateReg_lz2_12 : _GEN_1577;
  wire [31:0] _GEN_1610 = 4'h8 == _T_266[3:0] ? rateReg_lz2_12 : _GEN_1578;
  wire [31:0] _GEN_1611 = 4'h9 == _T_266[3:0] ? rateReg_lz2_12 : _GEN_1579;
  wire [31:0] _GEN_1612 = 4'ha == _T_266[3:0] ? rateReg_lz2_12 : _GEN_1580;
  wire [31:0] _GEN_1613 = 4'hb == _T_266[3:0] ? rateReg_lz2_12 : _GEN_1581;
  wire [31:0] _GEN_1614 = 4'hc == _T_266[3:0] ? rateReg_lz2_12 : _GEN_1582;
  wire [31:0] _GEN_1615 = 4'hd == _T_266[3:0] ? rateReg_lz2_12 : _GEN_1583;
  wire [31:0] _GEN_1616 = 4'he == _T_266[3:0] ? rateReg_lz2_12 : _GEN_1584;
  wire [31:0] _GEN_1617 = 4'hf == _T_266[3:0] ? rateReg_lz2_12 : _GEN_1585;
  wire [5:0] _T_272 = base + 6'hd;
  wire [31:0] _GEN_1618 = 4'h0 == _T_272[3:0] ? rateReg_lz1_13 : _GEN_1586;
  wire [31:0] _GEN_1619 = 4'h1 == _T_272[3:0] ? rateReg_lz1_13 : _GEN_1587;
  wire [31:0] _GEN_1620 = 4'h2 == _T_272[3:0] ? rateReg_lz1_13 : _GEN_1588;
  wire [31:0] _GEN_1621 = 4'h3 == _T_272[3:0] ? rateReg_lz1_13 : _GEN_1589;
  wire [31:0] _GEN_1622 = 4'h4 == _T_272[3:0] ? rateReg_lz1_13 : _GEN_1590;
  wire [31:0] _GEN_1623 = 4'h5 == _T_272[3:0] ? rateReg_lz1_13 : _GEN_1591;
  wire [31:0] _GEN_1624 = 4'h6 == _T_272[3:0] ? rateReg_lz1_13 : _GEN_1592;
  wire [31:0] _GEN_1625 = 4'h7 == _T_272[3:0] ? rateReg_lz1_13 : _GEN_1593;
  wire [31:0] _GEN_1626 = 4'h8 == _T_272[3:0] ? rateReg_lz1_13 : _GEN_1594;
  wire [31:0] _GEN_1627 = 4'h9 == _T_272[3:0] ? rateReg_lz1_13 : _GEN_1595;
  wire [31:0] _GEN_1628 = 4'ha == _T_272[3:0] ? rateReg_lz1_13 : _GEN_1596;
  wire [31:0] _GEN_1629 = 4'hb == _T_272[3:0] ? rateReg_lz1_13 : _GEN_1597;
  wire [31:0] _GEN_1630 = 4'hc == _T_272[3:0] ? rateReg_lz1_13 : _GEN_1598;
  wire [31:0] _GEN_1631 = 4'hd == _T_272[3:0] ? rateReg_lz1_13 : _GEN_1599;
  wire [31:0] _GEN_1632 = 4'he == _T_272[3:0] ? rateReg_lz1_13 : _GEN_1600;
  wire [31:0] _GEN_1633 = 4'hf == _T_272[3:0] ? rateReg_lz1_13 : _GEN_1601;
  wire [31:0] _GEN_1634 = 4'h0 == _T_272[3:0] ? rateReg_lz2_13 : _GEN_1602;
  wire [31:0] _GEN_1635 = 4'h1 == _T_272[3:0] ? rateReg_lz2_13 : _GEN_1603;
  wire [31:0] _GEN_1636 = 4'h2 == _T_272[3:0] ? rateReg_lz2_13 : _GEN_1604;
  wire [31:0] _GEN_1637 = 4'h3 == _T_272[3:0] ? rateReg_lz2_13 : _GEN_1605;
  wire [31:0] _GEN_1638 = 4'h4 == _T_272[3:0] ? rateReg_lz2_13 : _GEN_1606;
  wire [31:0] _GEN_1639 = 4'h5 == _T_272[3:0] ? rateReg_lz2_13 : _GEN_1607;
  wire [31:0] _GEN_1640 = 4'h6 == _T_272[3:0] ? rateReg_lz2_13 : _GEN_1608;
  wire [31:0] _GEN_1641 = 4'h7 == _T_272[3:0] ? rateReg_lz2_13 : _GEN_1609;
  wire [31:0] _GEN_1642 = 4'h8 == _T_272[3:0] ? rateReg_lz2_13 : _GEN_1610;
  wire [31:0] _GEN_1643 = 4'h9 == _T_272[3:0] ? rateReg_lz2_13 : _GEN_1611;
  wire [31:0] _GEN_1644 = 4'ha == _T_272[3:0] ? rateReg_lz2_13 : _GEN_1612;
  wire [31:0] _GEN_1645 = 4'hb == _T_272[3:0] ? rateReg_lz2_13 : _GEN_1613;
  wire [31:0] _GEN_1646 = 4'hc == _T_272[3:0] ? rateReg_lz2_13 : _GEN_1614;
  wire [31:0] _GEN_1647 = 4'hd == _T_272[3:0] ? rateReg_lz2_13 : _GEN_1615;
  wire [31:0] _GEN_1648 = 4'he == _T_272[3:0] ? rateReg_lz2_13 : _GEN_1616;
  wire [31:0] _GEN_1649 = 4'hf == _T_272[3:0] ? rateReg_lz2_13 : _GEN_1617;
  wire [5:0] _T_278 = base + 6'he;
  wire [31:0] _GEN_1650 = 4'h0 == _T_278[3:0] ? rateReg_lz1_14 : _GEN_1618;
  wire [31:0] _GEN_1651 = 4'h1 == _T_278[3:0] ? rateReg_lz1_14 : _GEN_1619;
  wire [31:0] _GEN_1652 = 4'h2 == _T_278[3:0] ? rateReg_lz1_14 : _GEN_1620;
  wire [31:0] _GEN_1653 = 4'h3 == _T_278[3:0] ? rateReg_lz1_14 : _GEN_1621;
  wire [31:0] _GEN_1654 = 4'h4 == _T_278[3:0] ? rateReg_lz1_14 : _GEN_1622;
  wire [31:0] _GEN_1655 = 4'h5 == _T_278[3:0] ? rateReg_lz1_14 : _GEN_1623;
  wire [31:0] _GEN_1656 = 4'h6 == _T_278[3:0] ? rateReg_lz1_14 : _GEN_1624;
  wire [31:0] _GEN_1657 = 4'h7 == _T_278[3:0] ? rateReg_lz1_14 : _GEN_1625;
  wire [31:0] _GEN_1658 = 4'h8 == _T_278[3:0] ? rateReg_lz1_14 : _GEN_1626;
  wire [31:0] _GEN_1659 = 4'h9 == _T_278[3:0] ? rateReg_lz1_14 : _GEN_1627;
  wire [31:0] _GEN_1660 = 4'ha == _T_278[3:0] ? rateReg_lz1_14 : _GEN_1628;
  wire [31:0] _GEN_1661 = 4'hb == _T_278[3:0] ? rateReg_lz1_14 : _GEN_1629;
  wire [31:0] _GEN_1662 = 4'hc == _T_278[3:0] ? rateReg_lz1_14 : _GEN_1630;
  wire [31:0] _GEN_1663 = 4'hd == _T_278[3:0] ? rateReg_lz1_14 : _GEN_1631;
  wire [31:0] _GEN_1664 = 4'he == _T_278[3:0] ? rateReg_lz1_14 : _GEN_1632;
  wire [31:0] _GEN_1665 = 4'hf == _T_278[3:0] ? rateReg_lz1_14 : _GEN_1633;
  wire [31:0] _GEN_1666 = 4'h0 == _T_278[3:0] ? rateReg_lz2_14 : _GEN_1634;
  wire [31:0] _GEN_1667 = 4'h1 == _T_278[3:0] ? rateReg_lz2_14 : _GEN_1635;
  wire [31:0] _GEN_1668 = 4'h2 == _T_278[3:0] ? rateReg_lz2_14 : _GEN_1636;
  wire [31:0] _GEN_1669 = 4'h3 == _T_278[3:0] ? rateReg_lz2_14 : _GEN_1637;
  wire [31:0] _GEN_1670 = 4'h4 == _T_278[3:0] ? rateReg_lz2_14 : _GEN_1638;
  wire [31:0] _GEN_1671 = 4'h5 == _T_278[3:0] ? rateReg_lz2_14 : _GEN_1639;
  wire [31:0] _GEN_1672 = 4'h6 == _T_278[3:0] ? rateReg_lz2_14 : _GEN_1640;
  wire [31:0] _GEN_1673 = 4'h7 == _T_278[3:0] ? rateReg_lz2_14 : _GEN_1641;
  wire [31:0] _GEN_1674 = 4'h8 == _T_278[3:0] ? rateReg_lz2_14 : _GEN_1642;
  wire [31:0] _GEN_1675 = 4'h9 == _T_278[3:0] ? rateReg_lz2_14 : _GEN_1643;
  wire [31:0] _GEN_1676 = 4'ha == _T_278[3:0] ? rateReg_lz2_14 : _GEN_1644;
  wire [31:0] _GEN_1677 = 4'hb == _T_278[3:0] ? rateReg_lz2_14 : _GEN_1645;
  wire [31:0] _GEN_1678 = 4'hc == _T_278[3:0] ? rateReg_lz2_14 : _GEN_1646;
  wire [31:0] _GEN_1679 = 4'hd == _T_278[3:0] ? rateReg_lz2_14 : _GEN_1647;
  wire [31:0] _GEN_1680 = 4'he == _T_278[3:0] ? rateReg_lz2_14 : _GEN_1648;
  wire [31:0] _GEN_1681 = 4'hf == _T_278[3:0] ? rateReg_lz2_14 : _GEN_1649;
  wire [5:0] _T_284 = base + 6'hf;
  wire  _GEN_1806 = decisionReg_lastFrameTile | doneValid;
  wire [65:0] _GEN_1807 = decisionReg_lastFrameTile ? recordEnd : {{2'd0}, doneBytes};
  wire [65:0] _GEN_1808 = completesTile ? recordEnd : {{2'd0}, tileBase};
  wire [65:0] _GEN_1813 = completesTile ? _GEN_1807 : {{2'd0}, doneBytes};
  wire [65:0] _GEN_1824 = commitFire & _needsRecord_T ? recordEnd : {{2'd0}, payloadCursor};
  wire [65:0] _GEN_1825 = commitFire & _needsRecord_T ? _GEN_1808 : {{2'd0}, tileBase};
  wire [65:0] _GEN_1828 = commitFire & _needsRecord_T ? _GEN_1813 : {{2'd0}, doneBytes};
  wire [65:0] _GEN_1851 = io_clear | io_start ? 66'h18 : _GEN_1825;
  wire [65:0] _GEN_1852 = io_clear | io_start ? 66'h18 : _GEN_1824;
  wire [65:0] _GEN_1855 = io_clear | io_start ? 66'h0 : _GEN_1828;
  wire  _io_busy_T_4 = residualValid | laneRateValid | groupRateValid | rateValid | summaryValid | metricsValid;
  wire  _io_busy_T_9 = _io_busy_T_4 | candidateValid | choiceValid | decisionValid | quantizers_0_io_out_valid |
    addressValid;
  wire [65:0] _GEN_2572 = reset ? 66'h18 : _GEN_1851;
  wire [65:0] _GEN_2573 = reset ? 66'h18 : _GEN_1852;
  wire [65:0] _GEN_2574 = reset ? 66'h0 : _GEN_1855;
  wire  _GEN_2575 = quantizers_0_io_out_valid & ~reset;
  FlowSZPowerOfTwoQuantizerPipeline quantizers_0 (
    .clock(quantizers_0_clock),
    .reset(quantizers_0_reset),
    .io_in_ready(quantizers_0_io_in_ready),
    .io_in_valid(quantizers_0_io_in_valid),
    .io_in_bits_value(quantizers_0_io_in_bits_value),
    .io_in_bits_stepExponentOffset(quantizers_0_io_in_bits_stepExponentOffset),
    .io_in_bits_tag(quantizers_0_io_in_bits_tag),
    .io_out_ready(quantizers_0_io_out_ready),
    .io_out_valid(quantizers_0_io_out_valid),
    .io_out_bits_q(quantizers_0_io_out_bits_q),
    .io_out_bits_invalid(quantizers_0_io_out_bits_invalid),
    .io_out_bits_tag(quantizers_0_io_out_bits_tag)
  );
  FlowSZPowerOfTwoQuantizerPipeline quantizers_1 (
    .clock(quantizers_1_clock),
    .reset(quantizers_1_reset),
    .io_in_ready(quantizers_1_io_in_ready),
    .io_in_valid(quantizers_1_io_in_valid),
    .io_in_bits_value(quantizers_1_io_in_bits_value),
    .io_in_bits_stepExponentOffset(quantizers_1_io_in_bits_stepExponentOffset),
    .io_in_bits_tag(quantizers_1_io_in_bits_tag),
    .io_out_ready(quantizers_1_io_out_ready),
    .io_out_valid(quantizers_1_io_out_valid),
    .io_out_bits_q(quantizers_1_io_out_bits_q),
    .io_out_bits_invalid(quantizers_1_io_out_bits_invalid),
    .io_out_bits_tag(quantizers_1_io_out_bits_tag)
  );
  FlowSZPowerOfTwoQuantizerPipeline quantizers_2 (
    .clock(quantizers_2_clock),
    .reset(quantizers_2_reset),
    .io_in_ready(quantizers_2_io_in_ready),
    .io_in_valid(quantizers_2_io_in_valid),
    .io_in_bits_value(quantizers_2_io_in_bits_value),
    .io_in_bits_stepExponentOffset(quantizers_2_io_in_bits_stepExponentOffset),
    .io_in_bits_tag(quantizers_2_io_in_bits_tag),
    .io_out_ready(quantizers_2_io_out_ready),
    .io_out_valid(quantizers_2_io_out_valid),
    .io_out_bits_q(quantizers_2_io_out_bits_q),
    .io_out_bits_invalid(quantizers_2_io_out_bits_invalid),
    .io_out_bits_tag(quantizers_2_io_out_bits_tag)
  );
  FlowSZPowerOfTwoQuantizerPipeline quantizers_3 (
    .clock(quantizers_3_clock),
    .reset(quantizers_3_reset),
    .io_in_ready(quantizers_3_io_in_ready),
    .io_in_valid(quantizers_3_io_in_valid),
    .io_in_bits_value(quantizers_3_io_in_bits_value),
    .io_in_bits_stepExponentOffset(quantizers_3_io_in_bits_stepExponentOffset),
    .io_in_bits_tag(quantizers_3_io_in_bits_tag),
    .io_out_ready(quantizers_3_io_out_ready),
    .io_out_valid(quantizers_3_io_out_valid),
    .io_out_bits_q(quantizers_3_io_out_bits_q),
    .io_out_bits_invalid(quantizers_3_io_out_bits_invalid),
    .io_out_bits_tag(quantizers_3_io_out_bits_tag)
  );
  FlowSZPowerOfTwoQuantizerPipeline quantizers_4 (
    .clock(quantizers_4_clock),
    .reset(quantizers_4_reset),
    .io_in_ready(quantizers_4_io_in_ready),
    .io_in_valid(quantizers_4_io_in_valid),
    .io_in_bits_value(quantizers_4_io_in_bits_value),
    .io_in_bits_stepExponentOffset(quantizers_4_io_in_bits_stepExponentOffset),
    .io_in_bits_tag(quantizers_4_io_in_bits_tag),
    .io_out_ready(quantizers_4_io_out_ready),
    .io_out_valid(quantizers_4_io_out_valid),
    .io_out_bits_q(quantizers_4_io_out_bits_q),
    .io_out_bits_invalid(quantizers_4_io_out_bits_invalid),
    .io_out_bits_tag(quantizers_4_io_out_bits_tag)
  );
  FlowSZPowerOfTwoQuantizerPipeline quantizers_5 (
    .clock(quantizers_5_clock),
    .reset(quantizers_5_reset),
    .io_in_ready(quantizers_5_io_in_ready),
    .io_in_valid(quantizers_5_io_in_valid),
    .io_in_bits_value(quantizers_5_io_in_bits_value),
    .io_in_bits_stepExponentOffset(quantizers_5_io_in_bits_stepExponentOffset),
    .io_in_bits_tag(quantizers_5_io_in_bits_tag),
    .io_out_ready(quantizers_5_io_out_ready),
    .io_out_valid(quantizers_5_io_out_valid),
    .io_out_bits_q(quantizers_5_io_out_bits_q),
    .io_out_bits_invalid(quantizers_5_io_out_bits_invalid),
    .io_out_bits_tag(quantizers_5_io_out_bits_tag)
  );
  FlowSZPowerOfTwoQuantizerPipeline quantizers_6 (
    .clock(quantizers_6_clock),
    .reset(quantizers_6_reset),
    .io_in_ready(quantizers_6_io_in_ready),
    .io_in_valid(quantizers_6_io_in_valid),
    .io_in_bits_value(quantizers_6_io_in_bits_value),
    .io_in_bits_stepExponentOffset(quantizers_6_io_in_bits_stepExponentOffset),
    .io_in_bits_tag(quantizers_6_io_in_bits_tag),
    .io_out_ready(quantizers_6_io_out_ready),
    .io_out_valid(quantizers_6_io_out_valid),
    .io_out_bits_q(quantizers_6_io_out_bits_q),
    .io_out_bits_invalid(quantizers_6_io_out_bits_invalid),
    .io_out_bits_tag(quantizers_6_io_out_bits_tag)
  );
  FlowSZPowerOfTwoQuantizerPipeline quantizers_7 (
    .clock(quantizers_7_clock),
    .reset(quantizers_7_reset),
    .io_in_ready(quantizers_7_io_in_ready),
    .io_in_valid(quantizers_7_io_in_valid),
    .io_in_bits_value(quantizers_7_io_in_bits_value),
    .io_in_bits_stepExponentOffset(quantizers_7_io_in_bits_stepExponentOffset),
    .io_in_bits_tag(quantizers_7_io_in_bits_tag),
    .io_out_ready(quantizers_7_io_out_ready),
    .io_out_valid(quantizers_7_io_out_valid),
    .io_out_bits_q(quantizers_7_io_out_bits_q),
    .io_out_bits_invalid(quantizers_7_io_out_bits_invalid),
    .io_out_bits_tag(quantizers_7_io_out_bits_tag)
  );
  FlowSZPowerOfTwoQuantizerPipeline quantizers_8 (
    .clock(quantizers_8_clock),
    .reset(quantizers_8_reset),
    .io_in_ready(quantizers_8_io_in_ready),
    .io_in_valid(quantizers_8_io_in_valid),
    .io_in_bits_value(quantizers_8_io_in_bits_value),
    .io_in_bits_stepExponentOffset(quantizers_8_io_in_bits_stepExponentOffset),
    .io_in_bits_tag(quantizers_8_io_in_bits_tag),
    .io_out_ready(quantizers_8_io_out_ready),
    .io_out_valid(quantizers_8_io_out_valid),
    .io_out_bits_q(quantizers_8_io_out_bits_q),
    .io_out_bits_invalid(quantizers_8_io_out_bits_invalid),
    .io_out_bits_tag(quantizers_8_io_out_bits_tag)
  );
  FlowSZPowerOfTwoQuantizerPipeline quantizers_9 (
    .clock(quantizers_9_clock),
    .reset(quantizers_9_reset),
    .io_in_ready(quantizers_9_io_in_ready),
    .io_in_valid(quantizers_9_io_in_valid),
    .io_in_bits_value(quantizers_9_io_in_bits_value),
    .io_in_bits_stepExponentOffset(quantizers_9_io_in_bits_stepExponentOffset),
    .io_in_bits_tag(quantizers_9_io_in_bits_tag),
    .io_out_ready(quantizers_9_io_out_ready),
    .io_out_valid(quantizers_9_io_out_valid),
    .io_out_bits_q(quantizers_9_io_out_bits_q),
    .io_out_bits_invalid(quantizers_9_io_out_bits_invalid),
    .io_out_bits_tag(quantizers_9_io_out_bits_tag)
  );
  FlowSZPowerOfTwoQuantizerPipeline quantizers_10 (
    .clock(quantizers_10_clock),
    .reset(quantizers_10_reset),
    .io_in_ready(quantizers_10_io_in_ready),
    .io_in_valid(quantizers_10_io_in_valid),
    .io_in_bits_value(quantizers_10_io_in_bits_value),
    .io_in_bits_stepExponentOffset(quantizers_10_io_in_bits_stepExponentOffset),
    .io_in_bits_tag(quantizers_10_io_in_bits_tag),
    .io_out_ready(quantizers_10_io_out_ready),
    .io_out_valid(quantizers_10_io_out_valid),
    .io_out_bits_q(quantizers_10_io_out_bits_q),
    .io_out_bits_invalid(quantizers_10_io_out_bits_invalid),
    .io_out_bits_tag(quantizers_10_io_out_bits_tag)
  );
  FlowSZPowerOfTwoQuantizerPipeline quantizers_11 (
    .clock(quantizers_11_clock),
    .reset(quantizers_11_reset),
    .io_in_ready(quantizers_11_io_in_ready),
    .io_in_valid(quantizers_11_io_in_valid),
    .io_in_bits_value(quantizers_11_io_in_bits_value),
    .io_in_bits_stepExponentOffset(quantizers_11_io_in_bits_stepExponentOffset),
    .io_in_bits_tag(quantizers_11_io_in_bits_tag),
    .io_out_ready(quantizers_11_io_out_ready),
    .io_out_valid(quantizers_11_io_out_valid),
    .io_out_bits_q(quantizers_11_io_out_bits_q),
    .io_out_bits_invalid(quantizers_11_io_out_bits_invalid),
    .io_out_bits_tag(quantizers_11_io_out_bits_tag)
  );
  FlowSZPowerOfTwoQuantizerPipeline quantizers_12 (
    .clock(quantizers_12_clock),
    .reset(quantizers_12_reset),
    .io_in_ready(quantizers_12_io_in_ready),
    .io_in_valid(quantizers_12_io_in_valid),
    .io_in_bits_value(quantizers_12_io_in_bits_value),
    .io_in_bits_stepExponentOffset(quantizers_12_io_in_bits_stepExponentOffset),
    .io_in_bits_tag(quantizers_12_io_in_bits_tag),
    .io_out_ready(quantizers_12_io_out_ready),
    .io_out_valid(quantizers_12_io_out_valid),
    .io_out_bits_q(quantizers_12_io_out_bits_q),
    .io_out_bits_invalid(quantizers_12_io_out_bits_invalid),
    .io_out_bits_tag(quantizers_12_io_out_bits_tag)
  );
  FlowSZPowerOfTwoQuantizerPipeline quantizers_13 (
    .clock(quantizers_13_clock),
    .reset(quantizers_13_reset),
    .io_in_ready(quantizers_13_io_in_ready),
    .io_in_valid(quantizers_13_io_in_valid),
    .io_in_bits_value(quantizers_13_io_in_bits_value),
    .io_in_bits_stepExponentOffset(quantizers_13_io_in_bits_stepExponentOffset),
    .io_in_bits_tag(quantizers_13_io_in_bits_tag),
    .io_out_ready(quantizers_13_io_out_ready),
    .io_out_valid(quantizers_13_io_out_valid),
    .io_out_bits_q(quantizers_13_io_out_bits_q),
    .io_out_bits_invalid(quantizers_13_io_out_bits_invalid),
    .io_out_bits_tag(quantizers_13_io_out_bits_tag)
  );
  FlowSZPowerOfTwoQuantizerPipeline quantizers_14 (
    .clock(quantizers_14_clock),
    .reset(quantizers_14_reset),
    .io_in_ready(quantizers_14_io_in_ready),
    .io_in_valid(quantizers_14_io_in_valid),
    .io_in_bits_value(quantizers_14_io_in_bits_value),
    .io_in_bits_stepExponentOffset(quantizers_14_io_in_bits_stepExponentOffset),
    .io_in_bits_tag(quantizers_14_io_in_bits_tag),
    .io_out_ready(quantizers_14_io_out_ready),
    .io_out_valid(quantizers_14_io_out_valid),
    .io_out_bits_q(quantizers_14_io_out_bits_q),
    .io_out_bits_invalid(quantizers_14_io_out_bits_invalid),
    .io_out_bits_tag(quantizers_14_io_out_bits_tag)
  );
  FlowSZPowerOfTwoQuantizerPipeline quantizers_15 (
    .clock(quantizers_15_clock),
    .reset(quantizers_15_reset),
    .io_in_ready(quantizers_15_io_in_ready),
    .io_in_valid(quantizers_15_io_in_valid),
    .io_in_bits_value(quantizers_15_io_in_bits_value),
    .io_in_bits_stepExponentOffset(quantizers_15_io_in_bits_stepExponentOffset),
    .io_in_bits_tag(quantizers_15_io_in_bits_tag),
    .io_out_ready(quantizers_15_io_out_ready),
    .io_out_valid(quantizers_15_io_out_valid),
    .io_out_bits_q(quantizers_15_io_out_bits_q),
    .io_out_bits_invalid(quantizers_15_io_out_bits_invalid),
    .io_out_bits_tag(quantizers_15_io_out_bits_tag)
  );
  assign io_in_ready = quantizers_0_io_in_ready;
  assign io_block_valid = addressValid & needsRecord & _commitReady_T_6;
  assign io_block_bits_residuals_0 = decisionReg_anchored ? decisionReg_anchoredResidual0 : ordinary;
  assign io_block_bits_residuals_1 = decisionReg_anchored ? decisionReg_anchoredResidual1 : ordinary_1;
  assign io_block_bits_residuals_2 = decisionReg_useLz2 ? decisionReg_lz2_2 : decisionReg_lz1_2;
  assign io_block_bits_residuals_3 = decisionReg_useLz2 ? decisionReg_lz2_3 : decisionReg_lz1_3;
  assign io_block_bits_residuals_4 = decisionReg_useLz2 ? decisionReg_lz2_4 : decisionReg_lz1_4;
  assign io_block_bits_residuals_5 = decisionReg_useLz2 ? decisionReg_lz2_5 : decisionReg_lz1_5;
  assign io_block_bits_residuals_6 = decisionReg_useLz2 ? decisionReg_lz2_6 : decisionReg_lz1_6;
  assign io_block_bits_residuals_7 = decisionReg_useLz2 ? decisionReg_lz2_7 : decisionReg_lz1_7;
  assign io_block_bits_residuals_8 = decisionReg_useLz2 ? decisionReg_lz2_8 : decisionReg_lz1_8;
  assign io_block_bits_residuals_9 = decisionReg_useLz2 ? decisionReg_lz2_9 : decisionReg_lz1_9;
  assign io_block_bits_residuals_10 = decisionReg_useLz2 ? decisionReg_lz2_10 : decisionReg_lz1_10;
  assign io_block_bits_residuals_11 = decisionReg_useLz2 ? decisionReg_lz2_11 : decisionReg_lz1_11;
  assign io_block_bits_residuals_12 = decisionReg_useLz2 ? decisionReg_lz2_12 : decisionReg_lz1_12;
  assign io_block_bits_residuals_13 = decisionReg_useLz2 ? decisionReg_lz2_13 : decisionReg_lz1_13;
  assign io_block_bits_residuals_14 = decisionReg_useLz2 ? decisionReg_lz2_14 : decisionReg_lz1_14;
  assign io_block_bits_residuals_15 = decisionReg_useLz2 ? decisionReg_lz2_15 : decisionReg_lz1_15;
  assign io_block_bits_residuals_16 = decisionReg_useLz2 ? decisionReg_lz2_16 : decisionReg_lz1_16;
  assign io_block_bits_residuals_17 = decisionReg_useLz2 ? decisionReg_lz2_17 : decisionReg_lz1_17;
  assign io_block_bits_residuals_18 = decisionReg_useLz2 ? decisionReg_lz2_18 : decisionReg_lz1_18;
  assign io_block_bits_residuals_19 = decisionReg_useLz2 ? decisionReg_lz2_19 : decisionReg_lz1_19;
  assign io_block_bits_residuals_20 = decisionReg_useLz2 ? decisionReg_lz2_20 : decisionReg_lz1_20;
  assign io_block_bits_residuals_21 = decisionReg_useLz2 ? decisionReg_lz2_21 : decisionReg_lz1_21;
  assign io_block_bits_residuals_22 = decisionReg_useLz2 ? decisionReg_lz2_22 : decisionReg_lz1_22;
  assign io_block_bits_residuals_23 = decisionReg_useLz2 ? decisionReg_lz2_23 : decisionReg_lz1_23;
  assign io_block_bits_residuals_24 = decisionReg_useLz2 ? decisionReg_lz2_24 : decisionReg_lz1_24;
  assign io_block_bits_residuals_25 = decisionReg_useLz2 ? decisionReg_lz2_25 : decisionReg_lz1_25;
  assign io_block_bits_residuals_26 = decisionReg_useLz2 ? decisionReg_lz2_26 : decisionReg_lz1_26;
  assign io_block_bits_residuals_27 = decisionReg_useLz2 ? decisionReg_lz2_27 : decisionReg_lz1_27;
  assign io_block_bits_residuals_28 = decisionReg_useLz2 ? decisionReg_lz2_28 : decisionReg_lz1_28;
  assign io_block_bits_residuals_29 = decisionReg_useLz2 ? decisionReg_lz2_29 : decisionReg_lz1_29;
  assign io_block_bits_residuals_30 = decisionReg_useLz2 ? decisionReg_lz2_30 : decisionReg_lz1_30;
  assign io_block_bits_residuals_31 = decisionReg_useLz2 ? decisionReg_lz2_31 : decisionReg_lz1_31;
  assign io_block_bits_rate = decisionReg_rate;
  assign io_block_bits_address = addressReg;
  assign io_tileHeader_valid = addressValid & completesTile & ~chosenInvalid & _commitReady_T_3;
  assign io_tileHeader_bits_address = tileBase;
  assign io_tileHeader_bits_endAddress = tileHeaderEndAddress;
  assign io_tileHeader_bits_descriptors = {completedHeader_hi,completedHeader_lo};
  assign io_tileHeader_bits_anchor = isDecisionBlockZero ? decisionReg_anchor : tileAnchor;
  assign io_tileHeader_bits_anchored = isDecisionBlockZero ? decisionReg_anchored : tileAnchored;
  assign io_done_valid = doneValid;
  assign io_done_bits_compressedBytes = doneBytes;
  assign io_quantizerError = quantizerErrorReg;
  assign io_selectedIntMin = commitFire & decisionReg_invalid;
  assign io_busy = _io_busy_T_9 | doneValid;
  assign quantizers_0_clock = clock;
  assign quantizers_0_reset = reset | quantizerClear_0;
  assign quantizers_0_io_in_valid = io_in_valid;
  assign quantizers_0_io_in_bits_value = io_in_bits_values_0;
  assign quantizers_0_io_in_bits_stepExponentOffset = io_stepExponentOffset;
  assign quantizers_0_io_in_bits_tag = {quantizers_0_io_in_bits_tag_hi,quantizers_0_io_in_bits_tag_lo};
  assign quantizers_0_io_out_ready = ~residualValid | laneRateStageReady;
  assign quantizers_1_clock = clock;
  assign quantizers_1_reset = reset | quantizerClear_1;
  assign quantizers_1_io_in_valid = io_in_valid;
  assign quantizers_1_io_in_bits_value = io_in_bits_values_1;
  assign quantizers_1_io_in_bits_stepExponentOffset = io_stepExponentOffset;
  assign quantizers_1_io_in_bits_tag = {quantizers_1_io_in_bits_tag_hi,quantizers_0_io_in_bits_tag_lo};
  assign quantizers_1_io_out_ready = ~residualValid | laneRateStageReady;
  assign quantizers_2_clock = clock;
  assign quantizers_2_reset = reset | quantizerClear_2;
  assign quantizers_2_io_in_valid = io_in_valid;
  assign quantizers_2_io_in_bits_value = io_in_bits_values_2;
  assign quantizers_2_io_in_bits_stepExponentOffset = io_stepExponentOffset;
  assign quantizers_2_io_in_bits_tag = {quantizers_2_io_in_bits_tag_hi,quantizers_0_io_in_bits_tag_lo};
  assign quantizers_2_io_out_ready = ~residualValid | laneRateStageReady;
  assign quantizers_3_clock = clock;
  assign quantizers_3_reset = reset | quantizerClear_3;
  assign quantizers_3_io_in_valid = io_in_valid;
  assign quantizers_3_io_in_bits_value = io_in_bits_values_3;
  assign quantizers_3_io_in_bits_stepExponentOffset = io_stepExponentOffset;
  assign quantizers_3_io_in_bits_tag = {quantizers_3_io_in_bits_tag_hi,quantizers_0_io_in_bits_tag_lo};
  assign quantizers_3_io_out_ready = ~residualValid | laneRateStageReady;
  assign quantizers_4_clock = clock;
  assign quantizers_4_reset = reset | quantizerClear_4;
  assign quantizers_4_io_in_valid = io_in_valid;
  assign quantizers_4_io_in_bits_value = io_in_bits_values_4;
  assign quantizers_4_io_in_bits_stepExponentOffset = io_stepExponentOffset;
  assign quantizers_4_io_in_bits_tag = {quantizers_4_io_in_bits_tag_hi,quantizers_0_io_in_bits_tag_lo};
  assign quantizers_4_io_out_ready = ~residualValid | laneRateStageReady;
  assign quantizers_5_clock = clock;
  assign quantizers_5_reset = reset | quantizerClear_5;
  assign quantizers_5_io_in_valid = io_in_valid;
  assign quantizers_5_io_in_bits_value = io_in_bits_values_5;
  assign quantizers_5_io_in_bits_stepExponentOffset = io_stepExponentOffset;
  assign quantizers_5_io_in_bits_tag = {quantizers_5_io_in_bits_tag_hi,quantizers_0_io_in_bits_tag_lo};
  assign quantizers_5_io_out_ready = ~residualValid | laneRateStageReady;
  assign quantizers_6_clock = clock;
  assign quantizers_6_reset = reset | quantizerClear_6;
  assign quantizers_6_io_in_valid = io_in_valid;
  assign quantizers_6_io_in_bits_value = io_in_bits_values_6;
  assign quantizers_6_io_in_bits_stepExponentOffset = io_stepExponentOffset;
  assign quantizers_6_io_in_bits_tag = {quantizers_6_io_in_bits_tag_hi,quantizers_0_io_in_bits_tag_lo};
  assign quantizers_6_io_out_ready = ~residualValid | laneRateStageReady;
  assign quantizers_7_clock = clock;
  assign quantizers_7_reset = reset | quantizerClear_7;
  assign quantizers_7_io_in_valid = io_in_valid;
  assign quantizers_7_io_in_bits_value = io_in_bits_values_7;
  assign quantizers_7_io_in_bits_stepExponentOffset = io_stepExponentOffset;
  assign quantizers_7_io_in_bits_tag = {quantizers_7_io_in_bits_tag_hi,quantizers_0_io_in_bits_tag_lo};
  assign quantizers_7_io_out_ready = ~residualValid | laneRateStageReady;
  assign quantizers_8_clock = clock;
  assign quantizers_8_reset = reset | quantizerClear_8;
  assign quantizers_8_io_in_valid = io_in_valid;
  assign quantizers_8_io_in_bits_value = io_in_bits_values_8;
  assign quantizers_8_io_in_bits_stepExponentOffset = io_stepExponentOffset;
  assign quantizers_8_io_in_bits_tag = {quantizers_8_io_in_bits_tag_hi,quantizers_0_io_in_bits_tag_lo};
  assign quantizers_8_io_out_ready = ~residualValid | laneRateStageReady;
  assign quantizers_9_clock = clock;
  assign quantizers_9_reset = reset | quantizerClear_9;
  assign quantizers_9_io_in_valid = io_in_valid;
  assign quantizers_9_io_in_bits_value = io_in_bits_values_9;
  assign quantizers_9_io_in_bits_stepExponentOffset = io_stepExponentOffset;
  assign quantizers_9_io_in_bits_tag = {quantizers_9_io_in_bits_tag_hi,quantizers_0_io_in_bits_tag_lo};
  assign quantizers_9_io_out_ready = ~residualValid | laneRateStageReady;
  assign quantizers_10_clock = clock;
  assign quantizers_10_reset = reset | quantizerClear_10;
  assign quantizers_10_io_in_valid = io_in_valid;
  assign quantizers_10_io_in_bits_value = io_in_bits_values_10;
  assign quantizers_10_io_in_bits_stepExponentOffset = io_stepExponentOffset;
  assign quantizers_10_io_in_bits_tag = {quantizers_10_io_in_bits_tag_hi,quantizers_0_io_in_bits_tag_lo};
  assign quantizers_10_io_out_ready = ~residualValid | laneRateStageReady;
  assign quantizers_11_clock = clock;
  assign quantizers_11_reset = reset | quantizerClear_11;
  assign quantizers_11_io_in_valid = io_in_valid;
  assign quantizers_11_io_in_bits_value = io_in_bits_values_11;
  assign quantizers_11_io_in_bits_stepExponentOffset = io_stepExponentOffset;
  assign quantizers_11_io_in_bits_tag = {quantizers_11_io_in_bits_tag_hi,quantizers_0_io_in_bits_tag_lo};
  assign quantizers_11_io_out_ready = ~residualValid | laneRateStageReady;
  assign quantizers_12_clock = clock;
  assign quantizers_12_reset = reset | quantizerClear_12;
  assign quantizers_12_io_in_valid = io_in_valid;
  assign quantizers_12_io_in_bits_value = io_in_bits_values_12;
  assign quantizers_12_io_in_bits_stepExponentOffset = io_stepExponentOffset;
  assign quantizers_12_io_in_bits_tag = {quantizers_12_io_in_bits_tag_hi,quantizers_0_io_in_bits_tag_lo};
  assign quantizers_12_io_out_ready = ~residualValid | laneRateStageReady;
  assign quantizers_13_clock = clock;
  assign quantizers_13_reset = reset | quantizerClear_13;
  assign quantizers_13_io_in_valid = io_in_valid;
  assign quantizers_13_io_in_bits_value = io_in_bits_values_13;
  assign quantizers_13_io_in_bits_stepExponentOffset = io_stepExponentOffset;
  assign quantizers_13_io_in_bits_tag = {quantizers_13_io_in_bits_tag_hi,quantizers_0_io_in_bits_tag_lo};
  assign quantizers_13_io_out_ready = ~residualValid | laneRateStageReady;
  assign quantizers_14_clock = clock;
  assign quantizers_14_reset = reset | quantizerClear_14;
  assign quantizers_14_io_in_valid = io_in_valid;
  assign quantizers_14_io_in_bits_value = io_in_bits_values_14;
  assign quantizers_14_io_in_bits_stepExponentOffset = io_stepExponentOffset;
  assign quantizers_14_io_in_bits_tag = {quantizers_14_io_in_bits_tag_hi,quantizers_0_io_in_bits_tag_lo};
  assign quantizers_14_io_out_ready = ~residualValid | laneRateStageReady;
  assign quantizers_15_clock = clock;
  assign quantizers_15_reset = reset | quantizerClear_15;
  assign quantizers_15_io_in_valid = io_in_valid;
  assign quantizers_15_io_in_bits_value = io_in_bits_values_15;
  assign quantizers_15_io_in_bits_stepExponentOffset = io_stepExponentOffset;
  assign quantizers_15_io_in_bits_tag = {quantizers_15_io_in_bits_tag_hi,quantizers_0_io_in_bits_tag_lo};
  assign quantizers_15_io_out_ready = ~residualValid | laneRateStageReady;
  always @(posedge clock) begin
    quantizerClear_0 <= reset | io_clear;
    quantizerClear_1 <= reset | io_clear;
    quantizerClear_2 <= reset | io_clear;
    quantizerClear_3 <= reset | io_clear;
    quantizerClear_4 <= reset | io_clear;
    quantizerClear_5 <= reset | io_clear;
    quantizerClear_6 <= reset | io_clear;
    quantizerClear_7 <= reset | io_clear;
    quantizerClear_8 <= reset | io_clear;
    quantizerClear_9 <= reset | io_clear;
    quantizerClear_10 <= reset | io_clear;
    quantizerClear_11 <= reset | io_clear;
    quantizerClear_12 <= reset | io_clear;
    quantizerClear_13 <= reset | io_clear;
    quantizerClear_14 <= reset | io_clear;
    quantizerClear_15 <= reset | io_clear;
    if (reset) begin
      residualValid <= 1'h0;
    end else if (io_clear | io_start) begin
      residualValid <= 1'h0;
    end else if (residualStageReady) begin
      residualValid <= quantizerFire;
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_row <= quantRow;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lastFrameTile <= quantLastFrameTile;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_q0 <= quantizers_0_io_out_bits_q;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_q1 <= quantizers_1_io_out_bits_q;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz1_0 <= nextLz1_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz1_1 <= nextLz1_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz1_2 <= nextLz1_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz1_3 <= nextLz1_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz1_4 <= nextLz1_4;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz1_5 <= nextLz1_5;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz1_6 <= nextLz1_6;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz1_7 <= nextLz1_7;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz1_8 <= nextLz1_8;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz1_9 <= nextLz1_9;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz1_10 <= nextLz1_10;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz1_11 <= nextLz1_11;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz1_12 <= nextLz1_12;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz1_13 <= nextLz1_13;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz1_14 <= nextLz1_14;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz1_15 <= nextLz1_15;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz2_0 <= nextLz2_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz2_1 <= nextLz2_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz2_2 <= nextLz2_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz2_3 <= nextLz2_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz2_4 <= nextLz2_4;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz2_5 <= nextLz2_5;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz2_6 <= nextLz2_6;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz2_7 <= nextLz2_7;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz2_8 <= nextLz2_8;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz2_9 <= nextLz2_9;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz2_10 <= nextLz2_10;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz2_11 <= nextLz2_11;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz2_12 <= nextLz2_12;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz2_13 <= nextLz2_13;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz2_14 <= nextLz2_14;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (residualStageReady) begin
        if (quantizerFire) begin
          residualReg_lz2_15 <= nextLz2_15;
        end
      end
    end
    if (reset) begin
      laneRateValid <= 1'h0;
    end else if (io_clear | io_start) begin
      laneRateValid <= 1'h0;
    end else if (laneRateStageReady) begin
      laneRateValid <= residualValid;
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_row <= residualReg_row;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lastFrameTile <= residualReg_lastFrameTile;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_q0 <= residualReg_q0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_q1 <= residualReg_q1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1_0 <= residualReg_lz1_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1_1 <= residualReg_lz1_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1_2 <= residualReg_lz1_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1_3 <= residualReg_lz1_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1_4 <= residualReg_lz1_4;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1_5 <= residualReg_lz1_5;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1_6 <= residualReg_lz1_6;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1_7 <= residualReg_lz1_7;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1_8 <= residualReg_lz1_8;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1_9 <= residualReg_lz1_9;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1_10 <= residualReg_lz1_10;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1_11 <= residualReg_lz1_11;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1_12 <= residualReg_lz1_12;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1_13 <= residualReg_lz1_13;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1_14 <= residualReg_lz1_14;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1_15 <= residualReg_lz1_15;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2_0 <= residualReg_lz2_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2_1 <= residualReg_lz2_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2_2 <= residualReg_lz2_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2_3 <= residualReg_lz2_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2_4 <= residualReg_lz2_4;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2_5 <= residualReg_lz2_5;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2_6 <= residualReg_lz2_6;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2_7 <= residualReg_lz2_7;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2_8 <= residualReg_lz2_8;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2_9 <= residualReg_lz2_9;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2_10 <= residualReg_lz2_10;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2_11 <= residualReg_lz2_11;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2_12 <= residualReg_lz2_12;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2_13 <= residualReg_lz2_13;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2_14 <= residualReg_lz2_14;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2_15 <= residualReg_lz2_15;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1GroupMagnitudes_0 <= lz1GroupMagnitudes_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1GroupMagnitudes_1 <= lz1GroupMagnitudes_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1GroupMagnitudes_2 <= lz1GroupMagnitudes_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1GroupMagnitudes_3 <= lz1GroupMagnitudes_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2GroupMagnitudes_0 <= lz2GroupMagnitudes_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2GroupMagnitudes_1 <= lz2GroupMagnitudes_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2GroupMagnitudes_2 <= lz2GroupMagnitudes_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2GroupMagnitudes_3 <= lz2GroupMagnitudes_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1TailGroupMagnitudes_0 <= lz1TailGroupMagnitudes_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1TailGroupMagnitudes_1 <= lz1GroupMagnitudes_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1TailGroupMagnitudes_2 <= lz1GroupMagnitudes_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1TailGroupMagnitudes_3 <= lz1GroupMagnitudes_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2TailGroupMagnitudes_0 <= lz2TailGroupMagnitudes_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2TailGroupMagnitudes_1 <= lz2GroupMagnitudes_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2TailGroupMagnitudes_2 <= lz2GroupMagnitudes_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2TailGroupMagnitudes_3 <= lz2GroupMagnitudes_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1GroupIntMin <= lz1GroupIntMin;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2GroupIntMin <= lz2GroupIntMin;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz1TailGroupIntMin <= lz1TailGroupIntMin;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (laneRateStageReady) begin
        if (residualValid) begin
          laneRateReg_lz2TailGroupIntMin <= lz2TailGroupIntMin;
        end
      end
    end
    if (reset) begin
      groupRateValid <= 1'h0;
    end else if (io_clear | io_start) begin
      groupRateValid <= 1'h0;
    end else if (groupRateStageReady) begin
      groupRateValid <= laneRateValid;
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_row <= laneRateReg_row;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lastFrameTile <= laneRateReg_lastFrameTile;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_q0 <= laneRateReg_q0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_q1 <= laneRateReg_q1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz1_0 <= laneRateReg_lz1_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz1_1 <= laneRateReg_lz1_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz1_2 <= laneRateReg_lz1_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz1_3 <= laneRateReg_lz1_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz1_4 <= laneRateReg_lz1_4;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz1_5 <= laneRateReg_lz1_5;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz1_6 <= laneRateReg_lz1_6;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz1_7 <= laneRateReg_lz1_7;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz1_8 <= laneRateReg_lz1_8;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz1_9 <= laneRateReg_lz1_9;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz1_10 <= laneRateReg_lz1_10;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz1_11 <= laneRateReg_lz1_11;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz1_12 <= laneRateReg_lz1_12;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz1_13 <= laneRateReg_lz1_13;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz1_14 <= laneRateReg_lz1_14;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz1_15 <= laneRateReg_lz1_15;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz2_0 <= laneRateReg_lz2_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz2_1 <= laneRateReg_lz2_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz2_2 <= laneRateReg_lz2_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz2_3 <= laneRateReg_lz2_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz2_4 <= laneRateReg_lz2_4;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz2_5 <= laneRateReg_lz2_5;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz2_6 <= laneRateReg_lz2_6;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz2_7 <= laneRateReg_lz2_7;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz2_8 <= laneRateReg_lz2_8;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz2_9 <= laneRateReg_lz2_9;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz2_10 <= laneRateReg_lz2_10;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz2_11 <= laneRateReg_lz2_11;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz2_12 <= laneRateReg_lz2_12;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz2_13 <= laneRateReg_lz2_13;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz2_14 <= laneRateReg_lz2_14;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz2_15 <= laneRateReg_lz2_15;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz1Magnitude <= combinedLz1Magnitude;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz2Magnitude <= combinedLz2Magnitude;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz1TailMagnitude <= combinedLz1TailMagnitude;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz2TailMagnitude <= combinedLz2TailMagnitude;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz1IntMin <= |laneRateReg_lz1GroupIntMin;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz2IntMin <= |laneRateReg_lz2GroupIntMin;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz1TailIntMin <= |laneRateReg_lz1TailGroupIntMin;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (groupRateStageReady) begin
        if (laneRateValid) begin
          groupRateReg_lz2TailIntMin <= |laneRateReg_lz2TailGroupIntMin;
        end
      end
    end
    if (reset) begin
      rateValid <= 1'h0;
    end else if (io_clear | io_start) begin
      rateValid <= 1'h0;
    end else if (rateStageReady) begin
      rateValid <= groupRateValid;
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_row <= groupRateReg_row;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lastFrameTile <= groupRateReg_lastFrameTile;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_q0 <= groupRateReg_q0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_q1 <= groupRateReg_q1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz1_0 <= groupRateReg_lz1_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz1_1 <= groupRateReg_lz1_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz1_2 <= groupRateReg_lz1_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz1_3 <= groupRateReg_lz1_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz1_4 <= groupRateReg_lz1_4;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz1_5 <= groupRateReg_lz1_5;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz1_6 <= groupRateReg_lz1_6;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz1_7 <= groupRateReg_lz1_7;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz1_8 <= groupRateReg_lz1_8;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz1_9 <= groupRateReg_lz1_9;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz1_10 <= groupRateReg_lz1_10;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz1_11 <= groupRateReg_lz1_11;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz1_12 <= groupRateReg_lz1_12;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz1_13 <= groupRateReg_lz1_13;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz1_14 <= groupRateReg_lz1_14;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz1_15 <= groupRateReg_lz1_15;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz2_0 <= groupRateReg_lz2_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz2_1 <= groupRateReg_lz2_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz2_2 <= groupRateReg_lz2_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz2_3 <= groupRateReg_lz2_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz2_4 <= groupRateReg_lz2_4;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz2_5 <= groupRateReg_lz2_5;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz2_6 <= groupRateReg_lz2_6;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz2_7 <= groupRateReg_lz2_7;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz2_8 <= groupRateReg_lz2_8;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz2_9 <= groupRateReg_lz2_9;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz2_10 <= groupRateReg_lz2_10;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz2_11 <= groupRateReg_lz2_11;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz2_12 <= groupRateReg_lz2_12;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz2_13 <= groupRateReg_lz2_13;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz2_14 <= groupRateReg_lz2_14;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz2_15 <= groupRateReg_lz2_15;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          if (|groupRateReg_lz1Magnitude[30:0]) begin
            rateReg_lz1Rate <= _beatLz1Rate_rate_T_155;
          end else begin
            rateReg_lz1Rate <= 5'h0;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          if (|groupRateReg_lz2Magnitude[30:0]) begin
            rateReg_lz2Rate <= _beatLz2Rate_rate_T_155;
          end else begin
            rateReg_lz2Rate <= 5'h0;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz1IntMin <= groupRateReg_lz1IntMin;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz2IntMin <= groupRateReg_lz2IntMin;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          if (|groupRateReg_lz1TailMagnitude[30:0]) begin
            rateReg_lz1TailRate <= _beatLz1TailRate_rate_T_155;
          end else begin
            rateReg_lz1TailRate <= 5'h0;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          if (|groupRateReg_lz2TailMagnitude[30:0]) begin
            rateReg_lz2TailRate <= _beatLz2TailRate_rate_T_155;
          end else begin
            rateReg_lz2TailRate <= 5'h0;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz1TailIntMin <= groupRateReg_lz1TailIntMin;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateStageReady) begin
        if (groupRateValid) begin
          rateReg_lz2TailIntMin <= groupRateReg_lz2TailIntMin;
        end
      end
    end
    if (reset) begin
      summaryValid <= 1'h0;
    end else if (io_clear | io_start) begin
      summaryValid <= 1'h0;
    end else if (summaryStageReady) begin
      summaryValid <= rateFire & rateRowInBlock;
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_block <= rateBlock;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lastFrameTile <= rateReg_lastFrameTile;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_q0 <= tileQ0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_q1 <= tileQ1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_0 <= partialLz1_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_1 <= partialLz1_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_2 <= partialLz1_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_3 <= partialLz1_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_4 <= partialLz1_4;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_5 <= partialLz1_5;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_6 <= partialLz1_6;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_7 <= partialLz1_7;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_8 <= partialLz1_8;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_9 <= partialLz1_9;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_10 <= partialLz1_10;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_11 <= partialLz1_11;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_12 <= partialLz1_12;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_13 <= partialLz1_13;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_14 <= partialLz1_14;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_15 <= partialLz1_15;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_16 <= rateReg_lz1_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_17 <= rateReg_lz1_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_18 <= rateReg_lz1_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_19 <= rateReg_lz1_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_20 <= rateReg_lz1_4;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_21 <= rateReg_lz1_5;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_22 <= rateReg_lz1_6;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_23 <= rateReg_lz1_7;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_24 <= rateReg_lz1_8;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_25 <= rateReg_lz1_9;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_26 <= rateReg_lz1_10;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_27 <= rateReg_lz1_11;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_28 <= rateReg_lz1_12;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_29 <= rateReg_lz1_13;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_30 <= rateReg_lz1_14;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz1_31 <= rateReg_lz1_15;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_0 <= partialLz2_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_1 <= partialLz2_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_2 <= partialLz2_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_3 <= partialLz2_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_4 <= partialLz2_4;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_5 <= partialLz2_5;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_6 <= partialLz2_6;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_7 <= partialLz2_7;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_8 <= partialLz2_8;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_9 <= partialLz2_9;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_10 <= partialLz2_10;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_11 <= partialLz2_11;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_12 <= partialLz2_12;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_13 <= partialLz2_13;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_14 <= partialLz2_14;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_15 <= partialLz2_15;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_16 <= rateReg_lz2_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_17 <= rateReg_lz2_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_18 <= rateReg_lz2_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_19 <= rateReg_lz2_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_20 <= rateReg_lz2_4;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_21 <= rateReg_lz2_5;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_22 <= rateReg_lz2_6;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_23 <= rateReg_lz2_7;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_24 <= rateReg_lz2_8;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_25 <= rateReg_lz2_9;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_26 <= rateReg_lz2_10;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_27 <= rateReg_lz2_11;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_28 <= rateReg_lz2_12;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_29 <= rateReg_lz2_13;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_30 <= rateReg_lz2_14;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          summaryReg_lz2_31 <= rateReg_lz2_15;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          if (firstRowOfBlock) begin
            summaryReg_lz1Rate <= rateReg_lz1Rate;
          end else begin
            summaryReg_lz1Rate <= _fullLz1Rate_T_1;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          if (firstRowOfBlock) begin
            summaryReg_lz2Rate <= rateReg_lz2Rate;
          end else begin
            summaryReg_lz2Rate <= _fullLz2Rate_T_1;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          if (firstRowOfBlock) begin
            summaryReg_lz1IntMin <= rateReg_lz1IntMin;
          end else begin
            summaryReg_lz1IntMin <= _fullLz1IntMin_T;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          if (firstRowOfBlock) begin
            summaryReg_lz2IntMin <= rateReg_lz2IntMin;
          end else begin
            summaryReg_lz2IntMin <= _fullLz2IntMin_T;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          if (firstRowOfBlock) begin
            summaryReg_lz1TailRate <= rateReg_lz1TailRate;
          end else begin
            summaryReg_lz1TailRate <= _fullLz1TailRate_T_1;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          if (firstRowOfBlock) begin
            summaryReg_lz2TailRate <= rateReg_lz2TailRate;
          end else begin
            summaryReg_lz2TailRate <= _fullLz2TailRate_T_1;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          if (firstRowOfBlock) begin
            summaryReg_lz1TailIntMin <= rateReg_lz1TailIntMin;
          end else begin
            summaryReg_lz1TailIntMin <= _fullLz1TailIntMin_T;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (summaryStageReady) begin
        if (_summaryValid_T) begin
          if (firstRowOfBlock) begin
            summaryReg_lz2TailIntMin <= rateReg_lz2TailIntMin;
          end else begin
            summaryReg_lz2TailIntMin <= _fullLz2TailIntMin_T;
          end
        end
      end
    end
    if (reset) begin
      deltaValid <= 1'h0;
    end else if (io_clear | io_start) begin
      deltaValid <= 1'h0;
    end else if (~deltaValid) begin
      deltaValid <= _GEN_541;
    end else if (metricsStageReady) begin
      deltaValid <= 1'h0;
    end
    if (!(io_clear | io_start)) begin
      if (~deltaValid) begin
        if (summaryValid) begin
          deltaReg_q0 <= summaryReg_q0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (~deltaValid) begin
        if (summaryValid) begin
          deltaReg_balancedAnchorValue <= _deltaReg_balancedAnchorValue_T_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (~deltaValid) begin
        if (summaryValid) begin
          deltaReg_delta <= summaryDelta;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (~deltaValid) begin
        if (summaryValid) begin
          deltaReg_halfDelta <= summaryHalfDelta;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (~deltaValid) begin
        if (summaryValid) begin
          deltaReg_otherHalf <= summaryOtherHalf;
        end
      end
    end
    if (reset) begin
      metricsValid <= 1'h0;
    end else if (io_clear | io_start) begin
      metricsValid <= 1'h0;
    end else if (metricsStageReady) begin
      metricsValid <= deltaValid & summaryValid;
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_block <= summaryReg_block;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lastFrameTile <= summaryReg_lastFrameTile;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_0 <= summaryReg_lz1_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_1 <= summaryReg_lz1_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_2 <= summaryReg_lz1_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_3 <= summaryReg_lz1_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_4 <= summaryReg_lz1_4;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_5 <= summaryReg_lz1_5;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_6 <= summaryReg_lz1_6;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_7 <= summaryReg_lz1_7;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_8 <= summaryReg_lz1_8;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_9 <= summaryReg_lz1_9;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_10 <= summaryReg_lz1_10;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_11 <= summaryReg_lz1_11;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_12 <= summaryReg_lz1_12;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_13 <= summaryReg_lz1_13;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_14 <= summaryReg_lz1_14;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_15 <= summaryReg_lz1_15;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_16 <= summaryReg_lz1_16;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_17 <= summaryReg_lz1_17;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_18 <= summaryReg_lz1_18;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_19 <= summaryReg_lz1_19;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_20 <= summaryReg_lz1_20;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_21 <= summaryReg_lz1_21;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_22 <= summaryReg_lz1_22;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_23 <= summaryReg_lz1_23;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_24 <= summaryReg_lz1_24;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_25 <= summaryReg_lz1_25;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_26 <= summaryReg_lz1_26;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_27 <= summaryReg_lz1_27;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_28 <= summaryReg_lz1_28;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_29 <= summaryReg_lz1_29;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_30 <= summaryReg_lz1_30;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1_31 <= summaryReg_lz1_31;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_0 <= summaryReg_lz2_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_1 <= summaryReg_lz2_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_2 <= summaryReg_lz2_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_3 <= summaryReg_lz2_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_4 <= summaryReg_lz2_4;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_5 <= summaryReg_lz2_5;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_6 <= summaryReg_lz2_6;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_7 <= summaryReg_lz2_7;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_8 <= summaryReg_lz2_8;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_9 <= summaryReg_lz2_9;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_10 <= summaryReg_lz2_10;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_11 <= summaryReg_lz2_11;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_12 <= summaryReg_lz2_12;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_13 <= summaryReg_lz2_13;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_14 <= summaryReg_lz2_14;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_15 <= summaryReg_lz2_15;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_16 <= summaryReg_lz2_16;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_17 <= summaryReg_lz2_17;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_18 <= summaryReg_lz2_18;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_19 <= summaryReg_lz2_19;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_20 <= summaryReg_lz2_20;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_21 <= summaryReg_lz2_21;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_22 <= summaryReg_lz2_22;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_23 <= summaryReg_lz2_23;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_24 <= summaryReg_lz2_24;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_25 <= summaryReg_lz2_25;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_26 <= summaryReg_lz2_26;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_27 <= summaryReg_lz2_27;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_28 <= summaryReg_lz2_28;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_29 <= summaryReg_lz2_29;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_30 <= summaryReg_lz2_30;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2_31 <= summaryReg_lz2_31;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1Rate <= summaryReg_lz1Rate;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2Rate <= summaryReg_lz2Rate;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1IntMin <= summaryReg_lz1IntMin;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2IntMin <= summaryReg_lz2IntMin;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1TailRate <= summaryReg_lz1TailRate;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2TailRate <= summaryReg_lz2TailRate;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz1TailIntMin <= summaryReg_lz1TailIntMin;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_lz2TailIntMin <= summaryReg_lz2TailIntMin;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_q0 <= deltaReg_q0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_balancedAnchorValue <= deltaReg_balancedAnchorValue;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_delta <= deltaReg_delta;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_halfDelta <= deltaReg_halfDelta;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          metricsReg_otherHalf <= deltaReg_otherHalf;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          if (|_deltaRate_T_7[30:0]) begin
            metricsReg_deltaRate <= _deltaRate_rate_T_155;
          end else begin
            metricsReg_deltaRate <= 5'h0;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          if (|_halfRate_T_7[30:0]) begin
            metricsReg_halfRate <= _halfRate_rate_T_155;
          end else begin
            metricsReg_halfRate <= 5'h0;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (metricsStageReady) begin
        if (_metricsValid_T) begin
          if (|_otherHalfRate_T_7[30:0]) begin
            metricsReg_otherHalfRate <= _otherHalfRate_rate_T_155;
          end else begin
            metricsReg_otherHalfRate <= 5'h0;
          end
        end
      end
    end
    if (reset) begin
      candidateValid <= 1'h0;
    end else if (io_clear | io_start) begin
      candidateValid <= 1'h0;
    end else if (candidateStageReady) begin
      candidateValid <= metricsValid;
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_block <= metricsReg_block;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lastFrameTile <= metricsReg_lastFrameTile;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_0 <= metricsReg_lz1_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_1 <= metricsReg_lz1_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_2 <= metricsReg_lz1_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_3 <= metricsReg_lz1_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_4 <= metricsReg_lz1_4;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_5 <= metricsReg_lz1_5;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_6 <= metricsReg_lz1_6;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_7 <= metricsReg_lz1_7;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_8 <= metricsReg_lz1_8;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_9 <= metricsReg_lz1_9;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_10 <= metricsReg_lz1_10;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_11 <= metricsReg_lz1_11;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_12 <= metricsReg_lz1_12;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_13 <= metricsReg_lz1_13;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_14 <= metricsReg_lz1_14;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_15 <= metricsReg_lz1_15;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_16 <= metricsReg_lz1_16;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_17 <= metricsReg_lz1_17;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_18 <= metricsReg_lz1_18;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_19 <= metricsReg_lz1_19;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_20 <= metricsReg_lz1_20;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_21 <= metricsReg_lz1_21;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_22 <= metricsReg_lz1_22;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_23 <= metricsReg_lz1_23;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_24 <= metricsReg_lz1_24;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_25 <= metricsReg_lz1_25;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_26 <= metricsReg_lz1_26;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_27 <= metricsReg_lz1_27;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_28 <= metricsReg_lz1_28;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_29 <= metricsReg_lz1_29;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_30 <= metricsReg_lz1_30;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz1_31 <= metricsReg_lz1_31;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_0 <= metricsReg_lz2_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_1 <= metricsReg_lz2_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_2 <= metricsReg_lz2_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_3 <= metricsReg_lz2_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_4 <= metricsReg_lz2_4;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_5 <= metricsReg_lz2_5;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_6 <= metricsReg_lz2_6;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_7 <= metricsReg_lz2_7;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_8 <= metricsReg_lz2_8;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_9 <= metricsReg_lz2_9;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_10 <= metricsReg_lz2_10;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_11 <= metricsReg_lz2_11;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_12 <= metricsReg_lz2_12;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_13 <= metricsReg_lz2_13;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_14 <= metricsReg_lz2_14;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_15 <= metricsReg_lz2_15;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_16 <= metricsReg_lz2_16;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_17 <= metricsReg_lz2_17;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_18 <= metricsReg_lz2_18;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_19 <= metricsReg_lz2_19;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_20 <= metricsReg_lz2_20;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_21 <= metricsReg_lz2_21;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_22 <= metricsReg_lz2_22;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_23 <= metricsReg_lz2_23;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_24 <= metricsReg_lz2_24;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_25 <= metricsReg_lz2_25;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_26 <= metricsReg_lz2_26;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_27 <= metricsReg_lz2_27;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_28 <= metricsReg_lz2_28;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_29 <= metricsReg_lz2_29;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_30 <= metricsReg_lz2_30;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_lz2_31 <= metricsReg_lz2_31;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_plain_useLz2 <= choose2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          if (choose2) begin
            candidateReg_plain_rate <= metricsReg_lz2Rate;
          end else begin
            candidateReg_plain_rate <= metricsReg_lz1Rate;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          if (choose2) begin
            candidateReg_plain_words <= words2;
          end else begin
            candidateReg_plain_words <= words1;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_plain_invalid <= invalid;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_q0Anchor_useLz2 <= choose2_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          if (choose2_1) begin
            candidateReg_q0Anchor_rate <= _T_33;
          end else begin
            candidateReg_q0Anchor_rate <= metricsReg_lz1TailRate;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          if (choose2_1) begin
            candidateReg_q0Anchor_words <= words2_1;
          end else begin
            candidateReg_q0Anchor_words <= words1_1;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_q0Anchor_invalid <= invalid_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_balancedAnchor_useLz2 <= choose2_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          if (choose2_2) begin
            candidateReg_balancedAnchor_rate <= _T_43;
          end else begin
            candidateReg_balancedAnchor_rate <= _T_37;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          if (choose2_2) begin
            candidateReg_balancedAnchor_words <= words2_2;
          end else begin
            candidateReg_balancedAnchor_words <= words1_2;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_balancedAnchor_invalid <= invalid_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_q0 <= metricsReg_q0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_balancedAnchorValue <= metricsReg_balancedAnchorValue;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_delta <= metricsReg_delta;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_halfDelta <= metricsReg_halfDelta;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (candidateStageReady) begin
        if (metricsValid) begin
          candidateReg_otherHalf <= metricsReg_otherHalf;
        end
      end
    end
    if (reset) begin
      choiceValid <= 1'h0;
    end else if (io_clear | io_start) begin
      choiceValid <= 1'h0;
    end else if (choiceStageReady) begin
      choiceValid <= candidateValid;
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_block <= candidateReg_block;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lastFrameTile <= candidateReg_lastFrameTile;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_0 <= candidateReg_lz1_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_1 <= candidateReg_lz1_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_2 <= candidateReg_lz1_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_3 <= candidateReg_lz1_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_4 <= candidateReg_lz1_4;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_5 <= candidateReg_lz1_5;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_6 <= candidateReg_lz1_6;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_7 <= candidateReg_lz1_7;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_8 <= candidateReg_lz1_8;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_9 <= candidateReg_lz1_9;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_10 <= candidateReg_lz1_10;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_11 <= candidateReg_lz1_11;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_12 <= candidateReg_lz1_12;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_13 <= candidateReg_lz1_13;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_14 <= candidateReg_lz1_14;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_15 <= candidateReg_lz1_15;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_16 <= candidateReg_lz1_16;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_17 <= candidateReg_lz1_17;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_18 <= candidateReg_lz1_18;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_19 <= candidateReg_lz1_19;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_20 <= candidateReg_lz1_20;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_21 <= candidateReg_lz1_21;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_22 <= candidateReg_lz1_22;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_23 <= candidateReg_lz1_23;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_24 <= candidateReg_lz1_24;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_25 <= candidateReg_lz1_25;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_26 <= candidateReg_lz1_26;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_27 <= candidateReg_lz1_27;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_28 <= candidateReg_lz1_28;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_29 <= candidateReg_lz1_29;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_30 <= candidateReg_lz1_30;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz1_31 <= candidateReg_lz1_31;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_0 <= candidateReg_lz2_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_1 <= candidateReg_lz2_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_2 <= candidateReg_lz2_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_3 <= candidateReg_lz2_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_4 <= candidateReg_lz2_4;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_5 <= candidateReg_lz2_5;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_6 <= candidateReg_lz2_6;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_7 <= candidateReg_lz2_7;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_8 <= candidateReg_lz2_8;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_9 <= candidateReg_lz2_9;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_10 <= candidateReg_lz2_10;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_11 <= candidateReg_lz2_11;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_12 <= candidateReg_lz2_12;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_13 <= candidateReg_lz2_13;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_14 <= candidateReg_lz2_14;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_15 <= candidateReg_lz2_15;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_16 <= candidateReg_lz2_16;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_17 <= candidateReg_lz2_17;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_18 <= candidateReg_lz2_18;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_19 <= candidateReg_lz2_19;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_20 <= candidateReg_lz2_20;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_21 <= candidateReg_lz2_21;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_22 <= candidateReg_lz2_22;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_23 <= candidateReg_lz2_23;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_24 <= candidateReg_lz2_24;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_25 <= candidateReg_lz2_25;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_26 <= candidateReg_lz2_26;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_27 <= candidateReg_lz2_27;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_28 <= candidateReg_lz2_28;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_29 <= candidateReg_lz2_29;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_30 <= candidateReg_lz2_30;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_lz2_31 <= candidateReg_lz2_31;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_plain_useLz2 <= candidateReg_plain_useLz2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_plain_rate <= candidateReg_plain_rate;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_plain_words <= candidateReg_plain_words;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_plain_invalid <= candidateReg_plain_invalid;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          if (chooseBalanced) begin
            choiceReg_anchor_useLz2 <= candidateReg_balancedAnchor_useLz2;
          end else begin
            choiceReg_anchor_useLz2 <= candidateReg_q0Anchor_useLz2;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          if (chooseBalanced) begin
            choiceReg_anchor_rate <= candidateReg_balancedAnchor_rate;
          end else begin
            choiceReg_anchor_rate <= candidateReg_q0Anchor_rate;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          if (chooseBalanced) begin
            choiceReg_anchor_words <= candidateReg_balancedAnchor_words;
          end else begin
            choiceReg_anchor_words <= candidateReg_q0Anchor_words;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          if (chooseBalanced) begin
            choiceReg_anchor_invalid <= candidateReg_balancedAnchor_invalid;
          end else begin
            choiceReg_anchor_invalid <= candidateReg_q0Anchor_invalid;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_balanced <= chooseBalanced;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          if (chooseBalanced) begin
            choiceReg_anchorValue <= candidateReg_balancedAnchorValue;
          end else begin
            choiceReg_anchorValue <= candidateReg_q0;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_delta <= candidateReg_delta;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_halfDelta <= candidateReg_halfDelta;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (choiceStageReady) begin
        if (candidateValid) begin
          choiceReg_otherHalf <= candidateReg_otherHalf;
        end
      end
    end
    if (reset) begin
      decisionValid <= 1'h0;
    end else if (io_clear | io_start) begin
      decisionValid <= 1'h0;
    end else if (decisionStageReady) begin
      decisionValid <= choiceValid;
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_block <= choiceReg_block;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lastFrameTile <= choiceReg_lastFrameTile;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_0 <= choiceReg_lz1_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_1 <= choiceReg_lz1_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_2 <= choiceReg_lz1_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_3 <= choiceReg_lz1_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_4 <= choiceReg_lz1_4;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_5 <= choiceReg_lz1_5;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_6 <= choiceReg_lz1_6;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_7 <= choiceReg_lz1_7;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_8 <= choiceReg_lz1_8;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_9 <= choiceReg_lz1_9;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_10 <= choiceReg_lz1_10;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_11 <= choiceReg_lz1_11;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_12 <= choiceReg_lz1_12;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_13 <= choiceReg_lz1_13;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_14 <= choiceReg_lz1_14;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_15 <= choiceReg_lz1_15;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_16 <= choiceReg_lz1_16;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_17 <= choiceReg_lz1_17;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_18 <= choiceReg_lz1_18;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_19 <= choiceReg_lz1_19;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_20 <= choiceReg_lz1_20;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_21 <= choiceReg_lz1_21;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_22 <= choiceReg_lz1_22;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_23 <= choiceReg_lz1_23;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_24 <= choiceReg_lz1_24;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_25 <= choiceReg_lz1_25;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_26 <= choiceReg_lz1_26;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_27 <= choiceReg_lz1_27;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_28 <= choiceReg_lz1_28;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_29 <= choiceReg_lz1_29;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_30 <= choiceReg_lz1_30;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz1_31 <= choiceReg_lz1_31;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_0 <= choiceReg_lz2_0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_1 <= choiceReg_lz2_1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_2 <= choiceReg_lz2_2;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_3 <= choiceReg_lz2_3;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_4 <= choiceReg_lz2_4;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_5 <= choiceReg_lz2_5;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_6 <= choiceReg_lz2_6;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_7 <= choiceReg_lz2_7;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_8 <= choiceReg_lz2_8;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_9 <= choiceReg_lz2_9;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_10 <= choiceReg_lz2_10;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_11 <= choiceReg_lz2_11;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_12 <= choiceReg_lz2_12;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_13 <= choiceReg_lz2_13;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_14 <= choiceReg_lz2_14;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_15 <= choiceReg_lz2_15;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_16 <= choiceReg_lz2_16;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_17 <= choiceReg_lz2_17;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_18 <= choiceReg_lz2_18;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_19 <= choiceReg_lz2_19;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_20 <= choiceReg_lz2_20;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_21 <= choiceReg_lz2_21;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_22 <= choiceReg_lz2_22;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_23 <= choiceReg_lz2_23;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_24 <= choiceReg_lz2_24;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_25 <= choiceReg_lz2_25;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_26 <= choiceReg_lz2_26;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_27 <= choiceReg_lz2_27;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_28 <= choiceReg_lz2_28;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_29 <= choiceReg_lz2_29;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_30 <= choiceReg_lz2_30;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_lz2_31 <= choiceReg_lz2_31;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          if (_chosenLz2_T) begin
            decisionReg_useLz2 <= choiceReg_anchor_useLz2;
          end else begin
            decisionReg_useLz2 <= choiceReg_plain_useLz2;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          if (_chosenLz2_T) begin
            decisionReg_rate <= choiceReg_anchor_rate;
          end else begin
            decisionReg_rate <= choiceReg_plain_rate;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          if (_chosenLz2_T) begin
            decisionReg_invalid <= choiceReg_anchor_invalid;
          end else begin
            decisionReg_invalid <= choiceReg_plain_invalid;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_anchored <= _chosenLz2_T;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          decisionReg_anchor <= choiceReg_anchorValue;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          if (choiceReg_balanced) begin
            decisionReg_anchoredResidual0 <= choiceReg_halfDelta;
          end else begin
            decisionReg_anchoredResidual0 <= 32'h0;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (decisionStageReady) begin
        if (choiceValid) begin
          if (chosenLz2) begin
            decisionReg_anchoredResidual1 <= _decisionReg_anchoredResidual1_T;
          end else begin
            decisionReg_anchoredResidual1 <= choiceReg_lz1_1;
          end
        end
      end
    end
    if (reset) begin
      quantizerErrorReg <= 1'h0;
    end else if (io_clear | io_start) begin
      quantizerErrorReg <= 1'h0;
    end else begin
      quantizerErrorReg <= quantizerFire & anyQuantizerInvalid;
    end
    if (reset) begin
      previous1 <= 32'h0;
    end else if (io_clear | io_start) begin
      previous1 <= 32'h0;
    end else if (successfulQuantizerFire) begin
      previous1 <= quantizers_15_io_out_bits_q;
    end
    if (reset) begin
      previous2 <= 32'h0;
    end else if (io_clear | io_start) begin
      previous2 <= 32'h0;
    end else if (successfulQuantizerFire) begin
      previous2 <= quantizers_14_io_out_bits_q;
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'h0 == _T_284[3:0]) begin
            partialLz1_0 <= rateReg_lz1_15;
          end else begin
            partialLz1_0 <= _GEN_1650;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'h1 == _T_284[3:0]) begin
            partialLz1_1 <= rateReg_lz1_15;
          end else begin
            partialLz1_1 <= _GEN_1651;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'h2 == _T_284[3:0]) begin
            partialLz1_2 <= rateReg_lz1_15;
          end else begin
            partialLz1_2 <= _GEN_1652;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'h3 == _T_284[3:0]) begin
            partialLz1_3 <= rateReg_lz1_15;
          end else begin
            partialLz1_3 <= _GEN_1653;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'h4 == _T_284[3:0]) begin
            partialLz1_4 <= rateReg_lz1_15;
          end else begin
            partialLz1_4 <= _GEN_1654;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'h5 == _T_284[3:0]) begin
            partialLz1_5 <= rateReg_lz1_15;
          end else begin
            partialLz1_5 <= _GEN_1655;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'h6 == _T_284[3:0]) begin
            partialLz1_6 <= rateReg_lz1_15;
          end else begin
            partialLz1_6 <= _GEN_1656;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'h7 == _T_284[3:0]) begin
            partialLz1_7 <= rateReg_lz1_15;
          end else begin
            partialLz1_7 <= _GEN_1657;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'h8 == _T_284[3:0]) begin
            partialLz1_8 <= rateReg_lz1_15;
          end else begin
            partialLz1_8 <= _GEN_1658;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'h9 == _T_284[3:0]) begin
            partialLz1_9 <= rateReg_lz1_15;
          end else begin
            partialLz1_9 <= _GEN_1659;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'ha == _T_284[3:0]) begin
            partialLz1_10 <= rateReg_lz1_15;
          end else begin
            partialLz1_10 <= _GEN_1660;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'hb == _T_284[3:0]) begin
            partialLz1_11 <= rateReg_lz1_15;
          end else begin
            partialLz1_11 <= _GEN_1661;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'hc == _T_284[3:0]) begin
            partialLz1_12 <= rateReg_lz1_15;
          end else begin
            partialLz1_12 <= _GEN_1662;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'hd == _T_284[3:0]) begin
            partialLz1_13 <= rateReg_lz1_15;
          end else begin
            partialLz1_13 <= _GEN_1663;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'he == _T_284[3:0]) begin
            partialLz1_14 <= rateReg_lz1_15;
          end else begin
            partialLz1_14 <= _GEN_1664;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'hf == _T_284[3:0]) begin
            partialLz1_15 <= rateReg_lz1_15;
          end else begin
            partialLz1_15 <= _GEN_1665;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'h0 == _T_284[3:0]) begin
            partialLz2_0 <= rateReg_lz2_15;
          end else begin
            partialLz2_0 <= _GEN_1666;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'h1 == _T_284[3:0]) begin
            partialLz2_1 <= rateReg_lz2_15;
          end else begin
            partialLz2_1 <= _GEN_1667;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'h2 == _T_284[3:0]) begin
            partialLz2_2 <= rateReg_lz2_15;
          end else begin
            partialLz2_2 <= _GEN_1668;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'h3 == _T_284[3:0]) begin
            partialLz2_3 <= rateReg_lz2_15;
          end else begin
            partialLz2_3 <= _GEN_1669;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'h4 == _T_284[3:0]) begin
            partialLz2_4 <= rateReg_lz2_15;
          end else begin
            partialLz2_4 <= _GEN_1670;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'h5 == _T_284[3:0]) begin
            partialLz2_5 <= rateReg_lz2_15;
          end else begin
            partialLz2_5 <= _GEN_1671;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'h6 == _T_284[3:0]) begin
            partialLz2_6 <= rateReg_lz2_15;
          end else begin
            partialLz2_6 <= _GEN_1672;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'h7 == _T_284[3:0]) begin
            partialLz2_7 <= rateReg_lz2_15;
          end else begin
            partialLz2_7 <= _GEN_1673;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'h8 == _T_284[3:0]) begin
            partialLz2_8 <= rateReg_lz2_15;
          end else begin
            partialLz2_8 <= _GEN_1674;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'h9 == _T_284[3:0]) begin
            partialLz2_9 <= rateReg_lz2_15;
          end else begin
            partialLz2_9 <= _GEN_1675;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'ha == _T_284[3:0]) begin
            partialLz2_10 <= rateReg_lz2_15;
          end else begin
            partialLz2_10 <= _GEN_1676;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'hb == _T_284[3:0]) begin
            partialLz2_11 <= rateReg_lz2_15;
          end else begin
            partialLz2_11 <= _GEN_1677;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'hc == _T_284[3:0]) begin
            partialLz2_12 <= rateReg_lz2_15;
          end else begin
            partialLz2_12 <= _GEN_1678;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'hd == _T_284[3:0]) begin
            partialLz2_13 <= rateReg_lz2_15;
          end else begin
            partialLz2_13 <= _GEN_1679;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'he == _T_284[3:0]) begin
            partialLz2_14 <= rateReg_lz2_15;
          end else begin
            partialLz2_14 <= _GEN_1680;
          end
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (firstRowOfBlock) begin
          if (4'hf == _T_284[3:0]) begin
            partialLz2_15 <= rateReg_lz2_15;
          end else begin
            partialLz2_15 <= _GEN_1681;
          end
        end
      end
    end
    if (reset) begin
      accumulatedLz1Rate <= 5'h0;
    end else if (io_clear | io_start) begin
      accumulatedLz1Rate <= 5'h0;
    end else if (rateFire) begin
      if (firstRowOfBlock) begin
        accumulatedLz1Rate <= rateReg_lz1Rate;
      end else begin
        accumulatedLz1Rate <= fullLz1Rate;
      end
    end
    if (reset) begin
      accumulatedLz2Rate <= 5'h0;
    end else if (io_clear | io_start) begin
      accumulatedLz2Rate <= 5'h0;
    end else if (rateFire) begin
      if (firstRowOfBlock) begin
        accumulatedLz2Rate <= rateReg_lz2Rate;
      end else begin
        accumulatedLz2Rate <= fullLz2Rate;
      end
    end
    if (reset) begin
      accumulatedLz1IntMin <= 1'h0;
    end else if (io_clear | io_start) begin
      accumulatedLz1IntMin <= 1'h0;
    end else if (rateFire) begin
      if (firstRowOfBlock) begin
        accumulatedLz1IntMin <= rateReg_lz1IntMin;
      end else begin
        accumulatedLz1IntMin <= fullLz1IntMin;
      end
    end
    if (reset) begin
      accumulatedLz2IntMin <= 1'h0;
    end else if (io_clear | io_start) begin
      accumulatedLz2IntMin <= 1'h0;
    end else if (rateFire) begin
      if (firstRowOfBlock) begin
        accumulatedLz2IntMin <= rateReg_lz2IntMin;
      end else begin
        accumulatedLz2IntMin <= fullLz2IntMin;
      end
    end
    if (reset) begin
      accumulatedLz1TailRate <= 5'h0;
    end else if (io_clear | io_start) begin
      accumulatedLz1TailRate <= 5'h0;
    end else if (rateFire) begin
      if (firstRowOfBlock) begin
        accumulatedLz1TailRate <= rateReg_lz1TailRate;
      end else begin
        accumulatedLz1TailRate <= fullLz1TailRate;
      end
    end
    if (reset) begin
      accumulatedLz2TailRate <= 5'h0;
    end else if (io_clear | io_start) begin
      accumulatedLz2TailRate <= 5'h0;
    end else if (rateFire) begin
      if (firstRowOfBlock) begin
        accumulatedLz2TailRate <= rateReg_lz2TailRate;
      end else begin
        accumulatedLz2TailRate <= fullLz2TailRate;
      end
    end
    if (reset) begin
      accumulatedLz1TailIntMin <= 1'h0;
    end else if (io_clear | io_start) begin
      accumulatedLz1TailIntMin <= 1'h0;
    end else if (rateFire) begin
      if (firstRowOfBlock) begin
        accumulatedLz1TailIntMin <= rateReg_lz1TailIntMin;
      end else begin
        accumulatedLz1TailIntMin <= fullLz1TailIntMin;
      end
    end
    if (reset) begin
      accumulatedLz2TailIntMin <= 1'h0;
    end else if (io_clear | io_start) begin
      accumulatedLz2TailIntMin <= 1'h0;
    end else if (rateFire) begin
      if (firstRowOfBlock) begin
        accumulatedLz2TailIntMin <= rateReg_lz2TailIntMin;
      end else begin
        accumulatedLz2TailIntMin <= fullLz2TailIntMin;
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (rateReg_row == 4'h0) begin
          tileQ0 <= rateReg_q0;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (rateFire) begin
        if (rateReg_row == 4'h0) begin
          tileQ1 <= rateReg_q1;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (commitFire & _needsRecord_T) begin
        if (3'h0 == decisionReg_block) begin
          tileHeaderBytes_0 <= descriptor;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (commitFire & _needsRecord_T) begin
        if (3'h1 == decisionReg_block) begin
          tileHeaderBytes_1 <= descriptor;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (commitFire & _needsRecord_T) begin
        if (3'h2 == decisionReg_block) begin
          tileHeaderBytes_2 <= descriptor;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (commitFire & _needsRecord_T) begin
        if (3'h3 == decisionReg_block) begin
          tileHeaderBytes_3 <= descriptor;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (commitFire & _needsRecord_T) begin
        if (3'h4 == decisionReg_block) begin
          tileHeaderBytes_4 <= descriptor;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (commitFire & _needsRecord_T) begin
        if (3'h5 == decisionReg_block) begin
          tileHeaderBytes_5 <= descriptor;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (commitFire & _needsRecord_T) begin
        if (3'h6 == decisionReg_block) begin
          tileHeaderBytes_6 <= descriptor;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (commitFire & _needsRecord_T) begin
        if (3'h7 == decisionReg_block) begin
          tileHeaderBytes_7 <= descriptor;
        end
      end
    end
    if (!(io_clear | io_start)) begin
      if (commitFire & _needsRecord_T) begin
        if (isDecisionBlockZero) begin
          tileAnchor <= decisionReg_anchor;
        end
      end
    end
    if (reset) begin
      tileAnchored <= 1'h0;
    end else if (io_clear | io_start) begin
      tileAnchored <= 1'h0;
    end else if (commitFire & _needsRecord_T) begin
      if (completesTile) begin
        tileAnchored <= 1'h0;
      end else begin
        tileAnchored <= anchoredForTile;
      end
    end
    if (!(io_clear | io_start)) begin
      if (_needsRecord_T_1 & ~addressValid) begin
        if (isDecisionBlockZero) begin
          if (isDecisionBlockZero) begin
            tileHeaderEndAddress <= _nextRecordAddress_T_1;
          end else begin
            tileHeaderEndAddress <= payloadCursor;
          end
        end
      end
    end
    tileBase <= _GEN_2572[63:0];
    payloadCursor <= _GEN_2573[63:0];
    if (reset) begin
      addressValid <= 1'h0;
    end else if (io_clear | io_start) begin
      addressValid <= 1'h0;
    end else begin
      addressValid <= _GEN_11;
    end
    if (!(io_clear | io_start)) begin
      if (_needsRecord_T_1 & ~addressValid) begin
        if (isDecisionBlockZero) begin
          addressReg <= _nextRecordAddress_T_1;
        end else begin
          addressReg <= payloadCursor;
        end
      end
    end
    if (reset) begin
      doneValid <= 1'h0;
    end else if (io_clear | io_start) begin
      doneValid <= 1'h0;
    end else if (commitFire & _needsRecord_T) begin
      if (completesTile) begin
        doneValid <= _GEN_1806;
      end
    end
    doneBytes <= _GEN_2574[63:0];
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_1) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer lanes lost atomic valid alignment\n    at FlowSZBlockAnalyzer.scala:527 assert(\n"
            );
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_1) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (_GEN_2575 & ~_T_53) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer tags are misaligned\n    at FlowSZBlockAnalyzer.scala:531 assert(\n");
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (_GEN_2575 & ~_T_53) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_2) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer lanes lost atomic valid alignment\n    at FlowSZBlockAnalyzer.scala:527 assert(\n"
            );
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_2) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (_GEN_2575 & ~_T_62) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer tags are misaligned\n    at FlowSZBlockAnalyzer.scala:531 assert(\n");
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (_GEN_2575 & ~_T_62) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_3) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer lanes lost atomic valid alignment\n    at FlowSZBlockAnalyzer.scala:527 assert(\n"
            );
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_3) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (_GEN_2575 & ~_T_71) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer tags are misaligned\n    at FlowSZBlockAnalyzer.scala:531 assert(\n");
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (_GEN_2575 & ~_T_71) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_4) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer lanes lost atomic valid alignment\n    at FlowSZBlockAnalyzer.scala:527 assert(\n"
            );
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_4) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (_GEN_2575 & ~_T_80) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer tags are misaligned\n    at FlowSZBlockAnalyzer.scala:531 assert(\n");
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (_GEN_2575 & ~_T_80) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_5) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer lanes lost atomic valid alignment\n    at FlowSZBlockAnalyzer.scala:527 assert(\n"
            );
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_5) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (_GEN_2575 & ~_T_89) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer tags are misaligned\n    at FlowSZBlockAnalyzer.scala:531 assert(\n");
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (_GEN_2575 & ~_T_89) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_6) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer lanes lost atomic valid alignment\n    at FlowSZBlockAnalyzer.scala:527 assert(\n"
            );
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_6) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (_GEN_2575 & ~_T_98) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer tags are misaligned\n    at FlowSZBlockAnalyzer.scala:531 assert(\n");
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (_GEN_2575 & ~_T_98) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_7) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer lanes lost atomic valid alignment\n    at FlowSZBlockAnalyzer.scala:527 assert(\n"
            );
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_7) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (_GEN_2575 & ~_T_107) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer tags are misaligned\n    at FlowSZBlockAnalyzer.scala:531 assert(\n");
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (_GEN_2575 & ~_T_107) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_8) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer lanes lost atomic valid alignment\n    at FlowSZBlockAnalyzer.scala:527 assert(\n"
            );
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_8) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (_GEN_2575 & ~_T_116) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer tags are misaligned\n    at FlowSZBlockAnalyzer.scala:531 assert(\n");
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (_GEN_2575 & ~_T_116) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_9) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer lanes lost atomic valid alignment\n    at FlowSZBlockAnalyzer.scala:527 assert(\n"
            );
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_9) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (_GEN_2575 & ~_T_125) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer tags are misaligned\n    at FlowSZBlockAnalyzer.scala:531 assert(\n");
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (_GEN_2575 & ~_T_125) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_10) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer lanes lost atomic valid alignment\n    at FlowSZBlockAnalyzer.scala:527 assert(\n"
            );
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_10) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (_GEN_2575 & ~_T_134) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer tags are misaligned\n    at FlowSZBlockAnalyzer.scala:531 assert(\n");
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (_GEN_2575 & ~_T_134) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_11) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer lanes lost atomic valid alignment\n    at FlowSZBlockAnalyzer.scala:527 assert(\n"
            );
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_11) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (_GEN_2575 & ~_T_143) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer tags are misaligned\n    at FlowSZBlockAnalyzer.scala:531 assert(\n");
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (_GEN_2575 & ~_T_143) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_12) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer lanes lost atomic valid alignment\n    at FlowSZBlockAnalyzer.scala:527 assert(\n"
            );
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_12) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (_GEN_2575 & ~_T_152) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer tags are misaligned\n    at FlowSZBlockAnalyzer.scala:531 assert(\n");
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (_GEN_2575 & ~_T_152) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_13) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer lanes lost atomic valid alignment\n    at FlowSZBlockAnalyzer.scala:527 assert(\n"
            );
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_13) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (_GEN_2575 & ~_T_161) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer tags are misaligned\n    at FlowSZBlockAnalyzer.scala:531 assert(\n");
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (_GEN_2575 & ~_T_161) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_14) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer lanes lost atomic valid alignment\n    at FlowSZBlockAnalyzer.scala:527 assert(\n"
            );
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_14) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (_GEN_2575 & ~_T_170) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer tags are misaligned\n    at FlowSZBlockAnalyzer.scala:531 assert(\n");
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (_GEN_2575 & ~_T_170) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_15) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer lanes lost atomic valid alignment\n    at FlowSZBlockAnalyzer.scala:527 assert(\n"
            );
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (quantizers_0_io_out_valid & ~reset & ~quantizerValids_15) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (_GEN_2575 & ~_T_179) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ quantizer tags are misaligned\n    at FlowSZBlockAnalyzer.scala:531 assert(\n");
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (_GEN_2575 & ~_T_179) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
  end
// Register and memory initialization
`ifdef RANDOMIZE_GARBAGE_ASSIGN
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_INVALID_ASSIGN
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_REG_INIT
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_MEM_INIT
`define RANDOMIZE
`endif
`ifndef RANDOM
`define RANDOM $random
`endif
`ifdef RANDOMIZE_MEM_INIT
  integer initvar;
`endif
`ifndef SYNTHESIS
`ifdef FIRRTL_BEFORE_INITIAL
`FIRRTL_BEFORE_INITIAL
`endif
initial begin
  `ifdef RANDOMIZE
    `ifdef INIT_RANDOM
      `INIT_RANDOM
    `endif
    `ifndef VERILATOR
      `ifdef RANDOMIZE_DELAY
        #`RANDOMIZE_DELAY begin end
      `else
        #0.002 begin end
      `endif
    `endif
`ifdef RANDOMIZE_REG_INIT
  _RAND_0 = {1{`RANDOM}};
  quantizerClear_0 = _RAND_0[0:0];
  _RAND_1 = {1{`RANDOM}};
  quantizerClear_1 = _RAND_1[0:0];
  _RAND_2 = {1{`RANDOM}};
  quantizerClear_2 = _RAND_2[0:0];
  _RAND_3 = {1{`RANDOM}};
  quantizerClear_3 = _RAND_3[0:0];
  _RAND_4 = {1{`RANDOM}};
  quantizerClear_4 = _RAND_4[0:0];
  _RAND_5 = {1{`RANDOM}};
  quantizerClear_5 = _RAND_5[0:0];
  _RAND_6 = {1{`RANDOM}};
  quantizerClear_6 = _RAND_6[0:0];
  _RAND_7 = {1{`RANDOM}};
  quantizerClear_7 = _RAND_7[0:0];
  _RAND_8 = {1{`RANDOM}};
  quantizerClear_8 = _RAND_8[0:0];
  _RAND_9 = {1{`RANDOM}};
  quantizerClear_9 = _RAND_9[0:0];
  _RAND_10 = {1{`RANDOM}};
  quantizerClear_10 = _RAND_10[0:0];
  _RAND_11 = {1{`RANDOM}};
  quantizerClear_11 = _RAND_11[0:0];
  _RAND_12 = {1{`RANDOM}};
  quantizerClear_12 = _RAND_12[0:0];
  _RAND_13 = {1{`RANDOM}};
  quantizerClear_13 = _RAND_13[0:0];
  _RAND_14 = {1{`RANDOM}};
  quantizerClear_14 = _RAND_14[0:0];
  _RAND_15 = {1{`RANDOM}};
  quantizerClear_15 = _RAND_15[0:0];
  _RAND_16 = {1{`RANDOM}};
  residualValid = _RAND_16[0:0];
  _RAND_17 = {1{`RANDOM}};
  residualReg_row = _RAND_17[3:0];
  _RAND_18 = {1{`RANDOM}};
  residualReg_lastFrameTile = _RAND_18[0:0];
  _RAND_19 = {1{`RANDOM}};
  residualReg_q0 = _RAND_19[31:0];
  _RAND_20 = {1{`RANDOM}};
  residualReg_q1 = _RAND_20[31:0];
  _RAND_21 = {1{`RANDOM}};
  residualReg_lz1_0 = _RAND_21[31:0];
  _RAND_22 = {1{`RANDOM}};
  residualReg_lz1_1 = _RAND_22[31:0];
  _RAND_23 = {1{`RANDOM}};
  residualReg_lz1_2 = _RAND_23[31:0];
  _RAND_24 = {1{`RANDOM}};
  residualReg_lz1_3 = _RAND_24[31:0];
  _RAND_25 = {1{`RANDOM}};
  residualReg_lz1_4 = _RAND_25[31:0];
  _RAND_26 = {1{`RANDOM}};
  residualReg_lz1_5 = _RAND_26[31:0];
  _RAND_27 = {1{`RANDOM}};
  residualReg_lz1_6 = _RAND_27[31:0];
  _RAND_28 = {1{`RANDOM}};
  residualReg_lz1_7 = _RAND_28[31:0];
  _RAND_29 = {1{`RANDOM}};
  residualReg_lz1_8 = _RAND_29[31:0];
  _RAND_30 = {1{`RANDOM}};
  residualReg_lz1_9 = _RAND_30[31:0];
  _RAND_31 = {1{`RANDOM}};
  residualReg_lz1_10 = _RAND_31[31:0];
  _RAND_32 = {1{`RANDOM}};
  residualReg_lz1_11 = _RAND_32[31:0];
  _RAND_33 = {1{`RANDOM}};
  residualReg_lz1_12 = _RAND_33[31:0];
  _RAND_34 = {1{`RANDOM}};
  residualReg_lz1_13 = _RAND_34[31:0];
  _RAND_35 = {1{`RANDOM}};
  residualReg_lz1_14 = _RAND_35[31:0];
  _RAND_36 = {1{`RANDOM}};
  residualReg_lz1_15 = _RAND_36[31:0];
  _RAND_37 = {1{`RANDOM}};
  residualReg_lz2_0 = _RAND_37[31:0];
  _RAND_38 = {1{`RANDOM}};
  residualReg_lz2_1 = _RAND_38[31:0];
  _RAND_39 = {1{`RANDOM}};
  residualReg_lz2_2 = _RAND_39[31:0];
  _RAND_40 = {1{`RANDOM}};
  residualReg_lz2_3 = _RAND_40[31:0];
  _RAND_41 = {1{`RANDOM}};
  residualReg_lz2_4 = _RAND_41[31:0];
  _RAND_42 = {1{`RANDOM}};
  residualReg_lz2_5 = _RAND_42[31:0];
  _RAND_43 = {1{`RANDOM}};
  residualReg_lz2_6 = _RAND_43[31:0];
  _RAND_44 = {1{`RANDOM}};
  residualReg_lz2_7 = _RAND_44[31:0];
  _RAND_45 = {1{`RANDOM}};
  residualReg_lz2_8 = _RAND_45[31:0];
  _RAND_46 = {1{`RANDOM}};
  residualReg_lz2_9 = _RAND_46[31:0];
  _RAND_47 = {1{`RANDOM}};
  residualReg_lz2_10 = _RAND_47[31:0];
  _RAND_48 = {1{`RANDOM}};
  residualReg_lz2_11 = _RAND_48[31:0];
  _RAND_49 = {1{`RANDOM}};
  residualReg_lz2_12 = _RAND_49[31:0];
  _RAND_50 = {1{`RANDOM}};
  residualReg_lz2_13 = _RAND_50[31:0];
  _RAND_51 = {1{`RANDOM}};
  residualReg_lz2_14 = _RAND_51[31:0];
  _RAND_52 = {1{`RANDOM}};
  residualReg_lz2_15 = _RAND_52[31:0];
  _RAND_53 = {1{`RANDOM}};
  laneRateValid = _RAND_53[0:0];
  _RAND_54 = {1{`RANDOM}};
  laneRateReg_row = _RAND_54[3:0];
  _RAND_55 = {1{`RANDOM}};
  laneRateReg_lastFrameTile = _RAND_55[0:0];
  _RAND_56 = {1{`RANDOM}};
  laneRateReg_q0 = _RAND_56[31:0];
  _RAND_57 = {1{`RANDOM}};
  laneRateReg_q1 = _RAND_57[31:0];
  _RAND_58 = {1{`RANDOM}};
  laneRateReg_lz1_0 = _RAND_58[31:0];
  _RAND_59 = {1{`RANDOM}};
  laneRateReg_lz1_1 = _RAND_59[31:0];
  _RAND_60 = {1{`RANDOM}};
  laneRateReg_lz1_2 = _RAND_60[31:0];
  _RAND_61 = {1{`RANDOM}};
  laneRateReg_lz1_3 = _RAND_61[31:0];
  _RAND_62 = {1{`RANDOM}};
  laneRateReg_lz1_4 = _RAND_62[31:0];
  _RAND_63 = {1{`RANDOM}};
  laneRateReg_lz1_5 = _RAND_63[31:0];
  _RAND_64 = {1{`RANDOM}};
  laneRateReg_lz1_6 = _RAND_64[31:0];
  _RAND_65 = {1{`RANDOM}};
  laneRateReg_lz1_7 = _RAND_65[31:0];
  _RAND_66 = {1{`RANDOM}};
  laneRateReg_lz1_8 = _RAND_66[31:0];
  _RAND_67 = {1{`RANDOM}};
  laneRateReg_lz1_9 = _RAND_67[31:0];
  _RAND_68 = {1{`RANDOM}};
  laneRateReg_lz1_10 = _RAND_68[31:0];
  _RAND_69 = {1{`RANDOM}};
  laneRateReg_lz1_11 = _RAND_69[31:0];
  _RAND_70 = {1{`RANDOM}};
  laneRateReg_lz1_12 = _RAND_70[31:0];
  _RAND_71 = {1{`RANDOM}};
  laneRateReg_lz1_13 = _RAND_71[31:0];
  _RAND_72 = {1{`RANDOM}};
  laneRateReg_lz1_14 = _RAND_72[31:0];
  _RAND_73 = {1{`RANDOM}};
  laneRateReg_lz1_15 = _RAND_73[31:0];
  _RAND_74 = {1{`RANDOM}};
  laneRateReg_lz2_0 = _RAND_74[31:0];
  _RAND_75 = {1{`RANDOM}};
  laneRateReg_lz2_1 = _RAND_75[31:0];
  _RAND_76 = {1{`RANDOM}};
  laneRateReg_lz2_2 = _RAND_76[31:0];
  _RAND_77 = {1{`RANDOM}};
  laneRateReg_lz2_3 = _RAND_77[31:0];
  _RAND_78 = {1{`RANDOM}};
  laneRateReg_lz2_4 = _RAND_78[31:0];
  _RAND_79 = {1{`RANDOM}};
  laneRateReg_lz2_5 = _RAND_79[31:0];
  _RAND_80 = {1{`RANDOM}};
  laneRateReg_lz2_6 = _RAND_80[31:0];
  _RAND_81 = {1{`RANDOM}};
  laneRateReg_lz2_7 = _RAND_81[31:0];
  _RAND_82 = {1{`RANDOM}};
  laneRateReg_lz2_8 = _RAND_82[31:0];
  _RAND_83 = {1{`RANDOM}};
  laneRateReg_lz2_9 = _RAND_83[31:0];
  _RAND_84 = {1{`RANDOM}};
  laneRateReg_lz2_10 = _RAND_84[31:0];
  _RAND_85 = {1{`RANDOM}};
  laneRateReg_lz2_11 = _RAND_85[31:0];
  _RAND_86 = {1{`RANDOM}};
  laneRateReg_lz2_12 = _RAND_86[31:0];
  _RAND_87 = {1{`RANDOM}};
  laneRateReg_lz2_13 = _RAND_87[31:0];
  _RAND_88 = {1{`RANDOM}};
  laneRateReg_lz2_14 = _RAND_88[31:0];
  _RAND_89 = {1{`RANDOM}};
  laneRateReg_lz2_15 = _RAND_89[31:0];
  _RAND_90 = {1{`RANDOM}};
  laneRateReg_lz1GroupMagnitudes_0 = _RAND_90[31:0];
  _RAND_91 = {1{`RANDOM}};
  laneRateReg_lz1GroupMagnitudes_1 = _RAND_91[31:0];
  _RAND_92 = {1{`RANDOM}};
  laneRateReg_lz1GroupMagnitudes_2 = _RAND_92[31:0];
  _RAND_93 = {1{`RANDOM}};
  laneRateReg_lz1GroupMagnitudes_3 = _RAND_93[31:0];
  _RAND_94 = {1{`RANDOM}};
  laneRateReg_lz2GroupMagnitudes_0 = _RAND_94[31:0];
  _RAND_95 = {1{`RANDOM}};
  laneRateReg_lz2GroupMagnitudes_1 = _RAND_95[31:0];
  _RAND_96 = {1{`RANDOM}};
  laneRateReg_lz2GroupMagnitudes_2 = _RAND_96[31:0];
  _RAND_97 = {1{`RANDOM}};
  laneRateReg_lz2GroupMagnitudes_3 = _RAND_97[31:0];
  _RAND_98 = {1{`RANDOM}};
  laneRateReg_lz1TailGroupMagnitudes_0 = _RAND_98[31:0];
  _RAND_99 = {1{`RANDOM}};
  laneRateReg_lz1TailGroupMagnitudes_1 = _RAND_99[31:0];
  _RAND_100 = {1{`RANDOM}};
  laneRateReg_lz1TailGroupMagnitudes_2 = _RAND_100[31:0];
  _RAND_101 = {1{`RANDOM}};
  laneRateReg_lz1TailGroupMagnitudes_3 = _RAND_101[31:0];
  _RAND_102 = {1{`RANDOM}};
  laneRateReg_lz2TailGroupMagnitudes_0 = _RAND_102[31:0];
  _RAND_103 = {1{`RANDOM}};
  laneRateReg_lz2TailGroupMagnitudes_1 = _RAND_103[31:0];
  _RAND_104 = {1{`RANDOM}};
  laneRateReg_lz2TailGroupMagnitudes_2 = _RAND_104[31:0];
  _RAND_105 = {1{`RANDOM}};
  laneRateReg_lz2TailGroupMagnitudes_3 = _RAND_105[31:0];
  _RAND_106 = {1{`RANDOM}};
  laneRateReg_lz1GroupIntMin = _RAND_106[3:0];
  _RAND_107 = {1{`RANDOM}};
  laneRateReg_lz2GroupIntMin = _RAND_107[3:0];
  _RAND_108 = {1{`RANDOM}};
  laneRateReg_lz1TailGroupIntMin = _RAND_108[3:0];
  _RAND_109 = {1{`RANDOM}};
  laneRateReg_lz2TailGroupIntMin = _RAND_109[3:0];
  _RAND_110 = {1{`RANDOM}};
  groupRateValid = _RAND_110[0:0];
  _RAND_111 = {1{`RANDOM}};
  groupRateReg_row = _RAND_111[3:0];
  _RAND_112 = {1{`RANDOM}};
  groupRateReg_lastFrameTile = _RAND_112[0:0];
  _RAND_113 = {1{`RANDOM}};
  groupRateReg_q0 = _RAND_113[31:0];
  _RAND_114 = {1{`RANDOM}};
  groupRateReg_q1 = _RAND_114[31:0];
  _RAND_115 = {1{`RANDOM}};
  groupRateReg_lz1_0 = _RAND_115[31:0];
  _RAND_116 = {1{`RANDOM}};
  groupRateReg_lz1_1 = _RAND_116[31:0];
  _RAND_117 = {1{`RANDOM}};
  groupRateReg_lz1_2 = _RAND_117[31:0];
  _RAND_118 = {1{`RANDOM}};
  groupRateReg_lz1_3 = _RAND_118[31:0];
  _RAND_119 = {1{`RANDOM}};
  groupRateReg_lz1_4 = _RAND_119[31:0];
  _RAND_120 = {1{`RANDOM}};
  groupRateReg_lz1_5 = _RAND_120[31:0];
  _RAND_121 = {1{`RANDOM}};
  groupRateReg_lz1_6 = _RAND_121[31:0];
  _RAND_122 = {1{`RANDOM}};
  groupRateReg_lz1_7 = _RAND_122[31:0];
  _RAND_123 = {1{`RANDOM}};
  groupRateReg_lz1_8 = _RAND_123[31:0];
  _RAND_124 = {1{`RANDOM}};
  groupRateReg_lz1_9 = _RAND_124[31:0];
  _RAND_125 = {1{`RANDOM}};
  groupRateReg_lz1_10 = _RAND_125[31:0];
  _RAND_126 = {1{`RANDOM}};
  groupRateReg_lz1_11 = _RAND_126[31:0];
  _RAND_127 = {1{`RANDOM}};
  groupRateReg_lz1_12 = _RAND_127[31:0];
  _RAND_128 = {1{`RANDOM}};
  groupRateReg_lz1_13 = _RAND_128[31:0];
  _RAND_129 = {1{`RANDOM}};
  groupRateReg_lz1_14 = _RAND_129[31:0];
  _RAND_130 = {1{`RANDOM}};
  groupRateReg_lz1_15 = _RAND_130[31:0];
  _RAND_131 = {1{`RANDOM}};
  groupRateReg_lz2_0 = _RAND_131[31:0];
  _RAND_132 = {1{`RANDOM}};
  groupRateReg_lz2_1 = _RAND_132[31:0];
  _RAND_133 = {1{`RANDOM}};
  groupRateReg_lz2_2 = _RAND_133[31:0];
  _RAND_134 = {1{`RANDOM}};
  groupRateReg_lz2_3 = _RAND_134[31:0];
  _RAND_135 = {1{`RANDOM}};
  groupRateReg_lz2_4 = _RAND_135[31:0];
  _RAND_136 = {1{`RANDOM}};
  groupRateReg_lz2_5 = _RAND_136[31:0];
  _RAND_137 = {1{`RANDOM}};
  groupRateReg_lz2_6 = _RAND_137[31:0];
  _RAND_138 = {1{`RANDOM}};
  groupRateReg_lz2_7 = _RAND_138[31:0];
  _RAND_139 = {1{`RANDOM}};
  groupRateReg_lz2_8 = _RAND_139[31:0];
  _RAND_140 = {1{`RANDOM}};
  groupRateReg_lz2_9 = _RAND_140[31:0];
  _RAND_141 = {1{`RANDOM}};
  groupRateReg_lz2_10 = _RAND_141[31:0];
  _RAND_142 = {1{`RANDOM}};
  groupRateReg_lz2_11 = _RAND_142[31:0];
  _RAND_143 = {1{`RANDOM}};
  groupRateReg_lz2_12 = _RAND_143[31:0];
  _RAND_144 = {1{`RANDOM}};
  groupRateReg_lz2_13 = _RAND_144[31:0];
  _RAND_145 = {1{`RANDOM}};
  groupRateReg_lz2_14 = _RAND_145[31:0];
  _RAND_146 = {1{`RANDOM}};
  groupRateReg_lz2_15 = _RAND_146[31:0];
  _RAND_147 = {1{`RANDOM}};
  groupRateReg_lz1Magnitude = _RAND_147[31:0];
  _RAND_148 = {1{`RANDOM}};
  groupRateReg_lz2Magnitude = _RAND_148[31:0];
  _RAND_149 = {1{`RANDOM}};
  groupRateReg_lz1TailMagnitude = _RAND_149[31:0];
  _RAND_150 = {1{`RANDOM}};
  groupRateReg_lz2TailMagnitude = _RAND_150[31:0];
  _RAND_151 = {1{`RANDOM}};
  groupRateReg_lz1IntMin = _RAND_151[0:0];
  _RAND_152 = {1{`RANDOM}};
  groupRateReg_lz2IntMin = _RAND_152[0:0];
  _RAND_153 = {1{`RANDOM}};
  groupRateReg_lz1TailIntMin = _RAND_153[0:0];
  _RAND_154 = {1{`RANDOM}};
  groupRateReg_lz2TailIntMin = _RAND_154[0:0];
  _RAND_155 = {1{`RANDOM}};
  rateValid = _RAND_155[0:0];
  _RAND_156 = {1{`RANDOM}};
  rateReg_row = _RAND_156[3:0];
  _RAND_157 = {1{`RANDOM}};
  rateReg_lastFrameTile = _RAND_157[0:0];
  _RAND_158 = {1{`RANDOM}};
  rateReg_q0 = _RAND_158[31:0];
  _RAND_159 = {1{`RANDOM}};
  rateReg_q1 = _RAND_159[31:0];
  _RAND_160 = {1{`RANDOM}};
  rateReg_lz1_0 = _RAND_160[31:0];
  _RAND_161 = {1{`RANDOM}};
  rateReg_lz1_1 = _RAND_161[31:0];
  _RAND_162 = {1{`RANDOM}};
  rateReg_lz1_2 = _RAND_162[31:0];
  _RAND_163 = {1{`RANDOM}};
  rateReg_lz1_3 = _RAND_163[31:0];
  _RAND_164 = {1{`RANDOM}};
  rateReg_lz1_4 = _RAND_164[31:0];
  _RAND_165 = {1{`RANDOM}};
  rateReg_lz1_5 = _RAND_165[31:0];
  _RAND_166 = {1{`RANDOM}};
  rateReg_lz1_6 = _RAND_166[31:0];
  _RAND_167 = {1{`RANDOM}};
  rateReg_lz1_7 = _RAND_167[31:0];
  _RAND_168 = {1{`RANDOM}};
  rateReg_lz1_8 = _RAND_168[31:0];
  _RAND_169 = {1{`RANDOM}};
  rateReg_lz1_9 = _RAND_169[31:0];
  _RAND_170 = {1{`RANDOM}};
  rateReg_lz1_10 = _RAND_170[31:0];
  _RAND_171 = {1{`RANDOM}};
  rateReg_lz1_11 = _RAND_171[31:0];
  _RAND_172 = {1{`RANDOM}};
  rateReg_lz1_12 = _RAND_172[31:0];
  _RAND_173 = {1{`RANDOM}};
  rateReg_lz1_13 = _RAND_173[31:0];
  _RAND_174 = {1{`RANDOM}};
  rateReg_lz1_14 = _RAND_174[31:0];
  _RAND_175 = {1{`RANDOM}};
  rateReg_lz1_15 = _RAND_175[31:0];
  _RAND_176 = {1{`RANDOM}};
  rateReg_lz2_0 = _RAND_176[31:0];
  _RAND_177 = {1{`RANDOM}};
  rateReg_lz2_1 = _RAND_177[31:0];
  _RAND_178 = {1{`RANDOM}};
  rateReg_lz2_2 = _RAND_178[31:0];
  _RAND_179 = {1{`RANDOM}};
  rateReg_lz2_3 = _RAND_179[31:0];
  _RAND_180 = {1{`RANDOM}};
  rateReg_lz2_4 = _RAND_180[31:0];
  _RAND_181 = {1{`RANDOM}};
  rateReg_lz2_5 = _RAND_181[31:0];
  _RAND_182 = {1{`RANDOM}};
  rateReg_lz2_6 = _RAND_182[31:0];
  _RAND_183 = {1{`RANDOM}};
  rateReg_lz2_7 = _RAND_183[31:0];
  _RAND_184 = {1{`RANDOM}};
  rateReg_lz2_8 = _RAND_184[31:0];
  _RAND_185 = {1{`RANDOM}};
  rateReg_lz2_9 = _RAND_185[31:0];
  _RAND_186 = {1{`RANDOM}};
  rateReg_lz2_10 = _RAND_186[31:0];
  _RAND_187 = {1{`RANDOM}};
  rateReg_lz2_11 = _RAND_187[31:0];
  _RAND_188 = {1{`RANDOM}};
  rateReg_lz2_12 = _RAND_188[31:0];
  _RAND_189 = {1{`RANDOM}};
  rateReg_lz2_13 = _RAND_189[31:0];
  _RAND_190 = {1{`RANDOM}};
  rateReg_lz2_14 = _RAND_190[31:0];
  _RAND_191 = {1{`RANDOM}};
  rateReg_lz2_15 = _RAND_191[31:0];
  _RAND_192 = {1{`RANDOM}};
  rateReg_lz1Rate = _RAND_192[4:0];
  _RAND_193 = {1{`RANDOM}};
  rateReg_lz2Rate = _RAND_193[4:0];
  _RAND_194 = {1{`RANDOM}};
  rateReg_lz1IntMin = _RAND_194[0:0];
  _RAND_195 = {1{`RANDOM}};
  rateReg_lz2IntMin = _RAND_195[0:0];
  _RAND_196 = {1{`RANDOM}};
  rateReg_lz1TailRate = _RAND_196[4:0];
  _RAND_197 = {1{`RANDOM}};
  rateReg_lz2TailRate = _RAND_197[4:0];
  _RAND_198 = {1{`RANDOM}};
  rateReg_lz1TailIntMin = _RAND_198[0:0];
  _RAND_199 = {1{`RANDOM}};
  rateReg_lz2TailIntMin = _RAND_199[0:0];
  _RAND_200 = {1{`RANDOM}};
  summaryValid = _RAND_200[0:0];
  _RAND_201 = {1{`RANDOM}};
  summaryReg_block = _RAND_201[2:0];
  _RAND_202 = {1{`RANDOM}};
  summaryReg_lastFrameTile = _RAND_202[0:0];
  _RAND_203 = {1{`RANDOM}};
  summaryReg_q0 = _RAND_203[31:0];
  _RAND_204 = {1{`RANDOM}};
  summaryReg_q1 = _RAND_204[31:0];
  _RAND_205 = {1{`RANDOM}};
  summaryReg_lz1_0 = _RAND_205[31:0];
  _RAND_206 = {1{`RANDOM}};
  summaryReg_lz1_1 = _RAND_206[31:0];
  _RAND_207 = {1{`RANDOM}};
  summaryReg_lz1_2 = _RAND_207[31:0];
  _RAND_208 = {1{`RANDOM}};
  summaryReg_lz1_3 = _RAND_208[31:0];
  _RAND_209 = {1{`RANDOM}};
  summaryReg_lz1_4 = _RAND_209[31:0];
  _RAND_210 = {1{`RANDOM}};
  summaryReg_lz1_5 = _RAND_210[31:0];
  _RAND_211 = {1{`RANDOM}};
  summaryReg_lz1_6 = _RAND_211[31:0];
  _RAND_212 = {1{`RANDOM}};
  summaryReg_lz1_7 = _RAND_212[31:0];
  _RAND_213 = {1{`RANDOM}};
  summaryReg_lz1_8 = _RAND_213[31:0];
  _RAND_214 = {1{`RANDOM}};
  summaryReg_lz1_9 = _RAND_214[31:0];
  _RAND_215 = {1{`RANDOM}};
  summaryReg_lz1_10 = _RAND_215[31:0];
  _RAND_216 = {1{`RANDOM}};
  summaryReg_lz1_11 = _RAND_216[31:0];
  _RAND_217 = {1{`RANDOM}};
  summaryReg_lz1_12 = _RAND_217[31:0];
  _RAND_218 = {1{`RANDOM}};
  summaryReg_lz1_13 = _RAND_218[31:0];
  _RAND_219 = {1{`RANDOM}};
  summaryReg_lz1_14 = _RAND_219[31:0];
  _RAND_220 = {1{`RANDOM}};
  summaryReg_lz1_15 = _RAND_220[31:0];
  _RAND_221 = {1{`RANDOM}};
  summaryReg_lz1_16 = _RAND_221[31:0];
  _RAND_222 = {1{`RANDOM}};
  summaryReg_lz1_17 = _RAND_222[31:0];
  _RAND_223 = {1{`RANDOM}};
  summaryReg_lz1_18 = _RAND_223[31:0];
  _RAND_224 = {1{`RANDOM}};
  summaryReg_lz1_19 = _RAND_224[31:0];
  _RAND_225 = {1{`RANDOM}};
  summaryReg_lz1_20 = _RAND_225[31:0];
  _RAND_226 = {1{`RANDOM}};
  summaryReg_lz1_21 = _RAND_226[31:0];
  _RAND_227 = {1{`RANDOM}};
  summaryReg_lz1_22 = _RAND_227[31:0];
  _RAND_228 = {1{`RANDOM}};
  summaryReg_lz1_23 = _RAND_228[31:0];
  _RAND_229 = {1{`RANDOM}};
  summaryReg_lz1_24 = _RAND_229[31:0];
  _RAND_230 = {1{`RANDOM}};
  summaryReg_lz1_25 = _RAND_230[31:0];
  _RAND_231 = {1{`RANDOM}};
  summaryReg_lz1_26 = _RAND_231[31:0];
  _RAND_232 = {1{`RANDOM}};
  summaryReg_lz1_27 = _RAND_232[31:0];
  _RAND_233 = {1{`RANDOM}};
  summaryReg_lz1_28 = _RAND_233[31:0];
  _RAND_234 = {1{`RANDOM}};
  summaryReg_lz1_29 = _RAND_234[31:0];
  _RAND_235 = {1{`RANDOM}};
  summaryReg_lz1_30 = _RAND_235[31:0];
  _RAND_236 = {1{`RANDOM}};
  summaryReg_lz1_31 = _RAND_236[31:0];
  _RAND_237 = {1{`RANDOM}};
  summaryReg_lz2_0 = _RAND_237[31:0];
  _RAND_238 = {1{`RANDOM}};
  summaryReg_lz2_1 = _RAND_238[31:0];
  _RAND_239 = {1{`RANDOM}};
  summaryReg_lz2_2 = _RAND_239[31:0];
  _RAND_240 = {1{`RANDOM}};
  summaryReg_lz2_3 = _RAND_240[31:0];
  _RAND_241 = {1{`RANDOM}};
  summaryReg_lz2_4 = _RAND_241[31:0];
  _RAND_242 = {1{`RANDOM}};
  summaryReg_lz2_5 = _RAND_242[31:0];
  _RAND_243 = {1{`RANDOM}};
  summaryReg_lz2_6 = _RAND_243[31:0];
  _RAND_244 = {1{`RANDOM}};
  summaryReg_lz2_7 = _RAND_244[31:0];
  _RAND_245 = {1{`RANDOM}};
  summaryReg_lz2_8 = _RAND_245[31:0];
  _RAND_246 = {1{`RANDOM}};
  summaryReg_lz2_9 = _RAND_246[31:0];
  _RAND_247 = {1{`RANDOM}};
  summaryReg_lz2_10 = _RAND_247[31:0];
  _RAND_248 = {1{`RANDOM}};
  summaryReg_lz2_11 = _RAND_248[31:0];
  _RAND_249 = {1{`RANDOM}};
  summaryReg_lz2_12 = _RAND_249[31:0];
  _RAND_250 = {1{`RANDOM}};
  summaryReg_lz2_13 = _RAND_250[31:0];
  _RAND_251 = {1{`RANDOM}};
  summaryReg_lz2_14 = _RAND_251[31:0];
  _RAND_252 = {1{`RANDOM}};
  summaryReg_lz2_15 = _RAND_252[31:0];
  _RAND_253 = {1{`RANDOM}};
  summaryReg_lz2_16 = _RAND_253[31:0];
  _RAND_254 = {1{`RANDOM}};
  summaryReg_lz2_17 = _RAND_254[31:0];
  _RAND_255 = {1{`RANDOM}};
  summaryReg_lz2_18 = _RAND_255[31:0];
  _RAND_256 = {1{`RANDOM}};
  summaryReg_lz2_19 = _RAND_256[31:0];
  _RAND_257 = {1{`RANDOM}};
  summaryReg_lz2_20 = _RAND_257[31:0];
  _RAND_258 = {1{`RANDOM}};
  summaryReg_lz2_21 = _RAND_258[31:0];
  _RAND_259 = {1{`RANDOM}};
  summaryReg_lz2_22 = _RAND_259[31:0];
  _RAND_260 = {1{`RANDOM}};
  summaryReg_lz2_23 = _RAND_260[31:0];
  _RAND_261 = {1{`RANDOM}};
  summaryReg_lz2_24 = _RAND_261[31:0];
  _RAND_262 = {1{`RANDOM}};
  summaryReg_lz2_25 = _RAND_262[31:0];
  _RAND_263 = {1{`RANDOM}};
  summaryReg_lz2_26 = _RAND_263[31:0];
  _RAND_264 = {1{`RANDOM}};
  summaryReg_lz2_27 = _RAND_264[31:0];
  _RAND_265 = {1{`RANDOM}};
  summaryReg_lz2_28 = _RAND_265[31:0];
  _RAND_266 = {1{`RANDOM}};
  summaryReg_lz2_29 = _RAND_266[31:0];
  _RAND_267 = {1{`RANDOM}};
  summaryReg_lz2_30 = _RAND_267[31:0];
  _RAND_268 = {1{`RANDOM}};
  summaryReg_lz2_31 = _RAND_268[31:0];
  _RAND_269 = {1{`RANDOM}};
  summaryReg_lz1Rate = _RAND_269[4:0];
  _RAND_270 = {1{`RANDOM}};
  summaryReg_lz2Rate = _RAND_270[4:0];
  _RAND_271 = {1{`RANDOM}};
  summaryReg_lz1IntMin = _RAND_271[0:0];
  _RAND_272 = {1{`RANDOM}};
  summaryReg_lz2IntMin = _RAND_272[0:0];
  _RAND_273 = {1{`RANDOM}};
  summaryReg_lz1TailRate = _RAND_273[4:0];
  _RAND_274 = {1{`RANDOM}};
  summaryReg_lz2TailRate = _RAND_274[4:0];
  _RAND_275 = {1{`RANDOM}};
  summaryReg_lz1TailIntMin = _RAND_275[0:0];
  _RAND_276 = {1{`RANDOM}};
  summaryReg_lz2TailIntMin = _RAND_276[0:0];
  _RAND_277 = {1{`RANDOM}};
  deltaValid = _RAND_277[0:0];
  _RAND_278 = {1{`RANDOM}};
  deltaReg_q0 = _RAND_278[31:0];
  _RAND_279 = {1{`RANDOM}};
  deltaReg_balancedAnchorValue = _RAND_279[31:0];
  _RAND_280 = {1{`RANDOM}};
  deltaReg_delta = _RAND_280[31:0];
  _RAND_281 = {1{`RANDOM}};
  deltaReg_halfDelta = _RAND_281[31:0];
  _RAND_282 = {1{`RANDOM}};
  deltaReg_otherHalf = _RAND_282[31:0];
  _RAND_283 = {1{`RANDOM}};
  metricsValid = _RAND_283[0:0];
  _RAND_284 = {1{`RANDOM}};
  metricsReg_block = _RAND_284[2:0];
  _RAND_285 = {1{`RANDOM}};
  metricsReg_lastFrameTile = _RAND_285[0:0];
  _RAND_286 = {1{`RANDOM}};
  metricsReg_lz1_0 = _RAND_286[31:0];
  _RAND_287 = {1{`RANDOM}};
  metricsReg_lz1_1 = _RAND_287[31:0];
  _RAND_288 = {1{`RANDOM}};
  metricsReg_lz1_2 = _RAND_288[31:0];
  _RAND_289 = {1{`RANDOM}};
  metricsReg_lz1_3 = _RAND_289[31:0];
  _RAND_290 = {1{`RANDOM}};
  metricsReg_lz1_4 = _RAND_290[31:0];
  _RAND_291 = {1{`RANDOM}};
  metricsReg_lz1_5 = _RAND_291[31:0];
  _RAND_292 = {1{`RANDOM}};
  metricsReg_lz1_6 = _RAND_292[31:0];
  _RAND_293 = {1{`RANDOM}};
  metricsReg_lz1_7 = _RAND_293[31:0];
  _RAND_294 = {1{`RANDOM}};
  metricsReg_lz1_8 = _RAND_294[31:0];
  _RAND_295 = {1{`RANDOM}};
  metricsReg_lz1_9 = _RAND_295[31:0];
  _RAND_296 = {1{`RANDOM}};
  metricsReg_lz1_10 = _RAND_296[31:0];
  _RAND_297 = {1{`RANDOM}};
  metricsReg_lz1_11 = _RAND_297[31:0];
  _RAND_298 = {1{`RANDOM}};
  metricsReg_lz1_12 = _RAND_298[31:0];
  _RAND_299 = {1{`RANDOM}};
  metricsReg_lz1_13 = _RAND_299[31:0];
  _RAND_300 = {1{`RANDOM}};
  metricsReg_lz1_14 = _RAND_300[31:0];
  _RAND_301 = {1{`RANDOM}};
  metricsReg_lz1_15 = _RAND_301[31:0];
  _RAND_302 = {1{`RANDOM}};
  metricsReg_lz1_16 = _RAND_302[31:0];
  _RAND_303 = {1{`RANDOM}};
  metricsReg_lz1_17 = _RAND_303[31:0];
  _RAND_304 = {1{`RANDOM}};
  metricsReg_lz1_18 = _RAND_304[31:0];
  _RAND_305 = {1{`RANDOM}};
  metricsReg_lz1_19 = _RAND_305[31:0];
  _RAND_306 = {1{`RANDOM}};
  metricsReg_lz1_20 = _RAND_306[31:0];
  _RAND_307 = {1{`RANDOM}};
  metricsReg_lz1_21 = _RAND_307[31:0];
  _RAND_308 = {1{`RANDOM}};
  metricsReg_lz1_22 = _RAND_308[31:0];
  _RAND_309 = {1{`RANDOM}};
  metricsReg_lz1_23 = _RAND_309[31:0];
  _RAND_310 = {1{`RANDOM}};
  metricsReg_lz1_24 = _RAND_310[31:0];
  _RAND_311 = {1{`RANDOM}};
  metricsReg_lz1_25 = _RAND_311[31:0];
  _RAND_312 = {1{`RANDOM}};
  metricsReg_lz1_26 = _RAND_312[31:0];
  _RAND_313 = {1{`RANDOM}};
  metricsReg_lz1_27 = _RAND_313[31:0];
  _RAND_314 = {1{`RANDOM}};
  metricsReg_lz1_28 = _RAND_314[31:0];
  _RAND_315 = {1{`RANDOM}};
  metricsReg_lz1_29 = _RAND_315[31:0];
  _RAND_316 = {1{`RANDOM}};
  metricsReg_lz1_30 = _RAND_316[31:0];
  _RAND_317 = {1{`RANDOM}};
  metricsReg_lz1_31 = _RAND_317[31:0];
  _RAND_318 = {1{`RANDOM}};
  metricsReg_lz2_0 = _RAND_318[31:0];
  _RAND_319 = {1{`RANDOM}};
  metricsReg_lz2_1 = _RAND_319[31:0];
  _RAND_320 = {1{`RANDOM}};
  metricsReg_lz2_2 = _RAND_320[31:0];
  _RAND_321 = {1{`RANDOM}};
  metricsReg_lz2_3 = _RAND_321[31:0];
  _RAND_322 = {1{`RANDOM}};
  metricsReg_lz2_4 = _RAND_322[31:0];
  _RAND_323 = {1{`RANDOM}};
  metricsReg_lz2_5 = _RAND_323[31:0];
  _RAND_324 = {1{`RANDOM}};
  metricsReg_lz2_6 = _RAND_324[31:0];
  _RAND_325 = {1{`RANDOM}};
  metricsReg_lz2_7 = _RAND_325[31:0];
  _RAND_326 = {1{`RANDOM}};
  metricsReg_lz2_8 = _RAND_326[31:0];
  _RAND_327 = {1{`RANDOM}};
  metricsReg_lz2_9 = _RAND_327[31:0];
  _RAND_328 = {1{`RANDOM}};
  metricsReg_lz2_10 = _RAND_328[31:0];
  _RAND_329 = {1{`RANDOM}};
  metricsReg_lz2_11 = _RAND_329[31:0];
  _RAND_330 = {1{`RANDOM}};
  metricsReg_lz2_12 = _RAND_330[31:0];
  _RAND_331 = {1{`RANDOM}};
  metricsReg_lz2_13 = _RAND_331[31:0];
  _RAND_332 = {1{`RANDOM}};
  metricsReg_lz2_14 = _RAND_332[31:0];
  _RAND_333 = {1{`RANDOM}};
  metricsReg_lz2_15 = _RAND_333[31:0];
  _RAND_334 = {1{`RANDOM}};
  metricsReg_lz2_16 = _RAND_334[31:0];
  _RAND_335 = {1{`RANDOM}};
  metricsReg_lz2_17 = _RAND_335[31:0];
  _RAND_336 = {1{`RANDOM}};
  metricsReg_lz2_18 = _RAND_336[31:0];
  _RAND_337 = {1{`RANDOM}};
  metricsReg_lz2_19 = _RAND_337[31:0];
  _RAND_338 = {1{`RANDOM}};
  metricsReg_lz2_20 = _RAND_338[31:0];
  _RAND_339 = {1{`RANDOM}};
  metricsReg_lz2_21 = _RAND_339[31:0];
  _RAND_340 = {1{`RANDOM}};
  metricsReg_lz2_22 = _RAND_340[31:0];
  _RAND_341 = {1{`RANDOM}};
  metricsReg_lz2_23 = _RAND_341[31:0];
  _RAND_342 = {1{`RANDOM}};
  metricsReg_lz2_24 = _RAND_342[31:0];
  _RAND_343 = {1{`RANDOM}};
  metricsReg_lz2_25 = _RAND_343[31:0];
  _RAND_344 = {1{`RANDOM}};
  metricsReg_lz2_26 = _RAND_344[31:0];
  _RAND_345 = {1{`RANDOM}};
  metricsReg_lz2_27 = _RAND_345[31:0];
  _RAND_346 = {1{`RANDOM}};
  metricsReg_lz2_28 = _RAND_346[31:0];
  _RAND_347 = {1{`RANDOM}};
  metricsReg_lz2_29 = _RAND_347[31:0];
  _RAND_348 = {1{`RANDOM}};
  metricsReg_lz2_30 = _RAND_348[31:0];
  _RAND_349 = {1{`RANDOM}};
  metricsReg_lz2_31 = _RAND_349[31:0];
  _RAND_350 = {1{`RANDOM}};
  metricsReg_lz1Rate = _RAND_350[4:0];
  _RAND_351 = {1{`RANDOM}};
  metricsReg_lz2Rate = _RAND_351[4:0];
  _RAND_352 = {1{`RANDOM}};
  metricsReg_lz1IntMin = _RAND_352[0:0];
  _RAND_353 = {1{`RANDOM}};
  metricsReg_lz2IntMin = _RAND_353[0:0];
  _RAND_354 = {1{`RANDOM}};
  metricsReg_lz1TailRate = _RAND_354[4:0];
  _RAND_355 = {1{`RANDOM}};
  metricsReg_lz2TailRate = _RAND_355[4:0];
  _RAND_356 = {1{`RANDOM}};
  metricsReg_lz1TailIntMin = _RAND_356[0:0];
  _RAND_357 = {1{`RANDOM}};
  metricsReg_lz2TailIntMin = _RAND_357[0:0];
  _RAND_358 = {1{`RANDOM}};
  metricsReg_q0 = _RAND_358[31:0];
  _RAND_359 = {1{`RANDOM}};
  metricsReg_balancedAnchorValue = _RAND_359[31:0];
  _RAND_360 = {1{`RANDOM}};
  metricsReg_delta = _RAND_360[31:0];
  _RAND_361 = {1{`RANDOM}};
  metricsReg_halfDelta = _RAND_361[31:0];
  _RAND_362 = {1{`RANDOM}};
  metricsReg_otherHalf = _RAND_362[31:0];
  _RAND_363 = {1{`RANDOM}};
  metricsReg_deltaRate = _RAND_363[4:0];
  _RAND_364 = {1{`RANDOM}};
  metricsReg_halfRate = _RAND_364[4:0];
  _RAND_365 = {1{`RANDOM}};
  metricsReg_otherHalfRate = _RAND_365[4:0];
  _RAND_366 = {1{`RANDOM}};
  candidateValid = _RAND_366[0:0];
  _RAND_367 = {1{`RANDOM}};
  candidateReg_block = _RAND_367[2:0];
  _RAND_368 = {1{`RANDOM}};
  candidateReg_lastFrameTile = _RAND_368[0:0];
  _RAND_369 = {1{`RANDOM}};
  candidateReg_lz1_0 = _RAND_369[31:0];
  _RAND_370 = {1{`RANDOM}};
  candidateReg_lz1_1 = _RAND_370[31:0];
  _RAND_371 = {1{`RANDOM}};
  candidateReg_lz1_2 = _RAND_371[31:0];
  _RAND_372 = {1{`RANDOM}};
  candidateReg_lz1_3 = _RAND_372[31:0];
  _RAND_373 = {1{`RANDOM}};
  candidateReg_lz1_4 = _RAND_373[31:0];
  _RAND_374 = {1{`RANDOM}};
  candidateReg_lz1_5 = _RAND_374[31:0];
  _RAND_375 = {1{`RANDOM}};
  candidateReg_lz1_6 = _RAND_375[31:0];
  _RAND_376 = {1{`RANDOM}};
  candidateReg_lz1_7 = _RAND_376[31:0];
  _RAND_377 = {1{`RANDOM}};
  candidateReg_lz1_8 = _RAND_377[31:0];
  _RAND_378 = {1{`RANDOM}};
  candidateReg_lz1_9 = _RAND_378[31:0];
  _RAND_379 = {1{`RANDOM}};
  candidateReg_lz1_10 = _RAND_379[31:0];
  _RAND_380 = {1{`RANDOM}};
  candidateReg_lz1_11 = _RAND_380[31:0];
  _RAND_381 = {1{`RANDOM}};
  candidateReg_lz1_12 = _RAND_381[31:0];
  _RAND_382 = {1{`RANDOM}};
  candidateReg_lz1_13 = _RAND_382[31:0];
  _RAND_383 = {1{`RANDOM}};
  candidateReg_lz1_14 = _RAND_383[31:0];
  _RAND_384 = {1{`RANDOM}};
  candidateReg_lz1_15 = _RAND_384[31:0];
  _RAND_385 = {1{`RANDOM}};
  candidateReg_lz1_16 = _RAND_385[31:0];
  _RAND_386 = {1{`RANDOM}};
  candidateReg_lz1_17 = _RAND_386[31:0];
  _RAND_387 = {1{`RANDOM}};
  candidateReg_lz1_18 = _RAND_387[31:0];
  _RAND_388 = {1{`RANDOM}};
  candidateReg_lz1_19 = _RAND_388[31:0];
  _RAND_389 = {1{`RANDOM}};
  candidateReg_lz1_20 = _RAND_389[31:0];
  _RAND_390 = {1{`RANDOM}};
  candidateReg_lz1_21 = _RAND_390[31:0];
  _RAND_391 = {1{`RANDOM}};
  candidateReg_lz1_22 = _RAND_391[31:0];
  _RAND_392 = {1{`RANDOM}};
  candidateReg_lz1_23 = _RAND_392[31:0];
  _RAND_393 = {1{`RANDOM}};
  candidateReg_lz1_24 = _RAND_393[31:0];
  _RAND_394 = {1{`RANDOM}};
  candidateReg_lz1_25 = _RAND_394[31:0];
  _RAND_395 = {1{`RANDOM}};
  candidateReg_lz1_26 = _RAND_395[31:0];
  _RAND_396 = {1{`RANDOM}};
  candidateReg_lz1_27 = _RAND_396[31:0];
  _RAND_397 = {1{`RANDOM}};
  candidateReg_lz1_28 = _RAND_397[31:0];
  _RAND_398 = {1{`RANDOM}};
  candidateReg_lz1_29 = _RAND_398[31:0];
  _RAND_399 = {1{`RANDOM}};
  candidateReg_lz1_30 = _RAND_399[31:0];
  _RAND_400 = {1{`RANDOM}};
  candidateReg_lz1_31 = _RAND_400[31:0];
  _RAND_401 = {1{`RANDOM}};
  candidateReg_lz2_0 = _RAND_401[31:0];
  _RAND_402 = {1{`RANDOM}};
  candidateReg_lz2_1 = _RAND_402[31:0];
  _RAND_403 = {1{`RANDOM}};
  candidateReg_lz2_2 = _RAND_403[31:0];
  _RAND_404 = {1{`RANDOM}};
  candidateReg_lz2_3 = _RAND_404[31:0];
  _RAND_405 = {1{`RANDOM}};
  candidateReg_lz2_4 = _RAND_405[31:0];
  _RAND_406 = {1{`RANDOM}};
  candidateReg_lz2_5 = _RAND_406[31:0];
  _RAND_407 = {1{`RANDOM}};
  candidateReg_lz2_6 = _RAND_407[31:0];
  _RAND_408 = {1{`RANDOM}};
  candidateReg_lz2_7 = _RAND_408[31:0];
  _RAND_409 = {1{`RANDOM}};
  candidateReg_lz2_8 = _RAND_409[31:0];
  _RAND_410 = {1{`RANDOM}};
  candidateReg_lz2_9 = _RAND_410[31:0];
  _RAND_411 = {1{`RANDOM}};
  candidateReg_lz2_10 = _RAND_411[31:0];
  _RAND_412 = {1{`RANDOM}};
  candidateReg_lz2_11 = _RAND_412[31:0];
  _RAND_413 = {1{`RANDOM}};
  candidateReg_lz2_12 = _RAND_413[31:0];
  _RAND_414 = {1{`RANDOM}};
  candidateReg_lz2_13 = _RAND_414[31:0];
  _RAND_415 = {1{`RANDOM}};
  candidateReg_lz2_14 = _RAND_415[31:0];
  _RAND_416 = {1{`RANDOM}};
  candidateReg_lz2_15 = _RAND_416[31:0];
  _RAND_417 = {1{`RANDOM}};
  candidateReg_lz2_16 = _RAND_417[31:0];
  _RAND_418 = {1{`RANDOM}};
  candidateReg_lz2_17 = _RAND_418[31:0];
  _RAND_419 = {1{`RANDOM}};
  candidateReg_lz2_18 = _RAND_419[31:0];
  _RAND_420 = {1{`RANDOM}};
  candidateReg_lz2_19 = _RAND_420[31:0];
  _RAND_421 = {1{`RANDOM}};
  candidateReg_lz2_20 = _RAND_421[31:0];
  _RAND_422 = {1{`RANDOM}};
  candidateReg_lz2_21 = _RAND_422[31:0];
  _RAND_423 = {1{`RANDOM}};
  candidateReg_lz2_22 = _RAND_423[31:0];
  _RAND_424 = {1{`RANDOM}};
  candidateReg_lz2_23 = _RAND_424[31:0];
  _RAND_425 = {1{`RANDOM}};
  candidateReg_lz2_24 = _RAND_425[31:0];
  _RAND_426 = {1{`RANDOM}};
  candidateReg_lz2_25 = _RAND_426[31:0];
  _RAND_427 = {1{`RANDOM}};
  candidateReg_lz2_26 = _RAND_427[31:0];
  _RAND_428 = {1{`RANDOM}};
  candidateReg_lz2_27 = _RAND_428[31:0];
  _RAND_429 = {1{`RANDOM}};
  candidateReg_lz2_28 = _RAND_429[31:0];
  _RAND_430 = {1{`RANDOM}};
  candidateReg_lz2_29 = _RAND_430[31:0];
  _RAND_431 = {1{`RANDOM}};
  candidateReg_lz2_30 = _RAND_431[31:0];
  _RAND_432 = {1{`RANDOM}};
  candidateReg_lz2_31 = _RAND_432[31:0];
  _RAND_433 = {1{`RANDOM}};
  candidateReg_plain_useLz2 = _RAND_433[0:0];
  _RAND_434 = {1{`RANDOM}};
  candidateReg_plain_rate = _RAND_434[4:0];
  _RAND_435 = {1{`RANDOM}};
  candidateReg_plain_words = _RAND_435[5:0];
  _RAND_436 = {1{`RANDOM}};
  candidateReg_plain_invalid = _RAND_436[0:0];
  _RAND_437 = {1{`RANDOM}};
  candidateReg_q0Anchor_useLz2 = _RAND_437[0:0];
  _RAND_438 = {1{`RANDOM}};
  candidateReg_q0Anchor_rate = _RAND_438[4:0];
  _RAND_439 = {1{`RANDOM}};
  candidateReg_q0Anchor_words = _RAND_439[5:0];
  _RAND_440 = {1{`RANDOM}};
  candidateReg_q0Anchor_invalid = _RAND_440[0:0];
  _RAND_441 = {1{`RANDOM}};
  candidateReg_balancedAnchor_useLz2 = _RAND_441[0:0];
  _RAND_442 = {1{`RANDOM}};
  candidateReg_balancedAnchor_rate = _RAND_442[4:0];
  _RAND_443 = {1{`RANDOM}};
  candidateReg_balancedAnchor_words = _RAND_443[5:0];
  _RAND_444 = {1{`RANDOM}};
  candidateReg_balancedAnchor_invalid = _RAND_444[0:0];
  _RAND_445 = {1{`RANDOM}};
  candidateReg_q0 = _RAND_445[31:0];
  _RAND_446 = {1{`RANDOM}};
  candidateReg_balancedAnchorValue = _RAND_446[31:0];
  _RAND_447 = {1{`RANDOM}};
  candidateReg_delta = _RAND_447[31:0];
  _RAND_448 = {1{`RANDOM}};
  candidateReg_halfDelta = _RAND_448[31:0];
  _RAND_449 = {1{`RANDOM}};
  candidateReg_otherHalf = _RAND_449[31:0];
  _RAND_450 = {1{`RANDOM}};
  choiceValid = _RAND_450[0:0];
  _RAND_451 = {1{`RANDOM}};
  choiceReg_block = _RAND_451[2:0];
  _RAND_452 = {1{`RANDOM}};
  choiceReg_lastFrameTile = _RAND_452[0:0];
  _RAND_453 = {1{`RANDOM}};
  choiceReg_lz1_0 = _RAND_453[31:0];
  _RAND_454 = {1{`RANDOM}};
  choiceReg_lz1_1 = _RAND_454[31:0];
  _RAND_455 = {1{`RANDOM}};
  choiceReg_lz1_2 = _RAND_455[31:0];
  _RAND_456 = {1{`RANDOM}};
  choiceReg_lz1_3 = _RAND_456[31:0];
  _RAND_457 = {1{`RANDOM}};
  choiceReg_lz1_4 = _RAND_457[31:0];
  _RAND_458 = {1{`RANDOM}};
  choiceReg_lz1_5 = _RAND_458[31:0];
  _RAND_459 = {1{`RANDOM}};
  choiceReg_lz1_6 = _RAND_459[31:0];
  _RAND_460 = {1{`RANDOM}};
  choiceReg_lz1_7 = _RAND_460[31:0];
  _RAND_461 = {1{`RANDOM}};
  choiceReg_lz1_8 = _RAND_461[31:0];
  _RAND_462 = {1{`RANDOM}};
  choiceReg_lz1_9 = _RAND_462[31:0];
  _RAND_463 = {1{`RANDOM}};
  choiceReg_lz1_10 = _RAND_463[31:0];
  _RAND_464 = {1{`RANDOM}};
  choiceReg_lz1_11 = _RAND_464[31:0];
  _RAND_465 = {1{`RANDOM}};
  choiceReg_lz1_12 = _RAND_465[31:0];
  _RAND_466 = {1{`RANDOM}};
  choiceReg_lz1_13 = _RAND_466[31:0];
  _RAND_467 = {1{`RANDOM}};
  choiceReg_lz1_14 = _RAND_467[31:0];
  _RAND_468 = {1{`RANDOM}};
  choiceReg_lz1_15 = _RAND_468[31:0];
  _RAND_469 = {1{`RANDOM}};
  choiceReg_lz1_16 = _RAND_469[31:0];
  _RAND_470 = {1{`RANDOM}};
  choiceReg_lz1_17 = _RAND_470[31:0];
  _RAND_471 = {1{`RANDOM}};
  choiceReg_lz1_18 = _RAND_471[31:0];
  _RAND_472 = {1{`RANDOM}};
  choiceReg_lz1_19 = _RAND_472[31:0];
  _RAND_473 = {1{`RANDOM}};
  choiceReg_lz1_20 = _RAND_473[31:0];
  _RAND_474 = {1{`RANDOM}};
  choiceReg_lz1_21 = _RAND_474[31:0];
  _RAND_475 = {1{`RANDOM}};
  choiceReg_lz1_22 = _RAND_475[31:0];
  _RAND_476 = {1{`RANDOM}};
  choiceReg_lz1_23 = _RAND_476[31:0];
  _RAND_477 = {1{`RANDOM}};
  choiceReg_lz1_24 = _RAND_477[31:0];
  _RAND_478 = {1{`RANDOM}};
  choiceReg_lz1_25 = _RAND_478[31:0];
  _RAND_479 = {1{`RANDOM}};
  choiceReg_lz1_26 = _RAND_479[31:0];
  _RAND_480 = {1{`RANDOM}};
  choiceReg_lz1_27 = _RAND_480[31:0];
  _RAND_481 = {1{`RANDOM}};
  choiceReg_lz1_28 = _RAND_481[31:0];
  _RAND_482 = {1{`RANDOM}};
  choiceReg_lz1_29 = _RAND_482[31:0];
  _RAND_483 = {1{`RANDOM}};
  choiceReg_lz1_30 = _RAND_483[31:0];
  _RAND_484 = {1{`RANDOM}};
  choiceReg_lz1_31 = _RAND_484[31:0];
  _RAND_485 = {1{`RANDOM}};
  choiceReg_lz2_0 = _RAND_485[31:0];
  _RAND_486 = {1{`RANDOM}};
  choiceReg_lz2_1 = _RAND_486[31:0];
  _RAND_487 = {1{`RANDOM}};
  choiceReg_lz2_2 = _RAND_487[31:0];
  _RAND_488 = {1{`RANDOM}};
  choiceReg_lz2_3 = _RAND_488[31:0];
  _RAND_489 = {1{`RANDOM}};
  choiceReg_lz2_4 = _RAND_489[31:0];
  _RAND_490 = {1{`RANDOM}};
  choiceReg_lz2_5 = _RAND_490[31:0];
  _RAND_491 = {1{`RANDOM}};
  choiceReg_lz2_6 = _RAND_491[31:0];
  _RAND_492 = {1{`RANDOM}};
  choiceReg_lz2_7 = _RAND_492[31:0];
  _RAND_493 = {1{`RANDOM}};
  choiceReg_lz2_8 = _RAND_493[31:0];
  _RAND_494 = {1{`RANDOM}};
  choiceReg_lz2_9 = _RAND_494[31:0];
  _RAND_495 = {1{`RANDOM}};
  choiceReg_lz2_10 = _RAND_495[31:0];
  _RAND_496 = {1{`RANDOM}};
  choiceReg_lz2_11 = _RAND_496[31:0];
  _RAND_497 = {1{`RANDOM}};
  choiceReg_lz2_12 = _RAND_497[31:0];
  _RAND_498 = {1{`RANDOM}};
  choiceReg_lz2_13 = _RAND_498[31:0];
  _RAND_499 = {1{`RANDOM}};
  choiceReg_lz2_14 = _RAND_499[31:0];
  _RAND_500 = {1{`RANDOM}};
  choiceReg_lz2_15 = _RAND_500[31:0];
  _RAND_501 = {1{`RANDOM}};
  choiceReg_lz2_16 = _RAND_501[31:0];
  _RAND_502 = {1{`RANDOM}};
  choiceReg_lz2_17 = _RAND_502[31:0];
  _RAND_503 = {1{`RANDOM}};
  choiceReg_lz2_18 = _RAND_503[31:0];
  _RAND_504 = {1{`RANDOM}};
  choiceReg_lz2_19 = _RAND_504[31:0];
  _RAND_505 = {1{`RANDOM}};
  choiceReg_lz2_20 = _RAND_505[31:0];
  _RAND_506 = {1{`RANDOM}};
  choiceReg_lz2_21 = _RAND_506[31:0];
  _RAND_507 = {1{`RANDOM}};
  choiceReg_lz2_22 = _RAND_507[31:0];
  _RAND_508 = {1{`RANDOM}};
  choiceReg_lz2_23 = _RAND_508[31:0];
  _RAND_509 = {1{`RANDOM}};
  choiceReg_lz2_24 = _RAND_509[31:0];
  _RAND_510 = {1{`RANDOM}};
  choiceReg_lz2_25 = _RAND_510[31:0];
  _RAND_511 = {1{`RANDOM}};
  choiceReg_lz2_26 = _RAND_511[31:0];
  _RAND_512 = {1{`RANDOM}};
  choiceReg_lz2_27 = _RAND_512[31:0];
  _RAND_513 = {1{`RANDOM}};
  choiceReg_lz2_28 = _RAND_513[31:0];
  _RAND_514 = {1{`RANDOM}};
  choiceReg_lz2_29 = _RAND_514[31:0];
  _RAND_515 = {1{`RANDOM}};
  choiceReg_lz2_30 = _RAND_515[31:0];
  _RAND_516 = {1{`RANDOM}};
  choiceReg_lz2_31 = _RAND_516[31:0];
  _RAND_517 = {1{`RANDOM}};
  choiceReg_plain_useLz2 = _RAND_517[0:0];
  _RAND_518 = {1{`RANDOM}};
  choiceReg_plain_rate = _RAND_518[4:0];
  _RAND_519 = {1{`RANDOM}};
  choiceReg_plain_words = _RAND_519[5:0];
  _RAND_520 = {1{`RANDOM}};
  choiceReg_plain_invalid = _RAND_520[0:0];
  _RAND_521 = {1{`RANDOM}};
  choiceReg_anchor_useLz2 = _RAND_521[0:0];
  _RAND_522 = {1{`RANDOM}};
  choiceReg_anchor_rate = _RAND_522[4:0];
  _RAND_523 = {1{`RANDOM}};
  choiceReg_anchor_words = _RAND_523[5:0];
  _RAND_524 = {1{`RANDOM}};
  choiceReg_anchor_invalid = _RAND_524[0:0];
  _RAND_525 = {1{`RANDOM}};
  choiceReg_balanced = _RAND_525[0:0];
  _RAND_526 = {1{`RANDOM}};
  choiceReg_anchorValue = _RAND_526[31:0];
  _RAND_527 = {1{`RANDOM}};
  choiceReg_delta = _RAND_527[31:0];
  _RAND_528 = {1{`RANDOM}};
  choiceReg_halfDelta = _RAND_528[31:0];
  _RAND_529 = {1{`RANDOM}};
  choiceReg_otherHalf = _RAND_529[31:0];
  _RAND_530 = {1{`RANDOM}};
  decisionValid = _RAND_530[0:0];
  _RAND_531 = {1{`RANDOM}};
  decisionReg_block = _RAND_531[2:0];
  _RAND_532 = {1{`RANDOM}};
  decisionReg_lastFrameTile = _RAND_532[0:0];
  _RAND_533 = {1{`RANDOM}};
  decisionReg_lz1_0 = _RAND_533[31:0];
  _RAND_534 = {1{`RANDOM}};
  decisionReg_lz1_1 = _RAND_534[31:0];
  _RAND_535 = {1{`RANDOM}};
  decisionReg_lz1_2 = _RAND_535[31:0];
  _RAND_536 = {1{`RANDOM}};
  decisionReg_lz1_3 = _RAND_536[31:0];
  _RAND_537 = {1{`RANDOM}};
  decisionReg_lz1_4 = _RAND_537[31:0];
  _RAND_538 = {1{`RANDOM}};
  decisionReg_lz1_5 = _RAND_538[31:0];
  _RAND_539 = {1{`RANDOM}};
  decisionReg_lz1_6 = _RAND_539[31:0];
  _RAND_540 = {1{`RANDOM}};
  decisionReg_lz1_7 = _RAND_540[31:0];
  _RAND_541 = {1{`RANDOM}};
  decisionReg_lz1_8 = _RAND_541[31:0];
  _RAND_542 = {1{`RANDOM}};
  decisionReg_lz1_9 = _RAND_542[31:0];
  _RAND_543 = {1{`RANDOM}};
  decisionReg_lz1_10 = _RAND_543[31:0];
  _RAND_544 = {1{`RANDOM}};
  decisionReg_lz1_11 = _RAND_544[31:0];
  _RAND_545 = {1{`RANDOM}};
  decisionReg_lz1_12 = _RAND_545[31:0];
  _RAND_546 = {1{`RANDOM}};
  decisionReg_lz1_13 = _RAND_546[31:0];
  _RAND_547 = {1{`RANDOM}};
  decisionReg_lz1_14 = _RAND_547[31:0];
  _RAND_548 = {1{`RANDOM}};
  decisionReg_lz1_15 = _RAND_548[31:0];
  _RAND_549 = {1{`RANDOM}};
  decisionReg_lz1_16 = _RAND_549[31:0];
  _RAND_550 = {1{`RANDOM}};
  decisionReg_lz1_17 = _RAND_550[31:0];
  _RAND_551 = {1{`RANDOM}};
  decisionReg_lz1_18 = _RAND_551[31:0];
  _RAND_552 = {1{`RANDOM}};
  decisionReg_lz1_19 = _RAND_552[31:0];
  _RAND_553 = {1{`RANDOM}};
  decisionReg_lz1_20 = _RAND_553[31:0];
  _RAND_554 = {1{`RANDOM}};
  decisionReg_lz1_21 = _RAND_554[31:0];
  _RAND_555 = {1{`RANDOM}};
  decisionReg_lz1_22 = _RAND_555[31:0];
  _RAND_556 = {1{`RANDOM}};
  decisionReg_lz1_23 = _RAND_556[31:0];
  _RAND_557 = {1{`RANDOM}};
  decisionReg_lz1_24 = _RAND_557[31:0];
  _RAND_558 = {1{`RANDOM}};
  decisionReg_lz1_25 = _RAND_558[31:0];
  _RAND_559 = {1{`RANDOM}};
  decisionReg_lz1_26 = _RAND_559[31:0];
  _RAND_560 = {1{`RANDOM}};
  decisionReg_lz1_27 = _RAND_560[31:0];
  _RAND_561 = {1{`RANDOM}};
  decisionReg_lz1_28 = _RAND_561[31:0];
  _RAND_562 = {1{`RANDOM}};
  decisionReg_lz1_29 = _RAND_562[31:0];
  _RAND_563 = {1{`RANDOM}};
  decisionReg_lz1_30 = _RAND_563[31:0];
  _RAND_564 = {1{`RANDOM}};
  decisionReg_lz1_31 = _RAND_564[31:0];
  _RAND_565 = {1{`RANDOM}};
  decisionReg_lz2_0 = _RAND_565[31:0];
  _RAND_566 = {1{`RANDOM}};
  decisionReg_lz2_1 = _RAND_566[31:0];
  _RAND_567 = {1{`RANDOM}};
  decisionReg_lz2_2 = _RAND_567[31:0];
  _RAND_568 = {1{`RANDOM}};
  decisionReg_lz2_3 = _RAND_568[31:0];
  _RAND_569 = {1{`RANDOM}};
  decisionReg_lz2_4 = _RAND_569[31:0];
  _RAND_570 = {1{`RANDOM}};
  decisionReg_lz2_5 = _RAND_570[31:0];
  _RAND_571 = {1{`RANDOM}};
  decisionReg_lz2_6 = _RAND_571[31:0];
  _RAND_572 = {1{`RANDOM}};
  decisionReg_lz2_7 = _RAND_572[31:0];
  _RAND_573 = {1{`RANDOM}};
  decisionReg_lz2_8 = _RAND_573[31:0];
  _RAND_574 = {1{`RANDOM}};
  decisionReg_lz2_9 = _RAND_574[31:0];
  _RAND_575 = {1{`RANDOM}};
  decisionReg_lz2_10 = _RAND_575[31:0];
  _RAND_576 = {1{`RANDOM}};
  decisionReg_lz2_11 = _RAND_576[31:0];
  _RAND_577 = {1{`RANDOM}};
  decisionReg_lz2_12 = _RAND_577[31:0];
  _RAND_578 = {1{`RANDOM}};
  decisionReg_lz2_13 = _RAND_578[31:0];
  _RAND_579 = {1{`RANDOM}};
  decisionReg_lz2_14 = _RAND_579[31:0];
  _RAND_580 = {1{`RANDOM}};
  decisionReg_lz2_15 = _RAND_580[31:0];
  _RAND_581 = {1{`RANDOM}};
  decisionReg_lz2_16 = _RAND_581[31:0];
  _RAND_582 = {1{`RANDOM}};
  decisionReg_lz2_17 = _RAND_582[31:0];
  _RAND_583 = {1{`RANDOM}};
  decisionReg_lz2_18 = _RAND_583[31:0];
  _RAND_584 = {1{`RANDOM}};
  decisionReg_lz2_19 = _RAND_584[31:0];
  _RAND_585 = {1{`RANDOM}};
  decisionReg_lz2_20 = _RAND_585[31:0];
  _RAND_586 = {1{`RANDOM}};
  decisionReg_lz2_21 = _RAND_586[31:0];
  _RAND_587 = {1{`RANDOM}};
  decisionReg_lz2_22 = _RAND_587[31:0];
  _RAND_588 = {1{`RANDOM}};
  decisionReg_lz2_23 = _RAND_588[31:0];
  _RAND_589 = {1{`RANDOM}};
  decisionReg_lz2_24 = _RAND_589[31:0];
  _RAND_590 = {1{`RANDOM}};
  decisionReg_lz2_25 = _RAND_590[31:0];
  _RAND_591 = {1{`RANDOM}};
  decisionReg_lz2_26 = _RAND_591[31:0];
  _RAND_592 = {1{`RANDOM}};
  decisionReg_lz2_27 = _RAND_592[31:0];
  _RAND_593 = {1{`RANDOM}};
  decisionReg_lz2_28 = _RAND_593[31:0];
  _RAND_594 = {1{`RANDOM}};
  decisionReg_lz2_29 = _RAND_594[31:0];
  _RAND_595 = {1{`RANDOM}};
  decisionReg_lz2_30 = _RAND_595[31:0];
  _RAND_596 = {1{`RANDOM}};
  decisionReg_lz2_31 = _RAND_596[31:0];
  _RAND_597 = {1{`RANDOM}};
  decisionReg_useLz2 = _RAND_597[0:0];
  _RAND_598 = {1{`RANDOM}};
  decisionReg_rate = _RAND_598[4:0];
  _RAND_599 = {1{`RANDOM}};
  decisionReg_invalid = _RAND_599[0:0];
  _RAND_600 = {1{`RANDOM}};
  decisionReg_anchored = _RAND_600[0:0];
  _RAND_601 = {1{`RANDOM}};
  decisionReg_anchor = _RAND_601[31:0];
  _RAND_602 = {1{`RANDOM}};
  decisionReg_anchoredResidual0 = _RAND_602[31:0];
  _RAND_603 = {1{`RANDOM}};
  decisionReg_anchoredResidual1 = _RAND_603[31:0];
  _RAND_604 = {1{`RANDOM}};
  quantizerErrorReg = _RAND_604[0:0];
  _RAND_605 = {1{`RANDOM}};
  previous1 = _RAND_605[31:0];
  _RAND_606 = {1{`RANDOM}};
  previous2 = _RAND_606[31:0];
  _RAND_607 = {1{`RANDOM}};
  partialLz1_0 = _RAND_607[31:0];
  _RAND_608 = {1{`RANDOM}};
  partialLz1_1 = _RAND_608[31:0];
  _RAND_609 = {1{`RANDOM}};
  partialLz1_2 = _RAND_609[31:0];
  _RAND_610 = {1{`RANDOM}};
  partialLz1_3 = _RAND_610[31:0];
  _RAND_611 = {1{`RANDOM}};
  partialLz1_4 = _RAND_611[31:0];
  _RAND_612 = {1{`RANDOM}};
  partialLz1_5 = _RAND_612[31:0];
  _RAND_613 = {1{`RANDOM}};
  partialLz1_6 = _RAND_613[31:0];
  _RAND_614 = {1{`RANDOM}};
  partialLz1_7 = _RAND_614[31:0];
  _RAND_615 = {1{`RANDOM}};
  partialLz1_8 = _RAND_615[31:0];
  _RAND_616 = {1{`RANDOM}};
  partialLz1_9 = _RAND_616[31:0];
  _RAND_617 = {1{`RANDOM}};
  partialLz1_10 = _RAND_617[31:0];
  _RAND_618 = {1{`RANDOM}};
  partialLz1_11 = _RAND_618[31:0];
  _RAND_619 = {1{`RANDOM}};
  partialLz1_12 = _RAND_619[31:0];
  _RAND_620 = {1{`RANDOM}};
  partialLz1_13 = _RAND_620[31:0];
  _RAND_621 = {1{`RANDOM}};
  partialLz1_14 = _RAND_621[31:0];
  _RAND_622 = {1{`RANDOM}};
  partialLz1_15 = _RAND_622[31:0];
  _RAND_623 = {1{`RANDOM}};
  partialLz2_0 = _RAND_623[31:0];
  _RAND_624 = {1{`RANDOM}};
  partialLz2_1 = _RAND_624[31:0];
  _RAND_625 = {1{`RANDOM}};
  partialLz2_2 = _RAND_625[31:0];
  _RAND_626 = {1{`RANDOM}};
  partialLz2_3 = _RAND_626[31:0];
  _RAND_627 = {1{`RANDOM}};
  partialLz2_4 = _RAND_627[31:0];
  _RAND_628 = {1{`RANDOM}};
  partialLz2_5 = _RAND_628[31:0];
  _RAND_629 = {1{`RANDOM}};
  partialLz2_6 = _RAND_629[31:0];
  _RAND_630 = {1{`RANDOM}};
  partialLz2_7 = _RAND_630[31:0];
  _RAND_631 = {1{`RANDOM}};
  partialLz2_8 = _RAND_631[31:0];
  _RAND_632 = {1{`RANDOM}};
  partialLz2_9 = _RAND_632[31:0];
  _RAND_633 = {1{`RANDOM}};
  partialLz2_10 = _RAND_633[31:0];
  _RAND_634 = {1{`RANDOM}};
  partialLz2_11 = _RAND_634[31:0];
  _RAND_635 = {1{`RANDOM}};
  partialLz2_12 = _RAND_635[31:0];
  _RAND_636 = {1{`RANDOM}};
  partialLz2_13 = _RAND_636[31:0];
  _RAND_637 = {1{`RANDOM}};
  partialLz2_14 = _RAND_637[31:0];
  _RAND_638 = {1{`RANDOM}};
  partialLz2_15 = _RAND_638[31:0];
  _RAND_639 = {1{`RANDOM}};
  accumulatedLz1Rate = _RAND_639[4:0];
  _RAND_640 = {1{`RANDOM}};
  accumulatedLz2Rate = _RAND_640[4:0];
  _RAND_641 = {1{`RANDOM}};
  accumulatedLz1IntMin = _RAND_641[0:0];
  _RAND_642 = {1{`RANDOM}};
  accumulatedLz2IntMin = _RAND_642[0:0];
  _RAND_643 = {1{`RANDOM}};
  accumulatedLz1TailRate = _RAND_643[4:0];
  _RAND_644 = {1{`RANDOM}};
  accumulatedLz2TailRate = _RAND_644[4:0];
  _RAND_645 = {1{`RANDOM}};
  accumulatedLz1TailIntMin = _RAND_645[0:0];
  _RAND_646 = {1{`RANDOM}};
  accumulatedLz2TailIntMin = _RAND_646[0:0];
  _RAND_647 = {1{`RANDOM}};
  tileQ0 = _RAND_647[31:0];
  _RAND_648 = {1{`RANDOM}};
  tileQ1 = _RAND_648[31:0];
  _RAND_649 = {1{`RANDOM}};
  tileHeaderBytes_0 = _RAND_649[7:0];
  _RAND_650 = {1{`RANDOM}};
  tileHeaderBytes_1 = _RAND_650[7:0];
  _RAND_651 = {1{`RANDOM}};
  tileHeaderBytes_2 = _RAND_651[7:0];
  _RAND_652 = {1{`RANDOM}};
  tileHeaderBytes_3 = _RAND_652[7:0];
  _RAND_653 = {1{`RANDOM}};
  tileHeaderBytes_4 = _RAND_653[7:0];
  _RAND_654 = {1{`RANDOM}};
  tileHeaderBytes_5 = _RAND_654[7:0];
  _RAND_655 = {1{`RANDOM}};
  tileHeaderBytes_6 = _RAND_655[7:0];
  _RAND_656 = {1{`RANDOM}};
  tileHeaderBytes_7 = _RAND_656[7:0];
  _RAND_657 = {1{`RANDOM}};
  tileAnchor = _RAND_657[31:0];
  _RAND_658 = {1{`RANDOM}};
  tileAnchored = _RAND_658[0:0];
  _RAND_659 = {2{`RANDOM}};
  tileHeaderEndAddress = _RAND_659[63:0];
  _RAND_660 = {2{`RANDOM}};
  tileBase = _RAND_660[63:0];
  _RAND_661 = {2{`RANDOM}};
  payloadCursor = _RAND_661[63:0];
  _RAND_662 = {1{`RANDOM}};
  addressValid = _RAND_662[0:0];
  _RAND_663 = {2{`RANDOM}};
  addressReg = _RAND_663[63:0];
  _RAND_664 = {1{`RANDOM}};
  doneValid = _RAND_664[0:0];
  _RAND_665 = {2{`RANDOM}};
  doneBytes = _RAND_665[63:0];
`endif // RANDOMIZE_REG_INIT
  `endif // RANDOMIZE
end // initial
`ifdef FIRRTL_AFTER_INITIAL
`FIRRTL_AFTER_INITIAL
`endif
`endif // SYNTHESIS
endmodule
module FlowSZRecordPacker(
  input         clock,
  input         reset,
  input         io_clear,
  output        io_in_ready,
  input         io_in_valid,
  input  [31:0] io_in_bits_residuals_0,
  input  [31:0] io_in_bits_residuals_1,
  input  [31:0] io_in_bits_residuals_2,
  input  [31:0] io_in_bits_residuals_3,
  input  [31:0] io_in_bits_residuals_4,
  input  [31:0] io_in_bits_residuals_5,
  input  [31:0] io_in_bits_residuals_6,
  input  [31:0] io_in_bits_residuals_7,
  input  [31:0] io_in_bits_residuals_8,
  input  [31:0] io_in_bits_residuals_9,
  input  [31:0] io_in_bits_residuals_10,
  input  [31:0] io_in_bits_residuals_11,
  input  [31:0] io_in_bits_residuals_12,
  input  [31:0] io_in_bits_residuals_13,
  input  [31:0] io_in_bits_residuals_14,
  input  [31:0] io_in_bits_residuals_15,
  input  [31:0] io_in_bits_residuals_16,
  input  [31:0] io_in_bits_residuals_17,
  input  [31:0] io_in_bits_residuals_18,
  input  [31:0] io_in_bits_residuals_19,
  input  [31:0] io_in_bits_residuals_20,
  input  [31:0] io_in_bits_residuals_21,
  input  [31:0] io_in_bits_residuals_22,
  input  [31:0] io_in_bits_residuals_23,
  input  [31:0] io_in_bits_residuals_24,
  input  [31:0] io_in_bits_residuals_25,
  input  [31:0] io_in_bits_residuals_26,
  input  [31:0] io_in_bits_residuals_27,
  input  [31:0] io_in_bits_residuals_28,
  input  [31:0] io_in_bits_residuals_29,
  input  [31:0] io_in_bits_residuals_30,
  input  [31:0] io_in_bits_residuals_31,
  input  [4:0]  io_in_bits_rate,
  input  [63:0] io_in_bits_address,
  input         io_out_ready,
  output        io_out_valid,
  output [63:0] io_out_bits_address,
  output [63:0] io_out_bits_endAddress,
  output [31:0] io_out_bits_data_0,
  output [31:0] io_out_bits_data_1,
  output [31:0] io_out_bits_data_2,
  output [31:0] io_out_bits_data_3,
  output [31:0] io_out_bits_data_4,
  output [31:0] io_out_bits_data_5,
  output [31:0] io_out_bits_data_6,
  output [31:0] io_out_bits_data_7,
  output [31:0] io_out_bits_data_8,
  output [31:0] io_out_bits_data_9,
  output [31:0] io_out_bits_data_10,
  output [31:0] io_out_bits_data_11,
  output [31:0] io_out_bits_data_12,
  output [31:0] io_out_bits_data_13,
  output [31:0] io_out_bits_data_14,
  output [31:0] io_out_bits_data_15,
  output [31:0] io_out_bits_data_16,
  output [31:0] io_out_bits_data_17,
  output [31:0] io_out_bits_data_18,
  output [31:0] io_out_bits_data_19,
  output [31:0] io_out_bits_data_20,
  output [31:0] io_out_bits_data_21,
  output [31:0] io_out_bits_data_22,
  output [31:0] io_out_bits_data_23,
  output [31:0] io_out_bits_data_24,
  output [31:0] io_out_bits_data_25,
  output [31:0] io_out_bits_data_26,
  output [31:0] io_out_bits_data_27,
  output [31:0] io_out_bits_data_28,
  output [31:0] io_out_bits_data_29,
  output [31:0] io_out_bits_data_30,
  output [31:0] io_out_bits_data_31,
  output [31:0] io_out_bits_keepWords,
  output        io_busy
);
`ifdef RANDOMIZE_REG_INIT
  reg [31:0] _RAND_0;
  reg [63:0] _RAND_1;
  reg [31:0] _RAND_2;
  reg [31:0] _RAND_3;
  reg [31:0] _RAND_4;
  reg [31:0] _RAND_5;
  reg [31:0] _RAND_6;
  reg [31:0] _RAND_7;
  reg [31:0] _RAND_8;
  reg [31:0] _RAND_9;
  reg [31:0] _RAND_10;
  reg [31:0] _RAND_11;
  reg [31:0] _RAND_12;
  reg [31:0] _RAND_13;
  reg [31:0] _RAND_14;
  reg [31:0] _RAND_15;
  reg [31:0] _RAND_16;
  reg [31:0] _RAND_17;
  reg [31:0] _RAND_18;
  reg [31:0] _RAND_19;
  reg [31:0] _RAND_20;
  reg [31:0] _RAND_21;
  reg [31:0] _RAND_22;
  reg [31:0] _RAND_23;
  reg [31:0] _RAND_24;
  reg [31:0] _RAND_25;
  reg [31:0] _RAND_26;
  reg [31:0] _RAND_27;
  reg [31:0] _RAND_28;
  reg [31:0] _RAND_29;
  reg [31:0] _RAND_30;
  reg [31:0] _RAND_31;
  reg [31:0] _RAND_32;
  reg [31:0] _RAND_33;
  reg [31:0] _RAND_34;
  reg [31:0] _RAND_35;
`endif // RANDOMIZE_REG_INIT
  reg  validReg;
  reg [63:0] addressReg;
  reg [4:0] rateReg;
  reg [30:0] magnitudesReg_0;
  reg [30:0] magnitudesReg_1;
  reg [30:0] magnitudesReg_2;
  reg [30:0] magnitudesReg_3;
  reg [30:0] magnitudesReg_4;
  reg [30:0] magnitudesReg_5;
  reg [30:0] magnitudesReg_6;
  reg [30:0] magnitudesReg_7;
  reg [30:0] magnitudesReg_8;
  reg [30:0] magnitudesReg_9;
  reg [30:0] magnitudesReg_10;
  reg [30:0] magnitudesReg_11;
  reg [30:0] magnitudesReg_12;
  reg [30:0] magnitudesReg_13;
  reg [30:0] magnitudesReg_14;
  reg [30:0] magnitudesReg_15;
  reg [30:0] magnitudesReg_16;
  reg [30:0] magnitudesReg_17;
  reg [30:0] magnitudesReg_18;
  reg [30:0] magnitudesReg_19;
  reg [30:0] magnitudesReg_20;
  reg [30:0] magnitudesReg_21;
  reg [30:0] magnitudesReg_22;
  reg [30:0] magnitudesReg_23;
  reg [30:0] magnitudesReg_24;
  reg [30:0] magnitudesReg_25;
  reg [30:0] magnitudesReg_26;
  reg [30:0] magnitudesReg_27;
  reg [30:0] magnitudesReg_28;
  reg [30:0] magnitudesReg_29;
  reg [30:0] magnitudesReg_30;
  reg [30:0] magnitudesReg_31;
  reg [31:0] signsReg;
  wire  canLoad = ~validReg | io_out_ready;
  wire [15:0] words_0_lo = {signsReg[23:16],signsReg[31:24]};
  wire [15:0] words_0_hi = {signsReg[7:0],signsReg[15:8]};
  wire [7:0] bytes__0 = {magnitudesReg_0[0],magnitudesReg_1[0],magnitudesReg_2[0],magnitudesReg_3[0],magnitudesReg_4[0],
    magnitudesReg_5[0],magnitudesReg_6[0],magnitudesReg_7[0]};
  wire [7:0] bytes__2 = {magnitudesReg_16[0],magnitudesReg_17[0],magnitudesReg_18[0],magnitudesReg_19[0],
    magnitudesReg_20[0],magnitudesReg_21[0],magnitudesReg_22[0],magnitudesReg_23[0]};
  wire [15:0] words_1_lo = {magnitudesReg_8[0],magnitudesReg_9[0],magnitudesReg_10[0],magnitudesReg_11[0],
    magnitudesReg_12[0],magnitudesReg_13[0],magnitudesReg_14[0],magnitudesReg_15[0],bytes__0};
  wire [15:0] words_1_hi = {magnitudesReg_24[0],magnitudesReg_25[0],magnitudesReg_26[0],magnitudesReg_27[0],
    magnitudesReg_28[0],magnitudesReg_29[0],magnitudesReg_30[0],magnitudesReg_31[0],bytes__2};
  wire [7:0] bytes_1_0 = {magnitudesReg_0[1],magnitudesReg_1[1],magnitudesReg_2[1],magnitudesReg_3[1],magnitudesReg_4[1]
    ,magnitudesReg_5[1],magnitudesReg_6[1],magnitudesReg_7[1]};
  wire [7:0] bytes_1_2 = {magnitudesReg_16[1],magnitudesReg_17[1],magnitudesReg_18[1],magnitudesReg_19[1],
    magnitudesReg_20[1],magnitudesReg_21[1],magnitudesReg_22[1],magnitudesReg_23[1]};
  wire [15:0] words_2_lo = {magnitudesReg_8[1],magnitudesReg_9[1],magnitudesReg_10[1],magnitudesReg_11[1],
    magnitudesReg_12[1],magnitudesReg_13[1],magnitudesReg_14[1],magnitudesReg_15[1],bytes_1_0};
  wire [15:0] words_2_hi = {magnitudesReg_24[1],magnitudesReg_25[1],magnitudesReg_26[1],magnitudesReg_27[1],
    magnitudesReg_28[1],magnitudesReg_29[1],magnitudesReg_30[1],magnitudesReg_31[1],bytes_1_2};
  wire [7:0] bytes_2_0 = {magnitudesReg_0[2],magnitudesReg_1[2],magnitudesReg_2[2],magnitudesReg_3[2],magnitudesReg_4[2]
    ,magnitudesReg_5[2],magnitudesReg_6[2],magnitudesReg_7[2]};
  wire [7:0] bytes_2_2 = {magnitudesReg_16[2],magnitudesReg_17[2],magnitudesReg_18[2],magnitudesReg_19[2],
    magnitudesReg_20[2],magnitudesReg_21[2],magnitudesReg_22[2],magnitudesReg_23[2]};
  wire [15:0] words_3_lo = {magnitudesReg_8[2],magnitudesReg_9[2],magnitudesReg_10[2],magnitudesReg_11[2],
    magnitudesReg_12[2],magnitudesReg_13[2],magnitudesReg_14[2],magnitudesReg_15[2],bytes_2_0};
  wire [15:0] words_3_hi = {magnitudesReg_24[2],magnitudesReg_25[2],magnitudesReg_26[2],magnitudesReg_27[2],
    magnitudesReg_28[2],magnitudesReg_29[2],magnitudesReg_30[2],magnitudesReg_31[2],bytes_2_2};
  wire [7:0] bytes_3_0 = {magnitudesReg_0[3],magnitudesReg_1[3],magnitudesReg_2[3],magnitudesReg_3[3],magnitudesReg_4[3]
    ,magnitudesReg_5[3],magnitudesReg_6[3],magnitudesReg_7[3]};
  wire [7:0] bytes_3_2 = {magnitudesReg_16[3],magnitudesReg_17[3],magnitudesReg_18[3],magnitudesReg_19[3],
    magnitudesReg_20[3],magnitudesReg_21[3],magnitudesReg_22[3],magnitudesReg_23[3]};
  wire [15:0] words_4_lo = {magnitudesReg_8[3],magnitudesReg_9[3],magnitudesReg_10[3],magnitudesReg_11[3],
    magnitudesReg_12[3],magnitudesReg_13[3],magnitudesReg_14[3],magnitudesReg_15[3],bytes_3_0};
  wire [15:0] words_4_hi = {magnitudesReg_24[3],magnitudesReg_25[3],magnitudesReg_26[3],magnitudesReg_27[3],
    magnitudesReg_28[3],magnitudesReg_29[3],magnitudesReg_30[3],magnitudesReg_31[3],bytes_3_2};
  wire [7:0] bytes_4_0 = {magnitudesReg_0[4],magnitudesReg_1[4],magnitudesReg_2[4],magnitudesReg_3[4],magnitudesReg_4[4]
    ,magnitudesReg_5[4],magnitudesReg_6[4],magnitudesReg_7[4]};
  wire [7:0] bytes_4_2 = {magnitudesReg_16[4],magnitudesReg_17[4],magnitudesReg_18[4],magnitudesReg_19[4],
    magnitudesReg_20[4],magnitudesReg_21[4],magnitudesReg_22[4],magnitudesReg_23[4]};
  wire [15:0] words_5_lo = {magnitudesReg_8[4],magnitudesReg_9[4],magnitudesReg_10[4],magnitudesReg_11[4],
    magnitudesReg_12[4],magnitudesReg_13[4],magnitudesReg_14[4],magnitudesReg_15[4],bytes_4_0};
  wire [15:0] words_5_hi = {magnitudesReg_24[4],magnitudesReg_25[4],magnitudesReg_26[4],magnitudesReg_27[4],
    magnitudesReg_28[4],magnitudesReg_29[4],magnitudesReg_30[4],magnitudesReg_31[4],bytes_4_2};
  wire [7:0] bytes_5_0 = {magnitudesReg_0[5],magnitudesReg_1[5],magnitudesReg_2[5],magnitudesReg_3[5],magnitudesReg_4[5]
    ,magnitudesReg_5[5],magnitudesReg_6[5],magnitudesReg_7[5]};
  wire [7:0] bytes_5_2 = {magnitudesReg_16[5],magnitudesReg_17[5],magnitudesReg_18[5],magnitudesReg_19[5],
    magnitudesReg_20[5],magnitudesReg_21[5],magnitudesReg_22[5],magnitudesReg_23[5]};
  wire [15:0] words_6_lo = {magnitudesReg_8[5],magnitudesReg_9[5],magnitudesReg_10[5],magnitudesReg_11[5],
    magnitudesReg_12[5],magnitudesReg_13[5],magnitudesReg_14[5],magnitudesReg_15[5],bytes_5_0};
  wire [15:0] words_6_hi = {magnitudesReg_24[5],magnitudesReg_25[5],magnitudesReg_26[5],magnitudesReg_27[5],
    magnitudesReg_28[5],magnitudesReg_29[5],magnitudesReg_30[5],magnitudesReg_31[5],bytes_5_2};
  wire [7:0] bytes_6_0 = {magnitudesReg_0[6],magnitudesReg_1[6],magnitudesReg_2[6],magnitudesReg_3[6],magnitudesReg_4[6]
    ,magnitudesReg_5[6],magnitudesReg_6[6],magnitudesReg_7[6]};
  wire [7:0] bytes_6_2 = {magnitudesReg_16[6],magnitudesReg_17[6],magnitudesReg_18[6],magnitudesReg_19[6],
    magnitudesReg_20[6],magnitudesReg_21[6],magnitudesReg_22[6],magnitudesReg_23[6]};
  wire [15:0] words_7_lo = {magnitudesReg_8[6],magnitudesReg_9[6],magnitudesReg_10[6],magnitudesReg_11[6],
    magnitudesReg_12[6],magnitudesReg_13[6],magnitudesReg_14[6],magnitudesReg_15[6],bytes_6_0};
  wire [15:0] words_7_hi = {magnitudesReg_24[6],magnitudesReg_25[6],magnitudesReg_26[6],magnitudesReg_27[6],
    magnitudesReg_28[6],magnitudesReg_29[6],magnitudesReg_30[6],magnitudesReg_31[6],bytes_6_2};
  wire [7:0] bytes_7_0 = {magnitudesReg_0[7],magnitudesReg_1[7],magnitudesReg_2[7],magnitudesReg_3[7],magnitudesReg_4[7]
    ,magnitudesReg_5[7],magnitudesReg_6[7],magnitudesReg_7[7]};
  wire [7:0] bytes_7_2 = {magnitudesReg_16[7],magnitudesReg_17[7],magnitudesReg_18[7],magnitudesReg_19[7],
    magnitudesReg_20[7],magnitudesReg_21[7],magnitudesReg_22[7],magnitudesReg_23[7]};
  wire [15:0] words_8_lo = {magnitudesReg_8[7],magnitudesReg_9[7],magnitudesReg_10[7],magnitudesReg_11[7],
    magnitudesReg_12[7],magnitudesReg_13[7],magnitudesReg_14[7],magnitudesReg_15[7],bytes_7_0};
  wire [15:0] words_8_hi = {magnitudesReg_24[7],magnitudesReg_25[7],magnitudesReg_26[7],magnitudesReg_27[7],
    magnitudesReg_28[7],magnitudesReg_29[7],magnitudesReg_30[7],magnitudesReg_31[7],bytes_7_2};
  wire [7:0] bytes_8_0 = {magnitudesReg_0[8],magnitudesReg_1[8],magnitudesReg_2[8],magnitudesReg_3[8],magnitudesReg_4[8]
    ,magnitudesReg_5[8],magnitudesReg_6[8],magnitudesReg_7[8]};
  wire [7:0] bytes_8_2 = {magnitudesReg_16[8],magnitudesReg_17[8],magnitudesReg_18[8],magnitudesReg_19[8],
    magnitudesReg_20[8],magnitudesReg_21[8],magnitudesReg_22[8],magnitudesReg_23[8]};
  wire [15:0] words_9_lo = {magnitudesReg_8[8],magnitudesReg_9[8],magnitudesReg_10[8],magnitudesReg_11[8],
    magnitudesReg_12[8],magnitudesReg_13[8],magnitudesReg_14[8],magnitudesReg_15[8],bytes_8_0};
  wire [15:0] words_9_hi = {magnitudesReg_24[8],magnitudesReg_25[8],magnitudesReg_26[8],magnitudesReg_27[8],
    magnitudesReg_28[8],magnitudesReg_29[8],magnitudesReg_30[8],magnitudesReg_31[8],bytes_8_2};
  wire [7:0] bytes_9_0 = {magnitudesReg_0[9],magnitudesReg_1[9],magnitudesReg_2[9],magnitudesReg_3[9],magnitudesReg_4[9]
    ,magnitudesReg_5[9],magnitudesReg_6[9],magnitudesReg_7[9]};
  wire [7:0] bytes_9_2 = {magnitudesReg_16[9],magnitudesReg_17[9],magnitudesReg_18[9],magnitudesReg_19[9],
    magnitudesReg_20[9],magnitudesReg_21[9],magnitudesReg_22[9],magnitudesReg_23[9]};
  wire [15:0] words_10_lo = {magnitudesReg_8[9],magnitudesReg_9[9],magnitudesReg_10[9],magnitudesReg_11[9],
    magnitudesReg_12[9],magnitudesReg_13[9],magnitudesReg_14[9],magnitudesReg_15[9],bytes_9_0};
  wire [15:0] words_10_hi = {magnitudesReg_24[9],magnitudesReg_25[9],magnitudesReg_26[9],magnitudesReg_27[9],
    magnitudesReg_28[9],magnitudesReg_29[9],magnitudesReg_30[9],magnitudesReg_31[9],bytes_9_2};
  wire [7:0] bytes_10_0 = {magnitudesReg_0[10],magnitudesReg_1[10],magnitudesReg_2[10],magnitudesReg_3[10],
    magnitudesReg_4[10],magnitudesReg_5[10],magnitudesReg_6[10],magnitudesReg_7[10]};
  wire [7:0] bytes_10_2 = {magnitudesReg_16[10],magnitudesReg_17[10],magnitudesReg_18[10],magnitudesReg_19[10],
    magnitudesReg_20[10],magnitudesReg_21[10],magnitudesReg_22[10],magnitudesReg_23[10]};
  wire [15:0] words_11_lo = {magnitudesReg_8[10],magnitudesReg_9[10],magnitudesReg_10[10],magnitudesReg_11[10],
    magnitudesReg_12[10],magnitudesReg_13[10],magnitudesReg_14[10],magnitudesReg_15[10],bytes_10_0};
  wire [15:0] words_11_hi = {magnitudesReg_24[10],magnitudesReg_25[10],magnitudesReg_26[10],magnitudesReg_27[10],
    magnitudesReg_28[10],magnitudesReg_29[10],magnitudesReg_30[10],magnitudesReg_31[10],bytes_10_2};
  wire [7:0] bytes_11_0 = {magnitudesReg_0[11],magnitudesReg_1[11],magnitudesReg_2[11],magnitudesReg_3[11],
    magnitudesReg_4[11],magnitudesReg_5[11],magnitudesReg_6[11],magnitudesReg_7[11]};
  wire [7:0] bytes_11_2 = {magnitudesReg_16[11],magnitudesReg_17[11],magnitudesReg_18[11],magnitudesReg_19[11],
    magnitudesReg_20[11],magnitudesReg_21[11],magnitudesReg_22[11],magnitudesReg_23[11]};
  wire [15:0] words_12_lo = {magnitudesReg_8[11],magnitudesReg_9[11],magnitudesReg_10[11],magnitudesReg_11[11],
    magnitudesReg_12[11],magnitudesReg_13[11],magnitudesReg_14[11],magnitudesReg_15[11],bytes_11_0};
  wire [15:0] words_12_hi = {magnitudesReg_24[11],magnitudesReg_25[11],magnitudesReg_26[11],magnitudesReg_27[11],
    magnitudesReg_28[11],magnitudesReg_29[11],magnitudesReg_30[11],magnitudesReg_31[11],bytes_11_2};
  wire [7:0] bytes_12_0 = {magnitudesReg_0[12],magnitudesReg_1[12],magnitudesReg_2[12],magnitudesReg_3[12],
    magnitudesReg_4[12],magnitudesReg_5[12],magnitudesReg_6[12],magnitudesReg_7[12]};
  wire [7:0] bytes_12_2 = {magnitudesReg_16[12],magnitudesReg_17[12],magnitudesReg_18[12],magnitudesReg_19[12],
    magnitudesReg_20[12],magnitudesReg_21[12],magnitudesReg_22[12],magnitudesReg_23[12]};
  wire [15:0] words_13_lo = {magnitudesReg_8[12],magnitudesReg_9[12],magnitudesReg_10[12],magnitudesReg_11[12],
    magnitudesReg_12[12],magnitudesReg_13[12],magnitudesReg_14[12],magnitudesReg_15[12],bytes_12_0};
  wire [15:0] words_13_hi = {magnitudesReg_24[12],magnitudesReg_25[12],magnitudesReg_26[12],magnitudesReg_27[12],
    magnitudesReg_28[12],magnitudesReg_29[12],magnitudesReg_30[12],magnitudesReg_31[12],bytes_12_2};
  wire [7:0] bytes_13_0 = {magnitudesReg_0[13],magnitudesReg_1[13],magnitudesReg_2[13],magnitudesReg_3[13],
    magnitudesReg_4[13],magnitudesReg_5[13],magnitudesReg_6[13],magnitudesReg_7[13]};
  wire [7:0] bytes_13_2 = {magnitudesReg_16[13],magnitudesReg_17[13],magnitudesReg_18[13],magnitudesReg_19[13],
    magnitudesReg_20[13],magnitudesReg_21[13],magnitudesReg_22[13],magnitudesReg_23[13]};
  wire [15:0] words_14_lo = {magnitudesReg_8[13],magnitudesReg_9[13],magnitudesReg_10[13],magnitudesReg_11[13],
    magnitudesReg_12[13],magnitudesReg_13[13],magnitudesReg_14[13],magnitudesReg_15[13],bytes_13_0};
  wire [15:0] words_14_hi = {magnitudesReg_24[13],magnitudesReg_25[13],magnitudesReg_26[13],magnitudesReg_27[13],
    magnitudesReg_28[13],magnitudesReg_29[13],magnitudesReg_30[13],magnitudesReg_31[13],bytes_13_2};
  wire [7:0] bytes_14_0 = {magnitudesReg_0[14],magnitudesReg_1[14],magnitudesReg_2[14],magnitudesReg_3[14],
    magnitudesReg_4[14],magnitudesReg_5[14],magnitudesReg_6[14],magnitudesReg_7[14]};
  wire [7:0] bytes_14_2 = {magnitudesReg_16[14],magnitudesReg_17[14],magnitudesReg_18[14],magnitudesReg_19[14],
    magnitudesReg_20[14],magnitudesReg_21[14],magnitudesReg_22[14],magnitudesReg_23[14]};
  wire [15:0] words_15_lo = {magnitudesReg_8[14],magnitudesReg_9[14],magnitudesReg_10[14],magnitudesReg_11[14],
    magnitudesReg_12[14],magnitudesReg_13[14],magnitudesReg_14[14],magnitudesReg_15[14],bytes_14_0};
  wire [15:0] words_15_hi = {magnitudesReg_24[14],magnitudesReg_25[14],magnitudesReg_26[14],magnitudesReg_27[14],
    magnitudesReg_28[14],magnitudesReg_29[14],magnitudesReg_30[14],magnitudesReg_31[14],bytes_14_2};
  wire [7:0] bytes_15_0 = {magnitudesReg_0[15],magnitudesReg_1[15],magnitudesReg_2[15],magnitudesReg_3[15],
    magnitudesReg_4[15],magnitudesReg_5[15],magnitudesReg_6[15],magnitudesReg_7[15]};
  wire [7:0] bytes_15_2 = {magnitudesReg_16[15],magnitudesReg_17[15],magnitudesReg_18[15],magnitudesReg_19[15],
    magnitudesReg_20[15],magnitudesReg_21[15],magnitudesReg_22[15],magnitudesReg_23[15]};
  wire [15:0] words_16_lo = {magnitudesReg_8[15],magnitudesReg_9[15],magnitudesReg_10[15],magnitudesReg_11[15],
    magnitudesReg_12[15],magnitudesReg_13[15],magnitudesReg_14[15],magnitudesReg_15[15],bytes_15_0};
  wire [15:0] words_16_hi = {magnitudesReg_24[15],magnitudesReg_25[15],magnitudesReg_26[15],magnitudesReg_27[15],
    magnitudesReg_28[15],magnitudesReg_29[15],magnitudesReg_30[15],magnitudesReg_31[15],bytes_15_2};
  wire [7:0] bytes_16_0 = {magnitudesReg_0[16],magnitudesReg_1[16],magnitudesReg_2[16],magnitudesReg_3[16],
    magnitudesReg_4[16],magnitudesReg_5[16],magnitudesReg_6[16],magnitudesReg_7[16]};
  wire [7:0] bytes_16_2 = {magnitudesReg_16[16],magnitudesReg_17[16],magnitudesReg_18[16],magnitudesReg_19[16],
    magnitudesReg_20[16],magnitudesReg_21[16],magnitudesReg_22[16],magnitudesReg_23[16]};
  wire [15:0] words_17_lo = {magnitudesReg_8[16],magnitudesReg_9[16],magnitudesReg_10[16],magnitudesReg_11[16],
    magnitudesReg_12[16],magnitudesReg_13[16],magnitudesReg_14[16],magnitudesReg_15[16],bytes_16_0};
  wire [15:0] words_17_hi = {magnitudesReg_24[16],magnitudesReg_25[16],magnitudesReg_26[16],magnitudesReg_27[16],
    magnitudesReg_28[16],magnitudesReg_29[16],magnitudesReg_30[16],magnitudesReg_31[16],bytes_16_2};
  wire [7:0] bytes_17_0 = {magnitudesReg_0[17],magnitudesReg_1[17],magnitudesReg_2[17],magnitudesReg_3[17],
    magnitudesReg_4[17],magnitudesReg_5[17],magnitudesReg_6[17],magnitudesReg_7[17]};
  wire [7:0] bytes_17_2 = {magnitudesReg_16[17],magnitudesReg_17[17],magnitudesReg_18[17],magnitudesReg_19[17],
    magnitudesReg_20[17],magnitudesReg_21[17],magnitudesReg_22[17],magnitudesReg_23[17]};
  wire [15:0] words_18_lo = {magnitudesReg_8[17],magnitudesReg_9[17],magnitudesReg_10[17],magnitudesReg_11[17],
    magnitudesReg_12[17],magnitudesReg_13[17],magnitudesReg_14[17],magnitudesReg_15[17],bytes_17_0};
  wire [15:0] words_18_hi = {magnitudesReg_24[17],magnitudesReg_25[17],magnitudesReg_26[17],magnitudesReg_27[17],
    magnitudesReg_28[17],magnitudesReg_29[17],magnitudesReg_30[17],magnitudesReg_31[17],bytes_17_2};
  wire [7:0] bytes_18_0 = {magnitudesReg_0[18],magnitudesReg_1[18],magnitudesReg_2[18],magnitudesReg_3[18],
    magnitudesReg_4[18],magnitudesReg_5[18],magnitudesReg_6[18],magnitudesReg_7[18]};
  wire [7:0] bytes_18_2 = {magnitudesReg_16[18],magnitudesReg_17[18],magnitudesReg_18[18],magnitudesReg_19[18],
    magnitudesReg_20[18],magnitudesReg_21[18],magnitudesReg_22[18],magnitudesReg_23[18]};
  wire [15:0] words_19_lo = {magnitudesReg_8[18],magnitudesReg_9[18],magnitudesReg_10[18],magnitudesReg_11[18],
    magnitudesReg_12[18],magnitudesReg_13[18],magnitudesReg_14[18],magnitudesReg_15[18],bytes_18_0};
  wire [15:0] words_19_hi = {magnitudesReg_24[18],magnitudesReg_25[18],magnitudesReg_26[18],magnitudesReg_27[18],
    magnitudesReg_28[18],magnitudesReg_29[18],magnitudesReg_30[18],magnitudesReg_31[18],bytes_18_2};
  wire [7:0] bytes_19_0 = {magnitudesReg_0[19],magnitudesReg_1[19],magnitudesReg_2[19],magnitudesReg_3[19],
    magnitudesReg_4[19],magnitudesReg_5[19],magnitudesReg_6[19],magnitudesReg_7[19]};
  wire [7:0] bytes_19_2 = {magnitudesReg_16[19],magnitudesReg_17[19],magnitudesReg_18[19],magnitudesReg_19[19],
    magnitudesReg_20[19],magnitudesReg_21[19],magnitudesReg_22[19],magnitudesReg_23[19]};
  wire [15:0] words_20_lo = {magnitudesReg_8[19],magnitudesReg_9[19],magnitudesReg_10[19],magnitudesReg_11[19],
    magnitudesReg_12[19],magnitudesReg_13[19],magnitudesReg_14[19],magnitudesReg_15[19],bytes_19_0};
  wire [15:0] words_20_hi = {magnitudesReg_24[19],magnitudesReg_25[19],magnitudesReg_26[19],magnitudesReg_27[19],
    magnitudesReg_28[19],magnitudesReg_29[19],magnitudesReg_30[19],magnitudesReg_31[19],bytes_19_2};
  wire [7:0] bytes_20_0 = {magnitudesReg_0[20],magnitudesReg_1[20],magnitudesReg_2[20],magnitudesReg_3[20],
    magnitudesReg_4[20],magnitudesReg_5[20],magnitudesReg_6[20],magnitudesReg_7[20]};
  wire [7:0] bytes_20_2 = {magnitudesReg_16[20],magnitudesReg_17[20],magnitudesReg_18[20],magnitudesReg_19[20],
    magnitudesReg_20[20],magnitudesReg_21[20],magnitudesReg_22[20],magnitudesReg_23[20]};
  wire [15:0] words_21_lo = {magnitudesReg_8[20],magnitudesReg_9[20],magnitudesReg_10[20],magnitudesReg_11[20],
    magnitudesReg_12[20],magnitudesReg_13[20],magnitudesReg_14[20],magnitudesReg_15[20],bytes_20_0};
  wire [15:0] words_21_hi = {magnitudesReg_24[20],magnitudesReg_25[20],magnitudesReg_26[20],magnitudesReg_27[20],
    magnitudesReg_28[20],magnitudesReg_29[20],magnitudesReg_30[20],magnitudesReg_31[20],bytes_20_2};
  wire [7:0] bytes_21_0 = {magnitudesReg_0[21],magnitudesReg_1[21],magnitudesReg_2[21],magnitudesReg_3[21],
    magnitudesReg_4[21],magnitudesReg_5[21],magnitudesReg_6[21],magnitudesReg_7[21]};
  wire [7:0] bytes_21_2 = {magnitudesReg_16[21],magnitudesReg_17[21],magnitudesReg_18[21],magnitudesReg_19[21],
    magnitudesReg_20[21],magnitudesReg_21[21],magnitudesReg_22[21],magnitudesReg_23[21]};
  wire [15:0] words_22_lo = {magnitudesReg_8[21],magnitudesReg_9[21],magnitudesReg_10[21],magnitudesReg_11[21],
    magnitudesReg_12[21],magnitudesReg_13[21],magnitudesReg_14[21],magnitudesReg_15[21],bytes_21_0};
  wire [15:0] words_22_hi = {magnitudesReg_24[21],magnitudesReg_25[21],magnitudesReg_26[21],magnitudesReg_27[21],
    magnitudesReg_28[21],magnitudesReg_29[21],magnitudesReg_30[21],magnitudesReg_31[21],bytes_21_2};
  wire [7:0] bytes_22_0 = {magnitudesReg_0[22],magnitudesReg_1[22],magnitudesReg_2[22],magnitudesReg_3[22],
    magnitudesReg_4[22],magnitudesReg_5[22],magnitudesReg_6[22],magnitudesReg_7[22]};
  wire [7:0] bytes_22_2 = {magnitudesReg_16[22],magnitudesReg_17[22],magnitudesReg_18[22],magnitudesReg_19[22],
    magnitudesReg_20[22],magnitudesReg_21[22],magnitudesReg_22[22],magnitudesReg_23[22]};
  wire [15:0] words_23_lo = {magnitudesReg_8[22],magnitudesReg_9[22],magnitudesReg_10[22],magnitudesReg_11[22],
    magnitudesReg_12[22],magnitudesReg_13[22],magnitudesReg_14[22],magnitudesReg_15[22],bytes_22_0};
  wire [15:0] words_23_hi = {magnitudesReg_24[22],magnitudesReg_25[22],magnitudesReg_26[22],magnitudesReg_27[22],
    magnitudesReg_28[22],magnitudesReg_29[22],magnitudesReg_30[22],magnitudesReg_31[22],bytes_22_2};
  wire [7:0] bytes_23_0 = {magnitudesReg_0[23],magnitudesReg_1[23],magnitudesReg_2[23],magnitudesReg_3[23],
    magnitudesReg_4[23],magnitudesReg_5[23],magnitudesReg_6[23],magnitudesReg_7[23]};
  wire [7:0] bytes_23_2 = {magnitudesReg_16[23],magnitudesReg_17[23],magnitudesReg_18[23],magnitudesReg_19[23],
    magnitudesReg_20[23],magnitudesReg_21[23],magnitudesReg_22[23],magnitudesReg_23[23]};
  wire [15:0] words_24_lo = {magnitudesReg_8[23],magnitudesReg_9[23],magnitudesReg_10[23],magnitudesReg_11[23],
    magnitudesReg_12[23],magnitudesReg_13[23],magnitudesReg_14[23],magnitudesReg_15[23],bytes_23_0};
  wire [15:0] words_24_hi = {magnitudesReg_24[23],magnitudesReg_25[23],magnitudesReg_26[23],magnitudesReg_27[23],
    magnitudesReg_28[23],magnitudesReg_29[23],magnitudesReg_30[23],magnitudesReg_31[23],bytes_23_2};
  wire [7:0] bytes_24_0 = {magnitudesReg_0[24],magnitudesReg_1[24],magnitudesReg_2[24],magnitudesReg_3[24],
    magnitudesReg_4[24],magnitudesReg_5[24],magnitudesReg_6[24],magnitudesReg_7[24]};
  wire [7:0] bytes_24_2 = {magnitudesReg_16[24],magnitudesReg_17[24],magnitudesReg_18[24],magnitudesReg_19[24],
    magnitudesReg_20[24],magnitudesReg_21[24],magnitudesReg_22[24],magnitudesReg_23[24]};
  wire [15:0] words_25_lo = {magnitudesReg_8[24],magnitudesReg_9[24],magnitudesReg_10[24],magnitudesReg_11[24],
    magnitudesReg_12[24],magnitudesReg_13[24],magnitudesReg_14[24],magnitudesReg_15[24],bytes_24_0};
  wire [15:0] words_25_hi = {magnitudesReg_24[24],magnitudesReg_25[24],magnitudesReg_26[24],magnitudesReg_27[24],
    magnitudesReg_28[24],magnitudesReg_29[24],magnitudesReg_30[24],magnitudesReg_31[24],bytes_24_2};
  wire [7:0] bytes_25_0 = {magnitudesReg_0[25],magnitudesReg_1[25],magnitudesReg_2[25],magnitudesReg_3[25],
    magnitudesReg_4[25],magnitudesReg_5[25],magnitudesReg_6[25],magnitudesReg_7[25]};
  wire [7:0] bytes_25_2 = {magnitudesReg_16[25],magnitudesReg_17[25],magnitudesReg_18[25],magnitudesReg_19[25],
    magnitudesReg_20[25],magnitudesReg_21[25],magnitudesReg_22[25],magnitudesReg_23[25]};
  wire [15:0] words_26_lo = {magnitudesReg_8[25],magnitudesReg_9[25],magnitudesReg_10[25],magnitudesReg_11[25],
    magnitudesReg_12[25],magnitudesReg_13[25],magnitudesReg_14[25],magnitudesReg_15[25],bytes_25_0};
  wire [15:0] words_26_hi = {magnitudesReg_24[25],magnitudesReg_25[25],magnitudesReg_26[25],magnitudesReg_27[25],
    magnitudesReg_28[25],magnitudesReg_29[25],magnitudesReg_30[25],magnitudesReg_31[25],bytes_25_2};
  wire [7:0] bytes_26_0 = {magnitudesReg_0[26],magnitudesReg_1[26],magnitudesReg_2[26],magnitudesReg_3[26],
    magnitudesReg_4[26],magnitudesReg_5[26],magnitudesReg_6[26],magnitudesReg_7[26]};
  wire [7:0] bytes_26_2 = {magnitudesReg_16[26],magnitudesReg_17[26],magnitudesReg_18[26],magnitudesReg_19[26],
    magnitudesReg_20[26],magnitudesReg_21[26],magnitudesReg_22[26],magnitudesReg_23[26]};
  wire [15:0] words_27_lo = {magnitudesReg_8[26],magnitudesReg_9[26],magnitudesReg_10[26],magnitudesReg_11[26],
    magnitudesReg_12[26],magnitudesReg_13[26],magnitudesReg_14[26],magnitudesReg_15[26],bytes_26_0};
  wire [15:0] words_27_hi = {magnitudesReg_24[26],magnitudesReg_25[26],magnitudesReg_26[26],magnitudesReg_27[26],
    magnitudesReg_28[26],magnitudesReg_29[26],magnitudesReg_30[26],magnitudesReg_31[26],bytes_26_2};
  wire [7:0] bytes_27_0 = {magnitudesReg_0[27],magnitudesReg_1[27],magnitudesReg_2[27],magnitudesReg_3[27],
    magnitudesReg_4[27],magnitudesReg_5[27],magnitudesReg_6[27],magnitudesReg_7[27]};
  wire [7:0] bytes_27_2 = {magnitudesReg_16[27],magnitudesReg_17[27],magnitudesReg_18[27],magnitudesReg_19[27],
    magnitudesReg_20[27],magnitudesReg_21[27],magnitudesReg_22[27],magnitudesReg_23[27]};
  wire [15:0] words_28_lo = {magnitudesReg_8[27],magnitudesReg_9[27],magnitudesReg_10[27],magnitudesReg_11[27],
    magnitudesReg_12[27],magnitudesReg_13[27],magnitudesReg_14[27],magnitudesReg_15[27],bytes_27_0};
  wire [15:0] words_28_hi = {magnitudesReg_24[27],magnitudesReg_25[27],magnitudesReg_26[27],magnitudesReg_27[27],
    magnitudesReg_28[27],magnitudesReg_29[27],magnitudesReg_30[27],magnitudesReg_31[27],bytes_27_2};
  wire [7:0] bytes_28_0 = {magnitudesReg_0[28],magnitudesReg_1[28],magnitudesReg_2[28],magnitudesReg_3[28],
    magnitudesReg_4[28],magnitudesReg_5[28],magnitudesReg_6[28],magnitudesReg_7[28]};
  wire [7:0] bytes_28_2 = {magnitudesReg_16[28],magnitudesReg_17[28],magnitudesReg_18[28],magnitudesReg_19[28],
    magnitudesReg_20[28],magnitudesReg_21[28],magnitudesReg_22[28],magnitudesReg_23[28]};
  wire [15:0] words_29_lo = {magnitudesReg_8[28],magnitudesReg_9[28],magnitudesReg_10[28],magnitudesReg_11[28],
    magnitudesReg_12[28],magnitudesReg_13[28],magnitudesReg_14[28],magnitudesReg_15[28],bytes_28_0};
  wire [15:0] words_29_hi = {magnitudesReg_24[28],magnitudesReg_25[28],magnitudesReg_26[28],magnitudesReg_27[28],
    magnitudesReg_28[28],magnitudesReg_29[28],magnitudesReg_30[28],magnitudesReg_31[28],bytes_28_2};
  wire [7:0] bytes_29_0 = {magnitudesReg_0[29],magnitudesReg_1[29],magnitudesReg_2[29],magnitudesReg_3[29],
    magnitudesReg_4[29],magnitudesReg_5[29],magnitudesReg_6[29],magnitudesReg_7[29]};
  wire [7:0] bytes_29_2 = {magnitudesReg_16[29],magnitudesReg_17[29],magnitudesReg_18[29],magnitudesReg_19[29],
    magnitudesReg_20[29],magnitudesReg_21[29],magnitudesReg_22[29],magnitudesReg_23[29]};
  wire [15:0] words_30_lo = {magnitudesReg_8[29],magnitudesReg_9[29],magnitudesReg_10[29],magnitudesReg_11[29],
    magnitudesReg_12[29],magnitudesReg_13[29],magnitudesReg_14[29],magnitudesReg_15[29],bytes_29_0};
  wire [15:0] words_30_hi = {magnitudesReg_24[29],magnitudesReg_25[29],magnitudesReg_26[29],magnitudesReg_27[29],
    magnitudesReg_28[29],magnitudesReg_29[29],magnitudesReg_30[29],magnitudesReg_31[29],bytes_29_2};
  wire [7:0] bytes_30_0 = {magnitudesReg_0[30],magnitudesReg_1[30],magnitudesReg_2[30],magnitudesReg_3[30],
    magnitudesReg_4[30],magnitudesReg_5[30],magnitudesReg_6[30],magnitudesReg_7[30]};
  wire [7:0] bytes_30_2 = {magnitudesReg_16[30],magnitudesReg_17[30],magnitudesReg_18[30],magnitudesReg_19[30],
    magnitudesReg_20[30],magnitudesReg_21[30],magnitudesReg_22[30],magnitudesReg_23[30]};
  wire [15:0] words_31_lo = {magnitudesReg_8[30],magnitudesReg_9[30],magnitudesReg_10[30],magnitudesReg_11[30],
    magnitudesReg_12[30],magnitudesReg_13[30],magnitudesReg_14[30],magnitudesReg_15[30],bytes_30_0};
  wire [15:0] words_31_hi = {magnitudesReg_24[30],magnitudesReg_25[30],magnitudesReg_26[30],magnitudesReg_27[30],
    magnitudesReg_28[30],magnitudesReg_29[30],magnitudesReg_30[30],magnitudesReg_31[30],bytes_30_2};
  wire [5:0] _io_out_bits_endAddress_T_1 = {{1'd0}, rateReg};
  wire [5:0] _io_out_bits_endAddress_T_3 = _io_out_bits_endAddress_T_1 + 6'h1;
  wire [5:0] _io_out_bits_endAddress_T_4 = rateReg == 5'h0 ? 6'h0 : _io_out_bits_endAddress_T_3;
  wire [63:0] _io_out_bits_endAddress_T_5 = {{58'd0}, _io_out_bits_endAddress_T_4};
  wire [65:0] _io_out_bits_endAddress_T_6 = {_io_out_bits_endAddress_T_5, 2'h0};
  wire [65:0] _GEN_107 = {{2'd0}, addressReg};
  wire [65:0] _io_out_bits_endAddress_T_8 = _GEN_107 + _io_out_bits_endAddress_T_6;
  wire [95:0] _io_out_bits_keepWords_wide_T = 96'h1 << _io_out_bits_endAddress_T_4;
  wire [95:0] _io_out_bits_keepWords_wide_T_2 = _io_out_bits_keepWords_wide_T - 96'h1;
  wire [31:0] io_out_bits_keepWords_wide = _io_out_bits_keepWords_wide_T_2[31:0];
  wire [7:0] signsReg_lo_lo = {io_in_bits_residuals_24[31],io_in_bits_residuals_25[31],io_in_bits_residuals_26[31],
    io_in_bits_residuals_27[31],io_in_bits_residuals_28[31],io_in_bits_residuals_29[31],io_in_bits_residuals_30[31],
    io_in_bits_residuals_31[31]};
  wire [15:0] signsReg_lo = {io_in_bits_residuals_16[31],io_in_bits_residuals_17[31],io_in_bits_residuals_18[31],
    io_in_bits_residuals_19[31],io_in_bits_residuals_20[31],io_in_bits_residuals_21[31],io_in_bits_residuals_22[31],
    io_in_bits_residuals_23[31],signsReg_lo_lo};
  wire [7:0] signsReg_hi_lo = {io_in_bits_residuals_8[31],io_in_bits_residuals_9[31],io_in_bits_residuals_10[31],
    io_in_bits_residuals_11[31],io_in_bits_residuals_12[31],io_in_bits_residuals_13[31],io_in_bits_residuals_14[31],
    io_in_bits_residuals_15[31]};
  wire [31:0] _signsReg_T_32 = {io_in_bits_residuals_0[31],io_in_bits_residuals_1[31],io_in_bits_residuals_2[31],
    io_in_bits_residuals_3[31],io_in_bits_residuals_4[31],io_in_bits_residuals_5[31],io_in_bits_residuals_6[31],
    io_in_bits_residuals_7[31],signsReg_hi_lo,signsReg_lo};
  wire  _magnitudesReg_0_T = io_in_bits_residuals_0 == 32'h80000000;
  wire [31:0] _magnitudesReg_0_T_2 = ~io_in_bits_residuals_0;
  wire [31:0] _magnitudesReg_0_T_4 = _magnitudesReg_0_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_0_T_6 = io_in_bits_residuals_0[31] ? _magnitudesReg_0_T_4 : io_in_bits_residuals_0;
  wire [31:0] _magnitudesReg_0_T_7 = _magnitudesReg_0_T ? 32'h0 : _magnitudesReg_0_T_6;
  wire  _magnitudesReg_1_T = io_in_bits_residuals_1 == 32'h80000000;
  wire [31:0] _magnitudesReg_1_T_2 = ~io_in_bits_residuals_1;
  wire [31:0] _magnitudesReg_1_T_4 = _magnitudesReg_1_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_1_T_6 = io_in_bits_residuals_1[31] ? _magnitudesReg_1_T_4 : io_in_bits_residuals_1;
  wire [31:0] _magnitudesReg_1_T_7 = _magnitudesReg_1_T ? 32'h0 : _magnitudesReg_1_T_6;
  wire  _magnitudesReg_2_T = io_in_bits_residuals_2 == 32'h80000000;
  wire [31:0] _magnitudesReg_2_T_2 = ~io_in_bits_residuals_2;
  wire [31:0] _magnitudesReg_2_T_4 = _magnitudesReg_2_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_2_T_6 = io_in_bits_residuals_2[31] ? _magnitudesReg_2_T_4 : io_in_bits_residuals_2;
  wire [31:0] _magnitudesReg_2_T_7 = _magnitudesReg_2_T ? 32'h0 : _magnitudesReg_2_T_6;
  wire  _magnitudesReg_3_T = io_in_bits_residuals_3 == 32'h80000000;
  wire [31:0] _magnitudesReg_3_T_2 = ~io_in_bits_residuals_3;
  wire [31:0] _magnitudesReg_3_T_4 = _magnitudesReg_3_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_3_T_6 = io_in_bits_residuals_3[31] ? _magnitudesReg_3_T_4 : io_in_bits_residuals_3;
  wire [31:0] _magnitudesReg_3_T_7 = _magnitudesReg_3_T ? 32'h0 : _magnitudesReg_3_T_6;
  wire  _magnitudesReg_4_T = io_in_bits_residuals_4 == 32'h80000000;
  wire [31:0] _magnitudesReg_4_T_2 = ~io_in_bits_residuals_4;
  wire [31:0] _magnitudesReg_4_T_4 = _magnitudesReg_4_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_4_T_6 = io_in_bits_residuals_4[31] ? _magnitudesReg_4_T_4 : io_in_bits_residuals_4;
  wire [31:0] _magnitudesReg_4_T_7 = _magnitudesReg_4_T ? 32'h0 : _magnitudesReg_4_T_6;
  wire  _magnitudesReg_5_T = io_in_bits_residuals_5 == 32'h80000000;
  wire [31:0] _magnitudesReg_5_T_2 = ~io_in_bits_residuals_5;
  wire [31:0] _magnitudesReg_5_T_4 = _magnitudesReg_5_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_5_T_6 = io_in_bits_residuals_5[31] ? _magnitudesReg_5_T_4 : io_in_bits_residuals_5;
  wire [31:0] _magnitudesReg_5_T_7 = _magnitudesReg_5_T ? 32'h0 : _magnitudesReg_5_T_6;
  wire  _magnitudesReg_6_T = io_in_bits_residuals_6 == 32'h80000000;
  wire [31:0] _magnitudesReg_6_T_2 = ~io_in_bits_residuals_6;
  wire [31:0] _magnitudesReg_6_T_4 = _magnitudesReg_6_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_6_T_6 = io_in_bits_residuals_6[31] ? _magnitudesReg_6_T_4 : io_in_bits_residuals_6;
  wire [31:0] _magnitudesReg_6_T_7 = _magnitudesReg_6_T ? 32'h0 : _magnitudesReg_6_T_6;
  wire  _magnitudesReg_7_T = io_in_bits_residuals_7 == 32'h80000000;
  wire [31:0] _magnitudesReg_7_T_2 = ~io_in_bits_residuals_7;
  wire [31:0] _magnitudesReg_7_T_4 = _magnitudesReg_7_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_7_T_6 = io_in_bits_residuals_7[31] ? _magnitudesReg_7_T_4 : io_in_bits_residuals_7;
  wire [31:0] _magnitudesReg_7_T_7 = _magnitudesReg_7_T ? 32'h0 : _magnitudesReg_7_T_6;
  wire  _magnitudesReg_8_T = io_in_bits_residuals_8 == 32'h80000000;
  wire [31:0] _magnitudesReg_8_T_2 = ~io_in_bits_residuals_8;
  wire [31:0] _magnitudesReg_8_T_4 = _magnitudesReg_8_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_8_T_6 = io_in_bits_residuals_8[31] ? _magnitudesReg_8_T_4 : io_in_bits_residuals_8;
  wire [31:0] _magnitudesReg_8_T_7 = _magnitudesReg_8_T ? 32'h0 : _magnitudesReg_8_T_6;
  wire  _magnitudesReg_9_T = io_in_bits_residuals_9 == 32'h80000000;
  wire [31:0] _magnitudesReg_9_T_2 = ~io_in_bits_residuals_9;
  wire [31:0] _magnitudesReg_9_T_4 = _magnitudesReg_9_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_9_T_6 = io_in_bits_residuals_9[31] ? _magnitudesReg_9_T_4 : io_in_bits_residuals_9;
  wire [31:0] _magnitudesReg_9_T_7 = _magnitudesReg_9_T ? 32'h0 : _magnitudesReg_9_T_6;
  wire  _magnitudesReg_10_T = io_in_bits_residuals_10 == 32'h80000000;
  wire [31:0] _magnitudesReg_10_T_2 = ~io_in_bits_residuals_10;
  wire [31:0] _magnitudesReg_10_T_4 = _magnitudesReg_10_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_10_T_6 = io_in_bits_residuals_10[31] ? _magnitudesReg_10_T_4 : io_in_bits_residuals_10;
  wire [31:0] _magnitudesReg_10_T_7 = _magnitudesReg_10_T ? 32'h0 : _magnitudesReg_10_T_6;
  wire  _magnitudesReg_11_T = io_in_bits_residuals_11 == 32'h80000000;
  wire [31:0] _magnitudesReg_11_T_2 = ~io_in_bits_residuals_11;
  wire [31:0] _magnitudesReg_11_T_4 = _magnitudesReg_11_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_11_T_6 = io_in_bits_residuals_11[31] ? _magnitudesReg_11_T_4 : io_in_bits_residuals_11;
  wire [31:0] _magnitudesReg_11_T_7 = _magnitudesReg_11_T ? 32'h0 : _magnitudesReg_11_T_6;
  wire  _magnitudesReg_12_T = io_in_bits_residuals_12 == 32'h80000000;
  wire [31:0] _magnitudesReg_12_T_2 = ~io_in_bits_residuals_12;
  wire [31:0] _magnitudesReg_12_T_4 = _magnitudesReg_12_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_12_T_6 = io_in_bits_residuals_12[31] ? _magnitudesReg_12_T_4 : io_in_bits_residuals_12;
  wire [31:0] _magnitudesReg_12_T_7 = _magnitudesReg_12_T ? 32'h0 : _magnitudesReg_12_T_6;
  wire  _magnitudesReg_13_T = io_in_bits_residuals_13 == 32'h80000000;
  wire [31:0] _magnitudesReg_13_T_2 = ~io_in_bits_residuals_13;
  wire [31:0] _magnitudesReg_13_T_4 = _magnitudesReg_13_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_13_T_6 = io_in_bits_residuals_13[31] ? _magnitudesReg_13_T_4 : io_in_bits_residuals_13;
  wire [31:0] _magnitudesReg_13_T_7 = _magnitudesReg_13_T ? 32'h0 : _magnitudesReg_13_T_6;
  wire  _magnitudesReg_14_T = io_in_bits_residuals_14 == 32'h80000000;
  wire [31:0] _magnitudesReg_14_T_2 = ~io_in_bits_residuals_14;
  wire [31:0] _magnitudesReg_14_T_4 = _magnitudesReg_14_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_14_T_6 = io_in_bits_residuals_14[31] ? _magnitudesReg_14_T_4 : io_in_bits_residuals_14;
  wire [31:0] _magnitudesReg_14_T_7 = _magnitudesReg_14_T ? 32'h0 : _magnitudesReg_14_T_6;
  wire  _magnitudesReg_15_T = io_in_bits_residuals_15 == 32'h80000000;
  wire [31:0] _magnitudesReg_15_T_2 = ~io_in_bits_residuals_15;
  wire [31:0] _magnitudesReg_15_T_4 = _magnitudesReg_15_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_15_T_6 = io_in_bits_residuals_15[31] ? _magnitudesReg_15_T_4 : io_in_bits_residuals_15;
  wire [31:0] _magnitudesReg_15_T_7 = _magnitudesReg_15_T ? 32'h0 : _magnitudesReg_15_T_6;
  wire  _magnitudesReg_16_T = io_in_bits_residuals_16 == 32'h80000000;
  wire [31:0] _magnitudesReg_16_T_2 = ~io_in_bits_residuals_16;
  wire [31:0] _magnitudesReg_16_T_4 = _magnitudesReg_16_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_16_T_6 = io_in_bits_residuals_16[31] ? _magnitudesReg_16_T_4 : io_in_bits_residuals_16;
  wire [31:0] _magnitudesReg_16_T_7 = _magnitudesReg_16_T ? 32'h0 : _magnitudesReg_16_T_6;
  wire  _magnitudesReg_17_T = io_in_bits_residuals_17 == 32'h80000000;
  wire [31:0] _magnitudesReg_17_T_2 = ~io_in_bits_residuals_17;
  wire [31:0] _magnitudesReg_17_T_4 = _magnitudesReg_17_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_17_T_6 = io_in_bits_residuals_17[31] ? _magnitudesReg_17_T_4 : io_in_bits_residuals_17;
  wire [31:0] _magnitudesReg_17_T_7 = _magnitudesReg_17_T ? 32'h0 : _magnitudesReg_17_T_6;
  wire  _magnitudesReg_18_T = io_in_bits_residuals_18 == 32'h80000000;
  wire [31:0] _magnitudesReg_18_T_2 = ~io_in_bits_residuals_18;
  wire [31:0] _magnitudesReg_18_T_4 = _magnitudesReg_18_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_18_T_6 = io_in_bits_residuals_18[31] ? _magnitudesReg_18_T_4 : io_in_bits_residuals_18;
  wire [31:0] _magnitudesReg_18_T_7 = _magnitudesReg_18_T ? 32'h0 : _magnitudesReg_18_T_6;
  wire  _magnitudesReg_19_T = io_in_bits_residuals_19 == 32'h80000000;
  wire [31:0] _magnitudesReg_19_T_2 = ~io_in_bits_residuals_19;
  wire [31:0] _magnitudesReg_19_T_4 = _magnitudesReg_19_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_19_T_6 = io_in_bits_residuals_19[31] ? _magnitudesReg_19_T_4 : io_in_bits_residuals_19;
  wire [31:0] _magnitudesReg_19_T_7 = _magnitudesReg_19_T ? 32'h0 : _magnitudesReg_19_T_6;
  wire  _magnitudesReg_20_T = io_in_bits_residuals_20 == 32'h80000000;
  wire [31:0] _magnitudesReg_20_T_2 = ~io_in_bits_residuals_20;
  wire [31:0] _magnitudesReg_20_T_4 = _magnitudesReg_20_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_20_T_6 = io_in_bits_residuals_20[31] ? _magnitudesReg_20_T_4 : io_in_bits_residuals_20;
  wire [31:0] _magnitudesReg_20_T_7 = _magnitudesReg_20_T ? 32'h0 : _magnitudesReg_20_T_6;
  wire  _magnitudesReg_21_T = io_in_bits_residuals_21 == 32'h80000000;
  wire [31:0] _magnitudesReg_21_T_2 = ~io_in_bits_residuals_21;
  wire [31:0] _magnitudesReg_21_T_4 = _magnitudesReg_21_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_21_T_6 = io_in_bits_residuals_21[31] ? _magnitudesReg_21_T_4 : io_in_bits_residuals_21;
  wire [31:0] _magnitudesReg_21_T_7 = _magnitudesReg_21_T ? 32'h0 : _magnitudesReg_21_T_6;
  wire  _magnitudesReg_22_T = io_in_bits_residuals_22 == 32'h80000000;
  wire [31:0] _magnitudesReg_22_T_2 = ~io_in_bits_residuals_22;
  wire [31:0] _magnitudesReg_22_T_4 = _magnitudesReg_22_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_22_T_6 = io_in_bits_residuals_22[31] ? _magnitudesReg_22_T_4 : io_in_bits_residuals_22;
  wire [31:0] _magnitudesReg_22_T_7 = _magnitudesReg_22_T ? 32'h0 : _magnitudesReg_22_T_6;
  wire  _magnitudesReg_23_T = io_in_bits_residuals_23 == 32'h80000000;
  wire [31:0] _magnitudesReg_23_T_2 = ~io_in_bits_residuals_23;
  wire [31:0] _magnitudesReg_23_T_4 = _magnitudesReg_23_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_23_T_6 = io_in_bits_residuals_23[31] ? _magnitudesReg_23_T_4 : io_in_bits_residuals_23;
  wire [31:0] _magnitudesReg_23_T_7 = _magnitudesReg_23_T ? 32'h0 : _magnitudesReg_23_T_6;
  wire  _magnitudesReg_24_T = io_in_bits_residuals_24 == 32'h80000000;
  wire [31:0] _magnitudesReg_24_T_2 = ~io_in_bits_residuals_24;
  wire [31:0] _magnitudesReg_24_T_4 = _magnitudesReg_24_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_24_T_6 = io_in_bits_residuals_24[31] ? _magnitudesReg_24_T_4 : io_in_bits_residuals_24;
  wire [31:0] _magnitudesReg_24_T_7 = _magnitudesReg_24_T ? 32'h0 : _magnitudesReg_24_T_6;
  wire  _magnitudesReg_25_T = io_in_bits_residuals_25 == 32'h80000000;
  wire [31:0] _magnitudesReg_25_T_2 = ~io_in_bits_residuals_25;
  wire [31:0] _magnitudesReg_25_T_4 = _magnitudesReg_25_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_25_T_6 = io_in_bits_residuals_25[31] ? _magnitudesReg_25_T_4 : io_in_bits_residuals_25;
  wire [31:0] _magnitudesReg_25_T_7 = _magnitudesReg_25_T ? 32'h0 : _magnitudesReg_25_T_6;
  wire  _magnitudesReg_26_T = io_in_bits_residuals_26 == 32'h80000000;
  wire [31:0] _magnitudesReg_26_T_2 = ~io_in_bits_residuals_26;
  wire [31:0] _magnitudesReg_26_T_4 = _magnitudesReg_26_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_26_T_6 = io_in_bits_residuals_26[31] ? _magnitudesReg_26_T_4 : io_in_bits_residuals_26;
  wire [31:0] _magnitudesReg_26_T_7 = _magnitudesReg_26_T ? 32'h0 : _magnitudesReg_26_T_6;
  wire  _magnitudesReg_27_T = io_in_bits_residuals_27 == 32'h80000000;
  wire [31:0] _magnitudesReg_27_T_2 = ~io_in_bits_residuals_27;
  wire [31:0] _magnitudesReg_27_T_4 = _magnitudesReg_27_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_27_T_6 = io_in_bits_residuals_27[31] ? _magnitudesReg_27_T_4 : io_in_bits_residuals_27;
  wire [31:0] _magnitudesReg_27_T_7 = _magnitudesReg_27_T ? 32'h0 : _magnitudesReg_27_T_6;
  wire  _magnitudesReg_28_T = io_in_bits_residuals_28 == 32'h80000000;
  wire [31:0] _magnitudesReg_28_T_2 = ~io_in_bits_residuals_28;
  wire [31:0] _magnitudesReg_28_T_4 = _magnitudesReg_28_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_28_T_6 = io_in_bits_residuals_28[31] ? _magnitudesReg_28_T_4 : io_in_bits_residuals_28;
  wire [31:0] _magnitudesReg_28_T_7 = _magnitudesReg_28_T ? 32'h0 : _magnitudesReg_28_T_6;
  wire  _magnitudesReg_29_T = io_in_bits_residuals_29 == 32'h80000000;
  wire [31:0] _magnitudesReg_29_T_2 = ~io_in_bits_residuals_29;
  wire [31:0] _magnitudesReg_29_T_4 = _magnitudesReg_29_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_29_T_6 = io_in_bits_residuals_29[31] ? _magnitudesReg_29_T_4 : io_in_bits_residuals_29;
  wire [31:0] _magnitudesReg_29_T_7 = _magnitudesReg_29_T ? 32'h0 : _magnitudesReg_29_T_6;
  wire  _magnitudesReg_30_T = io_in_bits_residuals_30 == 32'h80000000;
  wire [31:0] _magnitudesReg_30_T_2 = ~io_in_bits_residuals_30;
  wire [31:0] _magnitudesReg_30_T_4 = _magnitudesReg_30_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_30_T_6 = io_in_bits_residuals_30[31] ? _magnitudesReg_30_T_4 : io_in_bits_residuals_30;
  wire [31:0] _magnitudesReg_30_T_7 = _magnitudesReg_30_T ? 32'h0 : _magnitudesReg_30_T_6;
  wire  _magnitudesReg_31_T = io_in_bits_residuals_31 == 32'h80000000;
  wire [31:0] _magnitudesReg_31_T_2 = ~io_in_bits_residuals_31;
  wire [31:0] _magnitudesReg_31_T_4 = _magnitudesReg_31_T_2 + 32'h1;
  wire [31:0] _magnitudesReg_31_T_6 = io_in_bits_residuals_31[31] ? _magnitudesReg_31_T_4 : io_in_bits_residuals_31;
  wire [31:0] _magnitudesReg_31_T_7 = _magnitudesReg_31_T ? 32'h0 : _magnitudesReg_31_T_6;
  assign io_in_ready = ~validReg | io_out_ready;
  assign io_out_valid = validReg;
  assign io_out_bits_address = addressReg;
  assign io_out_bits_endAddress = _io_out_bits_endAddress_T_8[63:0];
  assign io_out_bits_data_0 = {words_0_hi,words_0_lo};
  assign io_out_bits_data_1 = {words_1_hi,words_1_lo};
  assign io_out_bits_data_2 = {words_2_hi,words_2_lo};
  assign io_out_bits_data_3 = {words_3_hi,words_3_lo};
  assign io_out_bits_data_4 = {words_4_hi,words_4_lo};
  assign io_out_bits_data_5 = {words_5_hi,words_5_lo};
  assign io_out_bits_data_6 = {words_6_hi,words_6_lo};
  assign io_out_bits_data_7 = {words_7_hi,words_7_lo};
  assign io_out_bits_data_8 = {words_8_hi,words_8_lo};
  assign io_out_bits_data_9 = {words_9_hi,words_9_lo};
  assign io_out_bits_data_10 = {words_10_hi,words_10_lo};
  assign io_out_bits_data_11 = {words_11_hi,words_11_lo};
  assign io_out_bits_data_12 = {words_12_hi,words_12_lo};
  assign io_out_bits_data_13 = {words_13_hi,words_13_lo};
  assign io_out_bits_data_14 = {words_14_hi,words_14_lo};
  assign io_out_bits_data_15 = {words_15_hi,words_15_lo};
  assign io_out_bits_data_16 = {words_16_hi,words_16_lo};
  assign io_out_bits_data_17 = {words_17_hi,words_17_lo};
  assign io_out_bits_data_18 = {words_18_hi,words_18_lo};
  assign io_out_bits_data_19 = {words_19_hi,words_19_lo};
  assign io_out_bits_data_20 = {words_20_hi,words_20_lo};
  assign io_out_bits_data_21 = {words_21_hi,words_21_lo};
  assign io_out_bits_data_22 = {words_22_hi,words_22_lo};
  assign io_out_bits_data_23 = {words_23_hi,words_23_lo};
  assign io_out_bits_data_24 = {words_24_hi,words_24_lo};
  assign io_out_bits_data_25 = {words_25_hi,words_25_lo};
  assign io_out_bits_data_26 = {words_26_hi,words_26_lo};
  assign io_out_bits_data_27 = {words_27_hi,words_27_lo};
  assign io_out_bits_data_28 = {words_28_hi,words_28_lo};
  assign io_out_bits_data_29 = {words_29_hi,words_29_lo};
  assign io_out_bits_data_30 = {words_30_hi,words_30_lo};
  assign io_out_bits_data_31 = {words_31_hi,words_31_lo};
  assign io_out_bits_keepWords = _io_out_bits_endAddress_T_4 == 6'h0 ? 32'h0 : io_out_bits_keepWords_wide;
  assign io_busy = validReg;
  always @(posedge clock) begin
    if (reset) begin
      validReg <= 1'h0;
    end else if (io_clear) begin
      validReg <= 1'h0;
    end else if (canLoad) begin
      validReg <= io_in_valid;
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          addressReg <= io_in_bits_address;
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          rateReg <= io_in_bits_rate;
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_0 <= _magnitudesReg_0_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_1 <= _magnitudesReg_1_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_2 <= _magnitudesReg_2_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_3 <= _magnitudesReg_3_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_4 <= _magnitudesReg_4_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_5 <= _magnitudesReg_5_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_6 <= _magnitudesReg_6_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_7 <= _magnitudesReg_7_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_8 <= _magnitudesReg_8_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_9 <= _magnitudesReg_9_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_10 <= _magnitudesReg_10_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_11 <= _magnitudesReg_11_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_12 <= _magnitudesReg_12_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_13 <= _magnitudesReg_13_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_14 <= _magnitudesReg_14_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_15 <= _magnitudesReg_15_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_16 <= _magnitudesReg_16_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_17 <= _magnitudesReg_17_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_18 <= _magnitudesReg_18_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_19 <= _magnitudesReg_19_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_20 <= _magnitudesReg_20_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_21 <= _magnitudesReg_21_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_22 <= _magnitudesReg_22_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_23 <= _magnitudesReg_23_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_24 <= _magnitudesReg_24_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_25 <= _magnitudesReg_25_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_26 <= _magnitudesReg_26_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_27 <= _magnitudesReg_27_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_28 <= _magnitudesReg_28_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_29 <= _magnitudesReg_29_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_30 <= _magnitudesReg_30_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          magnitudesReg_31 <= _magnitudesReg_31_T_7[30:0];
        end
      end
    end
    if (!(io_clear)) begin
      if (canLoad) begin
        if (io_in_valid) begin
          signsReg <= _signsReg_T_32;
        end
      end
    end
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (validReg & ~reset & ~(rateReg != 5'h0)) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ packer cannot emit an empty record\n    at FlowSZRecordPacker.scala:55 assert(rateReg =/= 0.U, \"FlowSZ packer cannot emit an empty record\")\n"
            );
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (validReg & ~reset & ~(rateReg != 5'h0)) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
  end
// Register and memory initialization
`ifdef RANDOMIZE_GARBAGE_ASSIGN
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_INVALID_ASSIGN
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_REG_INIT
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_MEM_INIT
`define RANDOMIZE
`endif
`ifndef RANDOM
`define RANDOM $random
`endif
`ifdef RANDOMIZE_MEM_INIT
  integer initvar;
`endif
`ifndef SYNTHESIS
`ifdef FIRRTL_BEFORE_INITIAL
`FIRRTL_BEFORE_INITIAL
`endif
initial begin
  `ifdef RANDOMIZE
    `ifdef INIT_RANDOM
      `INIT_RANDOM
    `endif
    `ifndef VERILATOR
      `ifdef RANDOMIZE_DELAY
        #`RANDOMIZE_DELAY begin end
      `else
        #0.002 begin end
      `endif
    `endif
`ifdef RANDOMIZE_REG_INIT
  _RAND_0 = {1{`RANDOM}};
  validReg = _RAND_0[0:0];
  _RAND_1 = {2{`RANDOM}};
  addressReg = _RAND_1[63:0];
  _RAND_2 = {1{`RANDOM}};
  rateReg = _RAND_2[4:0];
  _RAND_3 = {1{`RANDOM}};
  magnitudesReg_0 = _RAND_3[30:0];
  _RAND_4 = {1{`RANDOM}};
  magnitudesReg_1 = _RAND_4[30:0];
  _RAND_5 = {1{`RANDOM}};
  magnitudesReg_2 = _RAND_5[30:0];
  _RAND_6 = {1{`RANDOM}};
  magnitudesReg_3 = _RAND_6[30:0];
  _RAND_7 = {1{`RANDOM}};
  magnitudesReg_4 = _RAND_7[30:0];
  _RAND_8 = {1{`RANDOM}};
  magnitudesReg_5 = _RAND_8[30:0];
  _RAND_9 = {1{`RANDOM}};
  magnitudesReg_6 = _RAND_9[30:0];
  _RAND_10 = {1{`RANDOM}};
  magnitudesReg_7 = _RAND_10[30:0];
  _RAND_11 = {1{`RANDOM}};
  magnitudesReg_8 = _RAND_11[30:0];
  _RAND_12 = {1{`RANDOM}};
  magnitudesReg_9 = _RAND_12[30:0];
  _RAND_13 = {1{`RANDOM}};
  magnitudesReg_10 = _RAND_13[30:0];
  _RAND_14 = {1{`RANDOM}};
  magnitudesReg_11 = _RAND_14[30:0];
  _RAND_15 = {1{`RANDOM}};
  magnitudesReg_12 = _RAND_15[30:0];
  _RAND_16 = {1{`RANDOM}};
  magnitudesReg_13 = _RAND_16[30:0];
  _RAND_17 = {1{`RANDOM}};
  magnitudesReg_14 = _RAND_17[30:0];
  _RAND_18 = {1{`RANDOM}};
  magnitudesReg_15 = _RAND_18[30:0];
  _RAND_19 = {1{`RANDOM}};
  magnitudesReg_16 = _RAND_19[30:0];
  _RAND_20 = {1{`RANDOM}};
  magnitudesReg_17 = _RAND_20[30:0];
  _RAND_21 = {1{`RANDOM}};
  magnitudesReg_18 = _RAND_21[30:0];
  _RAND_22 = {1{`RANDOM}};
  magnitudesReg_19 = _RAND_22[30:0];
  _RAND_23 = {1{`RANDOM}};
  magnitudesReg_20 = _RAND_23[30:0];
  _RAND_24 = {1{`RANDOM}};
  magnitudesReg_21 = _RAND_24[30:0];
  _RAND_25 = {1{`RANDOM}};
  magnitudesReg_22 = _RAND_25[30:0];
  _RAND_26 = {1{`RANDOM}};
  magnitudesReg_23 = _RAND_26[30:0];
  _RAND_27 = {1{`RANDOM}};
  magnitudesReg_24 = _RAND_27[30:0];
  _RAND_28 = {1{`RANDOM}};
  magnitudesReg_25 = _RAND_28[30:0];
  _RAND_29 = {1{`RANDOM}};
  magnitudesReg_26 = _RAND_29[30:0];
  _RAND_30 = {1{`RANDOM}};
  magnitudesReg_27 = _RAND_30[30:0];
  _RAND_31 = {1{`RANDOM}};
  magnitudesReg_28 = _RAND_31[30:0];
  _RAND_32 = {1{`RANDOM}};
  magnitudesReg_29 = _RAND_32[30:0];
  _RAND_33 = {1{`RANDOM}};
  magnitudesReg_30 = _RAND_33[30:0];
  _RAND_34 = {1{`RANDOM}};
  magnitudesReg_31 = _RAND_34[30:0];
  _RAND_35 = {1{`RANDOM}};
  signsReg = _RAND_35[31:0];
`endif // RANDOMIZE_REG_INIT
  `endif // RANDOMIZE
end // initial
`ifdef FIRRTL_AFTER_INITIAL
`FIRRTL_AFTER_INITIAL
`endif
`endif // SYNTHESIS
endmodule
module FlowSZAddressWriter(
  input           clock,
  input           reset,
  input           io_clear,
  input           io_halt,
  output          io_start_ready,
  input           io_start_valid,
  input  [31:0]   io_start_bits_n,
  input  [31:0]   io_start_bits_ebBits,
  input  [24:0]   io_start_bits_numTiles,
  input  [63:0]   io_start_bits_outputCapacityBytes,
  output          io_chunk_ready,
  input           io_chunk_valid,
  input  [63:0]   io_chunk_bits_address,
  input  [63:0]   io_chunk_bits_endAddress,
  input  [31:0]   io_chunk_bits_data_0,
  input  [31:0]   io_chunk_bits_data_1,
  input  [31:0]   io_chunk_bits_data_2,
  input  [31:0]   io_chunk_bits_data_3,
  input  [31:0]   io_chunk_bits_data_4,
  input  [31:0]   io_chunk_bits_data_5,
  input  [31:0]   io_chunk_bits_data_6,
  input  [31:0]   io_chunk_bits_data_7,
  input  [31:0]   io_chunk_bits_data_8,
  input  [31:0]   io_chunk_bits_data_9,
  input  [31:0]   io_chunk_bits_data_10,
  input  [31:0]   io_chunk_bits_data_11,
  input  [31:0]   io_chunk_bits_data_12,
  input  [31:0]   io_chunk_bits_data_13,
  input  [31:0]   io_chunk_bits_data_14,
  input  [31:0]   io_chunk_bits_data_15,
  input  [31:0]   io_chunk_bits_data_16,
  input  [31:0]   io_chunk_bits_data_17,
  input  [31:0]   io_chunk_bits_data_18,
  input  [31:0]   io_chunk_bits_data_19,
  input  [31:0]   io_chunk_bits_data_20,
  input  [31:0]   io_chunk_bits_data_21,
  input  [31:0]   io_chunk_bits_data_22,
  input  [31:0]   io_chunk_bits_data_23,
  input  [31:0]   io_chunk_bits_data_24,
  input  [31:0]   io_chunk_bits_data_25,
  input  [31:0]   io_chunk_bits_data_26,
  input  [31:0]   io_chunk_bits_data_27,
  input  [31:0]   io_chunk_bits_data_28,
  input  [31:0]   io_chunk_bits_data_29,
  input  [31:0]   io_chunk_bits_data_30,
  input  [31:0]   io_chunk_bits_data_31,
  input  [31:0]   io_chunk_bits_keepWords,
  input           io_finish_valid,
  input  [63:0]   io_finish_bits,
  input           io_write_ready,
  output          io_write_valid,
  output [63:0]   io_write_bits_address,
  output [1023:0] io_write_bits_data,
  output [127:0]  io_write_bits_keep,
  output          io_done_valid,
  output [63:0]   io_done_bits,
  output          io_error_valid,
  output          io_busy
);
`ifdef RANDOMIZE_REG_INIT
  reg [31:0] _RAND_0;
  reg [31:0] _RAND_1;
  reg [31:0] _RAND_2;
  reg [31:0] _RAND_3;
  reg [63:0] _RAND_4;
  reg [63:0] _RAND_5;
  reg [63:0] _RAND_6;
  reg [31:0] _RAND_7;
  reg [31:0] _RAND_8;
  reg [31:0] _RAND_9;
  reg [31:0] _RAND_10;
  reg [31:0] _RAND_11;
  reg [31:0] _RAND_12;
  reg [31:0] _RAND_13;
  reg [31:0] _RAND_14;
  reg [31:0] _RAND_15;
  reg [31:0] _RAND_16;
  reg [31:0] _RAND_17;
  reg [31:0] _RAND_18;
  reg [31:0] _RAND_19;
  reg [31:0] _RAND_20;
  reg [31:0] _RAND_21;
  reg [31:0] _RAND_22;
  reg [31:0] _RAND_23;
  reg [31:0] _RAND_24;
  reg [31:0] _RAND_25;
  reg [31:0] _RAND_26;
  reg [31:0] _RAND_27;
  reg [31:0] _RAND_28;
  reg [31:0] _RAND_29;
  reg [31:0] _RAND_30;
  reg [31:0] _RAND_31;
  reg [31:0] _RAND_32;
  reg [31:0] _RAND_33;
  reg [31:0] _RAND_34;
  reg [31:0] _RAND_35;
  reg [31:0] _RAND_36;
  reg [31:0] _RAND_37;
  reg [31:0] _RAND_38;
  reg [31:0] _RAND_39;
  reg [31:0] _RAND_40;
  reg [31:0] _RAND_41;
`endif // RANDOMIZE_REG_INIT
  reg [2:0] state;
  reg [31:0] startReg_n;
  reg [31:0] startReg_ebBits;
  reg [24:0] startReg_numTiles;
  reg [63:0] startReg_outputCapacityBytes;
  reg [63:0] doneBytes;
  reg [63:0] pendingChunk_address;
  reg [31:0] pendingChunk_data_0;
  reg [31:0] pendingChunk_data_1;
  reg [31:0] pendingChunk_data_2;
  reg [31:0] pendingChunk_data_3;
  reg [31:0] pendingChunk_data_4;
  reg [31:0] pendingChunk_data_5;
  reg [31:0] pendingChunk_data_6;
  reg [31:0] pendingChunk_data_7;
  reg [31:0] pendingChunk_data_8;
  reg [31:0] pendingChunk_data_9;
  reg [31:0] pendingChunk_data_10;
  reg [31:0] pendingChunk_data_11;
  reg [31:0] pendingChunk_data_12;
  reg [31:0] pendingChunk_data_13;
  reg [31:0] pendingChunk_data_14;
  reg [31:0] pendingChunk_data_15;
  reg [31:0] pendingChunk_data_16;
  reg [31:0] pendingChunk_data_17;
  reg [31:0] pendingChunk_data_18;
  reg [31:0] pendingChunk_data_19;
  reg [31:0] pendingChunk_data_20;
  reg [31:0] pendingChunk_data_21;
  reg [31:0] pendingChunk_data_22;
  reg [31:0] pendingChunk_data_23;
  reg [31:0] pendingChunk_data_24;
  reg [31:0] pendingChunk_data_25;
  reg [31:0] pendingChunk_data_26;
  reg [31:0] pendingChunk_data_27;
  reg [31:0] pendingChunk_data_28;
  reg [31:0] pendingChunk_data_29;
  reg [31:0] pendingChunk_data_30;
  reg [31:0] pendingChunk_data_31;
  reg [31:0] pendingChunk_keepWords;
  reg  pendingValid;
  reg  pendingFits;
  wire  headerFits = 64'h18 <= startReg_outputCapacityBytes;
  wire  _pendingFire_T = state == 3'h2;
  wire  _pendingFire_T_1 = state == 3'h2 & pendingValid;
  wire  _pendingFire_T_2 = state == 3'h2 & pendingValid & pendingFits;
  wire  _pendingFire_T_4 = ~io_halt;
  wire  pendingFire = _pendingFire_T_2 & io_write_ready & ~io_halt;
  wire  _io_chunk_ready_T_3 = ~pendingValid;
  wire  _io_chunk_ready_T_4 = ~pendingValid | pendingFire;
  wire  _io_write_valid_T = state == 3'h1;
  wire  _io_write_valid_T_6 = _pendingFire_T_2 & _pendingFire_T_4;
  wire [31:0] globalWords_4 = {{7'd0}, startReg_numTiles};
  wire [1023:0] _io_write_bits_data_T_1 = {512'h0,256'h0,64'h0,32'h19,globalWords_4,startReg_ebBits,startReg_n,64'h5080102325a5346
    };
  wire [255:0] io_write_bits_data_lo_lo_1 = {pendingChunk_data_7,pendingChunk_data_6,pendingChunk_data_5,
    pendingChunk_data_4,pendingChunk_data_3,pendingChunk_data_2,pendingChunk_data_1,pendingChunk_data_0};
  wire [511:0] io_write_bits_data_lo_1 = {pendingChunk_data_15,pendingChunk_data_14,pendingChunk_data_13,
    pendingChunk_data_12,pendingChunk_data_11,pendingChunk_data_10,pendingChunk_data_9,pendingChunk_data_8,
    io_write_bits_data_lo_lo_1};
  wire [255:0] io_write_bits_data_hi_lo_1 = {pendingChunk_data_23,pendingChunk_data_22,pendingChunk_data_21,
    pendingChunk_data_20,pendingChunk_data_19,pendingChunk_data_18,pendingChunk_data_17,pendingChunk_data_16};
  wire [1023:0] _io_write_bits_data_T_2 = {pendingChunk_data_31,pendingChunk_data_30,pendingChunk_data_29,
    pendingChunk_data_28,pendingChunk_data_27,pendingChunk_data_26,pendingChunk_data_25,pendingChunk_data_24,
    io_write_bits_data_hi_lo_1,io_write_bits_data_lo_1};
  wire [7:0] io_write_bits_keep_lo_lo_lo_lo_1 = {pendingChunk_keepWords[1],pendingChunk_keepWords[1],
    pendingChunk_keepWords[1],pendingChunk_keepWords[1],pendingChunk_keepWords[0],pendingChunk_keepWords[0],
    pendingChunk_keepWords[0],pendingChunk_keepWords[0]};
  wire [15:0] io_write_bits_keep_lo_lo_lo_1 = {pendingChunk_keepWords[3],pendingChunk_keepWords[3],
    pendingChunk_keepWords[3],pendingChunk_keepWords[3],pendingChunk_keepWords[2],pendingChunk_keepWords[2],
    pendingChunk_keepWords[2],pendingChunk_keepWords[2],io_write_bits_keep_lo_lo_lo_lo_1};
  wire [7:0] io_write_bits_keep_lo_lo_hi_lo_1 = {pendingChunk_keepWords[5],pendingChunk_keepWords[5],
    pendingChunk_keepWords[5],pendingChunk_keepWords[5],pendingChunk_keepWords[4],pendingChunk_keepWords[4],
    pendingChunk_keepWords[4],pendingChunk_keepWords[4]};
  wire [31:0] io_write_bits_keep_lo_lo_1 = {pendingChunk_keepWords[7],pendingChunk_keepWords[7],pendingChunk_keepWords[7
    ],pendingChunk_keepWords[7],pendingChunk_keepWords[6],pendingChunk_keepWords[6],pendingChunk_keepWords[6],
    pendingChunk_keepWords[6],io_write_bits_keep_lo_lo_hi_lo_1,io_write_bits_keep_lo_lo_lo_1};
  wire [7:0] io_write_bits_keep_lo_hi_lo_lo_1 = {pendingChunk_keepWords[9],pendingChunk_keepWords[9],
    pendingChunk_keepWords[9],pendingChunk_keepWords[9],pendingChunk_keepWords[8],pendingChunk_keepWords[8],
    pendingChunk_keepWords[8],pendingChunk_keepWords[8]};
  wire [15:0] io_write_bits_keep_lo_hi_lo_1 = {pendingChunk_keepWords[11],pendingChunk_keepWords[11],
    pendingChunk_keepWords[11],pendingChunk_keepWords[11],pendingChunk_keepWords[10],pendingChunk_keepWords[10],
    pendingChunk_keepWords[10],pendingChunk_keepWords[10],io_write_bits_keep_lo_hi_lo_lo_1};
  wire [7:0] io_write_bits_keep_lo_hi_hi_lo_1 = {pendingChunk_keepWords[13],pendingChunk_keepWords[13],
    pendingChunk_keepWords[13],pendingChunk_keepWords[13],pendingChunk_keepWords[12],pendingChunk_keepWords[12],
    pendingChunk_keepWords[12],pendingChunk_keepWords[12]};
  wire [31:0] io_write_bits_keep_lo_hi_1 = {pendingChunk_keepWords[15],pendingChunk_keepWords[15],pendingChunk_keepWords
    [15],pendingChunk_keepWords[15],pendingChunk_keepWords[14],pendingChunk_keepWords[14],pendingChunk_keepWords[14],
    pendingChunk_keepWords[14],io_write_bits_keep_lo_hi_hi_lo_1,io_write_bits_keep_lo_hi_lo_1};
  wire [7:0] io_write_bits_keep_hi_lo_lo_lo_1 = {pendingChunk_keepWords[17],pendingChunk_keepWords[17],
    pendingChunk_keepWords[17],pendingChunk_keepWords[17],pendingChunk_keepWords[16],pendingChunk_keepWords[16],
    pendingChunk_keepWords[16],pendingChunk_keepWords[16]};
  wire [15:0] io_write_bits_keep_hi_lo_lo_1 = {pendingChunk_keepWords[19],pendingChunk_keepWords[19],
    pendingChunk_keepWords[19],pendingChunk_keepWords[19],pendingChunk_keepWords[18],pendingChunk_keepWords[18],
    pendingChunk_keepWords[18],pendingChunk_keepWords[18],io_write_bits_keep_hi_lo_lo_lo_1};
  wire [7:0] io_write_bits_keep_hi_lo_hi_lo_1 = {pendingChunk_keepWords[21],pendingChunk_keepWords[21],
    pendingChunk_keepWords[21],pendingChunk_keepWords[21],pendingChunk_keepWords[20],pendingChunk_keepWords[20],
    pendingChunk_keepWords[20],pendingChunk_keepWords[20]};
  wire [31:0] io_write_bits_keep_hi_lo_1 = {pendingChunk_keepWords[23],pendingChunk_keepWords[23],pendingChunk_keepWords
    [23],pendingChunk_keepWords[23],pendingChunk_keepWords[22],pendingChunk_keepWords[22],pendingChunk_keepWords[22],
    pendingChunk_keepWords[22],io_write_bits_keep_hi_lo_hi_lo_1,io_write_bits_keep_hi_lo_lo_1};
  wire [7:0] io_write_bits_keep_hi_hi_lo_lo_1 = {pendingChunk_keepWords[25],pendingChunk_keepWords[25],
    pendingChunk_keepWords[25],pendingChunk_keepWords[25],pendingChunk_keepWords[24],pendingChunk_keepWords[24],
    pendingChunk_keepWords[24],pendingChunk_keepWords[24]};
  wire [15:0] io_write_bits_keep_hi_hi_lo_1 = {pendingChunk_keepWords[27],pendingChunk_keepWords[27],
    pendingChunk_keepWords[27],pendingChunk_keepWords[27],pendingChunk_keepWords[26],pendingChunk_keepWords[26],
    pendingChunk_keepWords[26],pendingChunk_keepWords[26],io_write_bits_keep_hi_hi_lo_lo_1};
  wire [7:0] io_write_bits_keep_hi_hi_hi_lo_1 = {pendingChunk_keepWords[29],pendingChunk_keepWords[29],
    pendingChunk_keepWords[29],pendingChunk_keepWords[29],pendingChunk_keepWords[28],pendingChunk_keepWords[28],
    pendingChunk_keepWords[28],pendingChunk_keepWords[28]};
  wire [31:0] io_write_bits_keep_hi_hi_1 = {pendingChunk_keepWords[31],pendingChunk_keepWords[31],pendingChunk_keepWords
    [31],pendingChunk_keepWords[31],pendingChunk_keepWords[30],pendingChunk_keepWords[30],pendingChunk_keepWords[30],
    pendingChunk_keepWords[30],io_write_bits_keep_hi_hi_hi_lo_1,io_write_bits_keep_hi_hi_lo_1};
  wire [127:0] _io_write_bits_keep_T_130 = {io_write_bits_keep_hi_hi_1,io_write_bits_keep_hi_lo_1,
    io_write_bits_keep_lo_hi_1,io_write_bits_keep_lo_lo_1};
  wire [31:0] _T_7 = pendingChunk_keepWords + 32'h1;
  wire [31:0] _T_8 = pendingChunk_keepWords & _T_7;
  wire  _T_9 = _T_8 == 32'h0;
  wire  _T_13 = io_chunk_ready & io_chunk_valid;
  wire  _GEN_0 = pendingFire ? 1'h0 : pendingValid;
  wire  _GEN_36 = _T_13 ? io_chunk_bits_endAddress <= startReg_outputCapacityBytes : pendingFits;
  wire  _GEN_37 = _T_13 | _GEN_0;
  wire  _T_17 = io_start_ready & io_start_valid;
  wire  _T_22 = io_write_ready & io_write_valid;
  wire [2:0] _GEN_46 = _T_22 ? 3'h2 : state;
  wire [2:0] _GEN_47 = ~headerFits ? 3'h4 : _GEN_46;
  wire [63:0] _GEN_48 = io_finish_valid & _io_chunk_ready_T_3 ? io_finish_bits : doneBytes;
  wire [2:0] _GEN_49 = io_finish_valid & _io_chunk_ready_T_3 ? 3'h3 : state;
  wire [2:0] _GEN_50 = pendingValid & ~pendingFits ? 3'h4 : _GEN_49;
  wire [63:0] _GEN_51 = pendingValid & ~pendingFits ? doneBytes : _GEN_48;
  wire [2:0] _GEN_52 = 3'h2 == state ? _GEN_50 : state;
  wire [63:0] _GEN_53 = 3'h2 == state ? _GEN_51 : doneBytes;
  wire  _GEN_72 = _pendingFire_T_1 & ~reset;
  assign io_start_ready = state == 3'h0;
  assign io_chunk_ready = _pendingFire_T & _pendingFire_T_4 & _io_chunk_ready_T_4;
  assign io_write_valid = state == 3'h1 & headerFits | _io_write_valid_T_6;
  assign io_write_bits_address = _io_write_valid_T ? 64'h0 : pendingChunk_address;
  assign io_write_bits_data = _io_write_valid_T ? _io_write_bits_data_T_1 : _io_write_bits_data_T_2;
  assign io_write_bits_keep = _io_write_valid_T ? 128'hffffff : _io_write_bits_keep_T_130;
  assign io_done_valid = state == 3'h3;
  assign io_done_bits = doneBytes;
  assign io_error_valid = state == 3'h4;
  assign io_busy = state != 3'h0;
  always @(posedge clock) begin
    if (reset) begin
      state <= 3'h0;
    end else if (io_clear) begin
      state <= 3'h0;
    end else if (3'h0 == state) begin
      if (_T_17) begin
        state <= 3'h1;
      end
    end else if (3'h1 == state) begin
      state <= _GEN_47;
    end else begin
      state <= _GEN_52;
    end
    if (!(io_clear)) begin
      if (3'h0 == state) begin
        if (_T_17) begin
          startReg_n <= io_start_bits_n;
        end
      end
    end
    if (!(io_clear)) begin
      if (3'h0 == state) begin
        if (_T_17) begin
          startReg_ebBits <= io_start_bits_ebBits;
        end
      end
    end
    if (!(io_clear)) begin
      if (3'h0 == state) begin
        if (_T_17) begin
          startReg_numTiles <= io_start_bits_numTiles;
        end
      end
    end
    if (!(io_clear)) begin
      if (3'h0 == state) begin
        if (_T_17) begin
          startReg_outputCapacityBytes <= io_start_bits_outputCapacityBytes;
        end
      end
    end
    if (reset) begin
      doneBytes <= 64'h0;
    end else if (io_clear) begin
      doneBytes <= 64'h0;
    end else if (3'h0 == state) begin
      if (_T_17) begin
        doneBytes <= 64'h0;
      end
    end else if (!(3'h1 == state)) begin
      doneBytes <= _GEN_53;
    end
    if (_T_13) begin
      pendingChunk_address <= io_chunk_bits_address;
    end
    if (_T_13) begin
      pendingChunk_data_0 <= io_chunk_bits_data_0;
    end
    if (_T_13) begin
      pendingChunk_data_1 <= io_chunk_bits_data_1;
    end
    if (_T_13) begin
      pendingChunk_data_2 <= io_chunk_bits_data_2;
    end
    if (_T_13) begin
      pendingChunk_data_3 <= io_chunk_bits_data_3;
    end
    if (_T_13) begin
      pendingChunk_data_4 <= io_chunk_bits_data_4;
    end
    if (_T_13) begin
      pendingChunk_data_5 <= io_chunk_bits_data_5;
    end
    if (_T_13) begin
      pendingChunk_data_6 <= io_chunk_bits_data_6;
    end
    if (_T_13) begin
      pendingChunk_data_7 <= io_chunk_bits_data_7;
    end
    if (_T_13) begin
      pendingChunk_data_8 <= io_chunk_bits_data_8;
    end
    if (_T_13) begin
      pendingChunk_data_9 <= io_chunk_bits_data_9;
    end
    if (_T_13) begin
      pendingChunk_data_10 <= io_chunk_bits_data_10;
    end
    if (_T_13) begin
      pendingChunk_data_11 <= io_chunk_bits_data_11;
    end
    if (_T_13) begin
      pendingChunk_data_12 <= io_chunk_bits_data_12;
    end
    if (_T_13) begin
      pendingChunk_data_13 <= io_chunk_bits_data_13;
    end
    if (_T_13) begin
      pendingChunk_data_14 <= io_chunk_bits_data_14;
    end
    if (_T_13) begin
      pendingChunk_data_15 <= io_chunk_bits_data_15;
    end
    if (_T_13) begin
      pendingChunk_data_16 <= io_chunk_bits_data_16;
    end
    if (_T_13) begin
      pendingChunk_data_17 <= io_chunk_bits_data_17;
    end
    if (_T_13) begin
      pendingChunk_data_18 <= io_chunk_bits_data_18;
    end
    if (_T_13) begin
      pendingChunk_data_19 <= io_chunk_bits_data_19;
    end
    if (_T_13) begin
      pendingChunk_data_20 <= io_chunk_bits_data_20;
    end
    if (_T_13) begin
      pendingChunk_data_21 <= io_chunk_bits_data_21;
    end
    if (_T_13) begin
      pendingChunk_data_22 <= io_chunk_bits_data_22;
    end
    if (_T_13) begin
      pendingChunk_data_23 <= io_chunk_bits_data_23;
    end
    if (_T_13) begin
      pendingChunk_data_24 <= io_chunk_bits_data_24;
    end
    if (_T_13) begin
      pendingChunk_data_25 <= io_chunk_bits_data_25;
    end
    if (_T_13) begin
      pendingChunk_data_26 <= io_chunk_bits_data_26;
    end
    if (_T_13) begin
      pendingChunk_data_27 <= io_chunk_bits_data_27;
    end
    if (_T_13) begin
      pendingChunk_data_28 <= io_chunk_bits_data_28;
    end
    if (_T_13) begin
      pendingChunk_data_29 <= io_chunk_bits_data_29;
    end
    if (_T_13) begin
      pendingChunk_data_30 <= io_chunk_bits_data_30;
    end
    if (_T_13) begin
      pendingChunk_data_31 <= io_chunk_bits_data_31;
    end
    if (_T_13) begin
      pendingChunk_keepWords <= io_chunk_bits_keepWords;
    end
    if (reset) begin
      pendingValid <= 1'h0;
    end else if (io_clear) begin
      pendingValid <= 1'h0;
    end else if (3'h0 == state) begin
      if (_T_17) begin
        pendingValid <= 1'h0;
      end else begin
        pendingValid <= _GEN_37;
      end
    end else begin
      pendingValid <= _GEN_37;
    end
    if (reset) begin
      pendingFits <= 1'h0;
    end else if (io_clear) begin
      pendingFits <= 1'h0;
    end else if (3'h0 == state) begin
      if (_T_17) begin
        pendingFits <= 1'h0;
      end else begin
        pendingFits <= _GEN_36;
      end
    end else begin
      pendingFits <= _GEN_36;
    end
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (_pendingFire_T_1 & ~reset & ~(|pendingChunk_keepWords)) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ writer chunk cannot be empty\n    at FlowSZAddressWriter.scala:95 assert(pendingChunk.keepWords.orR, \"FlowSZ writer chunk cannot be empty\")\n"
            );
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (_pendingFire_T_1 & ~reset & ~(|pendingChunk_keepWords)) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef PRINTF_COND
      if (`PRINTF_COND) begin
    `endif
        if (_GEN_72 & ~_T_9) begin
          $fwrite(32'h80000002,
            "Assertion failed: FlowSZ writer keep must be a low-prefix mask\n    at FlowSZAddressWriter.scala:96 assert(\n"
            );
        end
    `ifdef PRINTF_COND
      end
    `endif
    `endif // SYNTHESIS
    `ifndef SYNTHESIS
    `ifdef STOP_COND
      if (`STOP_COND) begin
    `endif
        if (_GEN_72 & ~_T_9) begin
          $fatal;
        end
    `ifdef STOP_COND
      end
    `endif
    `endif // SYNTHESIS
  end
// Register and memory initialization
`ifdef RANDOMIZE_GARBAGE_ASSIGN
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_INVALID_ASSIGN
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_REG_INIT
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_MEM_INIT
`define RANDOMIZE
`endif
`ifndef RANDOM
`define RANDOM $random
`endif
`ifdef RANDOMIZE_MEM_INIT
  integer initvar;
`endif
`ifndef SYNTHESIS
`ifdef FIRRTL_BEFORE_INITIAL
`FIRRTL_BEFORE_INITIAL
`endif
initial begin
  `ifdef RANDOMIZE
    `ifdef INIT_RANDOM
      `INIT_RANDOM
    `endif
    `ifndef VERILATOR
      `ifdef RANDOMIZE_DELAY
        #`RANDOMIZE_DELAY begin end
      `else
        #0.002 begin end
      `endif
    `endif
`ifdef RANDOMIZE_REG_INIT
  _RAND_0 = {1{`RANDOM}};
  state = _RAND_0[2:0];
  _RAND_1 = {1{`RANDOM}};
  startReg_n = _RAND_1[31:0];
  _RAND_2 = {1{`RANDOM}};
  startReg_ebBits = _RAND_2[31:0];
  _RAND_3 = {1{`RANDOM}};
  startReg_numTiles = _RAND_3[24:0];
  _RAND_4 = {2{`RANDOM}};
  startReg_outputCapacityBytes = _RAND_4[63:0];
  _RAND_5 = {2{`RANDOM}};
  doneBytes = _RAND_5[63:0];
  _RAND_6 = {2{`RANDOM}};
  pendingChunk_address = _RAND_6[63:0];
  _RAND_7 = {1{`RANDOM}};
  pendingChunk_data_0 = _RAND_7[31:0];
  _RAND_8 = {1{`RANDOM}};
  pendingChunk_data_1 = _RAND_8[31:0];
  _RAND_9 = {1{`RANDOM}};
  pendingChunk_data_2 = _RAND_9[31:0];
  _RAND_10 = {1{`RANDOM}};
  pendingChunk_data_3 = _RAND_10[31:0];
  _RAND_11 = {1{`RANDOM}};
  pendingChunk_data_4 = _RAND_11[31:0];
  _RAND_12 = {1{`RANDOM}};
  pendingChunk_data_5 = _RAND_12[31:0];
  _RAND_13 = {1{`RANDOM}};
  pendingChunk_data_6 = _RAND_13[31:0];
  _RAND_14 = {1{`RANDOM}};
  pendingChunk_data_7 = _RAND_14[31:0];
  _RAND_15 = {1{`RANDOM}};
  pendingChunk_data_8 = _RAND_15[31:0];
  _RAND_16 = {1{`RANDOM}};
  pendingChunk_data_9 = _RAND_16[31:0];
  _RAND_17 = {1{`RANDOM}};
  pendingChunk_data_10 = _RAND_17[31:0];
  _RAND_18 = {1{`RANDOM}};
  pendingChunk_data_11 = _RAND_18[31:0];
  _RAND_19 = {1{`RANDOM}};
  pendingChunk_data_12 = _RAND_19[31:0];
  _RAND_20 = {1{`RANDOM}};
  pendingChunk_data_13 = _RAND_20[31:0];
  _RAND_21 = {1{`RANDOM}};
  pendingChunk_data_14 = _RAND_21[31:0];
  _RAND_22 = {1{`RANDOM}};
  pendingChunk_data_15 = _RAND_22[31:0];
  _RAND_23 = {1{`RANDOM}};
  pendingChunk_data_16 = _RAND_23[31:0];
  _RAND_24 = {1{`RANDOM}};
  pendingChunk_data_17 = _RAND_24[31:0];
  _RAND_25 = {1{`RANDOM}};
  pendingChunk_data_18 = _RAND_25[31:0];
  _RAND_26 = {1{`RANDOM}};
  pendingChunk_data_19 = _RAND_26[31:0];
  _RAND_27 = {1{`RANDOM}};
  pendingChunk_data_20 = _RAND_27[31:0];
  _RAND_28 = {1{`RANDOM}};
  pendingChunk_data_21 = _RAND_28[31:0];
  _RAND_29 = {1{`RANDOM}};
  pendingChunk_data_22 = _RAND_29[31:0];
  _RAND_30 = {1{`RANDOM}};
  pendingChunk_data_23 = _RAND_30[31:0];
  _RAND_31 = {1{`RANDOM}};
  pendingChunk_data_24 = _RAND_31[31:0];
  _RAND_32 = {1{`RANDOM}};
  pendingChunk_data_25 = _RAND_32[31:0];
  _RAND_33 = {1{`RANDOM}};
  pendingChunk_data_26 = _RAND_33[31:0];
  _RAND_34 = {1{`RANDOM}};
  pendingChunk_data_27 = _RAND_34[31:0];
  _RAND_35 = {1{`RANDOM}};
  pendingChunk_data_28 = _RAND_35[31:0];
  _RAND_36 = {1{`RANDOM}};
  pendingChunk_data_29 = _RAND_36[31:0];
  _RAND_37 = {1{`RANDOM}};
  pendingChunk_data_30 = _RAND_37[31:0];
  _RAND_38 = {1{`RANDOM}};
  pendingChunk_data_31 = _RAND_38[31:0];
  _RAND_39 = {1{`RANDOM}};
  pendingChunk_keepWords = _RAND_39[31:0];
  _RAND_40 = {1{`RANDOM}};
  pendingValid = _RAND_40[0:0];
  _RAND_41 = {1{`RANDOM}};
  pendingFits = _RAND_41[0:0];
`endif // RANDOMIZE_REG_INIT
  `endif // RANDOMIZE
end // initial
`ifdef FIRRTL_AFTER_INITIAL
`FIRRTL_AFTER_INITIAL
`endif
`endif // SYNTHESIS
endmodule
module Queue(
  input         clock,
  input         reset,
  output        io_enq_ready,
  input         io_enq_valid,
  input  [31:0] io_enq_bits_values_0,
  input  [31:0] io_enq_bits_values_1,
  input  [31:0] io_enq_bits_values_2,
  input  [31:0] io_enq_bits_values_3,
  input  [31:0] io_enq_bits_values_4,
  input  [31:0] io_enq_bits_values_5,
  input  [31:0] io_enq_bits_values_6,
  input  [31:0] io_enq_bits_values_7,
  input  [31:0] io_enq_bits_values_8,
  input  [31:0] io_enq_bits_values_9,
  input  [31:0] io_enq_bits_values_10,
  input  [31:0] io_enq_bits_values_11,
  input  [31:0] io_enq_bits_values_12,
  input  [31:0] io_enq_bits_values_13,
  input  [31:0] io_enq_bits_values_14,
  input  [31:0] io_enq_bits_values_15,
  input  [15:0] io_enq_bits_realMask,
  input  [3:0]  io_enq_bits_row,
  input  [24:0] io_enq_bits_tile,
  input         io_enq_bits_lastFrameTile,
  input         io_enq_bits_nonFinite,
  input         io_deq_ready,
  output        io_deq_valid,
  output [31:0] io_deq_bits_values_0,
  output [31:0] io_deq_bits_values_1,
  output [31:0] io_deq_bits_values_2,
  output [31:0] io_deq_bits_values_3,
  output [31:0] io_deq_bits_values_4,
  output [31:0] io_deq_bits_values_5,
  output [31:0] io_deq_bits_values_6,
  output [31:0] io_deq_bits_values_7,
  output [31:0] io_deq_bits_values_8,
  output [31:0] io_deq_bits_values_9,
  output [31:0] io_deq_bits_values_10,
  output [31:0] io_deq_bits_values_11,
  output [31:0] io_deq_bits_values_12,
  output [31:0] io_deq_bits_values_13,
  output [31:0] io_deq_bits_values_14,
  output [31:0] io_deq_bits_values_15,
  output [15:0] io_deq_bits_realMask,
  output [3:0]  io_deq_bits_row,
  output [24:0] io_deq_bits_tile,
  output        io_deq_bits_lastFrameTile,
  output        io_deq_bits_nonFinite,
  output [1:0]  io_count
);
`ifdef RANDOMIZE_MEM_INIT
  reg [31:0] _RAND_0;
  reg [31:0] _RAND_1;
  reg [31:0] _RAND_2;
  reg [31:0] _RAND_3;
  reg [31:0] _RAND_4;
  reg [31:0] _RAND_5;
  reg [31:0] _RAND_6;
  reg [31:0] _RAND_7;
  reg [31:0] _RAND_8;
  reg [31:0] _RAND_9;
  reg [31:0] _RAND_10;
  reg [31:0] _RAND_11;
  reg [31:0] _RAND_12;
  reg [31:0] _RAND_13;
  reg [31:0] _RAND_14;
  reg [31:0] _RAND_15;
  reg [31:0] _RAND_16;
  reg [31:0] _RAND_17;
  reg [31:0] _RAND_18;
  reg [31:0] _RAND_19;
  reg [31:0] _RAND_20;
`endif // RANDOMIZE_MEM_INIT
`ifdef RANDOMIZE_REG_INIT
  reg [31:0] _RAND_21;
  reg [31:0] _RAND_22;
  reg [31:0] _RAND_23;
`endif // RANDOMIZE_REG_INIT
  reg [31:0] ram_values_0 [0:1];
  wire  ram_values_0_io_deq_bits_MPORT_en;
  wire  ram_values_0_io_deq_bits_MPORT_addr;
  wire [31:0] ram_values_0_io_deq_bits_MPORT_data;
  wire [31:0] ram_values_0_MPORT_data;
  wire  ram_values_0_MPORT_addr;
  wire  ram_values_0_MPORT_mask;
  wire  ram_values_0_MPORT_en;
  reg [31:0] ram_values_1 [0:1];
  wire  ram_values_1_io_deq_bits_MPORT_en;
  wire  ram_values_1_io_deq_bits_MPORT_addr;
  wire [31:0] ram_values_1_io_deq_bits_MPORT_data;
  wire [31:0] ram_values_1_MPORT_data;
  wire  ram_values_1_MPORT_addr;
  wire  ram_values_1_MPORT_mask;
  wire  ram_values_1_MPORT_en;
  reg [31:0] ram_values_2 [0:1];
  wire  ram_values_2_io_deq_bits_MPORT_en;
  wire  ram_values_2_io_deq_bits_MPORT_addr;
  wire [31:0] ram_values_2_io_deq_bits_MPORT_data;
  wire [31:0] ram_values_2_MPORT_data;
  wire  ram_values_2_MPORT_addr;
  wire  ram_values_2_MPORT_mask;
  wire  ram_values_2_MPORT_en;
  reg [31:0] ram_values_3 [0:1];
  wire  ram_values_3_io_deq_bits_MPORT_en;
  wire  ram_values_3_io_deq_bits_MPORT_addr;
  wire [31:0] ram_values_3_io_deq_bits_MPORT_data;
  wire [31:0] ram_values_3_MPORT_data;
  wire  ram_values_3_MPORT_addr;
  wire  ram_values_3_MPORT_mask;
  wire  ram_values_3_MPORT_en;
  reg [31:0] ram_values_4 [0:1];
  wire  ram_values_4_io_deq_bits_MPORT_en;
  wire  ram_values_4_io_deq_bits_MPORT_addr;
  wire [31:0] ram_values_4_io_deq_bits_MPORT_data;
  wire [31:0] ram_values_4_MPORT_data;
  wire  ram_values_4_MPORT_addr;
  wire  ram_values_4_MPORT_mask;
  wire  ram_values_4_MPORT_en;
  reg [31:0] ram_values_5 [0:1];
  wire  ram_values_5_io_deq_bits_MPORT_en;
  wire  ram_values_5_io_deq_bits_MPORT_addr;
  wire [31:0] ram_values_5_io_deq_bits_MPORT_data;
  wire [31:0] ram_values_5_MPORT_data;
  wire  ram_values_5_MPORT_addr;
  wire  ram_values_5_MPORT_mask;
  wire  ram_values_5_MPORT_en;
  reg [31:0] ram_values_6 [0:1];
  wire  ram_values_6_io_deq_bits_MPORT_en;
  wire  ram_values_6_io_deq_bits_MPORT_addr;
  wire [31:0] ram_values_6_io_deq_bits_MPORT_data;
  wire [31:0] ram_values_6_MPORT_data;
  wire  ram_values_6_MPORT_addr;
  wire  ram_values_6_MPORT_mask;
  wire  ram_values_6_MPORT_en;
  reg [31:0] ram_values_7 [0:1];
  wire  ram_values_7_io_deq_bits_MPORT_en;
  wire  ram_values_7_io_deq_bits_MPORT_addr;
  wire [31:0] ram_values_7_io_deq_bits_MPORT_data;
  wire [31:0] ram_values_7_MPORT_data;
  wire  ram_values_7_MPORT_addr;
  wire  ram_values_7_MPORT_mask;
  wire  ram_values_7_MPORT_en;
  reg [31:0] ram_values_8 [0:1];
  wire  ram_values_8_io_deq_bits_MPORT_en;
  wire  ram_values_8_io_deq_bits_MPORT_addr;
  wire [31:0] ram_values_8_io_deq_bits_MPORT_data;
  wire [31:0] ram_values_8_MPORT_data;
  wire  ram_values_8_MPORT_addr;
  wire  ram_values_8_MPORT_mask;
  wire  ram_values_8_MPORT_en;
  reg [31:0] ram_values_9 [0:1];
  wire  ram_values_9_io_deq_bits_MPORT_en;
  wire  ram_values_9_io_deq_bits_MPORT_addr;
  wire [31:0] ram_values_9_io_deq_bits_MPORT_data;
  wire [31:0] ram_values_9_MPORT_data;
  wire  ram_values_9_MPORT_addr;
  wire  ram_values_9_MPORT_mask;
  wire  ram_values_9_MPORT_en;
  reg [31:0] ram_values_10 [0:1];
  wire  ram_values_10_io_deq_bits_MPORT_en;
  wire  ram_values_10_io_deq_bits_MPORT_addr;
  wire [31:0] ram_values_10_io_deq_bits_MPORT_data;
  wire [31:0] ram_values_10_MPORT_data;
  wire  ram_values_10_MPORT_addr;
  wire  ram_values_10_MPORT_mask;
  wire  ram_values_10_MPORT_en;
  reg [31:0] ram_values_11 [0:1];
  wire  ram_values_11_io_deq_bits_MPORT_en;
  wire  ram_values_11_io_deq_bits_MPORT_addr;
  wire [31:0] ram_values_11_io_deq_bits_MPORT_data;
  wire [31:0] ram_values_11_MPORT_data;
  wire  ram_values_11_MPORT_addr;
  wire  ram_values_11_MPORT_mask;
  wire  ram_values_11_MPORT_en;
  reg [31:0] ram_values_12 [0:1];
  wire  ram_values_12_io_deq_bits_MPORT_en;
  wire  ram_values_12_io_deq_bits_MPORT_addr;
  wire [31:0] ram_values_12_io_deq_bits_MPORT_data;
  wire [31:0] ram_values_12_MPORT_data;
  wire  ram_values_12_MPORT_addr;
  wire  ram_values_12_MPORT_mask;
  wire  ram_values_12_MPORT_en;
  reg [31:0] ram_values_13 [0:1];
  wire  ram_values_13_io_deq_bits_MPORT_en;
  wire  ram_values_13_io_deq_bits_MPORT_addr;
  wire [31:0] ram_values_13_io_deq_bits_MPORT_data;
  wire [31:0] ram_values_13_MPORT_data;
  wire  ram_values_13_MPORT_addr;
  wire  ram_values_13_MPORT_mask;
  wire  ram_values_13_MPORT_en;
  reg [31:0] ram_values_14 [0:1];
  wire  ram_values_14_io_deq_bits_MPORT_en;
  wire  ram_values_14_io_deq_bits_MPORT_addr;
  wire [31:0] ram_values_14_io_deq_bits_MPORT_data;
  wire [31:0] ram_values_14_MPORT_data;
  wire  ram_values_14_MPORT_addr;
  wire  ram_values_14_MPORT_mask;
  wire  ram_values_14_MPORT_en;
  reg [31:0] ram_values_15 [0:1];
  wire  ram_values_15_io_deq_bits_MPORT_en;
  wire  ram_values_15_io_deq_bits_MPORT_addr;
  wire [31:0] ram_values_15_io_deq_bits_MPORT_data;
  wire [31:0] ram_values_15_MPORT_data;
  wire  ram_values_15_MPORT_addr;
  wire  ram_values_15_MPORT_mask;
  wire  ram_values_15_MPORT_en;
  reg [15:0] ram_realMask [0:1];
  wire  ram_realMask_io_deq_bits_MPORT_en;
  wire  ram_realMask_io_deq_bits_MPORT_addr;
  wire [15:0] ram_realMask_io_deq_bits_MPORT_data;
  wire [15:0] ram_realMask_MPORT_data;
  wire  ram_realMask_MPORT_addr;
  wire  ram_realMask_MPORT_mask;
  wire  ram_realMask_MPORT_en;
  reg [3:0] ram_row [0:1];
  wire  ram_row_io_deq_bits_MPORT_en;
  wire  ram_row_io_deq_bits_MPORT_addr;
  wire [3:0] ram_row_io_deq_bits_MPORT_data;
  wire [3:0] ram_row_MPORT_data;
  wire  ram_row_MPORT_addr;
  wire  ram_row_MPORT_mask;
  wire  ram_row_MPORT_en;
  reg [24:0] ram_tile [0:1];
  wire  ram_tile_io_deq_bits_MPORT_en;
  wire  ram_tile_io_deq_bits_MPORT_addr;
  wire [24:0] ram_tile_io_deq_bits_MPORT_data;
  wire [24:0] ram_tile_MPORT_data;
  wire  ram_tile_MPORT_addr;
  wire  ram_tile_MPORT_mask;
  wire  ram_tile_MPORT_en;
  reg  ram_lastFrameTile [0:1];
  wire  ram_lastFrameTile_io_deq_bits_MPORT_en;
  wire  ram_lastFrameTile_io_deq_bits_MPORT_addr;
  wire  ram_lastFrameTile_io_deq_bits_MPORT_data;
  wire  ram_lastFrameTile_MPORT_data;
  wire  ram_lastFrameTile_MPORT_addr;
  wire  ram_lastFrameTile_MPORT_mask;
  wire  ram_lastFrameTile_MPORT_en;
  reg  ram_nonFinite [0:1];
  wire  ram_nonFinite_io_deq_bits_MPORT_en;
  wire  ram_nonFinite_io_deq_bits_MPORT_addr;
  wire  ram_nonFinite_io_deq_bits_MPORT_data;
  wire  ram_nonFinite_MPORT_data;
  wire  ram_nonFinite_MPORT_addr;
  wire  ram_nonFinite_MPORT_mask;
  wire  ram_nonFinite_MPORT_en;
  reg  enq_ptr_value;
  reg  deq_ptr_value;
  reg  maybe_full;
  wire  ptr_match = enq_ptr_value == deq_ptr_value;
  wire  empty = ptr_match & ~maybe_full;
  wire  full = ptr_match & maybe_full;
  wire  do_enq = io_enq_ready & io_enq_valid;
  wire  do_deq = io_deq_ready & io_deq_valid;
  wire  ptr_diff = enq_ptr_value - deq_ptr_value;
  wire [1:0] _io_count_T_1 = maybe_full & ptr_match ? 2'h2 : 2'h0;
  wire [1:0] _GEN_31 = {{1'd0}, ptr_diff};
  assign ram_values_0_io_deq_bits_MPORT_en = 1'h1;
  assign ram_values_0_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_values_0_io_deq_bits_MPORT_data = ram_values_0[ram_values_0_io_deq_bits_MPORT_addr];
  assign ram_values_0_MPORT_data = io_enq_bits_values_0;
  assign ram_values_0_MPORT_addr = enq_ptr_value;
  assign ram_values_0_MPORT_mask = 1'h1;
  assign ram_values_0_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_values_1_io_deq_bits_MPORT_en = 1'h1;
  assign ram_values_1_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_values_1_io_deq_bits_MPORT_data = ram_values_1[ram_values_1_io_deq_bits_MPORT_addr];
  assign ram_values_1_MPORT_data = io_enq_bits_values_1;
  assign ram_values_1_MPORT_addr = enq_ptr_value;
  assign ram_values_1_MPORT_mask = 1'h1;
  assign ram_values_1_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_values_2_io_deq_bits_MPORT_en = 1'h1;
  assign ram_values_2_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_values_2_io_deq_bits_MPORT_data = ram_values_2[ram_values_2_io_deq_bits_MPORT_addr];
  assign ram_values_2_MPORT_data = io_enq_bits_values_2;
  assign ram_values_2_MPORT_addr = enq_ptr_value;
  assign ram_values_2_MPORT_mask = 1'h1;
  assign ram_values_2_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_values_3_io_deq_bits_MPORT_en = 1'h1;
  assign ram_values_3_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_values_3_io_deq_bits_MPORT_data = ram_values_3[ram_values_3_io_deq_bits_MPORT_addr];
  assign ram_values_3_MPORT_data = io_enq_bits_values_3;
  assign ram_values_3_MPORT_addr = enq_ptr_value;
  assign ram_values_3_MPORT_mask = 1'h1;
  assign ram_values_3_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_values_4_io_deq_bits_MPORT_en = 1'h1;
  assign ram_values_4_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_values_4_io_deq_bits_MPORT_data = ram_values_4[ram_values_4_io_deq_bits_MPORT_addr];
  assign ram_values_4_MPORT_data = io_enq_bits_values_4;
  assign ram_values_4_MPORT_addr = enq_ptr_value;
  assign ram_values_4_MPORT_mask = 1'h1;
  assign ram_values_4_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_values_5_io_deq_bits_MPORT_en = 1'h1;
  assign ram_values_5_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_values_5_io_deq_bits_MPORT_data = ram_values_5[ram_values_5_io_deq_bits_MPORT_addr];
  assign ram_values_5_MPORT_data = io_enq_bits_values_5;
  assign ram_values_5_MPORT_addr = enq_ptr_value;
  assign ram_values_5_MPORT_mask = 1'h1;
  assign ram_values_5_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_values_6_io_deq_bits_MPORT_en = 1'h1;
  assign ram_values_6_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_values_6_io_deq_bits_MPORT_data = ram_values_6[ram_values_6_io_deq_bits_MPORT_addr];
  assign ram_values_6_MPORT_data = io_enq_bits_values_6;
  assign ram_values_6_MPORT_addr = enq_ptr_value;
  assign ram_values_6_MPORT_mask = 1'h1;
  assign ram_values_6_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_values_7_io_deq_bits_MPORT_en = 1'h1;
  assign ram_values_7_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_values_7_io_deq_bits_MPORT_data = ram_values_7[ram_values_7_io_deq_bits_MPORT_addr];
  assign ram_values_7_MPORT_data = io_enq_bits_values_7;
  assign ram_values_7_MPORT_addr = enq_ptr_value;
  assign ram_values_7_MPORT_mask = 1'h1;
  assign ram_values_7_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_values_8_io_deq_bits_MPORT_en = 1'h1;
  assign ram_values_8_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_values_8_io_deq_bits_MPORT_data = ram_values_8[ram_values_8_io_deq_bits_MPORT_addr];
  assign ram_values_8_MPORT_data = io_enq_bits_values_8;
  assign ram_values_8_MPORT_addr = enq_ptr_value;
  assign ram_values_8_MPORT_mask = 1'h1;
  assign ram_values_8_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_values_9_io_deq_bits_MPORT_en = 1'h1;
  assign ram_values_9_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_values_9_io_deq_bits_MPORT_data = ram_values_9[ram_values_9_io_deq_bits_MPORT_addr];
  assign ram_values_9_MPORT_data = io_enq_bits_values_9;
  assign ram_values_9_MPORT_addr = enq_ptr_value;
  assign ram_values_9_MPORT_mask = 1'h1;
  assign ram_values_9_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_values_10_io_deq_bits_MPORT_en = 1'h1;
  assign ram_values_10_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_values_10_io_deq_bits_MPORT_data = ram_values_10[ram_values_10_io_deq_bits_MPORT_addr];
  assign ram_values_10_MPORT_data = io_enq_bits_values_10;
  assign ram_values_10_MPORT_addr = enq_ptr_value;
  assign ram_values_10_MPORT_mask = 1'h1;
  assign ram_values_10_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_values_11_io_deq_bits_MPORT_en = 1'h1;
  assign ram_values_11_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_values_11_io_deq_bits_MPORT_data = ram_values_11[ram_values_11_io_deq_bits_MPORT_addr];
  assign ram_values_11_MPORT_data = io_enq_bits_values_11;
  assign ram_values_11_MPORT_addr = enq_ptr_value;
  assign ram_values_11_MPORT_mask = 1'h1;
  assign ram_values_11_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_values_12_io_deq_bits_MPORT_en = 1'h1;
  assign ram_values_12_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_values_12_io_deq_bits_MPORT_data = ram_values_12[ram_values_12_io_deq_bits_MPORT_addr];
  assign ram_values_12_MPORT_data = io_enq_bits_values_12;
  assign ram_values_12_MPORT_addr = enq_ptr_value;
  assign ram_values_12_MPORT_mask = 1'h1;
  assign ram_values_12_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_values_13_io_deq_bits_MPORT_en = 1'h1;
  assign ram_values_13_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_values_13_io_deq_bits_MPORT_data = ram_values_13[ram_values_13_io_deq_bits_MPORT_addr];
  assign ram_values_13_MPORT_data = io_enq_bits_values_13;
  assign ram_values_13_MPORT_addr = enq_ptr_value;
  assign ram_values_13_MPORT_mask = 1'h1;
  assign ram_values_13_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_values_14_io_deq_bits_MPORT_en = 1'h1;
  assign ram_values_14_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_values_14_io_deq_bits_MPORT_data = ram_values_14[ram_values_14_io_deq_bits_MPORT_addr];
  assign ram_values_14_MPORT_data = io_enq_bits_values_14;
  assign ram_values_14_MPORT_addr = enq_ptr_value;
  assign ram_values_14_MPORT_mask = 1'h1;
  assign ram_values_14_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_values_15_io_deq_bits_MPORT_en = 1'h1;
  assign ram_values_15_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_values_15_io_deq_bits_MPORT_data = ram_values_15[ram_values_15_io_deq_bits_MPORT_addr];
  assign ram_values_15_MPORT_data = io_enq_bits_values_15;
  assign ram_values_15_MPORT_addr = enq_ptr_value;
  assign ram_values_15_MPORT_mask = 1'h1;
  assign ram_values_15_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_realMask_io_deq_bits_MPORT_en = 1'h1;
  assign ram_realMask_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_realMask_io_deq_bits_MPORT_data = ram_realMask[ram_realMask_io_deq_bits_MPORT_addr];
  assign ram_realMask_MPORT_data = io_enq_bits_realMask;
  assign ram_realMask_MPORT_addr = enq_ptr_value;
  assign ram_realMask_MPORT_mask = 1'h1;
  assign ram_realMask_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_row_io_deq_bits_MPORT_en = 1'h1;
  assign ram_row_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_row_io_deq_bits_MPORT_data = ram_row[ram_row_io_deq_bits_MPORT_addr];
  assign ram_row_MPORT_data = io_enq_bits_row;
  assign ram_row_MPORT_addr = enq_ptr_value;
  assign ram_row_MPORT_mask = 1'h1;
  assign ram_row_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_tile_io_deq_bits_MPORT_en = 1'h1;
  assign ram_tile_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_tile_io_deq_bits_MPORT_data = ram_tile[ram_tile_io_deq_bits_MPORT_addr];
  assign ram_tile_MPORT_data = io_enq_bits_tile;
  assign ram_tile_MPORT_addr = enq_ptr_value;
  assign ram_tile_MPORT_mask = 1'h1;
  assign ram_tile_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_lastFrameTile_io_deq_bits_MPORT_en = 1'h1;
  assign ram_lastFrameTile_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_lastFrameTile_io_deq_bits_MPORT_data = ram_lastFrameTile[ram_lastFrameTile_io_deq_bits_MPORT_addr];
  assign ram_lastFrameTile_MPORT_data = io_enq_bits_lastFrameTile;
  assign ram_lastFrameTile_MPORT_addr = enq_ptr_value;
  assign ram_lastFrameTile_MPORT_mask = 1'h1;
  assign ram_lastFrameTile_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_nonFinite_io_deq_bits_MPORT_en = 1'h1;
  assign ram_nonFinite_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_nonFinite_io_deq_bits_MPORT_data = ram_nonFinite[ram_nonFinite_io_deq_bits_MPORT_addr];
  assign ram_nonFinite_MPORT_data = io_enq_bits_nonFinite;
  assign ram_nonFinite_MPORT_addr = enq_ptr_value;
  assign ram_nonFinite_MPORT_mask = 1'h1;
  assign ram_nonFinite_MPORT_en = io_enq_ready & io_enq_valid;
  assign io_enq_ready = ~full;
  assign io_deq_valid = ~empty;
  assign io_deq_bits_values_0 = ram_values_0_io_deq_bits_MPORT_data;
  assign io_deq_bits_values_1 = ram_values_1_io_deq_bits_MPORT_data;
  assign io_deq_bits_values_2 = ram_values_2_io_deq_bits_MPORT_data;
  assign io_deq_bits_values_3 = ram_values_3_io_deq_bits_MPORT_data;
  assign io_deq_bits_values_4 = ram_values_4_io_deq_bits_MPORT_data;
  assign io_deq_bits_values_5 = ram_values_5_io_deq_bits_MPORT_data;
  assign io_deq_bits_values_6 = ram_values_6_io_deq_bits_MPORT_data;
  assign io_deq_bits_values_7 = ram_values_7_io_deq_bits_MPORT_data;
  assign io_deq_bits_values_8 = ram_values_8_io_deq_bits_MPORT_data;
  assign io_deq_bits_values_9 = ram_values_9_io_deq_bits_MPORT_data;
  assign io_deq_bits_values_10 = ram_values_10_io_deq_bits_MPORT_data;
  assign io_deq_bits_values_11 = ram_values_11_io_deq_bits_MPORT_data;
  assign io_deq_bits_values_12 = ram_values_12_io_deq_bits_MPORT_data;
  assign io_deq_bits_values_13 = ram_values_13_io_deq_bits_MPORT_data;
  assign io_deq_bits_values_14 = ram_values_14_io_deq_bits_MPORT_data;
  assign io_deq_bits_values_15 = ram_values_15_io_deq_bits_MPORT_data;
  assign io_deq_bits_realMask = ram_realMask_io_deq_bits_MPORT_data;
  assign io_deq_bits_row = ram_row_io_deq_bits_MPORT_data;
  assign io_deq_bits_tile = ram_tile_io_deq_bits_MPORT_data;
  assign io_deq_bits_lastFrameTile = ram_lastFrameTile_io_deq_bits_MPORT_data;
  assign io_deq_bits_nonFinite = ram_nonFinite_io_deq_bits_MPORT_data;
  assign io_count = _io_count_T_1 | _GEN_31;
  always @(posedge clock) begin
    if (ram_values_0_MPORT_en & ram_values_0_MPORT_mask) begin
      ram_values_0[ram_values_0_MPORT_addr] <= ram_values_0_MPORT_data;
    end
    if (ram_values_1_MPORT_en & ram_values_1_MPORT_mask) begin
      ram_values_1[ram_values_1_MPORT_addr] <= ram_values_1_MPORT_data;
    end
    if (ram_values_2_MPORT_en & ram_values_2_MPORT_mask) begin
      ram_values_2[ram_values_2_MPORT_addr] <= ram_values_2_MPORT_data;
    end
    if (ram_values_3_MPORT_en & ram_values_3_MPORT_mask) begin
      ram_values_3[ram_values_3_MPORT_addr] <= ram_values_3_MPORT_data;
    end
    if (ram_values_4_MPORT_en & ram_values_4_MPORT_mask) begin
      ram_values_4[ram_values_4_MPORT_addr] <= ram_values_4_MPORT_data;
    end
    if (ram_values_5_MPORT_en & ram_values_5_MPORT_mask) begin
      ram_values_5[ram_values_5_MPORT_addr] <= ram_values_5_MPORT_data;
    end
    if (ram_values_6_MPORT_en & ram_values_6_MPORT_mask) begin
      ram_values_6[ram_values_6_MPORT_addr] <= ram_values_6_MPORT_data;
    end
    if (ram_values_7_MPORT_en & ram_values_7_MPORT_mask) begin
      ram_values_7[ram_values_7_MPORT_addr] <= ram_values_7_MPORT_data;
    end
    if (ram_values_8_MPORT_en & ram_values_8_MPORT_mask) begin
      ram_values_8[ram_values_8_MPORT_addr] <= ram_values_8_MPORT_data;
    end
    if (ram_values_9_MPORT_en & ram_values_9_MPORT_mask) begin
      ram_values_9[ram_values_9_MPORT_addr] <= ram_values_9_MPORT_data;
    end
    if (ram_values_10_MPORT_en & ram_values_10_MPORT_mask) begin
      ram_values_10[ram_values_10_MPORT_addr] <= ram_values_10_MPORT_data;
    end
    if (ram_values_11_MPORT_en & ram_values_11_MPORT_mask) begin
      ram_values_11[ram_values_11_MPORT_addr] <= ram_values_11_MPORT_data;
    end
    if (ram_values_12_MPORT_en & ram_values_12_MPORT_mask) begin
      ram_values_12[ram_values_12_MPORT_addr] <= ram_values_12_MPORT_data;
    end
    if (ram_values_13_MPORT_en & ram_values_13_MPORT_mask) begin
      ram_values_13[ram_values_13_MPORT_addr] <= ram_values_13_MPORT_data;
    end
    if (ram_values_14_MPORT_en & ram_values_14_MPORT_mask) begin
      ram_values_14[ram_values_14_MPORT_addr] <= ram_values_14_MPORT_data;
    end
    if (ram_values_15_MPORT_en & ram_values_15_MPORT_mask) begin
      ram_values_15[ram_values_15_MPORT_addr] <= ram_values_15_MPORT_data;
    end
    if (ram_realMask_MPORT_en & ram_realMask_MPORT_mask) begin
      ram_realMask[ram_realMask_MPORT_addr] <= ram_realMask_MPORT_data;
    end
    if (ram_row_MPORT_en & ram_row_MPORT_mask) begin
      ram_row[ram_row_MPORT_addr] <= ram_row_MPORT_data;
    end
    if (ram_tile_MPORT_en & ram_tile_MPORT_mask) begin
      ram_tile[ram_tile_MPORT_addr] <= ram_tile_MPORT_data;
    end
    if (ram_lastFrameTile_MPORT_en & ram_lastFrameTile_MPORT_mask) begin
      ram_lastFrameTile[ram_lastFrameTile_MPORT_addr] <= ram_lastFrameTile_MPORT_data;
    end
    if (ram_nonFinite_MPORT_en & ram_nonFinite_MPORT_mask) begin
      ram_nonFinite[ram_nonFinite_MPORT_addr] <= ram_nonFinite_MPORT_data;
    end
    if (reset) begin
      enq_ptr_value <= 1'h0;
    end else if (do_enq) begin
      enq_ptr_value <= enq_ptr_value + 1'h1;
    end
    if (reset) begin
      deq_ptr_value <= 1'h0;
    end else if (do_deq) begin
      deq_ptr_value <= deq_ptr_value + 1'h1;
    end
    if (reset) begin
      maybe_full <= 1'h0;
    end else if (do_enq != do_deq) begin
      maybe_full <= do_enq;
    end
  end
// Register and memory initialization
`ifdef RANDOMIZE_GARBAGE_ASSIGN
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_INVALID_ASSIGN
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_REG_INIT
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_MEM_INIT
`define RANDOMIZE
`endif
`ifndef RANDOM
`define RANDOM $random
`endif
`ifdef RANDOMIZE_MEM_INIT
  integer initvar;
`endif
`ifndef SYNTHESIS
`ifdef FIRRTL_BEFORE_INITIAL
`FIRRTL_BEFORE_INITIAL
`endif
initial begin
  `ifdef RANDOMIZE
    `ifdef INIT_RANDOM
      `INIT_RANDOM
    `endif
    `ifndef VERILATOR
      `ifdef RANDOMIZE_DELAY
        #`RANDOMIZE_DELAY begin end
      `else
        #0.002 begin end
      `endif
    `endif
`ifdef RANDOMIZE_MEM_INIT
  _RAND_0 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_values_0[initvar] = _RAND_0[31:0];
  _RAND_1 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_values_1[initvar] = _RAND_1[31:0];
  _RAND_2 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_values_2[initvar] = _RAND_2[31:0];
  _RAND_3 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_values_3[initvar] = _RAND_3[31:0];
  _RAND_4 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_values_4[initvar] = _RAND_4[31:0];
  _RAND_5 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_values_5[initvar] = _RAND_5[31:0];
  _RAND_6 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_values_6[initvar] = _RAND_6[31:0];
  _RAND_7 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_values_7[initvar] = _RAND_7[31:0];
  _RAND_8 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_values_8[initvar] = _RAND_8[31:0];
  _RAND_9 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_values_9[initvar] = _RAND_9[31:0];
  _RAND_10 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_values_10[initvar] = _RAND_10[31:0];
  _RAND_11 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_values_11[initvar] = _RAND_11[31:0];
  _RAND_12 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_values_12[initvar] = _RAND_12[31:0];
  _RAND_13 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_values_13[initvar] = _RAND_13[31:0];
  _RAND_14 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_values_14[initvar] = _RAND_14[31:0];
  _RAND_15 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_values_15[initvar] = _RAND_15[31:0];
  _RAND_16 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_realMask[initvar] = _RAND_16[15:0];
  _RAND_17 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_row[initvar] = _RAND_17[3:0];
  _RAND_18 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_tile[initvar] = _RAND_18[24:0];
  _RAND_19 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_lastFrameTile[initvar] = _RAND_19[0:0];
  _RAND_20 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_nonFinite[initvar] = _RAND_20[0:0];
`endif // RANDOMIZE_MEM_INIT
`ifdef RANDOMIZE_REG_INIT
  _RAND_21 = {1{`RANDOM}};
  enq_ptr_value = _RAND_21[0:0];
  _RAND_22 = {1{`RANDOM}};
  deq_ptr_value = _RAND_22[0:0];
  _RAND_23 = {1{`RANDOM}};
  maybe_full = _RAND_23[0:0];
`endif // RANDOMIZE_REG_INIT
  `endif // RANDOMIZE
end // initial
`ifdef FIRRTL_AFTER_INITIAL
`FIRRTL_AFTER_INITIAL
`endif
`endif // SYNTHESIS
endmodule
module Queue_1(
  input         clock,
  input         reset,
  output        io_enq_ready,
  input         io_enq_valid,
  input  [31:0] io_enq_bits_residuals_0,
  input  [31:0] io_enq_bits_residuals_1,
  input  [31:0] io_enq_bits_residuals_2,
  input  [31:0] io_enq_bits_residuals_3,
  input  [31:0] io_enq_bits_residuals_4,
  input  [31:0] io_enq_bits_residuals_5,
  input  [31:0] io_enq_bits_residuals_6,
  input  [31:0] io_enq_bits_residuals_7,
  input  [31:0] io_enq_bits_residuals_8,
  input  [31:0] io_enq_bits_residuals_9,
  input  [31:0] io_enq_bits_residuals_10,
  input  [31:0] io_enq_bits_residuals_11,
  input  [31:0] io_enq_bits_residuals_12,
  input  [31:0] io_enq_bits_residuals_13,
  input  [31:0] io_enq_bits_residuals_14,
  input  [31:0] io_enq_bits_residuals_15,
  input  [31:0] io_enq_bits_residuals_16,
  input  [31:0] io_enq_bits_residuals_17,
  input  [31:0] io_enq_bits_residuals_18,
  input  [31:0] io_enq_bits_residuals_19,
  input  [31:0] io_enq_bits_residuals_20,
  input  [31:0] io_enq_bits_residuals_21,
  input  [31:0] io_enq_bits_residuals_22,
  input  [31:0] io_enq_bits_residuals_23,
  input  [31:0] io_enq_bits_residuals_24,
  input  [31:0] io_enq_bits_residuals_25,
  input  [31:0] io_enq_bits_residuals_26,
  input  [31:0] io_enq_bits_residuals_27,
  input  [31:0] io_enq_bits_residuals_28,
  input  [31:0] io_enq_bits_residuals_29,
  input  [31:0] io_enq_bits_residuals_30,
  input  [31:0] io_enq_bits_residuals_31,
  input  [4:0]  io_enq_bits_rate,
  input  [63:0] io_enq_bits_address,
  input         io_deq_ready,
  output        io_deq_valid,
  output [31:0] io_deq_bits_residuals_0,
  output [31:0] io_deq_bits_residuals_1,
  output [31:0] io_deq_bits_residuals_2,
  output [31:0] io_deq_bits_residuals_3,
  output [31:0] io_deq_bits_residuals_4,
  output [31:0] io_deq_bits_residuals_5,
  output [31:0] io_deq_bits_residuals_6,
  output [31:0] io_deq_bits_residuals_7,
  output [31:0] io_deq_bits_residuals_8,
  output [31:0] io_deq_bits_residuals_9,
  output [31:0] io_deq_bits_residuals_10,
  output [31:0] io_deq_bits_residuals_11,
  output [31:0] io_deq_bits_residuals_12,
  output [31:0] io_deq_bits_residuals_13,
  output [31:0] io_deq_bits_residuals_14,
  output [31:0] io_deq_bits_residuals_15,
  output [31:0] io_deq_bits_residuals_16,
  output [31:0] io_deq_bits_residuals_17,
  output [31:0] io_deq_bits_residuals_18,
  output [31:0] io_deq_bits_residuals_19,
  output [31:0] io_deq_bits_residuals_20,
  output [31:0] io_deq_bits_residuals_21,
  output [31:0] io_deq_bits_residuals_22,
  output [31:0] io_deq_bits_residuals_23,
  output [31:0] io_deq_bits_residuals_24,
  output [31:0] io_deq_bits_residuals_25,
  output [31:0] io_deq_bits_residuals_26,
  output [31:0] io_deq_bits_residuals_27,
  output [31:0] io_deq_bits_residuals_28,
  output [31:0] io_deq_bits_residuals_29,
  output [31:0] io_deq_bits_residuals_30,
  output [31:0] io_deq_bits_residuals_31,
  output [4:0]  io_deq_bits_rate,
  output [63:0] io_deq_bits_address,
  output [1:0]  io_count
);
`ifdef RANDOMIZE_MEM_INIT
  reg [31:0] _RAND_0;
  reg [31:0] _RAND_1;
  reg [31:0] _RAND_2;
  reg [31:0] _RAND_3;
  reg [31:0] _RAND_4;
  reg [31:0] _RAND_5;
  reg [31:0] _RAND_6;
  reg [31:0] _RAND_7;
  reg [31:0] _RAND_8;
  reg [31:0] _RAND_9;
  reg [31:0] _RAND_10;
  reg [31:0] _RAND_11;
  reg [31:0] _RAND_12;
  reg [31:0] _RAND_13;
  reg [31:0] _RAND_14;
  reg [31:0] _RAND_15;
  reg [31:0] _RAND_16;
  reg [31:0] _RAND_17;
  reg [31:0] _RAND_18;
  reg [31:0] _RAND_19;
  reg [31:0] _RAND_20;
  reg [31:0] _RAND_21;
  reg [31:0] _RAND_22;
  reg [31:0] _RAND_23;
  reg [31:0] _RAND_24;
  reg [31:0] _RAND_25;
  reg [31:0] _RAND_26;
  reg [31:0] _RAND_27;
  reg [31:0] _RAND_28;
  reg [31:0] _RAND_29;
  reg [31:0] _RAND_30;
  reg [31:0] _RAND_31;
  reg [31:0] _RAND_32;
  reg [63:0] _RAND_33;
`endif // RANDOMIZE_MEM_INIT
`ifdef RANDOMIZE_REG_INIT
  reg [31:0] _RAND_34;
  reg [31:0] _RAND_35;
  reg [31:0] _RAND_36;
`endif // RANDOMIZE_REG_INIT
  reg [31:0] ram_residuals_0 [0:1];
  wire  ram_residuals_0_io_deq_bits_MPORT_en;
  wire  ram_residuals_0_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_0_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_0_MPORT_data;
  wire  ram_residuals_0_MPORT_addr;
  wire  ram_residuals_0_MPORT_mask;
  wire  ram_residuals_0_MPORT_en;
  reg [31:0] ram_residuals_1 [0:1];
  wire  ram_residuals_1_io_deq_bits_MPORT_en;
  wire  ram_residuals_1_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_1_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_1_MPORT_data;
  wire  ram_residuals_1_MPORT_addr;
  wire  ram_residuals_1_MPORT_mask;
  wire  ram_residuals_1_MPORT_en;
  reg [31:0] ram_residuals_2 [0:1];
  wire  ram_residuals_2_io_deq_bits_MPORT_en;
  wire  ram_residuals_2_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_2_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_2_MPORT_data;
  wire  ram_residuals_2_MPORT_addr;
  wire  ram_residuals_2_MPORT_mask;
  wire  ram_residuals_2_MPORT_en;
  reg [31:0] ram_residuals_3 [0:1];
  wire  ram_residuals_3_io_deq_bits_MPORT_en;
  wire  ram_residuals_3_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_3_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_3_MPORT_data;
  wire  ram_residuals_3_MPORT_addr;
  wire  ram_residuals_3_MPORT_mask;
  wire  ram_residuals_3_MPORT_en;
  reg [31:0] ram_residuals_4 [0:1];
  wire  ram_residuals_4_io_deq_bits_MPORT_en;
  wire  ram_residuals_4_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_4_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_4_MPORT_data;
  wire  ram_residuals_4_MPORT_addr;
  wire  ram_residuals_4_MPORT_mask;
  wire  ram_residuals_4_MPORT_en;
  reg [31:0] ram_residuals_5 [0:1];
  wire  ram_residuals_5_io_deq_bits_MPORT_en;
  wire  ram_residuals_5_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_5_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_5_MPORT_data;
  wire  ram_residuals_5_MPORT_addr;
  wire  ram_residuals_5_MPORT_mask;
  wire  ram_residuals_5_MPORT_en;
  reg [31:0] ram_residuals_6 [0:1];
  wire  ram_residuals_6_io_deq_bits_MPORT_en;
  wire  ram_residuals_6_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_6_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_6_MPORT_data;
  wire  ram_residuals_6_MPORT_addr;
  wire  ram_residuals_6_MPORT_mask;
  wire  ram_residuals_6_MPORT_en;
  reg [31:0] ram_residuals_7 [0:1];
  wire  ram_residuals_7_io_deq_bits_MPORT_en;
  wire  ram_residuals_7_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_7_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_7_MPORT_data;
  wire  ram_residuals_7_MPORT_addr;
  wire  ram_residuals_7_MPORT_mask;
  wire  ram_residuals_7_MPORT_en;
  reg [31:0] ram_residuals_8 [0:1];
  wire  ram_residuals_8_io_deq_bits_MPORT_en;
  wire  ram_residuals_8_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_8_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_8_MPORT_data;
  wire  ram_residuals_8_MPORT_addr;
  wire  ram_residuals_8_MPORT_mask;
  wire  ram_residuals_8_MPORT_en;
  reg [31:0] ram_residuals_9 [0:1];
  wire  ram_residuals_9_io_deq_bits_MPORT_en;
  wire  ram_residuals_9_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_9_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_9_MPORT_data;
  wire  ram_residuals_9_MPORT_addr;
  wire  ram_residuals_9_MPORT_mask;
  wire  ram_residuals_9_MPORT_en;
  reg [31:0] ram_residuals_10 [0:1];
  wire  ram_residuals_10_io_deq_bits_MPORT_en;
  wire  ram_residuals_10_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_10_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_10_MPORT_data;
  wire  ram_residuals_10_MPORT_addr;
  wire  ram_residuals_10_MPORT_mask;
  wire  ram_residuals_10_MPORT_en;
  reg [31:0] ram_residuals_11 [0:1];
  wire  ram_residuals_11_io_deq_bits_MPORT_en;
  wire  ram_residuals_11_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_11_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_11_MPORT_data;
  wire  ram_residuals_11_MPORT_addr;
  wire  ram_residuals_11_MPORT_mask;
  wire  ram_residuals_11_MPORT_en;
  reg [31:0] ram_residuals_12 [0:1];
  wire  ram_residuals_12_io_deq_bits_MPORT_en;
  wire  ram_residuals_12_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_12_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_12_MPORT_data;
  wire  ram_residuals_12_MPORT_addr;
  wire  ram_residuals_12_MPORT_mask;
  wire  ram_residuals_12_MPORT_en;
  reg [31:0] ram_residuals_13 [0:1];
  wire  ram_residuals_13_io_deq_bits_MPORT_en;
  wire  ram_residuals_13_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_13_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_13_MPORT_data;
  wire  ram_residuals_13_MPORT_addr;
  wire  ram_residuals_13_MPORT_mask;
  wire  ram_residuals_13_MPORT_en;
  reg [31:0] ram_residuals_14 [0:1];
  wire  ram_residuals_14_io_deq_bits_MPORT_en;
  wire  ram_residuals_14_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_14_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_14_MPORT_data;
  wire  ram_residuals_14_MPORT_addr;
  wire  ram_residuals_14_MPORT_mask;
  wire  ram_residuals_14_MPORT_en;
  reg [31:0] ram_residuals_15 [0:1];
  wire  ram_residuals_15_io_deq_bits_MPORT_en;
  wire  ram_residuals_15_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_15_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_15_MPORT_data;
  wire  ram_residuals_15_MPORT_addr;
  wire  ram_residuals_15_MPORT_mask;
  wire  ram_residuals_15_MPORT_en;
  reg [31:0] ram_residuals_16 [0:1];
  wire  ram_residuals_16_io_deq_bits_MPORT_en;
  wire  ram_residuals_16_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_16_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_16_MPORT_data;
  wire  ram_residuals_16_MPORT_addr;
  wire  ram_residuals_16_MPORT_mask;
  wire  ram_residuals_16_MPORT_en;
  reg [31:0] ram_residuals_17 [0:1];
  wire  ram_residuals_17_io_deq_bits_MPORT_en;
  wire  ram_residuals_17_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_17_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_17_MPORT_data;
  wire  ram_residuals_17_MPORT_addr;
  wire  ram_residuals_17_MPORT_mask;
  wire  ram_residuals_17_MPORT_en;
  reg [31:0] ram_residuals_18 [0:1];
  wire  ram_residuals_18_io_deq_bits_MPORT_en;
  wire  ram_residuals_18_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_18_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_18_MPORT_data;
  wire  ram_residuals_18_MPORT_addr;
  wire  ram_residuals_18_MPORT_mask;
  wire  ram_residuals_18_MPORT_en;
  reg [31:0] ram_residuals_19 [0:1];
  wire  ram_residuals_19_io_deq_bits_MPORT_en;
  wire  ram_residuals_19_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_19_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_19_MPORT_data;
  wire  ram_residuals_19_MPORT_addr;
  wire  ram_residuals_19_MPORT_mask;
  wire  ram_residuals_19_MPORT_en;
  reg [31:0] ram_residuals_20 [0:1];
  wire  ram_residuals_20_io_deq_bits_MPORT_en;
  wire  ram_residuals_20_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_20_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_20_MPORT_data;
  wire  ram_residuals_20_MPORT_addr;
  wire  ram_residuals_20_MPORT_mask;
  wire  ram_residuals_20_MPORT_en;
  reg [31:0] ram_residuals_21 [0:1];
  wire  ram_residuals_21_io_deq_bits_MPORT_en;
  wire  ram_residuals_21_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_21_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_21_MPORT_data;
  wire  ram_residuals_21_MPORT_addr;
  wire  ram_residuals_21_MPORT_mask;
  wire  ram_residuals_21_MPORT_en;
  reg [31:0] ram_residuals_22 [0:1];
  wire  ram_residuals_22_io_deq_bits_MPORT_en;
  wire  ram_residuals_22_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_22_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_22_MPORT_data;
  wire  ram_residuals_22_MPORT_addr;
  wire  ram_residuals_22_MPORT_mask;
  wire  ram_residuals_22_MPORT_en;
  reg [31:0] ram_residuals_23 [0:1];
  wire  ram_residuals_23_io_deq_bits_MPORT_en;
  wire  ram_residuals_23_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_23_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_23_MPORT_data;
  wire  ram_residuals_23_MPORT_addr;
  wire  ram_residuals_23_MPORT_mask;
  wire  ram_residuals_23_MPORT_en;
  reg [31:0] ram_residuals_24 [0:1];
  wire  ram_residuals_24_io_deq_bits_MPORT_en;
  wire  ram_residuals_24_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_24_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_24_MPORT_data;
  wire  ram_residuals_24_MPORT_addr;
  wire  ram_residuals_24_MPORT_mask;
  wire  ram_residuals_24_MPORT_en;
  reg [31:0] ram_residuals_25 [0:1];
  wire  ram_residuals_25_io_deq_bits_MPORT_en;
  wire  ram_residuals_25_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_25_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_25_MPORT_data;
  wire  ram_residuals_25_MPORT_addr;
  wire  ram_residuals_25_MPORT_mask;
  wire  ram_residuals_25_MPORT_en;
  reg [31:0] ram_residuals_26 [0:1];
  wire  ram_residuals_26_io_deq_bits_MPORT_en;
  wire  ram_residuals_26_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_26_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_26_MPORT_data;
  wire  ram_residuals_26_MPORT_addr;
  wire  ram_residuals_26_MPORT_mask;
  wire  ram_residuals_26_MPORT_en;
  reg [31:0] ram_residuals_27 [0:1];
  wire  ram_residuals_27_io_deq_bits_MPORT_en;
  wire  ram_residuals_27_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_27_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_27_MPORT_data;
  wire  ram_residuals_27_MPORT_addr;
  wire  ram_residuals_27_MPORT_mask;
  wire  ram_residuals_27_MPORT_en;
  reg [31:0] ram_residuals_28 [0:1];
  wire  ram_residuals_28_io_deq_bits_MPORT_en;
  wire  ram_residuals_28_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_28_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_28_MPORT_data;
  wire  ram_residuals_28_MPORT_addr;
  wire  ram_residuals_28_MPORT_mask;
  wire  ram_residuals_28_MPORT_en;
  reg [31:0] ram_residuals_29 [0:1];
  wire  ram_residuals_29_io_deq_bits_MPORT_en;
  wire  ram_residuals_29_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_29_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_29_MPORT_data;
  wire  ram_residuals_29_MPORT_addr;
  wire  ram_residuals_29_MPORT_mask;
  wire  ram_residuals_29_MPORT_en;
  reg [31:0] ram_residuals_30 [0:1];
  wire  ram_residuals_30_io_deq_bits_MPORT_en;
  wire  ram_residuals_30_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_30_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_30_MPORT_data;
  wire  ram_residuals_30_MPORT_addr;
  wire  ram_residuals_30_MPORT_mask;
  wire  ram_residuals_30_MPORT_en;
  reg [31:0] ram_residuals_31 [0:1];
  wire  ram_residuals_31_io_deq_bits_MPORT_en;
  wire  ram_residuals_31_io_deq_bits_MPORT_addr;
  wire [31:0] ram_residuals_31_io_deq_bits_MPORT_data;
  wire [31:0] ram_residuals_31_MPORT_data;
  wire  ram_residuals_31_MPORT_addr;
  wire  ram_residuals_31_MPORT_mask;
  wire  ram_residuals_31_MPORT_en;
  reg [4:0] ram_rate [0:1];
  wire  ram_rate_io_deq_bits_MPORT_en;
  wire  ram_rate_io_deq_bits_MPORT_addr;
  wire [4:0] ram_rate_io_deq_bits_MPORT_data;
  wire [4:0] ram_rate_MPORT_data;
  wire  ram_rate_MPORT_addr;
  wire  ram_rate_MPORT_mask;
  wire  ram_rate_MPORT_en;
  reg [63:0] ram_address [0:1];
  wire  ram_address_io_deq_bits_MPORT_en;
  wire  ram_address_io_deq_bits_MPORT_addr;
  wire [63:0] ram_address_io_deq_bits_MPORT_data;
  wire [63:0] ram_address_MPORT_data;
  wire  ram_address_MPORT_addr;
  wire  ram_address_MPORT_mask;
  wire  ram_address_MPORT_en;
  reg  enq_ptr_value;
  reg  deq_ptr_value;
  reg  maybe_full;
  wire  ptr_match = enq_ptr_value == deq_ptr_value;
  wire  empty = ptr_match & ~maybe_full;
  wire  full = ptr_match & maybe_full;
  wire  do_enq = io_enq_ready & io_enq_valid;
  wire  do_deq = io_deq_ready & io_deq_valid;
  wire  ptr_diff = enq_ptr_value - deq_ptr_value;
  wire [1:0] _io_count_T_1 = maybe_full & ptr_match ? 2'h2 : 2'h0;
  wire [1:0] _GEN_44 = {{1'd0}, ptr_diff};
  assign ram_residuals_0_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_0_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_0_io_deq_bits_MPORT_data = ram_residuals_0[ram_residuals_0_io_deq_bits_MPORT_addr];
  assign ram_residuals_0_MPORT_data = io_enq_bits_residuals_0;
  assign ram_residuals_0_MPORT_addr = enq_ptr_value;
  assign ram_residuals_0_MPORT_mask = 1'h1;
  assign ram_residuals_0_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_1_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_1_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_1_io_deq_bits_MPORT_data = ram_residuals_1[ram_residuals_1_io_deq_bits_MPORT_addr];
  assign ram_residuals_1_MPORT_data = io_enq_bits_residuals_1;
  assign ram_residuals_1_MPORT_addr = enq_ptr_value;
  assign ram_residuals_1_MPORT_mask = 1'h1;
  assign ram_residuals_1_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_2_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_2_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_2_io_deq_bits_MPORT_data = ram_residuals_2[ram_residuals_2_io_deq_bits_MPORT_addr];
  assign ram_residuals_2_MPORT_data = io_enq_bits_residuals_2;
  assign ram_residuals_2_MPORT_addr = enq_ptr_value;
  assign ram_residuals_2_MPORT_mask = 1'h1;
  assign ram_residuals_2_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_3_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_3_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_3_io_deq_bits_MPORT_data = ram_residuals_3[ram_residuals_3_io_deq_bits_MPORT_addr];
  assign ram_residuals_3_MPORT_data = io_enq_bits_residuals_3;
  assign ram_residuals_3_MPORT_addr = enq_ptr_value;
  assign ram_residuals_3_MPORT_mask = 1'h1;
  assign ram_residuals_3_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_4_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_4_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_4_io_deq_bits_MPORT_data = ram_residuals_4[ram_residuals_4_io_deq_bits_MPORT_addr];
  assign ram_residuals_4_MPORT_data = io_enq_bits_residuals_4;
  assign ram_residuals_4_MPORT_addr = enq_ptr_value;
  assign ram_residuals_4_MPORT_mask = 1'h1;
  assign ram_residuals_4_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_5_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_5_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_5_io_deq_bits_MPORT_data = ram_residuals_5[ram_residuals_5_io_deq_bits_MPORT_addr];
  assign ram_residuals_5_MPORT_data = io_enq_bits_residuals_5;
  assign ram_residuals_5_MPORT_addr = enq_ptr_value;
  assign ram_residuals_5_MPORT_mask = 1'h1;
  assign ram_residuals_5_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_6_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_6_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_6_io_deq_bits_MPORT_data = ram_residuals_6[ram_residuals_6_io_deq_bits_MPORT_addr];
  assign ram_residuals_6_MPORT_data = io_enq_bits_residuals_6;
  assign ram_residuals_6_MPORT_addr = enq_ptr_value;
  assign ram_residuals_6_MPORT_mask = 1'h1;
  assign ram_residuals_6_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_7_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_7_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_7_io_deq_bits_MPORT_data = ram_residuals_7[ram_residuals_7_io_deq_bits_MPORT_addr];
  assign ram_residuals_7_MPORT_data = io_enq_bits_residuals_7;
  assign ram_residuals_7_MPORT_addr = enq_ptr_value;
  assign ram_residuals_7_MPORT_mask = 1'h1;
  assign ram_residuals_7_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_8_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_8_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_8_io_deq_bits_MPORT_data = ram_residuals_8[ram_residuals_8_io_deq_bits_MPORT_addr];
  assign ram_residuals_8_MPORT_data = io_enq_bits_residuals_8;
  assign ram_residuals_8_MPORT_addr = enq_ptr_value;
  assign ram_residuals_8_MPORT_mask = 1'h1;
  assign ram_residuals_8_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_9_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_9_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_9_io_deq_bits_MPORT_data = ram_residuals_9[ram_residuals_9_io_deq_bits_MPORT_addr];
  assign ram_residuals_9_MPORT_data = io_enq_bits_residuals_9;
  assign ram_residuals_9_MPORT_addr = enq_ptr_value;
  assign ram_residuals_9_MPORT_mask = 1'h1;
  assign ram_residuals_9_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_10_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_10_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_10_io_deq_bits_MPORT_data = ram_residuals_10[ram_residuals_10_io_deq_bits_MPORT_addr];
  assign ram_residuals_10_MPORT_data = io_enq_bits_residuals_10;
  assign ram_residuals_10_MPORT_addr = enq_ptr_value;
  assign ram_residuals_10_MPORT_mask = 1'h1;
  assign ram_residuals_10_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_11_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_11_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_11_io_deq_bits_MPORT_data = ram_residuals_11[ram_residuals_11_io_deq_bits_MPORT_addr];
  assign ram_residuals_11_MPORT_data = io_enq_bits_residuals_11;
  assign ram_residuals_11_MPORT_addr = enq_ptr_value;
  assign ram_residuals_11_MPORT_mask = 1'h1;
  assign ram_residuals_11_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_12_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_12_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_12_io_deq_bits_MPORT_data = ram_residuals_12[ram_residuals_12_io_deq_bits_MPORT_addr];
  assign ram_residuals_12_MPORT_data = io_enq_bits_residuals_12;
  assign ram_residuals_12_MPORT_addr = enq_ptr_value;
  assign ram_residuals_12_MPORT_mask = 1'h1;
  assign ram_residuals_12_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_13_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_13_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_13_io_deq_bits_MPORT_data = ram_residuals_13[ram_residuals_13_io_deq_bits_MPORT_addr];
  assign ram_residuals_13_MPORT_data = io_enq_bits_residuals_13;
  assign ram_residuals_13_MPORT_addr = enq_ptr_value;
  assign ram_residuals_13_MPORT_mask = 1'h1;
  assign ram_residuals_13_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_14_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_14_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_14_io_deq_bits_MPORT_data = ram_residuals_14[ram_residuals_14_io_deq_bits_MPORT_addr];
  assign ram_residuals_14_MPORT_data = io_enq_bits_residuals_14;
  assign ram_residuals_14_MPORT_addr = enq_ptr_value;
  assign ram_residuals_14_MPORT_mask = 1'h1;
  assign ram_residuals_14_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_15_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_15_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_15_io_deq_bits_MPORT_data = ram_residuals_15[ram_residuals_15_io_deq_bits_MPORT_addr];
  assign ram_residuals_15_MPORT_data = io_enq_bits_residuals_15;
  assign ram_residuals_15_MPORT_addr = enq_ptr_value;
  assign ram_residuals_15_MPORT_mask = 1'h1;
  assign ram_residuals_15_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_16_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_16_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_16_io_deq_bits_MPORT_data = ram_residuals_16[ram_residuals_16_io_deq_bits_MPORT_addr];
  assign ram_residuals_16_MPORT_data = io_enq_bits_residuals_16;
  assign ram_residuals_16_MPORT_addr = enq_ptr_value;
  assign ram_residuals_16_MPORT_mask = 1'h1;
  assign ram_residuals_16_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_17_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_17_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_17_io_deq_bits_MPORT_data = ram_residuals_17[ram_residuals_17_io_deq_bits_MPORT_addr];
  assign ram_residuals_17_MPORT_data = io_enq_bits_residuals_17;
  assign ram_residuals_17_MPORT_addr = enq_ptr_value;
  assign ram_residuals_17_MPORT_mask = 1'h1;
  assign ram_residuals_17_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_18_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_18_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_18_io_deq_bits_MPORT_data = ram_residuals_18[ram_residuals_18_io_deq_bits_MPORT_addr];
  assign ram_residuals_18_MPORT_data = io_enq_bits_residuals_18;
  assign ram_residuals_18_MPORT_addr = enq_ptr_value;
  assign ram_residuals_18_MPORT_mask = 1'h1;
  assign ram_residuals_18_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_19_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_19_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_19_io_deq_bits_MPORT_data = ram_residuals_19[ram_residuals_19_io_deq_bits_MPORT_addr];
  assign ram_residuals_19_MPORT_data = io_enq_bits_residuals_19;
  assign ram_residuals_19_MPORT_addr = enq_ptr_value;
  assign ram_residuals_19_MPORT_mask = 1'h1;
  assign ram_residuals_19_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_20_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_20_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_20_io_deq_bits_MPORT_data = ram_residuals_20[ram_residuals_20_io_deq_bits_MPORT_addr];
  assign ram_residuals_20_MPORT_data = io_enq_bits_residuals_20;
  assign ram_residuals_20_MPORT_addr = enq_ptr_value;
  assign ram_residuals_20_MPORT_mask = 1'h1;
  assign ram_residuals_20_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_21_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_21_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_21_io_deq_bits_MPORT_data = ram_residuals_21[ram_residuals_21_io_deq_bits_MPORT_addr];
  assign ram_residuals_21_MPORT_data = io_enq_bits_residuals_21;
  assign ram_residuals_21_MPORT_addr = enq_ptr_value;
  assign ram_residuals_21_MPORT_mask = 1'h1;
  assign ram_residuals_21_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_22_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_22_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_22_io_deq_bits_MPORT_data = ram_residuals_22[ram_residuals_22_io_deq_bits_MPORT_addr];
  assign ram_residuals_22_MPORT_data = io_enq_bits_residuals_22;
  assign ram_residuals_22_MPORT_addr = enq_ptr_value;
  assign ram_residuals_22_MPORT_mask = 1'h1;
  assign ram_residuals_22_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_23_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_23_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_23_io_deq_bits_MPORT_data = ram_residuals_23[ram_residuals_23_io_deq_bits_MPORT_addr];
  assign ram_residuals_23_MPORT_data = io_enq_bits_residuals_23;
  assign ram_residuals_23_MPORT_addr = enq_ptr_value;
  assign ram_residuals_23_MPORT_mask = 1'h1;
  assign ram_residuals_23_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_24_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_24_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_24_io_deq_bits_MPORT_data = ram_residuals_24[ram_residuals_24_io_deq_bits_MPORT_addr];
  assign ram_residuals_24_MPORT_data = io_enq_bits_residuals_24;
  assign ram_residuals_24_MPORT_addr = enq_ptr_value;
  assign ram_residuals_24_MPORT_mask = 1'h1;
  assign ram_residuals_24_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_25_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_25_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_25_io_deq_bits_MPORT_data = ram_residuals_25[ram_residuals_25_io_deq_bits_MPORT_addr];
  assign ram_residuals_25_MPORT_data = io_enq_bits_residuals_25;
  assign ram_residuals_25_MPORT_addr = enq_ptr_value;
  assign ram_residuals_25_MPORT_mask = 1'h1;
  assign ram_residuals_25_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_26_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_26_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_26_io_deq_bits_MPORT_data = ram_residuals_26[ram_residuals_26_io_deq_bits_MPORT_addr];
  assign ram_residuals_26_MPORT_data = io_enq_bits_residuals_26;
  assign ram_residuals_26_MPORT_addr = enq_ptr_value;
  assign ram_residuals_26_MPORT_mask = 1'h1;
  assign ram_residuals_26_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_27_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_27_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_27_io_deq_bits_MPORT_data = ram_residuals_27[ram_residuals_27_io_deq_bits_MPORT_addr];
  assign ram_residuals_27_MPORT_data = io_enq_bits_residuals_27;
  assign ram_residuals_27_MPORT_addr = enq_ptr_value;
  assign ram_residuals_27_MPORT_mask = 1'h1;
  assign ram_residuals_27_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_28_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_28_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_28_io_deq_bits_MPORT_data = ram_residuals_28[ram_residuals_28_io_deq_bits_MPORT_addr];
  assign ram_residuals_28_MPORT_data = io_enq_bits_residuals_28;
  assign ram_residuals_28_MPORT_addr = enq_ptr_value;
  assign ram_residuals_28_MPORT_mask = 1'h1;
  assign ram_residuals_28_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_29_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_29_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_29_io_deq_bits_MPORT_data = ram_residuals_29[ram_residuals_29_io_deq_bits_MPORT_addr];
  assign ram_residuals_29_MPORT_data = io_enq_bits_residuals_29;
  assign ram_residuals_29_MPORT_addr = enq_ptr_value;
  assign ram_residuals_29_MPORT_mask = 1'h1;
  assign ram_residuals_29_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_30_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_30_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_30_io_deq_bits_MPORT_data = ram_residuals_30[ram_residuals_30_io_deq_bits_MPORT_addr];
  assign ram_residuals_30_MPORT_data = io_enq_bits_residuals_30;
  assign ram_residuals_30_MPORT_addr = enq_ptr_value;
  assign ram_residuals_30_MPORT_mask = 1'h1;
  assign ram_residuals_30_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_residuals_31_io_deq_bits_MPORT_en = 1'h1;
  assign ram_residuals_31_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_residuals_31_io_deq_bits_MPORT_data = ram_residuals_31[ram_residuals_31_io_deq_bits_MPORT_addr];
  assign ram_residuals_31_MPORT_data = io_enq_bits_residuals_31;
  assign ram_residuals_31_MPORT_addr = enq_ptr_value;
  assign ram_residuals_31_MPORT_mask = 1'h1;
  assign ram_residuals_31_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_rate_io_deq_bits_MPORT_en = 1'h1;
  assign ram_rate_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_rate_io_deq_bits_MPORT_data = ram_rate[ram_rate_io_deq_bits_MPORT_addr];
  assign ram_rate_MPORT_data = io_enq_bits_rate;
  assign ram_rate_MPORT_addr = enq_ptr_value;
  assign ram_rate_MPORT_mask = 1'h1;
  assign ram_rate_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_address_io_deq_bits_MPORT_en = 1'h1;
  assign ram_address_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_address_io_deq_bits_MPORT_data = ram_address[ram_address_io_deq_bits_MPORT_addr];
  assign ram_address_MPORT_data = io_enq_bits_address;
  assign ram_address_MPORT_addr = enq_ptr_value;
  assign ram_address_MPORT_mask = 1'h1;
  assign ram_address_MPORT_en = io_enq_ready & io_enq_valid;
  assign io_enq_ready = ~full;
  assign io_deq_valid = ~empty;
  assign io_deq_bits_residuals_0 = ram_residuals_0_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_1 = ram_residuals_1_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_2 = ram_residuals_2_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_3 = ram_residuals_3_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_4 = ram_residuals_4_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_5 = ram_residuals_5_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_6 = ram_residuals_6_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_7 = ram_residuals_7_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_8 = ram_residuals_8_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_9 = ram_residuals_9_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_10 = ram_residuals_10_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_11 = ram_residuals_11_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_12 = ram_residuals_12_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_13 = ram_residuals_13_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_14 = ram_residuals_14_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_15 = ram_residuals_15_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_16 = ram_residuals_16_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_17 = ram_residuals_17_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_18 = ram_residuals_18_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_19 = ram_residuals_19_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_20 = ram_residuals_20_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_21 = ram_residuals_21_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_22 = ram_residuals_22_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_23 = ram_residuals_23_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_24 = ram_residuals_24_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_25 = ram_residuals_25_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_26 = ram_residuals_26_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_27 = ram_residuals_27_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_28 = ram_residuals_28_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_29 = ram_residuals_29_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_30 = ram_residuals_30_io_deq_bits_MPORT_data;
  assign io_deq_bits_residuals_31 = ram_residuals_31_io_deq_bits_MPORT_data;
  assign io_deq_bits_rate = ram_rate_io_deq_bits_MPORT_data;
  assign io_deq_bits_address = ram_address_io_deq_bits_MPORT_data;
  assign io_count = _io_count_T_1 | _GEN_44;
  always @(posedge clock) begin
    if (ram_residuals_0_MPORT_en & ram_residuals_0_MPORT_mask) begin
      ram_residuals_0[ram_residuals_0_MPORT_addr] <= ram_residuals_0_MPORT_data;
    end
    if (ram_residuals_1_MPORT_en & ram_residuals_1_MPORT_mask) begin
      ram_residuals_1[ram_residuals_1_MPORT_addr] <= ram_residuals_1_MPORT_data;
    end
    if (ram_residuals_2_MPORT_en & ram_residuals_2_MPORT_mask) begin
      ram_residuals_2[ram_residuals_2_MPORT_addr] <= ram_residuals_2_MPORT_data;
    end
    if (ram_residuals_3_MPORT_en & ram_residuals_3_MPORT_mask) begin
      ram_residuals_3[ram_residuals_3_MPORT_addr] <= ram_residuals_3_MPORT_data;
    end
    if (ram_residuals_4_MPORT_en & ram_residuals_4_MPORT_mask) begin
      ram_residuals_4[ram_residuals_4_MPORT_addr] <= ram_residuals_4_MPORT_data;
    end
    if (ram_residuals_5_MPORT_en & ram_residuals_5_MPORT_mask) begin
      ram_residuals_5[ram_residuals_5_MPORT_addr] <= ram_residuals_5_MPORT_data;
    end
    if (ram_residuals_6_MPORT_en & ram_residuals_6_MPORT_mask) begin
      ram_residuals_6[ram_residuals_6_MPORT_addr] <= ram_residuals_6_MPORT_data;
    end
    if (ram_residuals_7_MPORT_en & ram_residuals_7_MPORT_mask) begin
      ram_residuals_7[ram_residuals_7_MPORT_addr] <= ram_residuals_7_MPORT_data;
    end
    if (ram_residuals_8_MPORT_en & ram_residuals_8_MPORT_mask) begin
      ram_residuals_8[ram_residuals_8_MPORT_addr] <= ram_residuals_8_MPORT_data;
    end
    if (ram_residuals_9_MPORT_en & ram_residuals_9_MPORT_mask) begin
      ram_residuals_9[ram_residuals_9_MPORT_addr] <= ram_residuals_9_MPORT_data;
    end
    if (ram_residuals_10_MPORT_en & ram_residuals_10_MPORT_mask) begin
      ram_residuals_10[ram_residuals_10_MPORT_addr] <= ram_residuals_10_MPORT_data;
    end
    if (ram_residuals_11_MPORT_en & ram_residuals_11_MPORT_mask) begin
      ram_residuals_11[ram_residuals_11_MPORT_addr] <= ram_residuals_11_MPORT_data;
    end
    if (ram_residuals_12_MPORT_en & ram_residuals_12_MPORT_mask) begin
      ram_residuals_12[ram_residuals_12_MPORT_addr] <= ram_residuals_12_MPORT_data;
    end
    if (ram_residuals_13_MPORT_en & ram_residuals_13_MPORT_mask) begin
      ram_residuals_13[ram_residuals_13_MPORT_addr] <= ram_residuals_13_MPORT_data;
    end
    if (ram_residuals_14_MPORT_en & ram_residuals_14_MPORT_mask) begin
      ram_residuals_14[ram_residuals_14_MPORT_addr] <= ram_residuals_14_MPORT_data;
    end
    if (ram_residuals_15_MPORT_en & ram_residuals_15_MPORT_mask) begin
      ram_residuals_15[ram_residuals_15_MPORT_addr] <= ram_residuals_15_MPORT_data;
    end
    if (ram_residuals_16_MPORT_en & ram_residuals_16_MPORT_mask) begin
      ram_residuals_16[ram_residuals_16_MPORT_addr] <= ram_residuals_16_MPORT_data;
    end
    if (ram_residuals_17_MPORT_en & ram_residuals_17_MPORT_mask) begin
      ram_residuals_17[ram_residuals_17_MPORT_addr] <= ram_residuals_17_MPORT_data;
    end
    if (ram_residuals_18_MPORT_en & ram_residuals_18_MPORT_mask) begin
      ram_residuals_18[ram_residuals_18_MPORT_addr] <= ram_residuals_18_MPORT_data;
    end
    if (ram_residuals_19_MPORT_en & ram_residuals_19_MPORT_mask) begin
      ram_residuals_19[ram_residuals_19_MPORT_addr] <= ram_residuals_19_MPORT_data;
    end
    if (ram_residuals_20_MPORT_en & ram_residuals_20_MPORT_mask) begin
      ram_residuals_20[ram_residuals_20_MPORT_addr] <= ram_residuals_20_MPORT_data;
    end
    if (ram_residuals_21_MPORT_en & ram_residuals_21_MPORT_mask) begin
      ram_residuals_21[ram_residuals_21_MPORT_addr] <= ram_residuals_21_MPORT_data;
    end
    if (ram_residuals_22_MPORT_en & ram_residuals_22_MPORT_mask) begin
      ram_residuals_22[ram_residuals_22_MPORT_addr] <= ram_residuals_22_MPORT_data;
    end
    if (ram_residuals_23_MPORT_en & ram_residuals_23_MPORT_mask) begin
      ram_residuals_23[ram_residuals_23_MPORT_addr] <= ram_residuals_23_MPORT_data;
    end
    if (ram_residuals_24_MPORT_en & ram_residuals_24_MPORT_mask) begin
      ram_residuals_24[ram_residuals_24_MPORT_addr] <= ram_residuals_24_MPORT_data;
    end
    if (ram_residuals_25_MPORT_en & ram_residuals_25_MPORT_mask) begin
      ram_residuals_25[ram_residuals_25_MPORT_addr] <= ram_residuals_25_MPORT_data;
    end
    if (ram_residuals_26_MPORT_en & ram_residuals_26_MPORT_mask) begin
      ram_residuals_26[ram_residuals_26_MPORT_addr] <= ram_residuals_26_MPORT_data;
    end
    if (ram_residuals_27_MPORT_en & ram_residuals_27_MPORT_mask) begin
      ram_residuals_27[ram_residuals_27_MPORT_addr] <= ram_residuals_27_MPORT_data;
    end
    if (ram_residuals_28_MPORT_en & ram_residuals_28_MPORT_mask) begin
      ram_residuals_28[ram_residuals_28_MPORT_addr] <= ram_residuals_28_MPORT_data;
    end
    if (ram_residuals_29_MPORT_en & ram_residuals_29_MPORT_mask) begin
      ram_residuals_29[ram_residuals_29_MPORT_addr] <= ram_residuals_29_MPORT_data;
    end
    if (ram_residuals_30_MPORT_en & ram_residuals_30_MPORT_mask) begin
      ram_residuals_30[ram_residuals_30_MPORT_addr] <= ram_residuals_30_MPORT_data;
    end
    if (ram_residuals_31_MPORT_en & ram_residuals_31_MPORT_mask) begin
      ram_residuals_31[ram_residuals_31_MPORT_addr] <= ram_residuals_31_MPORT_data;
    end
    if (ram_rate_MPORT_en & ram_rate_MPORT_mask) begin
      ram_rate[ram_rate_MPORT_addr] <= ram_rate_MPORT_data;
    end
    if (ram_address_MPORT_en & ram_address_MPORT_mask) begin
      ram_address[ram_address_MPORT_addr] <= ram_address_MPORT_data;
    end
    if (reset) begin
      enq_ptr_value <= 1'h0;
    end else if (do_enq) begin
      enq_ptr_value <= enq_ptr_value + 1'h1;
    end
    if (reset) begin
      deq_ptr_value <= 1'h0;
    end else if (do_deq) begin
      deq_ptr_value <= deq_ptr_value + 1'h1;
    end
    if (reset) begin
      maybe_full <= 1'h0;
    end else if (do_enq != do_deq) begin
      maybe_full <= do_enq;
    end
  end
// Register and memory initialization
`ifdef RANDOMIZE_GARBAGE_ASSIGN
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_INVALID_ASSIGN
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_REG_INIT
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_MEM_INIT
`define RANDOMIZE
`endif
`ifndef RANDOM
`define RANDOM $random
`endif
`ifdef RANDOMIZE_MEM_INIT
  integer initvar;
`endif
`ifndef SYNTHESIS
`ifdef FIRRTL_BEFORE_INITIAL
`FIRRTL_BEFORE_INITIAL
`endif
initial begin
  `ifdef RANDOMIZE
    `ifdef INIT_RANDOM
      `INIT_RANDOM
    `endif
    `ifndef VERILATOR
      `ifdef RANDOMIZE_DELAY
        #`RANDOMIZE_DELAY begin end
      `else
        #0.002 begin end
      `endif
    `endif
`ifdef RANDOMIZE_MEM_INIT
  _RAND_0 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_0[initvar] = _RAND_0[31:0];
  _RAND_1 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_1[initvar] = _RAND_1[31:0];
  _RAND_2 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_2[initvar] = _RAND_2[31:0];
  _RAND_3 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_3[initvar] = _RAND_3[31:0];
  _RAND_4 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_4[initvar] = _RAND_4[31:0];
  _RAND_5 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_5[initvar] = _RAND_5[31:0];
  _RAND_6 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_6[initvar] = _RAND_6[31:0];
  _RAND_7 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_7[initvar] = _RAND_7[31:0];
  _RAND_8 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_8[initvar] = _RAND_8[31:0];
  _RAND_9 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_9[initvar] = _RAND_9[31:0];
  _RAND_10 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_10[initvar] = _RAND_10[31:0];
  _RAND_11 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_11[initvar] = _RAND_11[31:0];
  _RAND_12 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_12[initvar] = _RAND_12[31:0];
  _RAND_13 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_13[initvar] = _RAND_13[31:0];
  _RAND_14 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_14[initvar] = _RAND_14[31:0];
  _RAND_15 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_15[initvar] = _RAND_15[31:0];
  _RAND_16 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_16[initvar] = _RAND_16[31:0];
  _RAND_17 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_17[initvar] = _RAND_17[31:0];
  _RAND_18 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_18[initvar] = _RAND_18[31:0];
  _RAND_19 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_19[initvar] = _RAND_19[31:0];
  _RAND_20 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_20[initvar] = _RAND_20[31:0];
  _RAND_21 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_21[initvar] = _RAND_21[31:0];
  _RAND_22 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_22[initvar] = _RAND_22[31:0];
  _RAND_23 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_23[initvar] = _RAND_23[31:0];
  _RAND_24 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_24[initvar] = _RAND_24[31:0];
  _RAND_25 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_25[initvar] = _RAND_25[31:0];
  _RAND_26 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_26[initvar] = _RAND_26[31:0];
  _RAND_27 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_27[initvar] = _RAND_27[31:0];
  _RAND_28 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_28[initvar] = _RAND_28[31:0];
  _RAND_29 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_29[initvar] = _RAND_29[31:0];
  _RAND_30 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_30[initvar] = _RAND_30[31:0];
  _RAND_31 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_residuals_31[initvar] = _RAND_31[31:0];
  _RAND_32 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_rate[initvar] = _RAND_32[4:0];
  _RAND_33 = {2{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_address[initvar] = _RAND_33[63:0];
`endif // RANDOMIZE_MEM_INIT
`ifdef RANDOMIZE_REG_INIT
  _RAND_34 = {1{`RANDOM}};
  enq_ptr_value = _RAND_34[0:0];
  _RAND_35 = {1{`RANDOM}};
  deq_ptr_value = _RAND_35[0:0];
  _RAND_36 = {1{`RANDOM}};
  maybe_full = _RAND_36[0:0];
`endif // RANDOMIZE_REG_INIT
  `endif // RANDOMIZE
end // initial
`ifdef FIRRTL_AFTER_INITIAL
`FIRRTL_AFTER_INITIAL
`endif
`endif // SYNTHESIS
endmodule
module Queue_2(
  input         clock,
  input         reset,
  output        io_enq_ready,
  input         io_enq_valid,
  input  [63:0] io_enq_bits_address,
  input  [63:0] io_enq_bits_endAddress,
  input  [63:0] io_enq_bits_descriptors,
  input  [31:0] io_enq_bits_anchor,
  input         io_enq_bits_anchored,
  input         io_deq_ready,
  output        io_deq_valid,
  output [63:0] io_deq_bits_address,
  output [63:0] io_deq_bits_endAddress,
  output [63:0] io_deq_bits_descriptors,
  output [31:0] io_deq_bits_anchor,
  output        io_deq_bits_anchored,
  output [1:0]  io_count
);
`ifdef RANDOMIZE_MEM_INIT
  reg [63:0] _RAND_0;
  reg [63:0] _RAND_1;
  reg [63:0] _RAND_2;
  reg [31:0] _RAND_3;
  reg [31:0] _RAND_4;
`endif // RANDOMIZE_MEM_INIT
`ifdef RANDOMIZE_REG_INIT
  reg [31:0] _RAND_5;
  reg [31:0] _RAND_6;
  reg [31:0] _RAND_7;
`endif // RANDOMIZE_REG_INIT
  reg [63:0] ram_address [0:1];
  wire  ram_address_io_deq_bits_MPORT_en;
  wire  ram_address_io_deq_bits_MPORT_addr;
  wire [63:0] ram_address_io_deq_bits_MPORT_data;
  wire [63:0] ram_address_MPORT_data;
  wire  ram_address_MPORT_addr;
  wire  ram_address_MPORT_mask;
  wire  ram_address_MPORT_en;
  reg [63:0] ram_endAddress [0:1];
  wire  ram_endAddress_io_deq_bits_MPORT_en;
  wire  ram_endAddress_io_deq_bits_MPORT_addr;
  wire [63:0] ram_endAddress_io_deq_bits_MPORT_data;
  wire [63:0] ram_endAddress_MPORT_data;
  wire  ram_endAddress_MPORT_addr;
  wire  ram_endAddress_MPORT_mask;
  wire  ram_endAddress_MPORT_en;
  reg [63:0] ram_descriptors [0:1];
  wire  ram_descriptors_io_deq_bits_MPORT_en;
  wire  ram_descriptors_io_deq_bits_MPORT_addr;
  wire [63:0] ram_descriptors_io_deq_bits_MPORT_data;
  wire [63:0] ram_descriptors_MPORT_data;
  wire  ram_descriptors_MPORT_addr;
  wire  ram_descriptors_MPORT_mask;
  wire  ram_descriptors_MPORT_en;
  reg [31:0] ram_anchor [0:1];
  wire  ram_anchor_io_deq_bits_MPORT_en;
  wire  ram_anchor_io_deq_bits_MPORT_addr;
  wire [31:0] ram_anchor_io_deq_bits_MPORT_data;
  wire [31:0] ram_anchor_MPORT_data;
  wire  ram_anchor_MPORT_addr;
  wire  ram_anchor_MPORT_mask;
  wire  ram_anchor_MPORT_en;
  reg  ram_anchored [0:1];
  wire  ram_anchored_io_deq_bits_MPORT_en;
  wire  ram_anchored_io_deq_bits_MPORT_addr;
  wire  ram_anchored_io_deq_bits_MPORT_data;
  wire  ram_anchored_MPORT_data;
  wire  ram_anchored_MPORT_addr;
  wire  ram_anchored_MPORT_mask;
  wire  ram_anchored_MPORT_en;
  reg  enq_ptr_value;
  reg  deq_ptr_value;
  reg  maybe_full;
  wire  ptr_match = enq_ptr_value == deq_ptr_value;
  wire  empty = ptr_match & ~maybe_full;
  wire  full = ptr_match & maybe_full;
  wire  do_enq = io_enq_ready & io_enq_valid;
  wire  do_deq = io_deq_ready & io_deq_valid;
  wire  ptr_diff = enq_ptr_value - deq_ptr_value;
  wire [1:0] _io_count_T_1 = maybe_full & ptr_match ? 2'h2 : 2'h0;
  wire [1:0] _GEN_15 = {{1'd0}, ptr_diff};
  assign ram_address_io_deq_bits_MPORT_en = 1'h1;
  assign ram_address_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_address_io_deq_bits_MPORT_data = ram_address[ram_address_io_deq_bits_MPORT_addr];
  assign ram_address_MPORT_data = io_enq_bits_address;
  assign ram_address_MPORT_addr = enq_ptr_value;
  assign ram_address_MPORT_mask = 1'h1;
  assign ram_address_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_endAddress_io_deq_bits_MPORT_en = 1'h1;
  assign ram_endAddress_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_endAddress_io_deq_bits_MPORT_data = ram_endAddress[ram_endAddress_io_deq_bits_MPORT_addr];
  assign ram_endAddress_MPORT_data = io_enq_bits_endAddress;
  assign ram_endAddress_MPORT_addr = enq_ptr_value;
  assign ram_endAddress_MPORT_mask = 1'h1;
  assign ram_endAddress_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_descriptors_io_deq_bits_MPORT_en = 1'h1;
  assign ram_descriptors_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_descriptors_io_deq_bits_MPORT_data = ram_descriptors[ram_descriptors_io_deq_bits_MPORT_addr];
  assign ram_descriptors_MPORT_data = io_enq_bits_descriptors;
  assign ram_descriptors_MPORT_addr = enq_ptr_value;
  assign ram_descriptors_MPORT_mask = 1'h1;
  assign ram_descriptors_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_anchor_io_deq_bits_MPORT_en = 1'h1;
  assign ram_anchor_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_anchor_io_deq_bits_MPORT_data = ram_anchor[ram_anchor_io_deq_bits_MPORT_addr];
  assign ram_anchor_MPORT_data = io_enq_bits_anchor;
  assign ram_anchor_MPORT_addr = enq_ptr_value;
  assign ram_anchor_MPORT_mask = 1'h1;
  assign ram_anchor_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_anchored_io_deq_bits_MPORT_en = 1'h1;
  assign ram_anchored_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_anchored_io_deq_bits_MPORT_data = ram_anchored[ram_anchored_io_deq_bits_MPORT_addr];
  assign ram_anchored_MPORT_data = io_enq_bits_anchored;
  assign ram_anchored_MPORT_addr = enq_ptr_value;
  assign ram_anchored_MPORT_mask = 1'h1;
  assign ram_anchored_MPORT_en = io_enq_ready & io_enq_valid;
  assign io_enq_ready = ~full;
  assign io_deq_valid = ~empty;
  assign io_deq_bits_address = ram_address_io_deq_bits_MPORT_data;
  assign io_deq_bits_endAddress = ram_endAddress_io_deq_bits_MPORT_data;
  assign io_deq_bits_descriptors = ram_descriptors_io_deq_bits_MPORT_data;
  assign io_deq_bits_anchor = ram_anchor_io_deq_bits_MPORT_data;
  assign io_deq_bits_anchored = ram_anchored_io_deq_bits_MPORT_data;
  assign io_count = _io_count_T_1 | _GEN_15;
  always @(posedge clock) begin
    if (ram_address_MPORT_en & ram_address_MPORT_mask) begin
      ram_address[ram_address_MPORT_addr] <= ram_address_MPORT_data;
    end
    if (ram_endAddress_MPORT_en & ram_endAddress_MPORT_mask) begin
      ram_endAddress[ram_endAddress_MPORT_addr] <= ram_endAddress_MPORT_data;
    end
    if (ram_descriptors_MPORT_en & ram_descriptors_MPORT_mask) begin
      ram_descriptors[ram_descriptors_MPORT_addr] <= ram_descriptors_MPORT_data;
    end
    if (ram_anchor_MPORT_en & ram_anchor_MPORT_mask) begin
      ram_anchor[ram_anchor_MPORT_addr] <= ram_anchor_MPORT_data;
    end
    if (ram_anchored_MPORT_en & ram_anchored_MPORT_mask) begin
      ram_anchored[ram_anchored_MPORT_addr] <= ram_anchored_MPORT_data;
    end
    if (reset) begin
      enq_ptr_value <= 1'h0;
    end else if (do_enq) begin
      enq_ptr_value <= enq_ptr_value + 1'h1;
    end
    if (reset) begin
      deq_ptr_value <= 1'h0;
    end else if (do_deq) begin
      deq_ptr_value <= deq_ptr_value + 1'h1;
    end
    if (reset) begin
      maybe_full <= 1'h0;
    end else if (do_enq != do_deq) begin
      maybe_full <= do_enq;
    end
  end
// Register and memory initialization
`ifdef RANDOMIZE_GARBAGE_ASSIGN
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_INVALID_ASSIGN
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_REG_INIT
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_MEM_INIT
`define RANDOMIZE
`endif
`ifndef RANDOM
`define RANDOM $random
`endif
`ifdef RANDOMIZE_MEM_INIT
  integer initvar;
`endif
`ifndef SYNTHESIS
`ifdef FIRRTL_BEFORE_INITIAL
`FIRRTL_BEFORE_INITIAL
`endif
initial begin
  `ifdef RANDOMIZE
    `ifdef INIT_RANDOM
      `INIT_RANDOM
    `endif
    `ifndef VERILATOR
      `ifdef RANDOMIZE_DELAY
        #`RANDOMIZE_DELAY begin end
      `else
        #0.002 begin end
      `endif
    `endif
`ifdef RANDOMIZE_MEM_INIT
  _RAND_0 = {2{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_address[initvar] = _RAND_0[63:0];
  _RAND_1 = {2{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_endAddress[initvar] = _RAND_1[63:0];
  _RAND_2 = {2{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_descriptors[initvar] = _RAND_2[63:0];
  _RAND_3 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_anchor[initvar] = _RAND_3[31:0];
  _RAND_4 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_anchored[initvar] = _RAND_4[0:0];
`endif // RANDOMIZE_MEM_INIT
`ifdef RANDOMIZE_REG_INIT
  _RAND_5 = {1{`RANDOM}};
  enq_ptr_value = _RAND_5[0:0];
  _RAND_6 = {1{`RANDOM}};
  deq_ptr_value = _RAND_6[0:0];
  _RAND_7 = {1{`RANDOM}};
  maybe_full = _RAND_7[0:0];
`endif // RANDOMIZE_REG_INIT
  `endif // RANDOMIZE
end // initial
`ifdef FIRRTL_AFTER_INITIAL
`FIRRTL_AFTER_INITIAL
`endif
`endif // SYNTHESIS
endmodule
module Arbiter(
  output        io_in_0_ready,
  input         io_in_0_valid,
  input  [63:0] io_in_0_bits_address,
  input  [63:0] io_in_0_bits_endAddress,
  input  [31:0] io_in_0_bits_data_0,
  input  [31:0] io_in_0_bits_data_1,
  input  [31:0] io_in_0_bits_data_2,
  input  [31:0] io_in_0_bits_keepWords,
  output        io_in_1_ready,
  input         io_in_1_valid,
  input  [63:0] io_in_1_bits_address,
  input  [63:0] io_in_1_bits_endAddress,
  input  [31:0] io_in_1_bits_data_0,
  input  [31:0] io_in_1_bits_data_1,
  input  [31:0] io_in_1_bits_data_2,
  input  [31:0] io_in_1_bits_data_3,
  input  [31:0] io_in_1_bits_data_4,
  input  [31:0] io_in_1_bits_data_5,
  input  [31:0] io_in_1_bits_data_6,
  input  [31:0] io_in_1_bits_data_7,
  input  [31:0] io_in_1_bits_data_8,
  input  [31:0] io_in_1_bits_data_9,
  input  [31:0] io_in_1_bits_data_10,
  input  [31:0] io_in_1_bits_data_11,
  input  [31:0] io_in_1_bits_data_12,
  input  [31:0] io_in_1_bits_data_13,
  input  [31:0] io_in_1_bits_data_14,
  input  [31:0] io_in_1_bits_data_15,
  input  [31:0] io_in_1_bits_data_16,
  input  [31:0] io_in_1_bits_data_17,
  input  [31:0] io_in_1_bits_data_18,
  input  [31:0] io_in_1_bits_data_19,
  input  [31:0] io_in_1_bits_data_20,
  input  [31:0] io_in_1_bits_data_21,
  input  [31:0] io_in_1_bits_data_22,
  input  [31:0] io_in_1_bits_data_23,
  input  [31:0] io_in_1_bits_data_24,
  input  [31:0] io_in_1_bits_data_25,
  input  [31:0] io_in_1_bits_data_26,
  input  [31:0] io_in_1_bits_data_27,
  input  [31:0] io_in_1_bits_data_28,
  input  [31:0] io_in_1_bits_data_29,
  input  [31:0] io_in_1_bits_data_30,
  input  [31:0] io_in_1_bits_data_31,
  input  [31:0] io_in_1_bits_keepWords,
  input         io_out_ready,
  output        io_out_valid,
  output [63:0] io_out_bits_address,
  output [63:0] io_out_bits_endAddress,
  output [31:0] io_out_bits_data_0,
  output [31:0] io_out_bits_data_1,
  output [31:0] io_out_bits_data_2,
  output [31:0] io_out_bits_data_3,
  output [31:0] io_out_bits_data_4,
  output [31:0] io_out_bits_data_5,
  output [31:0] io_out_bits_data_6,
  output [31:0] io_out_bits_data_7,
  output [31:0] io_out_bits_data_8,
  output [31:0] io_out_bits_data_9,
  output [31:0] io_out_bits_data_10,
  output [31:0] io_out_bits_data_11,
  output [31:0] io_out_bits_data_12,
  output [31:0] io_out_bits_data_13,
  output [31:0] io_out_bits_data_14,
  output [31:0] io_out_bits_data_15,
  output [31:0] io_out_bits_data_16,
  output [31:0] io_out_bits_data_17,
  output [31:0] io_out_bits_data_18,
  output [31:0] io_out_bits_data_19,
  output [31:0] io_out_bits_data_20,
  output [31:0] io_out_bits_data_21,
  output [31:0] io_out_bits_data_22,
  output [31:0] io_out_bits_data_23,
  output [31:0] io_out_bits_data_24,
  output [31:0] io_out_bits_data_25,
  output [31:0] io_out_bits_data_26,
  output [31:0] io_out_bits_data_27,
  output [31:0] io_out_bits_data_28,
  output [31:0] io_out_bits_data_29,
  output [31:0] io_out_bits_data_30,
  output [31:0] io_out_bits_data_31,
  output [31:0] io_out_bits_keepWords
);
  wire  grant_1 = ~io_in_0_valid;
  assign io_in_0_ready = io_out_ready;
  assign io_in_1_ready = grant_1 & io_out_ready;
  assign io_out_valid = ~grant_1 | io_in_1_valid;
  assign io_out_bits_address = io_in_0_valid ? io_in_0_bits_address : io_in_1_bits_address;
  assign io_out_bits_endAddress = io_in_0_valid ? io_in_0_bits_endAddress : io_in_1_bits_endAddress;
  assign io_out_bits_data_0 = io_in_0_valid ? io_in_0_bits_data_0 : io_in_1_bits_data_0;
  assign io_out_bits_data_1 = io_in_0_valid ? io_in_0_bits_data_1 : io_in_1_bits_data_1;
  assign io_out_bits_data_2 = io_in_0_valid ? io_in_0_bits_data_2 : io_in_1_bits_data_2;
  assign io_out_bits_data_3 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_3;
  assign io_out_bits_data_4 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_4;
  assign io_out_bits_data_5 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_5;
  assign io_out_bits_data_6 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_6;
  assign io_out_bits_data_7 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_7;
  assign io_out_bits_data_8 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_8;
  assign io_out_bits_data_9 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_9;
  assign io_out_bits_data_10 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_10;
  assign io_out_bits_data_11 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_11;
  assign io_out_bits_data_12 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_12;
  assign io_out_bits_data_13 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_13;
  assign io_out_bits_data_14 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_14;
  assign io_out_bits_data_15 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_15;
  assign io_out_bits_data_16 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_16;
  assign io_out_bits_data_17 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_17;
  assign io_out_bits_data_18 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_18;
  assign io_out_bits_data_19 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_19;
  assign io_out_bits_data_20 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_20;
  assign io_out_bits_data_21 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_21;
  assign io_out_bits_data_22 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_22;
  assign io_out_bits_data_23 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_23;
  assign io_out_bits_data_24 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_24;
  assign io_out_bits_data_25 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_25;
  assign io_out_bits_data_26 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_26;
  assign io_out_bits_data_27 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_27;
  assign io_out_bits_data_28 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_28;
  assign io_out_bits_data_29 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_29;
  assign io_out_bits_data_30 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_30;
  assign io_out_bits_data_31 = io_in_0_valid ? 32'h0 : io_in_1_bits_data_31;
  assign io_out_bits_keepWords = io_in_0_valid ? io_in_0_bits_keepWords : io_in_1_bits_keepWords;
endmodule
module Queue_3(
  input         clock,
  input         reset,
  output        io_enq_ready,
  input         io_enq_valid,
  input  [63:0] io_enq_bits_address,
  input  [63:0] io_enq_bits_endAddress,
  input  [31:0] io_enq_bits_data_0,
  input  [31:0] io_enq_bits_data_1,
  input  [31:0] io_enq_bits_data_2,
  input  [31:0] io_enq_bits_data_3,
  input  [31:0] io_enq_bits_data_4,
  input  [31:0] io_enq_bits_data_5,
  input  [31:0] io_enq_bits_data_6,
  input  [31:0] io_enq_bits_data_7,
  input  [31:0] io_enq_bits_data_8,
  input  [31:0] io_enq_bits_data_9,
  input  [31:0] io_enq_bits_data_10,
  input  [31:0] io_enq_bits_data_11,
  input  [31:0] io_enq_bits_data_12,
  input  [31:0] io_enq_bits_data_13,
  input  [31:0] io_enq_bits_data_14,
  input  [31:0] io_enq_bits_data_15,
  input  [31:0] io_enq_bits_data_16,
  input  [31:0] io_enq_bits_data_17,
  input  [31:0] io_enq_bits_data_18,
  input  [31:0] io_enq_bits_data_19,
  input  [31:0] io_enq_bits_data_20,
  input  [31:0] io_enq_bits_data_21,
  input  [31:0] io_enq_bits_data_22,
  input  [31:0] io_enq_bits_data_23,
  input  [31:0] io_enq_bits_data_24,
  input  [31:0] io_enq_bits_data_25,
  input  [31:0] io_enq_bits_data_26,
  input  [31:0] io_enq_bits_data_27,
  input  [31:0] io_enq_bits_data_28,
  input  [31:0] io_enq_bits_data_29,
  input  [31:0] io_enq_bits_data_30,
  input  [31:0] io_enq_bits_data_31,
  input  [31:0] io_enq_bits_keepWords,
  input         io_deq_ready,
  output        io_deq_valid,
  output [63:0] io_deq_bits_address,
  output [63:0] io_deq_bits_endAddress,
  output [31:0] io_deq_bits_data_0,
  output [31:0] io_deq_bits_data_1,
  output [31:0] io_deq_bits_data_2,
  output [31:0] io_deq_bits_data_3,
  output [31:0] io_deq_bits_data_4,
  output [31:0] io_deq_bits_data_5,
  output [31:0] io_deq_bits_data_6,
  output [31:0] io_deq_bits_data_7,
  output [31:0] io_deq_bits_data_8,
  output [31:0] io_deq_bits_data_9,
  output [31:0] io_deq_bits_data_10,
  output [31:0] io_deq_bits_data_11,
  output [31:0] io_deq_bits_data_12,
  output [31:0] io_deq_bits_data_13,
  output [31:0] io_deq_bits_data_14,
  output [31:0] io_deq_bits_data_15,
  output [31:0] io_deq_bits_data_16,
  output [31:0] io_deq_bits_data_17,
  output [31:0] io_deq_bits_data_18,
  output [31:0] io_deq_bits_data_19,
  output [31:0] io_deq_bits_data_20,
  output [31:0] io_deq_bits_data_21,
  output [31:0] io_deq_bits_data_22,
  output [31:0] io_deq_bits_data_23,
  output [31:0] io_deq_bits_data_24,
  output [31:0] io_deq_bits_data_25,
  output [31:0] io_deq_bits_data_26,
  output [31:0] io_deq_bits_data_27,
  output [31:0] io_deq_bits_data_28,
  output [31:0] io_deq_bits_data_29,
  output [31:0] io_deq_bits_data_30,
  output [31:0] io_deq_bits_data_31,
  output [31:0] io_deq_bits_keepWords,
  output [1:0]  io_count
);
`ifdef RANDOMIZE_MEM_INIT
  reg [63:0] _RAND_0;
  reg [63:0] _RAND_1;
  reg [31:0] _RAND_2;
  reg [31:0] _RAND_3;
  reg [31:0] _RAND_4;
  reg [31:0] _RAND_5;
  reg [31:0] _RAND_6;
  reg [31:0] _RAND_7;
  reg [31:0] _RAND_8;
  reg [31:0] _RAND_9;
  reg [31:0] _RAND_10;
  reg [31:0] _RAND_11;
  reg [31:0] _RAND_12;
  reg [31:0] _RAND_13;
  reg [31:0] _RAND_14;
  reg [31:0] _RAND_15;
  reg [31:0] _RAND_16;
  reg [31:0] _RAND_17;
  reg [31:0] _RAND_18;
  reg [31:0] _RAND_19;
  reg [31:0] _RAND_20;
  reg [31:0] _RAND_21;
  reg [31:0] _RAND_22;
  reg [31:0] _RAND_23;
  reg [31:0] _RAND_24;
  reg [31:0] _RAND_25;
  reg [31:0] _RAND_26;
  reg [31:0] _RAND_27;
  reg [31:0] _RAND_28;
  reg [31:0] _RAND_29;
  reg [31:0] _RAND_30;
  reg [31:0] _RAND_31;
  reg [31:0] _RAND_32;
  reg [31:0] _RAND_33;
  reg [31:0] _RAND_34;
`endif // RANDOMIZE_MEM_INIT
`ifdef RANDOMIZE_REG_INIT
  reg [31:0] _RAND_35;
  reg [31:0] _RAND_36;
  reg [31:0] _RAND_37;
`endif // RANDOMIZE_REG_INIT
  reg [63:0] ram_address [0:1];
  wire  ram_address_io_deq_bits_MPORT_en;
  wire  ram_address_io_deq_bits_MPORT_addr;
  wire [63:0] ram_address_io_deq_bits_MPORT_data;
  wire [63:0] ram_address_MPORT_data;
  wire  ram_address_MPORT_addr;
  wire  ram_address_MPORT_mask;
  wire  ram_address_MPORT_en;
  reg [63:0] ram_endAddress [0:1];
  wire  ram_endAddress_io_deq_bits_MPORT_en;
  wire  ram_endAddress_io_deq_bits_MPORT_addr;
  wire [63:0] ram_endAddress_io_deq_bits_MPORT_data;
  wire [63:0] ram_endAddress_MPORT_data;
  wire  ram_endAddress_MPORT_addr;
  wire  ram_endAddress_MPORT_mask;
  wire  ram_endAddress_MPORT_en;
  reg [31:0] ram_data_0 [0:1];
  wire  ram_data_0_io_deq_bits_MPORT_en;
  wire  ram_data_0_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_0_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_0_MPORT_data;
  wire  ram_data_0_MPORT_addr;
  wire  ram_data_0_MPORT_mask;
  wire  ram_data_0_MPORT_en;
  reg [31:0] ram_data_1 [0:1];
  wire  ram_data_1_io_deq_bits_MPORT_en;
  wire  ram_data_1_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_1_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_1_MPORT_data;
  wire  ram_data_1_MPORT_addr;
  wire  ram_data_1_MPORT_mask;
  wire  ram_data_1_MPORT_en;
  reg [31:0] ram_data_2 [0:1];
  wire  ram_data_2_io_deq_bits_MPORT_en;
  wire  ram_data_2_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_2_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_2_MPORT_data;
  wire  ram_data_2_MPORT_addr;
  wire  ram_data_2_MPORT_mask;
  wire  ram_data_2_MPORT_en;
  reg [31:0] ram_data_3 [0:1];
  wire  ram_data_3_io_deq_bits_MPORT_en;
  wire  ram_data_3_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_3_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_3_MPORT_data;
  wire  ram_data_3_MPORT_addr;
  wire  ram_data_3_MPORT_mask;
  wire  ram_data_3_MPORT_en;
  reg [31:0] ram_data_4 [0:1];
  wire  ram_data_4_io_deq_bits_MPORT_en;
  wire  ram_data_4_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_4_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_4_MPORT_data;
  wire  ram_data_4_MPORT_addr;
  wire  ram_data_4_MPORT_mask;
  wire  ram_data_4_MPORT_en;
  reg [31:0] ram_data_5 [0:1];
  wire  ram_data_5_io_deq_bits_MPORT_en;
  wire  ram_data_5_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_5_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_5_MPORT_data;
  wire  ram_data_5_MPORT_addr;
  wire  ram_data_5_MPORT_mask;
  wire  ram_data_5_MPORT_en;
  reg [31:0] ram_data_6 [0:1];
  wire  ram_data_6_io_deq_bits_MPORT_en;
  wire  ram_data_6_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_6_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_6_MPORT_data;
  wire  ram_data_6_MPORT_addr;
  wire  ram_data_6_MPORT_mask;
  wire  ram_data_6_MPORT_en;
  reg [31:0] ram_data_7 [0:1];
  wire  ram_data_7_io_deq_bits_MPORT_en;
  wire  ram_data_7_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_7_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_7_MPORT_data;
  wire  ram_data_7_MPORT_addr;
  wire  ram_data_7_MPORT_mask;
  wire  ram_data_7_MPORT_en;
  reg [31:0] ram_data_8 [0:1];
  wire  ram_data_8_io_deq_bits_MPORT_en;
  wire  ram_data_8_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_8_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_8_MPORT_data;
  wire  ram_data_8_MPORT_addr;
  wire  ram_data_8_MPORT_mask;
  wire  ram_data_8_MPORT_en;
  reg [31:0] ram_data_9 [0:1];
  wire  ram_data_9_io_deq_bits_MPORT_en;
  wire  ram_data_9_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_9_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_9_MPORT_data;
  wire  ram_data_9_MPORT_addr;
  wire  ram_data_9_MPORT_mask;
  wire  ram_data_9_MPORT_en;
  reg [31:0] ram_data_10 [0:1];
  wire  ram_data_10_io_deq_bits_MPORT_en;
  wire  ram_data_10_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_10_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_10_MPORT_data;
  wire  ram_data_10_MPORT_addr;
  wire  ram_data_10_MPORT_mask;
  wire  ram_data_10_MPORT_en;
  reg [31:0] ram_data_11 [0:1];
  wire  ram_data_11_io_deq_bits_MPORT_en;
  wire  ram_data_11_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_11_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_11_MPORT_data;
  wire  ram_data_11_MPORT_addr;
  wire  ram_data_11_MPORT_mask;
  wire  ram_data_11_MPORT_en;
  reg [31:0] ram_data_12 [0:1];
  wire  ram_data_12_io_deq_bits_MPORT_en;
  wire  ram_data_12_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_12_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_12_MPORT_data;
  wire  ram_data_12_MPORT_addr;
  wire  ram_data_12_MPORT_mask;
  wire  ram_data_12_MPORT_en;
  reg [31:0] ram_data_13 [0:1];
  wire  ram_data_13_io_deq_bits_MPORT_en;
  wire  ram_data_13_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_13_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_13_MPORT_data;
  wire  ram_data_13_MPORT_addr;
  wire  ram_data_13_MPORT_mask;
  wire  ram_data_13_MPORT_en;
  reg [31:0] ram_data_14 [0:1];
  wire  ram_data_14_io_deq_bits_MPORT_en;
  wire  ram_data_14_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_14_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_14_MPORT_data;
  wire  ram_data_14_MPORT_addr;
  wire  ram_data_14_MPORT_mask;
  wire  ram_data_14_MPORT_en;
  reg [31:0] ram_data_15 [0:1];
  wire  ram_data_15_io_deq_bits_MPORT_en;
  wire  ram_data_15_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_15_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_15_MPORT_data;
  wire  ram_data_15_MPORT_addr;
  wire  ram_data_15_MPORT_mask;
  wire  ram_data_15_MPORT_en;
  reg [31:0] ram_data_16 [0:1];
  wire  ram_data_16_io_deq_bits_MPORT_en;
  wire  ram_data_16_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_16_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_16_MPORT_data;
  wire  ram_data_16_MPORT_addr;
  wire  ram_data_16_MPORT_mask;
  wire  ram_data_16_MPORT_en;
  reg [31:0] ram_data_17 [0:1];
  wire  ram_data_17_io_deq_bits_MPORT_en;
  wire  ram_data_17_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_17_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_17_MPORT_data;
  wire  ram_data_17_MPORT_addr;
  wire  ram_data_17_MPORT_mask;
  wire  ram_data_17_MPORT_en;
  reg [31:0] ram_data_18 [0:1];
  wire  ram_data_18_io_deq_bits_MPORT_en;
  wire  ram_data_18_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_18_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_18_MPORT_data;
  wire  ram_data_18_MPORT_addr;
  wire  ram_data_18_MPORT_mask;
  wire  ram_data_18_MPORT_en;
  reg [31:0] ram_data_19 [0:1];
  wire  ram_data_19_io_deq_bits_MPORT_en;
  wire  ram_data_19_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_19_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_19_MPORT_data;
  wire  ram_data_19_MPORT_addr;
  wire  ram_data_19_MPORT_mask;
  wire  ram_data_19_MPORT_en;
  reg [31:0] ram_data_20 [0:1];
  wire  ram_data_20_io_deq_bits_MPORT_en;
  wire  ram_data_20_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_20_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_20_MPORT_data;
  wire  ram_data_20_MPORT_addr;
  wire  ram_data_20_MPORT_mask;
  wire  ram_data_20_MPORT_en;
  reg [31:0] ram_data_21 [0:1];
  wire  ram_data_21_io_deq_bits_MPORT_en;
  wire  ram_data_21_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_21_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_21_MPORT_data;
  wire  ram_data_21_MPORT_addr;
  wire  ram_data_21_MPORT_mask;
  wire  ram_data_21_MPORT_en;
  reg [31:0] ram_data_22 [0:1];
  wire  ram_data_22_io_deq_bits_MPORT_en;
  wire  ram_data_22_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_22_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_22_MPORT_data;
  wire  ram_data_22_MPORT_addr;
  wire  ram_data_22_MPORT_mask;
  wire  ram_data_22_MPORT_en;
  reg [31:0] ram_data_23 [0:1];
  wire  ram_data_23_io_deq_bits_MPORT_en;
  wire  ram_data_23_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_23_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_23_MPORT_data;
  wire  ram_data_23_MPORT_addr;
  wire  ram_data_23_MPORT_mask;
  wire  ram_data_23_MPORT_en;
  reg [31:0] ram_data_24 [0:1];
  wire  ram_data_24_io_deq_bits_MPORT_en;
  wire  ram_data_24_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_24_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_24_MPORT_data;
  wire  ram_data_24_MPORT_addr;
  wire  ram_data_24_MPORT_mask;
  wire  ram_data_24_MPORT_en;
  reg [31:0] ram_data_25 [0:1];
  wire  ram_data_25_io_deq_bits_MPORT_en;
  wire  ram_data_25_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_25_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_25_MPORT_data;
  wire  ram_data_25_MPORT_addr;
  wire  ram_data_25_MPORT_mask;
  wire  ram_data_25_MPORT_en;
  reg [31:0] ram_data_26 [0:1];
  wire  ram_data_26_io_deq_bits_MPORT_en;
  wire  ram_data_26_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_26_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_26_MPORT_data;
  wire  ram_data_26_MPORT_addr;
  wire  ram_data_26_MPORT_mask;
  wire  ram_data_26_MPORT_en;
  reg [31:0] ram_data_27 [0:1];
  wire  ram_data_27_io_deq_bits_MPORT_en;
  wire  ram_data_27_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_27_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_27_MPORT_data;
  wire  ram_data_27_MPORT_addr;
  wire  ram_data_27_MPORT_mask;
  wire  ram_data_27_MPORT_en;
  reg [31:0] ram_data_28 [0:1];
  wire  ram_data_28_io_deq_bits_MPORT_en;
  wire  ram_data_28_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_28_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_28_MPORT_data;
  wire  ram_data_28_MPORT_addr;
  wire  ram_data_28_MPORT_mask;
  wire  ram_data_28_MPORT_en;
  reg [31:0] ram_data_29 [0:1];
  wire  ram_data_29_io_deq_bits_MPORT_en;
  wire  ram_data_29_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_29_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_29_MPORT_data;
  wire  ram_data_29_MPORT_addr;
  wire  ram_data_29_MPORT_mask;
  wire  ram_data_29_MPORT_en;
  reg [31:0] ram_data_30 [0:1];
  wire  ram_data_30_io_deq_bits_MPORT_en;
  wire  ram_data_30_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_30_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_30_MPORT_data;
  wire  ram_data_30_MPORT_addr;
  wire  ram_data_30_MPORT_mask;
  wire  ram_data_30_MPORT_en;
  reg [31:0] ram_data_31 [0:1];
  wire  ram_data_31_io_deq_bits_MPORT_en;
  wire  ram_data_31_io_deq_bits_MPORT_addr;
  wire [31:0] ram_data_31_io_deq_bits_MPORT_data;
  wire [31:0] ram_data_31_MPORT_data;
  wire  ram_data_31_MPORT_addr;
  wire  ram_data_31_MPORT_mask;
  wire  ram_data_31_MPORT_en;
  reg [31:0] ram_keepWords [0:1];
  wire  ram_keepWords_io_deq_bits_MPORT_en;
  wire  ram_keepWords_io_deq_bits_MPORT_addr;
  wire [31:0] ram_keepWords_io_deq_bits_MPORT_data;
  wire [31:0] ram_keepWords_MPORT_data;
  wire  ram_keepWords_MPORT_addr;
  wire  ram_keepWords_MPORT_mask;
  wire  ram_keepWords_MPORT_en;
  reg  enq_ptr_value;
  reg  deq_ptr_value;
  reg  maybe_full;
  wire  ptr_match = enq_ptr_value == deq_ptr_value;
  wire  empty = ptr_match & ~maybe_full;
  wire  full = ptr_match & maybe_full;
  wire  do_enq = io_enq_ready & io_enq_valid;
  wire  do_deq = io_deq_ready & io_deq_valid;
  wire  ptr_diff = enq_ptr_value - deq_ptr_value;
  wire [1:0] _io_count_T_1 = maybe_full & ptr_match ? 2'h2 : 2'h0;
  wire [1:0] _GEN_45 = {{1'd0}, ptr_diff};
  assign ram_address_io_deq_bits_MPORT_en = 1'h1;
  assign ram_address_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_address_io_deq_bits_MPORT_data = ram_address[ram_address_io_deq_bits_MPORT_addr];
  assign ram_address_MPORT_data = io_enq_bits_address;
  assign ram_address_MPORT_addr = enq_ptr_value;
  assign ram_address_MPORT_mask = 1'h1;
  assign ram_address_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_endAddress_io_deq_bits_MPORT_en = 1'h1;
  assign ram_endAddress_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_endAddress_io_deq_bits_MPORT_data = ram_endAddress[ram_endAddress_io_deq_bits_MPORT_addr];
  assign ram_endAddress_MPORT_data = io_enq_bits_endAddress;
  assign ram_endAddress_MPORT_addr = enq_ptr_value;
  assign ram_endAddress_MPORT_mask = 1'h1;
  assign ram_endAddress_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_0_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_0_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_0_io_deq_bits_MPORT_data = ram_data_0[ram_data_0_io_deq_bits_MPORT_addr];
  assign ram_data_0_MPORT_data = io_enq_bits_data_0;
  assign ram_data_0_MPORT_addr = enq_ptr_value;
  assign ram_data_0_MPORT_mask = 1'h1;
  assign ram_data_0_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_1_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_1_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_1_io_deq_bits_MPORT_data = ram_data_1[ram_data_1_io_deq_bits_MPORT_addr];
  assign ram_data_1_MPORT_data = io_enq_bits_data_1;
  assign ram_data_1_MPORT_addr = enq_ptr_value;
  assign ram_data_1_MPORT_mask = 1'h1;
  assign ram_data_1_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_2_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_2_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_2_io_deq_bits_MPORT_data = ram_data_2[ram_data_2_io_deq_bits_MPORT_addr];
  assign ram_data_2_MPORT_data = io_enq_bits_data_2;
  assign ram_data_2_MPORT_addr = enq_ptr_value;
  assign ram_data_2_MPORT_mask = 1'h1;
  assign ram_data_2_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_3_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_3_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_3_io_deq_bits_MPORT_data = ram_data_3[ram_data_3_io_deq_bits_MPORT_addr];
  assign ram_data_3_MPORT_data = io_enq_bits_data_3;
  assign ram_data_3_MPORT_addr = enq_ptr_value;
  assign ram_data_3_MPORT_mask = 1'h1;
  assign ram_data_3_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_4_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_4_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_4_io_deq_bits_MPORT_data = ram_data_4[ram_data_4_io_deq_bits_MPORT_addr];
  assign ram_data_4_MPORT_data = io_enq_bits_data_4;
  assign ram_data_4_MPORT_addr = enq_ptr_value;
  assign ram_data_4_MPORT_mask = 1'h1;
  assign ram_data_4_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_5_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_5_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_5_io_deq_bits_MPORT_data = ram_data_5[ram_data_5_io_deq_bits_MPORT_addr];
  assign ram_data_5_MPORT_data = io_enq_bits_data_5;
  assign ram_data_5_MPORT_addr = enq_ptr_value;
  assign ram_data_5_MPORT_mask = 1'h1;
  assign ram_data_5_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_6_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_6_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_6_io_deq_bits_MPORT_data = ram_data_6[ram_data_6_io_deq_bits_MPORT_addr];
  assign ram_data_6_MPORT_data = io_enq_bits_data_6;
  assign ram_data_6_MPORT_addr = enq_ptr_value;
  assign ram_data_6_MPORT_mask = 1'h1;
  assign ram_data_6_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_7_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_7_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_7_io_deq_bits_MPORT_data = ram_data_7[ram_data_7_io_deq_bits_MPORT_addr];
  assign ram_data_7_MPORT_data = io_enq_bits_data_7;
  assign ram_data_7_MPORT_addr = enq_ptr_value;
  assign ram_data_7_MPORT_mask = 1'h1;
  assign ram_data_7_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_8_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_8_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_8_io_deq_bits_MPORT_data = ram_data_8[ram_data_8_io_deq_bits_MPORT_addr];
  assign ram_data_8_MPORT_data = io_enq_bits_data_8;
  assign ram_data_8_MPORT_addr = enq_ptr_value;
  assign ram_data_8_MPORT_mask = 1'h1;
  assign ram_data_8_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_9_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_9_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_9_io_deq_bits_MPORT_data = ram_data_9[ram_data_9_io_deq_bits_MPORT_addr];
  assign ram_data_9_MPORT_data = io_enq_bits_data_9;
  assign ram_data_9_MPORT_addr = enq_ptr_value;
  assign ram_data_9_MPORT_mask = 1'h1;
  assign ram_data_9_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_10_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_10_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_10_io_deq_bits_MPORT_data = ram_data_10[ram_data_10_io_deq_bits_MPORT_addr];
  assign ram_data_10_MPORT_data = io_enq_bits_data_10;
  assign ram_data_10_MPORT_addr = enq_ptr_value;
  assign ram_data_10_MPORT_mask = 1'h1;
  assign ram_data_10_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_11_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_11_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_11_io_deq_bits_MPORT_data = ram_data_11[ram_data_11_io_deq_bits_MPORT_addr];
  assign ram_data_11_MPORT_data = io_enq_bits_data_11;
  assign ram_data_11_MPORT_addr = enq_ptr_value;
  assign ram_data_11_MPORT_mask = 1'h1;
  assign ram_data_11_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_12_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_12_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_12_io_deq_bits_MPORT_data = ram_data_12[ram_data_12_io_deq_bits_MPORT_addr];
  assign ram_data_12_MPORT_data = io_enq_bits_data_12;
  assign ram_data_12_MPORT_addr = enq_ptr_value;
  assign ram_data_12_MPORT_mask = 1'h1;
  assign ram_data_12_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_13_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_13_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_13_io_deq_bits_MPORT_data = ram_data_13[ram_data_13_io_deq_bits_MPORT_addr];
  assign ram_data_13_MPORT_data = io_enq_bits_data_13;
  assign ram_data_13_MPORT_addr = enq_ptr_value;
  assign ram_data_13_MPORT_mask = 1'h1;
  assign ram_data_13_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_14_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_14_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_14_io_deq_bits_MPORT_data = ram_data_14[ram_data_14_io_deq_bits_MPORT_addr];
  assign ram_data_14_MPORT_data = io_enq_bits_data_14;
  assign ram_data_14_MPORT_addr = enq_ptr_value;
  assign ram_data_14_MPORT_mask = 1'h1;
  assign ram_data_14_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_15_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_15_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_15_io_deq_bits_MPORT_data = ram_data_15[ram_data_15_io_deq_bits_MPORT_addr];
  assign ram_data_15_MPORT_data = io_enq_bits_data_15;
  assign ram_data_15_MPORT_addr = enq_ptr_value;
  assign ram_data_15_MPORT_mask = 1'h1;
  assign ram_data_15_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_16_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_16_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_16_io_deq_bits_MPORT_data = ram_data_16[ram_data_16_io_deq_bits_MPORT_addr];
  assign ram_data_16_MPORT_data = io_enq_bits_data_16;
  assign ram_data_16_MPORT_addr = enq_ptr_value;
  assign ram_data_16_MPORT_mask = 1'h1;
  assign ram_data_16_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_17_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_17_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_17_io_deq_bits_MPORT_data = ram_data_17[ram_data_17_io_deq_bits_MPORT_addr];
  assign ram_data_17_MPORT_data = io_enq_bits_data_17;
  assign ram_data_17_MPORT_addr = enq_ptr_value;
  assign ram_data_17_MPORT_mask = 1'h1;
  assign ram_data_17_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_18_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_18_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_18_io_deq_bits_MPORT_data = ram_data_18[ram_data_18_io_deq_bits_MPORT_addr];
  assign ram_data_18_MPORT_data = io_enq_bits_data_18;
  assign ram_data_18_MPORT_addr = enq_ptr_value;
  assign ram_data_18_MPORT_mask = 1'h1;
  assign ram_data_18_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_19_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_19_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_19_io_deq_bits_MPORT_data = ram_data_19[ram_data_19_io_deq_bits_MPORT_addr];
  assign ram_data_19_MPORT_data = io_enq_bits_data_19;
  assign ram_data_19_MPORT_addr = enq_ptr_value;
  assign ram_data_19_MPORT_mask = 1'h1;
  assign ram_data_19_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_20_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_20_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_20_io_deq_bits_MPORT_data = ram_data_20[ram_data_20_io_deq_bits_MPORT_addr];
  assign ram_data_20_MPORT_data = io_enq_bits_data_20;
  assign ram_data_20_MPORT_addr = enq_ptr_value;
  assign ram_data_20_MPORT_mask = 1'h1;
  assign ram_data_20_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_21_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_21_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_21_io_deq_bits_MPORT_data = ram_data_21[ram_data_21_io_deq_bits_MPORT_addr];
  assign ram_data_21_MPORT_data = io_enq_bits_data_21;
  assign ram_data_21_MPORT_addr = enq_ptr_value;
  assign ram_data_21_MPORT_mask = 1'h1;
  assign ram_data_21_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_22_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_22_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_22_io_deq_bits_MPORT_data = ram_data_22[ram_data_22_io_deq_bits_MPORT_addr];
  assign ram_data_22_MPORT_data = io_enq_bits_data_22;
  assign ram_data_22_MPORT_addr = enq_ptr_value;
  assign ram_data_22_MPORT_mask = 1'h1;
  assign ram_data_22_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_23_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_23_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_23_io_deq_bits_MPORT_data = ram_data_23[ram_data_23_io_deq_bits_MPORT_addr];
  assign ram_data_23_MPORT_data = io_enq_bits_data_23;
  assign ram_data_23_MPORT_addr = enq_ptr_value;
  assign ram_data_23_MPORT_mask = 1'h1;
  assign ram_data_23_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_24_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_24_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_24_io_deq_bits_MPORT_data = ram_data_24[ram_data_24_io_deq_bits_MPORT_addr];
  assign ram_data_24_MPORT_data = io_enq_bits_data_24;
  assign ram_data_24_MPORT_addr = enq_ptr_value;
  assign ram_data_24_MPORT_mask = 1'h1;
  assign ram_data_24_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_25_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_25_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_25_io_deq_bits_MPORT_data = ram_data_25[ram_data_25_io_deq_bits_MPORT_addr];
  assign ram_data_25_MPORT_data = io_enq_bits_data_25;
  assign ram_data_25_MPORT_addr = enq_ptr_value;
  assign ram_data_25_MPORT_mask = 1'h1;
  assign ram_data_25_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_26_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_26_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_26_io_deq_bits_MPORT_data = ram_data_26[ram_data_26_io_deq_bits_MPORT_addr];
  assign ram_data_26_MPORT_data = io_enq_bits_data_26;
  assign ram_data_26_MPORT_addr = enq_ptr_value;
  assign ram_data_26_MPORT_mask = 1'h1;
  assign ram_data_26_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_27_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_27_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_27_io_deq_bits_MPORT_data = ram_data_27[ram_data_27_io_deq_bits_MPORT_addr];
  assign ram_data_27_MPORT_data = io_enq_bits_data_27;
  assign ram_data_27_MPORT_addr = enq_ptr_value;
  assign ram_data_27_MPORT_mask = 1'h1;
  assign ram_data_27_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_28_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_28_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_28_io_deq_bits_MPORT_data = ram_data_28[ram_data_28_io_deq_bits_MPORT_addr];
  assign ram_data_28_MPORT_data = io_enq_bits_data_28;
  assign ram_data_28_MPORT_addr = enq_ptr_value;
  assign ram_data_28_MPORT_mask = 1'h1;
  assign ram_data_28_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_29_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_29_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_29_io_deq_bits_MPORT_data = ram_data_29[ram_data_29_io_deq_bits_MPORT_addr];
  assign ram_data_29_MPORT_data = io_enq_bits_data_29;
  assign ram_data_29_MPORT_addr = enq_ptr_value;
  assign ram_data_29_MPORT_mask = 1'h1;
  assign ram_data_29_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_30_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_30_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_30_io_deq_bits_MPORT_data = ram_data_30[ram_data_30_io_deq_bits_MPORT_addr];
  assign ram_data_30_MPORT_data = io_enq_bits_data_30;
  assign ram_data_30_MPORT_addr = enq_ptr_value;
  assign ram_data_30_MPORT_mask = 1'h1;
  assign ram_data_30_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_data_31_io_deq_bits_MPORT_en = 1'h1;
  assign ram_data_31_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_data_31_io_deq_bits_MPORT_data = ram_data_31[ram_data_31_io_deq_bits_MPORT_addr];
  assign ram_data_31_MPORT_data = io_enq_bits_data_31;
  assign ram_data_31_MPORT_addr = enq_ptr_value;
  assign ram_data_31_MPORT_mask = 1'h1;
  assign ram_data_31_MPORT_en = io_enq_ready & io_enq_valid;
  assign ram_keepWords_io_deq_bits_MPORT_en = 1'h1;
  assign ram_keepWords_io_deq_bits_MPORT_addr = deq_ptr_value;
  assign ram_keepWords_io_deq_bits_MPORT_data = ram_keepWords[ram_keepWords_io_deq_bits_MPORT_addr];
  assign ram_keepWords_MPORT_data = io_enq_bits_keepWords;
  assign ram_keepWords_MPORT_addr = enq_ptr_value;
  assign ram_keepWords_MPORT_mask = 1'h1;
  assign ram_keepWords_MPORT_en = io_enq_ready & io_enq_valid;
  assign io_enq_ready = ~full;
  assign io_deq_valid = ~empty;
  assign io_deq_bits_address = ram_address_io_deq_bits_MPORT_data;
  assign io_deq_bits_endAddress = ram_endAddress_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_0 = ram_data_0_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_1 = ram_data_1_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_2 = ram_data_2_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_3 = ram_data_3_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_4 = ram_data_4_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_5 = ram_data_5_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_6 = ram_data_6_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_7 = ram_data_7_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_8 = ram_data_8_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_9 = ram_data_9_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_10 = ram_data_10_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_11 = ram_data_11_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_12 = ram_data_12_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_13 = ram_data_13_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_14 = ram_data_14_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_15 = ram_data_15_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_16 = ram_data_16_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_17 = ram_data_17_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_18 = ram_data_18_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_19 = ram_data_19_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_20 = ram_data_20_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_21 = ram_data_21_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_22 = ram_data_22_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_23 = ram_data_23_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_24 = ram_data_24_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_25 = ram_data_25_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_26 = ram_data_26_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_27 = ram_data_27_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_28 = ram_data_28_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_29 = ram_data_29_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_30 = ram_data_30_io_deq_bits_MPORT_data;
  assign io_deq_bits_data_31 = ram_data_31_io_deq_bits_MPORT_data;
  assign io_deq_bits_keepWords = ram_keepWords_io_deq_bits_MPORT_data;
  assign io_count = _io_count_T_1 | _GEN_45;
  always @(posedge clock) begin
    if (ram_address_MPORT_en & ram_address_MPORT_mask) begin
      ram_address[ram_address_MPORT_addr] <= ram_address_MPORT_data;
    end
    if (ram_endAddress_MPORT_en & ram_endAddress_MPORT_mask) begin
      ram_endAddress[ram_endAddress_MPORT_addr] <= ram_endAddress_MPORT_data;
    end
    if (ram_data_0_MPORT_en & ram_data_0_MPORT_mask) begin
      ram_data_0[ram_data_0_MPORT_addr] <= ram_data_0_MPORT_data;
    end
    if (ram_data_1_MPORT_en & ram_data_1_MPORT_mask) begin
      ram_data_1[ram_data_1_MPORT_addr] <= ram_data_1_MPORT_data;
    end
    if (ram_data_2_MPORT_en & ram_data_2_MPORT_mask) begin
      ram_data_2[ram_data_2_MPORT_addr] <= ram_data_2_MPORT_data;
    end
    if (ram_data_3_MPORT_en & ram_data_3_MPORT_mask) begin
      ram_data_3[ram_data_3_MPORT_addr] <= ram_data_3_MPORT_data;
    end
    if (ram_data_4_MPORT_en & ram_data_4_MPORT_mask) begin
      ram_data_4[ram_data_4_MPORT_addr] <= ram_data_4_MPORT_data;
    end
    if (ram_data_5_MPORT_en & ram_data_5_MPORT_mask) begin
      ram_data_5[ram_data_5_MPORT_addr] <= ram_data_5_MPORT_data;
    end
    if (ram_data_6_MPORT_en & ram_data_6_MPORT_mask) begin
      ram_data_6[ram_data_6_MPORT_addr] <= ram_data_6_MPORT_data;
    end
    if (ram_data_7_MPORT_en & ram_data_7_MPORT_mask) begin
      ram_data_7[ram_data_7_MPORT_addr] <= ram_data_7_MPORT_data;
    end
    if (ram_data_8_MPORT_en & ram_data_8_MPORT_mask) begin
      ram_data_8[ram_data_8_MPORT_addr] <= ram_data_8_MPORT_data;
    end
    if (ram_data_9_MPORT_en & ram_data_9_MPORT_mask) begin
      ram_data_9[ram_data_9_MPORT_addr] <= ram_data_9_MPORT_data;
    end
    if (ram_data_10_MPORT_en & ram_data_10_MPORT_mask) begin
      ram_data_10[ram_data_10_MPORT_addr] <= ram_data_10_MPORT_data;
    end
    if (ram_data_11_MPORT_en & ram_data_11_MPORT_mask) begin
      ram_data_11[ram_data_11_MPORT_addr] <= ram_data_11_MPORT_data;
    end
    if (ram_data_12_MPORT_en & ram_data_12_MPORT_mask) begin
      ram_data_12[ram_data_12_MPORT_addr] <= ram_data_12_MPORT_data;
    end
    if (ram_data_13_MPORT_en & ram_data_13_MPORT_mask) begin
      ram_data_13[ram_data_13_MPORT_addr] <= ram_data_13_MPORT_data;
    end
    if (ram_data_14_MPORT_en & ram_data_14_MPORT_mask) begin
      ram_data_14[ram_data_14_MPORT_addr] <= ram_data_14_MPORT_data;
    end
    if (ram_data_15_MPORT_en & ram_data_15_MPORT_mask) begin
      ram_data_15[ram_data_15_MPORT_addr] <= ram_data_15_MPORT_data;
    end
    if (ram_data_16_MPORT_en & ram_data_16_MPORT_mask) begin
      ram_data_16[ram_data_16_MPORT_addr] <= ram_data_16_MPORT_data;
    end
    if (ram_data_17_MPORT_en & ram_data_17_MPORT_mask) begin
      ram_data_17[ram_data_17_MPORT_addr] <= ram_data_17_MPORT_data;
    end
    if (ram_data_18_MPORT_en & ram_data_18_MPORT_mask) begin
      ram_data_18[ram_data_18_MPORT_addr] <= ram_data_18_MPORT_data;
    end
    if (ram_data_19_MPORT_en & ram_data_19_MPORT_mask) begin
      ram_data_19[ram_data_19_MPORT_addr] <= ram_data_19_MPORT_data;
    end
    if (ram_data_20_MPORT_en & ram_data_20_MPORT_mask) begin
      ram_data_20[ram_data_20_MPORT_addr] <= ram_data_20_MPORT_data;
    end
    if (ram_data_21_MPORT_en & ram_data_21_MPORT_mask) begin
      ram_data_21[ram_data_21_MPORT_addr] <= ram_data_21_MPORT_data;
    end
    if (ram_data_22_MPORT_en & ram_data_22_MPORT_mask) begin
      ram_data_22[ram_data_22_MPORT_addr] <= ram_data_22_MPORT_data;
    end
    if (ram_data_23_MPORT_en & ram_data_23_MPORT_mask) begin
      ram_data_23[ram_data_23_MPORT_addr] <= ram_data_23_MPORT_data;
    end
    if (ram_data_24_MPORT_en & ram_data_24_MPORT_mask) begin
      ram_data_24[ram_data_24_MPORT_addr] <= ram_data_24_MPORT_data;
    end
    if (ram_data_25_MPORT_en & ram_data_25_MPORT_mask) begin
      ram_data_25[ram_data_25_MPORT_addr] <= ram_data_25_MPORT_data;
    end
    if (ram_data_26_MPORT_en & ram_data_26_MPORT_mask) begin
      ram_data_26[ram_data_26_MPORT_addr] <= ram_data_26_MPORT_data;
    end
    if (ram_data_27_MPORT_en & ram_data_27_MPORT_mask) begin
      ram_data_27[ram_data_27_MPORT_addr] <= ram_data_27_MPORT_data;
    end
    if (ram_data_28_MPORT_en & ram_data_28_MPORT_mask) begin
      ram_data_28[ram_data_28_MPORT_addr] <= ram_data_28_MPORT_data;
    end
    if (ram_data_29_MPORT_en & ram_data_29_MPORT_mask) begin
      ram_data_29[ram_data_29_MPORT_addr] <= ram_data_29_MPORT_data;
    end
    if (ram_data_30_MPORT_en & ram_data_30_MPORT_mask) begin
      ram_data_30[ram_data_30_MPORT_addr] <= ram_data_30_MPORT_data;
    end
    if (ram_data_31_MPORT_en & ram_data_31_MPORT_mask) begin
      ram_data_31[ram_data_31_MPORT_addr] <= ram_data_31_MPORT_data;
    end
    if (ram_keepWords_MPORT_en & ram_keepWords_MPORT_mask) begin
      ram_keepWords[ram_keepWords_MPORT_addr] <= ram_keepWords_MPORT_data;
    end
    if (reset) begin
      enq_ptr_value <= 1'h0;
    end else if (do_enq) begin
      enq_ptr_value <= enq_ptr_value + 1'h1;
    end
    if (reset) begin
      deq_ptr_value <= 1'h0;
    end else if (do_deq) begin
      deq_ptr_value <= deq_ptr_value + 1'h1;
    end
    if (reset) begin
      maybe_full <= 1'h0;
    end else if (do_enq != do_deq) begin
      maybe_full <= do_enq;
    end
  end
// Register and memory initialization
`ifdef RANDOMIZE_GARBAGE_ASSIGN
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_INVALID_ASSIGN
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_REG_INIT
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_MEM_INIT
`define RANDOMIZE
`endif
`ifndef RANDOM
`define RANDOM $random
`endif
`ifdef RANDOMIZE_MEM_INIT
  integer initvar;
`endif
`ifndef SYNTHESIS
`ifdef FIRRTL_BEFORE_INITIAL
`FIRRTL_BEFORE_INITIAL
`endif
initial begin
  `ifdef RANDOMIZE
    `ifdef INIT_RANDOM
      `INIT_RANDOM
    `endif
    `ifndef VERILATOR
      `ifdef RANDOMIZE_DELAY
        #`RANDOMIZE_DELAY begin end
      `else
        #0.002 begin end
      `endif
    `endif
`ifdef RANDOMIZE_MEM_INIT
  _RAND_0 = {2{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_address[initvar] = _RAND_0[63:0];
  _RAND_1 = {2{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_endAddress[initvar] = _RAND_1[63:0];
  _RAND_2 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_0[initvar] = _RAND_2[31:0];
  _RAND_3 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_1[initvar] = _RAND_3[31:0];
  _RAND_4 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_2[initvar] = _RAND_4[31:0];
  _RAND_5 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_3[initvar] = _RAND_5[31:0];
  _RAND_6 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_4[initvar] = _RAND_6[31:0];
  _RAND_7 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_5[initvar] = _RAND_7[31:0];
  _RAND_8 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_6[initvar] = _RAND_8[31:0];
  _RAND_9 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_7[initvar] = _RAND_9[31:0];
  _RAND_10 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_8[initvar] = _RAND_10[31:0];
  _RAND_11 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_9[initvar] = _RAND_11[31:0];
  _RAND_12 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_10[initvar] = _RAND_12[31:0];
  _RAND_13 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_11[initvar] = _RAND_13[31:0];
  _RAND_14 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_12[initvar] = _RAND_14[31:0];
  _RAND_15 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_13[initvar] = _RAND_15[31:0];
  _RAND_16 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_14[initvar] = _RAND_16[31:0];
  _RAND_17 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_15[initvar] = _RAND_17[31:0];
  _RAND_18 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_16[initvar] = _RAND_18[31:0];
  _RAND_19 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_17[initvar] = _RAND_19[31:0];
  _RAND_20 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_18[initvar] = _RAND_20[31:0];
  _RAND_21 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_19[initvar] = _RAND_21[31:0];
  _RAND_22 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_20[initvar] = _RAND_22[31:0];
  _RAND_23 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_21[initvar] = _RAND_23[31:0];
  _RAND_24 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_22[initvar] = _RAND_24[31:0];
  _RAND_25 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_23[initvar] = _RAND_25[31:0];
  _RAND_26 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_24[initvar] = _RAND_26[31:0];
  _RAND_27 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_25[initvar] = _RAND_27[31:0];
  _RAND_28 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_26[initvar] = _RAND_28[31:0];
  _RAND_29 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_27[initvar] = _RAND_29[31:0];
  _RAND_30 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_28[initvar] = _RAND_30[31:0];
  _RAND_31 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_29[initvar] = _RAND_31[31:0];
  _RAND_32 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_30[initvar] = _RAND_32[31:0];
  _RAND_33 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_data_31[initvar] = _RAND_33[31:0];
  _RAND_34 = {1{`RANDOM}};
  for (initvar = 0; initvar < 2; initvar = initvar+1)
    ram_keepWords[initvar] = _RAND_34[31:0];
`endif // RANDOMIZE_MEM_INIT
`ifdef RANDOMIZE_REG_INIT
  _RAND_35 = {1{`RANDOM}};
  enq_ptr_value = _RAND_35[0:0];
  _RAND_36 = {1{`RANDOM}};
  deq_ptr_value = _RAND_36[0:0];
  _RAND_37 = {1{`RANDOM}};
  maybe_full = _RAND_37[0:0];
`endif // RANDOMIZE_REG_INIT
  `endif // RANDOMIZE
end // initial
`ifdef FIRRTL_AFTER_INITIAL
`FIRRTL_AFTER_INITIAL
`endif
`endif // SYNTHESIS
endmodule
module FlowSZCore(
  input           clock,
  input           reset,
  output          io_cfg_ready,
  input           io_cfg_valid,
  input  [31:0]   io_cfg_bits_n,
  input  [31:0]   io_cfg_bits_ebBits,
  input  [7:0]    io_cfg_bits_version,
  input  [63:0]   io_cfg_bits_outputCapacityBytes,
  output          io_in_ready,
  input           io_in_valid,
  input  [31:0]   io_in_bits_values_0,
  input  [31:0]   io_in_bits_values_1,
  input  [31:0]   io_in_bits_values_2,
  input  [31:0]   io_in_bits_values_3,
  input  [31:0]   io_in_bits_values_4,
  input  [31:0]   io_in_bits_values_5,
  input  [31:0]   io_in_bits_values_6,
  input  [31:0]   io_in_bits_values_7,
  input  [31:0]   io_in_bits_values_8,
  input  [31:0]   io_in_bits_values_9,
  input  [31:0]   io_in_bits_values_10,
  input  [31:0]   io_in_bits_values_11,
  input  [31:0]   io_in_bits_values_12,
  input  [31:0]   io_in_bits_values_13,
  input  [31:0]   io_in_bits_values_14,
  input  [31:0]   io_in_bits_values_15,
  input  [15:0]   io_in_bits_keep,
  input           io_in_bits_last,
  input           io_write_ready,
  output          io_write_valid,
  output [63:0]   io_write_bits_address,
  output [1023:0] io_write_bits_data,
  output [127:0]  io_write_bits_keep,
  input           io_result_ready,
  output          io_result_valid,
  output          io_result_bits_success,
  output [3:0]    io_result_bits_error,
  output [63:0]   io_result_bits_compressedBytes,
  output [63:0]   io_result_bits_totalCycles,
  output [63:0]   io_result_bits_firstInputToDoneCycles,
  output [63:0]   io_result_bits_inputCycles,
  output [63:0]   io_result_bits_sourceStallCycles,
  output [63:0]   io_result_bits_inputBackpressureCycles,
  output [63:0]   io_result_bits_paddingCycles,
  output [63:0]   io_result_bits_finalizerBusyCycles,
  output [63:0]   io_result_bits_replayBusyCycles,
  output [63:0]   io_result_bits_packerBusyCycles,
  output [63:0]   io_result_bits_outputCycles,
  output [63:0]   io_result_bits_outputStallCycles,
  output [63:0]   io_result_bits_tileBankStallCycles,
  output [63:0]   io_result_bits_groupBankStallCycles,
  output [31:0]   io_result_bits_acceptedValues,
  output [24:0]   io_result_bits_launchedTiles,
  output [63:0]   io_result_bits_emittedBeats,
  output [63:0]   io_result_bits_emittedBytes,
  input           io_abort,
  output          io_busy
);
`ifdef RANDOMIZE_REG_INIT
  reg [31:0] _RAND_0;
  reg [31:0] _RAND_1;
  reg [31:0] _RAND_2;
  reg [63:0] _RAND_3;
  reg [31:0] _RAND_4;
  reg [31:0] _RAND_5;
  reg [31:0] _RAND_6;
  reg [31:0] _RAND_7;
  reg [31:0] _RAND_8;
  reg [31:0] _RAND_9;
  reg [31:0] _RAND_10;
  reg [31:0] _RAND_11;
  reg [31:0] _RAND_12;
  reg [31:0] _RAND_13;
  reg [31:0] _RAND_14;
  reg [31:0] _RAND_15;
  reg [31:0] _RAND_16;
  reg [31:0] _RAND_17;
  reg [31:0] _RAND_18;
  reg [63:0] _RAND_19;
  reg [63:0] _RAND_20;
  reg [63:0] _RAND_21;
  reg [63:0] _RAND_22;
  reg [63:0] _RAND_23;
  reg [63:0] _RAND_24;
  reg [63:0] _RAND_25;
  reg [63:0] _RAND_26;
  reg [63:0] _RAND_27;
  reg [31:0] _RAND_28;
  reg [31:0] _RAND_29;
  reg [63:0] _RAND_30;
  reg [63:0] _RAND_31;
  reg [63:0] _RAND_32;
  reg [31:0] _RAND_33;
  reg [31:0] _RAND_34;
  reg [31:0] _RAND_35;
  reg [63:0] _RAND_36;
  reg [31:0] _RAND_37;
  reg [31:0] _RAND_38;
  reg [31:0] _RAND_39;
  reg [31:0] _RAND_40;
  reg [31:0] _RAND_41;
  reg [31:0] _RAND_42;
  reg [31:0] _RAND_43;
`endif // RANDOMIZE_REG_INIT
  wire  analyzer_clock;
  wire  analyzer_reset;
  wire  analyzer_io_clear;
  wire  analyzer_io_start;
  wire [8:0] analyzer_io_stepExponentOffset;
  wire  analyzer_io_in_ready;
  wire  analyzer_io_in_valid;
  wire [31:0] analyzer_io_in_bits_values_0;
  wire [31:0] analyzer_io_in_bits_values_1;
  wire [31:0] analyzer_io_in_bits_values_2;
  wire [31:0] analyzer_io_in_bits_values_3;
  wire [31:0] analyzer_io_in_bits_values_4;
  wire [31:0] analyzer_io_in_bits_values_5;
  wire [31:0] analyzer_io_in_bits_values_6;
  wire [31:0] analyzer_io_in_bits_values_7;
  wire [31:0] analyzer_io_in_bits_values_8;
  wire [31:0] analyzer_io_in_bits_values_9;
  wire [31:0] analyzer_io_in_bits_values_10;
  wire [31:0] analyzer_io_in_bits_values_11;
  wire [31:0] analyzer_io_in_bits_values_12;
  wire [31:0] analyzer_io_in_bits_values_13;
  wire [31:0] analyzer_io_in_bits_values_14;
  wire [31:0] analyzer_io_in_bits_values_15;
  wire [15:0] analyzer_io_in_bits_realMask;
  wire [3:0] analyzer_io_in_bits_row;
  wire [24:0] analyzer_io_in_bits_tile;
  wire  analyzer_io_in_bits_lastFrameTile;
  wire  analyzer_io_block_ready;
  wire  analyzer_io_block_valid;
  wire [31:0] analyzer_io_block_bits_residuals_0;
  wire [31:0] analyzer_io_block_bits_residuals_1;
  wire [31:0] analyzer_io_block_bits_residuals_2;
  wire [31:0] analyzer_io_block_bits_residuals_3;
  wire [31:0] analyzer_io_block_bits_residuals_4;
  wire [31:0] analyzer_io_block_bits_residuals_5;
  wire [31:0] analyzer_io_block_bits_residuals_6;
  wire [31:0] analyzer_io_block_bits_residuals_7;
  wire [31:0] analyzer_io_block_bits_residuals_8;
  wire [31:0] analyzer_io_block_bits_residuals_9;
  wire [31:0] analyzer_io_block_bits_residuals_10;
  wire [31:0] analyzer_io_block_bits_residuals_11;
  wire [31:0] analyzer_io_block_bits_residuals_12;
  wire [31:0] analyzer_io_block_bits_residuals_13;
  wire [31:0] analyzer_io_block_bits_residuals_14;
  wire [31:0] analyzer_io_block_bits_residuals_15;
  wire [31:0] analyzer_io_block_bits_residuals_16;
  wire [31:0] analyzer_io_block_bits_residuals_17;
  wire [31:0] analyzer_io_block_bits_residuals_18;
  wire [31:0] analyzer_io_block_bits_residuals_19;
  wire [31:0] analyzer_io_block_bits_residuals_20;
  wire [31:0] analyzer_io_block_bits_residuals_21;
  wire [31:0] analyzer_io_block_bits_residuals_22;
  wire [31:0] analyzer_io_block_bits_residuals_23;
  wire [31:0] analyzer_io_block_bits_residuals_24;
  wire [31:0] analyzer_io_block_bits_residuals_25;
  wire [31:0] analyzer_io_block_bits_residuals_26;
  wire [31:0] analyzer_io_block_bits_residuals_27;
  wire [31:0] analyzer_io_block_bits_residuals_28;
  wire [31:0] analyzer_io_block_bits_residuals_29;
  wire [31:0] analyzer_io_block_bits_residuals_30;
  wire [31:0] analyzer_io_block_bits_residuals_31;
  wire [4:0] analyzer_io_block_bits_rate;
  wire [63:0] analyzer_io_block_bits_address;
  wire  analyzer_io_tileHeader_ready;
  wire  analyzer_io_tileHeader_valid;
  wire [63:0] analyzer_io_tileHeader_bits_address;
  wire [63:0] analyzer_io_tileHeader_bits_endAddress;
  wire [63:0] analyzer_io_tileHeader_bits_descriptors;
  wire [31:0] analyzer_io_tileHeader_bits_anchor;
  wire  analyzer_io_tileHeader_bits_anchored;
  wire  analyzer_io_done_valid;
  wire [63:0] analyzer_io_done_bits_compressedBytes;
  wire  analyzer_io_quantizerError;
  wire  analyzer_io_selectedIntMin;
  wire  analyzer_io_busy;
  wire  packer_clock;
  wire  packer_reset;
  wire  packer_io_clear;
  wire  packer_io_in_ready;
  wire  packer_io_in_valid;
  wire [31:0] packer_io_in_bits_residuals_0;
  wire [31:0] packer_io_in_bits_residuals_1;
  wire [31:0] packer_io_in_bits_residuals_2;
  wire [31:0] packer_io_in_bits_residuals_3;
  wire [31:0] packer_io_in_bits_residuals_4;
  wire [31:0] packer_io_in_bits_residuals_5;
  wire [31:0] packer_io_in_bits_residuals_6;
  wire [31:0] packer_io_in_bits_residuals_7;
  wire [31:0] packer_io_in_bits_residuals_8;
  wire [31:0] packer_io_in_bits_residuals_9;
  wire [31:0] packer_io_in_bits_residuals_10;
  wire [31:0] packer_io_in_bits_residuals_11;
  wire [31:0] packer_io_in_bits_residuals_12;
  wire [31:0] packer_io_in_bits_residuals_13;
  wire [31:0] packer_io_in_bits_residuals_14;
  wire [31:0] packer_io_in_bits_residuals_15;
  wire [31:0] packer_io_in_bits_residuals_16;
  wire [31:0] packer_io_in_bits_residuals_17;
  wire [31:0] packer_io_in_bits_residuals_18;
  wire [31:0] packer_io_in_bits_residuals_19;
  wire [31:0] packer_io_in_bits_residuals_20;
  wire [31:0] packer_io_in_bits_residuals_21;
  wire [31:0] packer_io_in_bits_residuals_22;
  wire [31:0] packer_io_in_bits_residuals_23;
  wire [31:0] packer_io_in_bits_residuals_24;
  wire [31:0] packer_io_in_bits_residuals_25;
  wire [31:0] packer_io_in_bits_residuals_26;
  wire [31:0] packer_io_in_bits_residuals_27;
  wire [31:0] packer_io_in_bits_residuals_28;
  wire [31:0] packer_io_in_bits_residuals_29;
  wire [31:0] packer_io_in_bits_residuals_30;
  wire [31:0] packer_io_in_bits_residuals_31;
  wire [4:0] packer_io_in_bits_rate;
  wire [63:0] packer_io_in_bits_address;
  wire  packer_io_out_ready;
  wire  packer_io_out_valid;
  wire [63:0] packer_io_out_bits_address;
  wire [63:0] packer_io_out_bits_endAddress;
  wire [31:0] packer_io_out_bits_data_0;
  wire [31:0] packer_io_out_bits_data_1;
  wire [31:0] packer_io_out_bits_data_2;
  wire [31:0] packer_io_out_bits_data_3;
  wire [31:0] packer_io_out_bits_data_4;
  wire [31:0] packer_io_out_bits_data_5;
  wire [31:0] packer_io_out_bits_data_6;
  wire [31:0] packer_io_out_bits_data_7;
  wire [31:0] packer_io_out_bits_data_8;
  wire [31:0] packer_io_out_bits_data_9;
  wire [31:0] packer_io_out_bits_data_10;
  wire [31:0] packer_io_out_bits_data_11;
  wire [31:0] packer_io_out_bits_data_12;
  wire [31:0] packer_io_out_bits_data_13;
  wire [31:0] packer_io_out_bits_data_14;
  wire [31:0] packer_io_out_bits_data_15;
  wire [31:0] packer_io_out_bits_data_16;
  wire [31:0] packer_io_out_bits_data_17;
  wire [31:0] packer_io_out_bits_data_18;
  wire [31:0] packer_io_out_bits_data_19;
  wire [31:0] packer_io_out_bits_data_20;
  wire [31:0] packer_io_out_bits_data_21;
  wire [31:0] packer_io_out_bits_data_22;
  wire [31:0] packer_io_out_bits_data_23;
  wire [31:0] packer_io_out_bits_data_24;
  wire [31:0] packer_io_out_bits_data_25;
  wire [31:0] packer_io_out_bits_data_26;
  wire [31:0] packer_io_out_bits_data_27;
  wire [31:0] packer_io_out_bits_data_28;
  wire [31:0] packer_io_out_bits_data_29;
  wire [31:0] packer_io_out_bits_data_30;
  wire [31:0] packer_io_out_bits_data_31;
  wire [31:0] packer_io_out_bits_keepWords;
  wire  packer_io_busy;
  wire  writer_clock;
  wire  writer_reset;
  wire  writer_io_clear;
  wire  writer_io_halt;
  wire  writer_io_start_ready;
  wire  writer_io_start_valid;
  wire [31:0] writer_io_start_bits_n;
  wire [31:0] writer_io_start_bits_ebBits;
  wire [24:0] writer_io_start_bits_numTiles;
  wire [63:0] writer_io_start_bits_outputCapacityBytes;
  wire  writer_io_chunk_ready;
  wire  writer_io_chunk_valid;
  wire [63:0] writer_io_chunk_bits_address;
  wire [63:0] writer_io_chunk_bits_endAddress;
  wire [31:0] writer_io_chunk_bits_data_0;
  wire [31:0] writer_io_chunk_bits_data_1;
  wire [31:0] writer_io_chunk_bits_data_2;
  wire [31:0] writer_io_chunk_bits_data_3;
  wire [31:0] writer_io_chunk_bits_data_4;
  wire [31:0] writer_io_chunk_bits_data_5;
  wire [31:0] writer_io_chunk_bits_data_6;
  wire [31:0] writer_io_chunk_bits_data_7;
  wire [31:0] writer_io_chunk_bits_data_8;
  wire [31:0] writer_io_chunk_bits_data_9;
  wire [31:0] writer_io_chunk_bits_data_10;
  wire [31:0] writer_io_chunk_bits_data_11;
  wire [31:0] writer_io_chunk_bits_data_12;
  wire [31:0] writer_io_chunk_bits_data_13;
  wire [31:0] writer_io_chunk_bits_data_14;
  wire [31:0] writer_io_chunk_bits_data_15;
  wire [31:0] writer_io_chunk_bits_data_16;
  wire [31:0] writer_io_chunk_bits_data_17;
  wire [31:0] writer_io_chunk_bits_data_18;
  wire [31:0] writer_io_chunk_bits_data_19;
  wire [31:0] writer_io_chunk_bits_data_20;
  wire [31:0] writer_io_chunk_bits_data_21;
  wire [31:0] writer_io_chunk_bits_data_22;
  wire [31:0] writer_io_chunk_bits_data_23;
  wire [31:0] writer_io_chunk_bits_data_24;
  wire [31:0] writer_io_chunk_bits_data_25;
  wire [31:0] writer_io_chunk_bits_data_26;
  wire [31:0] writer_io_chunk_bits_data_27;
  wire [31:0] writer_io_chunk_bits_data_28;
  wire [31:0] writer_io_chunk_bits_data_29;
  wire [31:0] writer_io_chunk_bits_data_30;
  wire [31:0] writer_io_chunk_bits_data_31;
  wire [31:0] writer_io_chunk_bits_keepWords;
  wire  writer_io_finish_valid;
  wire [63:0] writer_io_finish_bits;
  wire  writer_io_write_ready;
  wire  writer_io_write_valid;
  wire [63:0] writer_io_write_bits_address;
  wire [1023:0] writer_io_write_bits_data;
  wire [127:0] writer_io_write_bits_keep;
  wire  writer_io_done_valid;
  wire [63:0] writer_io_done_bits;
  wire  writer_io_error_valid;
  wire  writer_io_busy;
  wire  analysisQueue_clock;
  wire  analysisQueue_reset;
  wire  analysisQueue_io_enq_ready;
  wire  analysisQueue_io_enq_valid;
  wire [31:0] analysisQueue_io_enq_bits_values_0;
  wire [31:0] analysisQueue_io_enq_bits_values_1;
  wire [31:0] analysisQueue_io_enq_bits_values_2;
  wire [31:0] analysisQueue_io_enq_bits_values_3;
  wire [31:0] analysisQueue_io_enq_bits_values_4;
  wire [31:0] analysisQueue_io_enq_bits_values_5;
  wire [31:0] analysisQueue_io_enq_bits_values_6;
  wire [31:0] analysisQueue_io_enq_bits_values_7;
  wire [31:0] analysisQueue_io_enq_bits_values_8;
  wire [31:0] analysisQueue_io_enq_bits_values_9;
  wire [31:0] analysisQueue_io_enq_bits_values_10;
  wire [31:0] analysisQueue_io_enq_bits_values_11;
  wire [31:0] analysisQueue_io_enq_bits_values_12;
  wire [31:0] analysisQueue_io_enq_bits_values_13;
  wire [31:0] analysisQueue_io_enq_bits_values_14;
  wire [31:0] analysisQueue_io_enq_bits_values_15;
  wire [15:0] analysisQueue_io_enq_bits_realMask;
  wire [3:0] analysisQueue_io_enq_bits_row;
  wire [24:0] analysisQueue_io_enq_bits_tile;
  wire  analysisQueue_io_enq_bits_lastFrameTile;
  wire  analysisQueue_io_enq_bits_nonFinite;
  wire  analysisQueue_io_deq_ready;
  wire  analysisQueue_io_deq_valid;
  wire [31:0] analysisQueue_io_deq_bits_values_0;
  wire [31:0] analysisQueue_io_deq_bits_values_1;
  wire [31:0] analysisQueue_io_deq_bits_values_2;
  wire [31:0] analysisQueue_io_deq_bits_values_3;
  wire [31:0] analysisQueue_io_deq_bits_values_4;
  wire [31:0] analysisQueue_io_deq_bits_values_5;
  wire [31:0] analysisQueue_io_deq_bits_values_6;
  wire [31:0] analysisQueue_io_deq_bits_values_7;
  wire [31:0] analysisQueue_io_deq_bits_values_8;
  wire [31:0] analysisQueue_io_deq_bits_values_9;
  wire [31:0] analysisQueue_io_deq_bits_values_10;
  wire [31:0] analysisQueue_io_deq_bits_values_11;
  wire [31:0] analysisQueue_io_deq_bits_values_12;
  wire [31:0] analysisQueue_io_deq_bits_values_13;
  wire [31:0] analysisQueue_io_deq_bits_values_14;
  wire [31:0] analysisQueue_io_deq_bits_values_15;
  wire [15:0] analysisQueue_io_deq_bits_realMask;
  wire [3:0] analysisQueue_io_deq_bits_row;
  wire [24:0] analysisQueue_io_deq_bits_tile;
  wire  analysisQueue_io_deq_bits_lastFrameTile;
  wire  analysisQueue_io_deq_bits_nonFinite;
  wire [1:0] analysisQueue_io_count;
  wire  blockQueue_clock;
  wire  blockQueue_reset;
  wire  blockQueue_io_enq_ready;
  wire  blockQueue_io_enq_valid;
  wire [31:0] blockQueue_io_enq_bits_residuals_0;
  wire [31:0] blockQueue_io_enq_bits_residuals_1;
  wire [31:0] blockQueue_io_enq_bits_residuals_2;
  wire [31:0] blockQueue_io_enq_bits_residuals_3;
  wire [31:0] blockQueue_io_enq_bits_residuals_4;
  wire [31:0] blockQueue_io_enq_bits_residuals_5;
  wire [31:0] blockQueue_io_enq_bits_residuals_6;
  wire [31:0] blockQueue_io_enq_bits_residuals_7;
  wire [31:0] blockQueue_io_enq_bits_residuals_8;
  wire [31:0] blockQueue_io_enq_bits_residuals_9;
  wire [31:0] blockQueue_io_enq_bits_residuals_10;
  wire [31:0] blockQueue_io_enq_bits_residuals_11;
  wire [31:0] blockQueue_io_enq_bits_residuals_12;
  wire [31:0] blockQueue_io_enq_bits_residuals_13;
  wire [31:0] blockQueue_io_enq_bits_residuals_14;
  wire [31:0] blockQueue_io_enq_bits_residuals_15;
  wire [31:0] blockQueue_io_enq_bits_residuals_16;
  wire [31:0] blockQueue_io_enq_bits_residuals_17;
  wire [31:0] blockQueue_io_enq_bits_residuals_18;
  wire [31:0] blockQueue_io_enq_bits_residuals_19;
  wire [31:0] blockQueue_io_enq_bits_residuals_20;
  wire [31:0] blockQueue_io_enq_bits_residuals_21;
  wire [31:0] blockQueue_io_enq_bits_residuals_22;
  wire [31:0] blockQueue_io_enq_bits_residuals_23;
  wire [31:0] blockQueue_io_enq_bits_residuals_24;
  wire [31:0] blockQueue_io_enq_bits_residuals_25;
  wire [31:0] blockQueue_io_enq_bits_residuals_26;
  wire [31:0] blockQueue_io_enq_bits_residuals_27;
  wire [31:0] blockQueue_io_enq_bits_residuals_28;
  wire [31:0] blockQueue_io_enq_bits_residuals_29;
  wire [31:0] blockQueue_io_enq_bits_residuals_30;
  wire [31:0] blockQueue_io_enq_bits_residuals_31;
  wire [4:0] blockQueue_io_enq_bits_rate;
  wire [63:0] blockQueue_io_enq_bits_address;
  wire  blockQueue_io_deq_ready;
  wire  blockQueue_io_deq_valid;
  wire [31:0] blockQueue_io_deq_bits_residuals_0;
  wire [31:0] blockQueue_io_deq_bits_residuals_1;
  wire [31:0] blockQueue_io_deq_bits_residuals_2;
  wire [31:0] blockQueue_io_deq_bits_residuals_3;
  wire [31:0] blockQueue_io_deq_bits_residuals_4;
  wire [31:0] blockQueue_io_deq_bits_residuals_5;
  wire [31:0] blockQueue_io_deq_bits_residuals_6;
  wire [31:0] blockQueue_io_deq_bits_residuals_7;
  wire [31:0] blockQueue_io_deq_bits_residuals_8;
  wire [31:0] blockQueue_io_deq_bits_residuals_9;
  wire [31:0] blockQueue_io_deq_bits_residuals_10;
  wire [31:0] blockQueue_io_deq_bits_residuals_11;
  wire [31:0] blockQueue_io_deq_bits_residuals_12;
  wire [31:0] blockQueue_io_deq_bits_residuals_13;
  wire [31:0] blockQueue_io_deq_bits_residuals_14;
  wire [31:0] blockQueue_io_deq_bits_residuals_15;
  wire [31:0] blockQueue_io_deq_bits_residuals_16;
  wire [31:0] blockQueue_io_deq_bits_residuals_17;
  wire [31:0] blockQueue_io_deq_bits_residuals_18;
  wire [31:0] blockQueue_io_deq_bits_residuals_19;
  wire [31:0] blockQueue_io_deq_bits_residuals_20;
  wire [31:0] blockQueue_io_deq_bits_residuals_21;
  wire [31:0] blockQueue_io_deq_bits_residuals_22;
  wire [31:0] blockQueue_io_deq_bits_residuals_23;
  wire [31:0] blockQueue_io_deq_bits_residuals_24;
  wire [31:0] blockQueue_io_deq_bits_residuals_25;
  wire [31:0] blockQueue_io_deq_bits_residuals_26;
  wire [31:0] blockQueue_io_deq_bits_residuals_27;
  wire [31:0] blockQueue_io_deq_bits_residuals_28;
  wire [31:0] blockQueue_io_deq_bits_residuals_29;
  wire [31:0] blockQueue_io_deq_bits_residuals_30;
  wire [31:0] blockQueue_io_deq_bits_residuals_31;
  wire [4:0] blockQueue_io_deq_bits_rate;
  wire [63:0] blockQueue_io_deq_bits_address;
  wire [1:0] blockQueue_io_count;
  wire  headerQueue_clock;
  wire  headerQueue_reset;
  wire  headerQueue_io_enq_ready;
  wire  headerQueue_io_enq_valid;
  wire [63:0] headerQueue_io_enq_bits_address;
  wire [63:0] headerQueue_io_enq_bits_endAddress;
  wire [63:0] headerQueue_io_enq_bits_descriptors;
  wire [31:0] headerQueue_io_enq_bits_anchor;
  wire  headerQueue_io_enq_bits_anchored;
  wire  headerQueue_io_deq_ready;
  wire  headerQueue_io_deq_valid;
  wire [63:0] headerQueue_io_deq_bits_address;
  wire [63:0] headerQueue_io_deq_bits_endAddress;
  wire [63:0] headerQueue_io_deq_bits_descriptors;
  wire [31:0] headerQueue_io_deq_bits_anchor;
  wire  headerQueue_io_deq_bits_anchored;
  wire [1:0] headerQueue_io_count;
  wire  chunkArbiter_io_in_0_ready;
  wire  chunkArbiter_io_in_0_valid;
  wire [63:0] chunkArbiter_io_in_0_bits_address;
  wire [63:0] chunkArbiter_io_in_0_bits_endAddress;
  wire [31:0] chunkArbiter_io_in_0_bits_data_0;
  wire [31:0] chunkArbiter_io_in_0_bits_data_1;
  wire [31:0] chunkArbiter_io_in_0_bits_data_2;
  wire [31:0] chunkArbiter_io_in_0_bits_keepWords;
  wire  chunkArbiter_io_in_1_ready;
  wire  chunkArbiter_io_in_1_valid;
  wire [63:0] chunkArbiter_io_in_1_bits_address;
  wire [63:0] chunkArbiter_io_in_1_bits_endAddress;
  wire [31:0] chunkArbiter_io_in_1_bits_data_0;
  wire [31:0] chunkArbiter_io_in_1_bits_data_1;
  wire [31:0] chunkArbiter_io_in_1_bits_data_2;
  wire [31:0] chunkArbiter_io_in_1_bits_data_3;
  wire [31:0] chunkArbiter_io_in_1_bits_data_4;
  wire [31:0] chunkArbiter_io_in_1_bits_data_5;
  wire [31:0] chunkArbiter_io_in_1_bits_data_6;
  wire [31:0] chunkArbiter_io_in_1_bits_data_7;
  wire [31:0] chunkArbiter_io_in_1_bits_data_8;
  wire [31:0] chunkArbiter_io_in_1_bits_data_9;
  wire [31:0] chunkArbiter_io_in_1_bits_data_10;
  wire [31:0] chunkArbiter_io_in_1_bits_data_11;
  wire [31:0] chunkArbiter_io_in_1_bits_data_12;
  wire [31:0] chunkArbiter_io_in_1_bits_data_13;
  wire [31:0] chunkArbiter_io_in_1_bits_data_14;
  wire [31:0] chunkArbiter_io_in_1_bits_data_15;
  wire [31:0] chunkArbiter_io_in_1_bits_data_16;
  wire [31:0] chunkArbiter_io_in_1_bits_data_17;
  wire [31:0] chunkArbiter_io_in_1_bits_data_18;
  wire [31:0] chunkArbiter_io_in_1_bits_data_19;
  wire [31:0] chunkArbiter_io_in_1_bits_data_20;
  wire [31:0] chunkArbiter_io_in_1_bits_data_21;
  wire [31:0] chunkArbiter_io_in_1_bits_data_22;
  wire [31:0] chunkArbiter_io_in_1_bits_data_23;
  wire [31:0] chunkArbiter_io_in_1_bits_data_24;
  wire [31:0] chunkArbiter_io_in_1_bits_data_25;
  wire [31:0] chunkArbiter_io_in_1_bits_data_26;
  wire [31:0] chunkArbiter_io_in_1_bits_data_27;
  wire [31:0] chunkArbiter_io_in_1_bits_data_28;
  wire [31:0] chunkArbiter_io_in_1_bits_data_29;
  wire [31:0] chunkArbiter_io_in_1_bits_data_30;
  wire [31:0] chunkArbiter_io_in_1_bits_data_31;
  wire [31:0] chunkArbiter_io_in_1_bits_keepWords;
  wire  chunkArbiter_io_out_ready;
  wire  chunkArbiter_io_out_valid;
  wire [63:0] chunkArbiter_io_out_bits_address;
  wire [63:0] chunkArbiter_io_out_bits_endAddress;
  wire [31:0] chunkArbiter_io_out_bits_data_0;
  wire [31:0] chunkArbiter_io_out_bits_data_1;
  wire [31:0] chunkArbiter_io_out_bits_data_2;
  wire [31:0] chunkArbiter_io_out_bits_data_3;
  wire [31:0] chunkArbiter_io_out_bits_data_4;
  wire [31:0] chunkArbiter_io_out_bits_data_5;
  wire [31:0] chunkArbiter_io_out_bits_data_6;
  wire [31:0] chunkArbiter_io_out_bits_data_7;
  wire [31:0] chunkArbiter_io_out_bits_data_8;
  wire [31:0] chunkArbiter_io_out_bits_data_9;
  wire [31:0] chunkArbiter_io_out_bits_data_10;
  wire [31:0] chunkArbiter_io_out_bits_data_11;
  wire [31:0] chunkArbiter_io_out_bits_data_12;
  wire [31:0] chunkArbiter_io_out_bits_data_13;
  wire [31:0] chunkArbiter_io_out_bits_data_14;
  wire [31:0] chunkArbiter_io_out_bits_data_15;
  wire [31:0] chunkArbiter_io_out_bits_data_16;
  wire [31:0] chunkArbiter_io_out_bits_data_17;
  wire [31:0] chunkArbiter_io_out_bits_data_18;
  wire [31:0] chunkArbiter_io_out_bits_data_19;
  wire [31:0] chunkArbiter_io_out_bits_data_20;
  wire [31:0] chunkArbiter_io_out_bits_data_21;
  wire [31:0] chunkArbiter_io_out_bits_data_22;
  wire [31:0] chunkArbiter_io_out_bits_data_23;
  wire [31:0] chunkArbiter_io_out_bits_data_24;
  wire [31:0] chunkArbiter_io_out_bits_data_25;
  wire [31:0] chunkArbiter_io_out_bits_data_26;
  wire [31:0] chunkArbiter_io_out_bits_data_27;
  wire [31:0] chunkArbiter_io_out_bits_data_28;
  wire [31:0] chunkArbiter_io_out_bits_data_29;
  wire [31:0] chunkArbiter_io_out_bits_data_30;
  wire [31:0] chunkArbiter_io_out_bits_data_31;
  wire [31:0] chunkArbiter_io_out_bits_keepWords;
  wire  chunkBuffer_clock;
  wire  chunkBuffer_reset;
  wire  chunkBuffer_io_enq_ready;
  wire  chunkBuffer_io_enq_valid;
  wire [63:0] chunkBuffer_io_enq_bits_address;
  wire [63:0] chunkBuffer_io_enq_bits_endAddress;
  wire [31:0] chunkBuffer_io_enq_bits_data_0;
  wire [31:0] chunkBuffer_io_enq_bits_data_1;
  wire [31:0] chunkBuffer_io_enq_bits_data_2;
  wire [31:0] chunkBuffer_io_enq_bits_data_3;
  wire [31:0] chunkBuffer_io_enq_bits_data_4;
  wire [31:0] chunkBuffer_io_enq_bits_data_5;
  wire [31:0] chunkBuffer_io_enq_bits_data_6;
  wire [31:0] chunkBuffer_io_enq_bits_data_7;
  wire [31:0] chunkBuffer_io_enq_bits_data_8;
  wire [31:0] chunkBuffer_io_enq_bits_data_9;
  wire [31:0] chunkBuffer_io_enq_bits_data_10;
  wire [31:0] chunkBuffer_io_enq_bits_data_11;
  wire [31:0] chunkBuffer_io_enq_bits_data_12;
  wire [31:0] chunkBuffer_io_enq_bits_data_13;
  wire [31:0] chunkBuffer_io_enq_bits_data_14;
  wire [31:0] chunkBuffer_io_enq_bits_data_15;
  wire [31:0] chunkBuffer_io_enq_bits_data_16;
  wire [31:0] chunkBuffer_io_enq_bits_data_17;
  wire [31:0] chunkBuffer_io_enq_bits_data_18;
  wire [31:0] chunkBuffer_io_enq_bits_data_19;
  wire [31:0] chunkBuffer_io_enq_bits_data_20;
  wire [31:0] chunkBuffer_io_enq_bits_data_21;
  wire [31:0] chunkBuffer_io_enq_bits_data_22;
  wire [31:0] chunkBuffer_io_enq_bits_data_23;
  wire [31:0] chunkBuffer_io_enq_bits_data_24;
  wire [31:0] chunkBuffer_io_enq_bits_data_25;
  wire [31:0] chunkBuffer_io_enq_bits_data_26;
  wire [31:0] chunkBuffer_io_enq_bits_data_27;
  wire [31:0] chunkBuffer_io_enq_bits_data_28;
  wire [31:0] chunkBuffer_io_enq_bits_data_29;
  wire [31:0] chunkBuffer_io_enq_bits_data_30;
  wire [31:0] chunkBuffer_io_enq_bits_data_31;
  wire [31:0] chunkBuffer_io_enq_bits_keepWords;
  wire  chunkBuffer_io_deq_ready;
  wire  chunkBuffer_io_deq_valid;
  wire [63:0] chunkBuffer_io_deq_bits_address;
  wire [63:0] chunkBuffer_io_deq_bits_endAddress;
  wire [31:0] chunkBuffer_io_deq_bits_data_0;
  wire [31:0] chunkBuffer_io_deq_bits_data_1;
  wire [31:0] chunkBuffer_io_deq_bits_data_2;
  wire [31:0] chunkBuffer_io_deq_bits_data_3;
  wire [31:0] chunkBuffer_io_deq_bits_data_4;
  wire [31:0] chunkBuffer_io_deq_bits_data_5;
  wire [31:0] chunkBuffer_io_deq_bits_data_6;
  wire [31:0] chunkBuffer_io_deq_bits_data_7;
  wire [31:0] chunkBuffer_io_deq_bits_data_8;
  wire [31:0] chunkBuffer_io_deq_bits_data_9;
  wire [31:0] chunkBuffer_io_deq_bits_data_10;
  wire [31:0] chunkBuffer_io_deq_bits_data_11;
  wire [31:0] chunkBuffer_io_deq_bits_data_12;
  wire [31:0] chunkBuffer_io_deq_bits_data_13;
  wire [31:0] chunkBuffer_io_deq_bits_data_14;
  wire [31:0] chunkBuffer_io_deq_bits_data_15;
  wire [31:0] chunkBuffer_io_deq_bits_data_16;
  wire [31:0] chunkBuffer_io_deq_bits_data_17;
  wire [31:0] chunkBuffer_io_deq_bits_data_18;
  wire [31:0] chunkBuffer_io_deq_bits_data_19;
  wire [31:0] chunkBuffer_io_deq_bits_data_20;
  wire [31:0] chunkBuffer_io_deq_bits_data_21;
  wire [31:0] chunkBuffer_io_deq_bits_data_22;
  wire [31:0] chunkBuffer_io_deq_bits_data_23;
  wire [31:0] chunkBuffer_io_deq_bits_data_24;
  wire [31:0] chunkBuffer_io_deq_bits_data_25;
  wire [31:0] chunkBuffer_io_deq_bits_data_26;
  wire [31:0] chunkBuffer_io_deq_bits_data_27;
  wire [31:0] chunkBuffer_io_deq_bits_data_28;
  wire [31:0] chunkBuffer_io_deq_bits_data_29;
  wire [31:0] chunkBuffer_io_deq_bits_data_30;
  wire [31:0] chunkBuffer_io_deq_bits_data_31;
  wire [31:0] chunkBuffer_io_deq_bits_keepWords;
  wire [1:0] chunkBuffer_io_count;
  reg [2:0] state;
  reg [31:0] nReg;
  reg [31:0] ebReg;
  reg [63:0] capacityReg;
  reg [24:0] numTilesReg;
  reg [8:0] stepExponentOffsetReg;
  reg  datapathClear;
  wire  _analyzer_io_start_T = state == 3'h1;
  wire  _analyzer_io_start_T_1 = writer_io_start_ready & writer_io_start_valid;
  reg [3:0] inputRow;
  reg [24:0] captureTile;
  reg [24:0] tilesBeforeLastReg;
  reg  captureLastTileReg;
  reg  allSamplesLaunched;
  reg [27:0] beatsBeforeLastReg;
  reg [15:0] finalKeepReg;
  reg [15:0] expectedKeepReg;
  reg  expectedLastReg;
  reg  needRealInputReg;
  reg  inputFaultValid;
  reg [3:0] inputFaultCode;
  wire  _inputMismatch_T = state == 3'h2;
  wire  _inputMismatch_T_1 = io_in_ready & io_in_valid;
  wire  _inputMismatch_T_5 = io_in_bits_keep != expectedKeepReg | io_in_bits_last != expectedLastReg;
  wire  inputMismatch = state == 3'h2 & _inputMismatch_T_1 & _inputMismatch_T_5;
  wire  nonFiniteLanes_0 = expectedKeepReg[0] & &io_in_bits_values_0[30:23];
  wire  nonFiniteLanes_1 = expectedKeepReg[1] & &io_in_bits_values_1[30:23];
  wire  nonFiniteLanes_2 = expectedKeepReg[2] & &io_in_bits_values_2[30:23];
  wire  nonFiniteLanes_3 = expectedKeepReg[3] & &io_in_bits_values_3[30:23];
  wire  nonFiniteLanes_4 = expectedKeepReg[4] & &io_in_bits_values_4[30:23];
  wire  nonFiniteLanes_5 = expectedKeepReg[5] & &io_in_bits_values_5[30:23];
  wire  nonFiniteLanes_6 = expectedKeepReg[6] & &io_in_bits_values_6[30:23];
  wire  nonFiniteLanes_7 = expectedKeepReg[7] & &io_in_bits_values_7[30:23];
  wire  nonFiniteLanes_8 = expectedKeepReg[8] & &io_in_bits_values_8[30:23];
  wire  nonFiniteLanes_9 = expectedKeepReg[9] & &io_in_bits_values_9[30:23];
  wire  nonFiniteLanes_10 = expectedKeepReg[10] & &io_in_bits_values_10[30:23];
  wire  nonFiniteLanes_11 = expectedKeepReg[11] & &io_in_bits_values_11[30:23];
  wire  nonFiniteLanes_12 = expectedKeepReg[12] & &io_in_bits_values_12[30:23];
  wire  nonFiniteLanes_13 = expectedKeepReg[13] & &io_in_bits_values_13[30:23];
  wire  nonFiniteLanes_14 = expectedKeepReg[14] & &io_in_bits_values_14[30:23];
  wire  nonFiniteLanes_15 = expectedKeepReg[15] & &io_in_bits_values_15[30:23];
  wire [7:0] sourceNonFinite_lo = {nonFiniteLanes_7,nonFiniteLanes_6,nonFiniteLanes_5,nonFiniteLanes_4,nonFiniteLanes_3,
    nonFiniteLanes_2,nonFiniteLanes_1,nonFiniteLanes_0};
  wire [15:0] _sourceNonFinite_T = {nonFiniteLanes_15,nonFiniteLanes_14,nonFiniteLanes_13,nonFiniteLanes_12,
    nonFiniteLanes_11,nonFiniteLanes_10,nonFiniteLanes_9,nonFiniteLanes_8,sourceNonFinite_lo};
  wire  sourceNonFinite = |_sourceNonFinite_T;
  wire  inputAcceptable = ~inputMismatch;
  wire  _captureReady_T_1 = ~allSamplesLaunched;
  wire  captureReady = ~inputFaultValid & ~allSamplesLaunched & analysisQueue_io_enq_ready;
  wire  _io_in_ready_T_1 = _inputMismatch_T & captureReady;
  wire  _io_in_ready_T_2 = _inputMismatch_T & captureReady & needRealInputReg;
  wire  _analysisQueue_io_enq_valid_T_2 = needRealInputReg ? io_in_valid : 1'h1;
  wire  _analysisQueue_io_enq_bits_values_0_T_1 = needRealInputReg & expectedKeepReg[0];
  wire  _analysisQueue_io_enq_bits_values_1_T_1 = needRealInputReg & expectedKeepReg[1];
  wire  _analysisQueue_io_enq_bits_values_2_T_1 = needRealInputReg & expectedKeepReg[2];
  wire  _analysisQueue_io_enq_bits_values_3_T_1 = needRealInputReg & expectedKeepReg[3];
  wire  _analysisQueue_io_enq_bits_values_4_T_1 = needRealInputReg & expectedKeepReg[4];
  wire  _analysisQueue_io_enq_bits_values_5_T_1 = needRealInputReg & expectedKeepReg[5];
  wire  _analysisQueue_io_enq_bits_values_6_T_1 = needRealInputReg & expectedKeepReg[6];
  wire  _analysisQueue_io_enq_bits_values_7_T_1 = needRealInputReg & expectedKeepReg[7];
  wire  _analysisQueue_io_enq_bits_values_8_T_1 = needRealInputReg & expectedKeepReg[8];
  wire  _analysisQueue_io_enq_bits_values_9_T_1 = needRealInputReg & expectedKeepReg[9];
  wire  _analysisQueue_io_enq_bits_values_10_T_1 = needRealInputReg & expectedKeepReg[10];
  wire  _analysisQueue_io_enq_bits_values_11_T_1 = needRealInputReg & expectedKeepReg[11];
  wire  _analysisQueue_io_enq_bits_values_12_T_1 = needRealInputReg & expectedKeepReg[12];
  wire  _analysisQueue_io_enq_bits_values_13_T_1 = needRealInputReg & expectedKeepReg[13];
  wire  _analysisQueue_io_enq_bits_values_14_T_1 = needRealInputReg & expectedKeepReg[14];
  wire  _analysisQueue_io_enq_bits_values_15_T_1 = needRealInputReg & expectedKeepReg[15];
  wire  sampleFire = analyzer_io_in_ready & analyzer_io_in_valid;
  wire  queuedInputNonFinite = sampleFire & analysisQueue_io_deq_bits_nonFinite;
  wire  launchFire = analysisQueue_io_enq_ready & analysisQueue_io_enq_valid;
  wire  tileEnds = launchFire & inputRow == 4'hf;
  wire  frameEnds = tileEnds & captureLastTileReg;
  wire  _allWorkDrained_T = analysisQueue_io_count == 2'h0;
  wire  _allWorkDrained_T_1 = analyzer_io_done_valid & _allWorkDrained_T;
  wire  _allWorkDrained_T_2 = blockQueue_io_count == 2'h0;
  wire  _allWorkDrained_T_3 = _allWorkDrained_T_1 & _allWorkDrained_T_2;
  wire  _allWorkDrained_T_6 = headerQueue_io_count == 2'h0;
  wire  _allWorkDrained_T_7 = _allWorkDrained_T_3 & ~packer_io_busy & _allWorkDrained_T_6;
  wire  _allWorkDrained_T_10 = chunkBuffer_io_count == 2'h0;
  wire  allWorkDrained = _allWorkDrained_T_7 & ~chunkArbiter_io_out_valid & _allWorkDrained_T_10;
  wire  _datapathError_T = analyzer_io_quantizerError | analyzer_io_selectedIntMin;
  wire  datapathError = _datapathError_T | writer_io_error_valid;
  wire  _fatalNow_T_2 = state != 3'h0 & state != 3'h4;
  wire  _fatalNow_T_4 = io_abort | inputFaultValid | datapathError;
  wire  fatalNow = state != 3'h0 & state != 3'h4 & _fatalNow_T_4;
  wire  _writer_io_halt_T = state == 3'h3;
  wire  _terminationBoundary_T_2 = ~io_write_valid | io_write_ready;
  wire  terminationBoundary = _writer_io_halt_T & (~io_write_valid | io_write_ready);
  reg [63:0] totalCycles;
  reg [63:0] inputCycles;
  reg [63:0] sourceStallCycles;
  reg [63:0] inputBackpressureCycles;
  reg [63:0] paddingCycles;
  reg [63:0] analyzerBusyCycles;
  reg [63:0] packerBusyCycles;
  reg [63:0] outputCycles;
  reg [63:0] outputStallCycles;
  reg [31:0] acceptedValues;
  reg [24:0] launchedTiles;
  reg [63:0] emittedBeats;
  reg [63:0] emittedBytes;
  reg [63:0] firstInputCycle;
  reg  firstInputSeen;
  reg  resultSuccess;
  reg [3:0] resultError;
  reg [63:0] resultCompressedBytes;
  reg  sampleEventValid;
  wire [1:0] _sampleEventValues_T_16 = analyzer_io_in_bits_realMask[0] + analyzer_io_in_bits_realMask[1];
  wire [1:0] _sampleEventValues_T_18 = analyzer_io_in_bits_realMask[2] + analyzer_io_in_bits_realMask[3];
  wire [2:0] _sampleEventValues_T_20 = _sampleEventValues_T_16 + _sampleEventValues_T_18;
  wire [1:0] _sampleEventValues_T_22 = analyzer_io_in_bits_realMask[4] + analyzer_io_in_bits_realMask[5];
  wire [1:0] _sampleEventValues_T_24 = analyzer_io_in_bits_realMask[6] + analyzer_io_in_bits_realMask[7];
  wire [2:0] _sampleEventValues_T_26 = _sampleEventValues_T_22 + _sampleEventValues_T_24;
  wire [3:0] _sampleEventValues_T_28 = _sampleEventValues_T_20 + _sampleEventValues_T_26;
  wire [1:0] _sampleEventValues_T_30 = analyzer_io_in_bits_realMask[8] + analyzer_io_in_bits_realMask[9];
  wire [1:0] _sampleEventValues_T_32 = analyzer_io_in_bits_realMask[10] + analyzer_io_in_bits_realMask[11];
  wire [2:0] _sampleEventValues_T_34 = _sampleEventValues_T_30 + _sampleEventValues_T_32;
  wire [1:0] _sampleEventValues_T_36 = analyzer_io_in_bits_realMask[12] + analyzer_io_in_bits_realMask[13];
  wire [1:0] _sampleEventValues_T_38 = analyzer_io_in_bits_realMask[14] + analyzer_io_in_bits_realMask[15];
  wire [2:0] _sampleEventValues_T_40 = _sampleEventValues_T_36 + _sampleEventValues_T_38;
  wire [3:0] _sampleEventValues_T_42 = _sampleEventValues_T_34 + _sampleEventValues_T_40;
  wire [4:0] _sampleEventValues_T_44 = _sampleEventValues_T_28 + _sampleEventValues_T_42;
  reg [4:0] sampleEventValues;
  wire [4:0] _sampleEventPadding_T_47 = 5'h10 - _sampleEventValues_T_44;
  reg [4:0] sampleEventPadding;
  wire  _sampleEventRowZero_T = analyzer_io_in_bits_row == 4'h0;
  reg  sampleEventRowZero;
  wire  _writeEventValid_T = io_write_ready & io_write_valid;
  reg  writeEventValid;
  wire [1:0] _writeEventBytes_T_128 = io_write_bits_keep[0] + io_write_bits_keep[1];
  wire [1:0] _writeEventBytes_T_130 = io_write_bits_keep[2] + io_write_bits_keep[3];
  wire [2:0] _writeEventBytes_T_132 = _writeEventBytes_T_128 + _writeEventBytes_T_130;
  wire [1:0] _writeEventBytes_T_134 = io_write_bits_keep[4] + io_write_bits_keep[5];
  wire [1:0] _writeEventBytes_T_136 = io_write_bits_keep[6] + io_write_bits_keep[7];
  wire [2:0] _writeEventBytes_T_138 = _writeEventBytes_T_134 + _writeEventBytes_T_136;
  wire [3:0] _writeEventBytes_T_140 = _writeEventBytes_T_132 + _writeEventBytes_T_138;
  wire [1:0] _writeEventBytes_T_142 = io_write_bits_keep[8] + io_write_bits_keep[9];
  wire [1:0] _writeEventBytes_T_144 = io_write_bits_keep[10] + io_write_bits_keep[11];
  wire [2:0] _writeEventBytes_T_146 = _writeEventBytes_T_142 + _writeEventBytes_T_144;
  wire [1:0] _writeEventBytes_T_148 = io_write_bits_keep[12] + io_write_bits_keep[13];
  wire [1:0] _writeEventBytes_T_150 = io_write_bits_keep[14] + io_write_bits_keep[15];
  wire [2:0] _writeEventBytes_T_152 = _writeEventBytes_T_148 + _writeEventBytes_T_150;
  wire [3:0] _writeEventBytes_T_154 = _writeEventBytes_T_146 + _writeEventBytes_T_152;
  wire [4:0] _writeEventBytes_T_156 = _writeEventBytes_T_140 + _writeEventBytes_T_154;
  wire [1:0] _writeEventBytes_T_158 = io_write_bits_keep[16] + io_write_bits_keep[17];
  wire [1:0] _writeEventBytes_T_160 = io_write_bits_keep[18] + io_write_bits_keep[19];
  wire [2:0] _writeEventBytes_T_162 = _writeEventBytes_T_158 + _writeEventBytes_T_160;
  wire [1:0] _writeEventBytes_T_164 = io_write_bits_keep[20] + io_write_bits_keep[21];
  wire [1:0] _writeEventBytes_T_166 = io_write_bits_keep[22] + io_write_bits_keep[23];
  wire [2:0] _writeEventBytes_T_168 = _writeEventBytes_T_164 + _writeEventBytes_T_166;
  wire [3:0] _writeEventBytes_T_170 = _writeEventBytes_T_162 + _writeEventBytes_T_168;
  wire [1:0] _writeEventBytes_T_172 = io_write_bits_keep[24] + io_write_bits_keep[25];
  wire [1:0] _writeEventBytes_T_174 = io_write_bits_keep[26] + io_write_bits_keep[27];
  wire [2:0] _writeEventBytes_T_176 = _writeEventBytes_T_172 + _writeEventBytes_T_174;
  wire [1:0] _writeEventBytes_T_178 = io_write_bits_keep[28] + io_write_bits_keep[29];
  wire [1:0] _writeEventBytes_T_180 = io_write_bits_keep[30] + io_write_bits_keep[31];
  wire [2:0] _writeEventBytes_T_182 = _writeEventBytes_T_178 + _writeEventBytes_T_180;
  wire [3:0] _writeEventBytes_T_184 = _writeEventBytes_T_176 + _writeEventBytes_T_182;
  wire [4:0] _writeEventBytes_T_186 = _writeEventBytes_T_170 + _writeEventBytes_T_184;
  wire [5:0] _writeEventBytes_T_188 = _writeEventBytes_T_156 + _writeEventBytes_T_186;
  wire [1:0] _writeEventBytes_T_190 = io_write_bits_keep[32] + io_write_bits_keep[33];
  wire [1:0] _writeEventBytes_T_192 = io_write_bits_keep[34] + io_write_bits_keep[35];
  wire [2:0] _writeEventBytes_T_194 = _writeEventBytes_T_190 + _writeEventBytes_T_192;
  wire [1:0] _writeEventBytes_T_196 = io_write_bits_keep[36] + io_write_bits_keep[37];
  wire [1:0] _writeEventBytes_T_198 = io_write_bits_keep[38] + io_write_bits_keep[39];
  wire [2:0] _writeEventBytes_T_200 = _writeEventBytes_T_196 + _writeEventBytes_T_198;
  wire [3:0] _writeEventBytes_T_202 = _writeEventBytes_T_194 + _writeEventBytes_T_200;
  wire [1:0] _writeEventBytes_T_204 = io_write_bits_keep[40] + io_write_bits_keep[41];
  wire [1:0] _writeEventBytes_T_206 = io_write_bits_keep[42] + io_write_bits_keep[43];
  wire [2:0] _writeEventBytes_T_208 = _writeEventBytes_T_204 + _writeEventBytes_T_206;
  wire [1:0] _writeEventBytes_T_210 = io_write_bits_keep[44] + io_write_bits_keep[45];
  wire [1:0] _writeEventBytes_T_212 = io_write_bits_keep[46] + io_write_bits_keep[47];
  wire [2:0] _writeEventBytes_T_214 = _writeEventBytes_T_210 + _writeEventBytes_T_212;
  wire [3:0] _writeEventBytes_T_216 = _writeEventBytes_T_208 + _writeEventBytes_T_214;
  wire [4:0] _writeEventBytes_T_218 = _writeEventBytes_T_202 + _writeEventBytes_T_216;
  wire [1:0] _writeEventBytes_T_220 = io_write_bits_keep[48] + io_write_bits_keep[49];
  wire [1:0] _writeEventBytes_T_222 = io_write_bits_keep[50] + io_write_bits_keep[51];
  wire [2:0] _writeEventBytes_T_224 = _writeEventBytes_T_220 + _writeEventBytes_T_222;
  wire [1:0] _writeEventBytes_T_226 = io_write_bits_keep[52] + io_write_bits_keep[53];
  wire [1:0] _writeEventBytes_T_228 = io_write_bits_keep[54] + io_write_bits_keep[55];
  wire [2:0] _writeEventBytes_T_230 = _writeEventBytes_T_226 + _writeEventBytes_T_228;
  wire [3:0] _writeEventBytes_T_232 = _writeEventBytes_T_224 + _writeEventBytes_T_230;
  wire [1:0] _writeEventBytes_T_234 = io_write_bits_keep[56] + io_write_bits_keep[57];
  wire [1:0] _writeEventBytes_T_236 = io_write_bits_keep[58] + io_write_bits_keep[59];
  wire [2:0] _writeEventBytes_T_238 = _writeEventBytes_T_234 + _writeEventBytes_T_236;
  wire [1:0] _writeEventBytes_T_240 = io_write_bits_keep[60] + io_write_bits_keep[61];
  wire [1:0] _writeEventBytes_T_242 = io_write_bits_keep[62] + io_write_bits_keep[63];
  wire [2:0] _writeEventBytes_T_244 = _writeEventBytes_T_240 + _writeEventBytes_T_242;
  wire [3:0] _writeEventBytes_T_246 = _writeEventBytes_T_238 + _writeEventBytes_T_244;
  wire [4:0] _writeEventBytes_T_248 = _writeEventBytes_T_232 + _writeEventBytes_T_246;
  wire [5:0] _writeEventBytes_T_250 = _writeEventBytes_T_218 + _writeEventBytes_T_248;
  wire [6:0] _writeEventBytes_T_252 = _writeEventBytes_T_188 + _writeEventBytes_T_250;
  wire [1:0] _writeEventBytes_T_254 = io_write_bits_keep[64] + io_write_bits_keep[65];
  wire [1:0] _writeEventBytes_T_256 = io_write_bits_keep[66] + io_write_bits_keep[67];
  wire [2:0] _writeEventBytes_T_258 = _writeEventBytes_T_254 + _writeEventBytes_T_256;
  wire [1:0] _writeEventBytes_T_260 = io_write_bits_keep[68] + io_write_bits_keep[69];
  wire [1:0] _writeEventBytes_T_262 = io_write_bits_keep[70] + io_write_bits_keep[71];
  wire [2:0] _writeEventBytes_T_264 = _writeEventBytes_T_260 + _writeEventBytes_T_262;
  wire [3:0] _writeEventBytes_T_266 = _writeEventBytes_T_258 + _writeEventBytes_T_264;
  wire [1:0] _writeEventBytes_T_268 = io_write_bits_keep[72] + io_write_bits_keep[73];
  wire [1:0] _writeEventBytes_T_270 = io_write_bits_keep[74] + io_write_bits_keep[75];
  wire [2:0] _writeEventBytes_T_272 = _writeEventBytes_T_268 + _writeEventBytes_T_270;
  wire [1:0] _writeEventBytes_T_274 = io_write_bits_keep[76] + io_write_bits_keep[77];
  wire [1:0] _writeEventBytes_T_276 = io_write_bits_keep[78] + io_write_bits_keep[79];
  wire [2:0] _writeEventBytes_T_278 = _writeEventBytes_T_274 + _writeEventBytes_T_276;
  wire [3:0] _writeEventBytes_T_280 = _writeEventBytes_T_272 + _writeEventBytes_T_278;
  wire [4:0] _writeEventBytes_T_282 = _writeEventBytes_T_266 + _writeEventBytes_T_280;
  wire [1:0] _writeEventBytes_T_284 = io_write_bits_keep[80] + io_write_bits_keep[81];
  wire [1:0] _writeEventBytes_T_286 = io_write_bits_keep[82] + io_write_bits_keep[83];
  wire [2:0] _writeEventBytes_T_288 = _writeEventBytes_T_284 + _writeEventBytes_T_286;
  wire [1:0] _writeEventBytes_T_290 = io_write_bits_keep[84] + io_write_bits_keep[85];
  wire [1:0] _writeEventBytes_T_292 = io_write_bits_keep[86] + io_write_bits_keep[87];
  wire [2:0] _writeEventBytes_T_294 = _writeEventBytes_T_290 + _writeEventBytes_T_292;
  wire [3:0] _writeEventBytes_T_296 = _writeEventBytes_T_288 + _writeEventBytes_T_294;
  wire [1:0] _writeEventBytes_T_298 = io_write_bits_keep[88] + io_write_bits_keep[89];
  wire [1:0] _writeEventBytes_T_300 = io_write_bits_keep[90] + io_write_bits_keep[91];
  wire [2:0] _writeEventBytes_T_302 = _writeEventBytes_T_298 + _writeEventBytes_T_300;
  wire [1:0] _writeEventBytes_T_304 = io_write_bits_keep[92] + io_write_bits_keep[93];
  wire [1:0] _writeEventBytes_T_306 = io_write_bits_keep[94] + io_write_bits_keep[95];
  wire [2:0] _writeEventBytes_T_308 = _writeEventBytes_T_304 + _writeEventBytes_T_306;
  wire [3:0] _writeEventBytes_T_310 = _writeEventBytes_T_302 + _writeEventBytes_T_308;
  wire [4:0] _writeEventBytes_T_312 = _writeEventBytes_T_296 + _writeEventBytes_T_310;
  wire [5:0] _writeEventBytes_T_314 = _writeEventBytes_T_282 + _writeEventBytes_T_312;
  wire [1:0] _writeEventBytes_T_316 = io_write_bits_keep[96] + io_write_bits_keep[97];
  wire [1:0] _writeEventBytes_T_318 = io_write_bits_keep[98] + io_write_bits_keep[99];
  wire [2:0] _writeEventBytes_T_320 = _writeEventBytes_T_316 + _writeEventBytes_T_318;
  wire [1:0] _writeEventBytes_T_322 = io_write_bits_keep[100] + io_write_bits_keep[101];
  wire [1:0] _writeEventBytes_T_324 = io_write_bits_keep[102] + io_write_bits_keep[103];
  wire [2:0] _writeEventBytes_T_326 = _writeEventBytes_T_322 + _writeEventBytes_T_324;
  wire [3:0] _writeEventBytes_T_328 = _writeEventBytes_T_320 + _writeEventBytes_T_326;
  wire [1:0] _writeEventBytes_T_330 = io_write_bits_keep[104] + io_write_bits_keep[105];
  wire [1:0] _writeEventBytes_T_332 = io_write_bits_keep[106] + io_write_bits_keep[107];
  wire [2:0] _writeEventBytes_T_334 = _writeEventBytes_T_330 + _writeEventBytes_T_332;
  wire [1:0] _writeEventBytes_T_336 = io_write_bits_keep[108] + io_write_bits_keep[109];
  wire [1:0] _writeEventBytes_T_338 = io_write_bits_keep[110] + io_write_bits_keep[111];
  wire [2:0] _writeEventBytes_T_340 = _writeEventBytes_T_336 + _writeEventBytes_T_338;
  wire [3:0] _writeEventBytes_T_342 = _writeEventBytes_T_334 + _writeEventBytes_T_340;
  wire [4:0] _writeEventBytes_T_344 = _writeEventBytes_T_328 + _writeEventBytes_T_342;
  wire [1:0] _writeEventBytes_T_346 = io_write_bits_keep[112] + io_write_bits_keep[113];
  wire [1:0] _writeEventBytes_T_348 = io_write_bits_keep[114] + io_write_bits_keep[115];
  wire [2:0] _writeEventBytes_T_350 = _writeEventBytes_T_346 + _writeEventBytes_T_348;
  wire [1:0] _writeEventBytes_T_352 = io_write_bits_keep[116] + io_write_bits_keep[117];
  wire [1:0] _writeEventBytes_T_354 = io_write_bits_keep[118] + io_write_bits_keep[119];
  wire [2:0] _writeEventBytes_T_356 = _writeEventBytes_T_352 + _writeEventBytes_T_354;
  wire [3:0] _writeEventBytes_T_358 = _writeEventBytes_T_350 + _writeEventBytes_T_356;
  wire [1:0] _writeEventBytes_T_360 = io_write_bits_keep[120] + io_write_bits_keep[121];
  wire [1:0] _writeEventBytes_T_362 = io_write_bits_keep[122] + io_write_bits_keep[123];
  wire [2:0] _writeEventBytes_T_364 = _writeEventBytes_T_360 + _writeEventBytes_T_362;
  wire [1:0] _writeEventBytes_T_366 = io_write_bits_keep[124] + io_write_bits_keep[125];
  wire [1:0] _writeEventBytes_T_368 = io_write_bits_keep[126] + io_write_bits_keep[127];
  wire [2:0] _writeEventBytes_T_370 = _writeEventBytes_T_366 + _writeEventBytes_T_368;
  wire [3:0] _writeEventBytes_T_372 = _writeEventBytes_T_364 + _writeEventBytes_T_370;
  wire [4:0] _writeEventBytes_T_374 = _writeEventBytes_T_358 + _writeEventBytes_T_372;
  wire [5:0] _writeEventBytes_T_376 = _writeEventBytes_T_344 + _writeEventBytes_T_374;
  wire [6:0] _writeEventBytes_T_378 = _writeEventBytes_T_314 + _writeEventBytes_T_376;
  wire [7:0] _writeEventBytes_T_380 = _writeEventBytes_T_252 + _writeEventBytes_T_378;
  reg [7:0] writeEventBytes;
  reg  writeStallEvent;
  wire [63:0] _io_result_bits_firstInputToDoneCycles_T_1 = totalCycles - firstInputCycle;
  wire [63:0] _totalCycles_T_1 = totalCycles + 64'h1;
  wire [63:0] _GEN_4 = _fatalNow_T_2 ? _totalCycles_T_1 : totalCycles;
  wire [63:0] _inputCycles_T_1 = inputCycles + 64'h1;
  wire [63:0] _GEN_5 = _inputMismatch_T & _captureReady_T_1 ? _inputCycles_T_1 : inputCycles;
  wire  _T_14 = _io_in_ready_T_2 & io_in_ready;
  wire  _T_16 = _T_14 & ~io_in_valid;
  wire [63:0] _sourceStallCycles_T_1 = sourceStallCycles + 64'h1;
  wire [63:0] _GEN_6 = _T_16 ? _sourceStallCycles_T_1 : sourceStallCycles;
  wire [63:0] _inputBackpressureCycles_T_1 = inputBackpressureCycles + 64'h1;
  wire [63:0] _GEN_7 = _inputMismatch_T & needRealInputReg & io_in_valid & ~io_in_ready ? _inputBackpressureCycles_T_1
     : inputBackpressureCycles;
  wire [63:0] _GEN_178 = {{59'd0}, sampleEventPadding};
  wire [63:0] _paddingCycles_T_1 = paddingCycles + _GEN_178;
  wire [63:0] _GEN_8 = sampleEventValid ? _paddingCycles_T_1 : paddingCycles;
  wire [63:0] _analyzerBusyCycles_T_1 = analyzerBusyCycles + 64'h1;
  wire [63:0] _GEN_9 = _fatalNow_T_2 & analyzer_io_busy & ~analyzer_io_done_valid ? _analyzerBusyCycles_T_1 :
    analyzerBusyCycles;
  wire [63:0] _packerBusyCycles_T_1 = packerBusyCycles + 64'h1;
  wire [63:0] _GEN_10 = _fatalNow_T_2 & packer_io_busy ? _packerBusyCycles_T_1 : packerBusyCycles;
  wire [63:0] _outputCycles_T_1 = outputCycles + 64'h1;
  wire [63:0] _GEN_11 = _fatalNow_T_2 & writer_io_busy ? _outputCycles_T_1 : outputCycles;
  wire [63:0] _outputStallCycles_T_1 = outputStallCycles + 64'h1;
  wire [63:0] _GEN_12 = writeStallEvent ? _outputStallCycles_T_1 : outputStallCycles;
  wire [31:0] _GEN_179 = {{27'd0}, sampleEventValues};
  wire [31:0] _acceptedValues_T_1 = acceptedValues + _GEN_179;
  wire [31:0] _GEN_13 = sampleEventValid & |sampleEventValues ? _acceptedValues_T_1 : acceptedValues;
  wire [24:0] _launchedTiles_T_1 = launchedTiles + 25'h1;
  wire [24:0] _GEN_14 = sampleEventValid & sampleEventRowZero ? _launchedTiles_T_1 : launchedTiles;
  wire [63:0] _emittedBeats_T_1 = emittedBeats + 64'h1;
  wire [63:0] _GEN_180 = {{56'd0}, writeEventBytes};
  wire [63:0] _emittedBytes_T_1 = emittedBytes + _GEN_180;
  wire [63:0] _GEN_15 = writeEventValid ? _emittedBeats_T_1 : emittedBeats;
  wire [63:0] _GEN_16 = writeEventValid ? _emittedBytes_T_1 : emittedBytes;
  wire  _GEN_17 = queuedInputNonFinite | inputFaultValid;
  wire [3:0] _GEN_18 = queuedInputNonFinite ? 4'h5 : inputFaultCode;
  wire  _GEN_19 = inputMismatch | _GEN_17;
  wire [3:0] _GEN_20 = inputMismatch ? 4'h9 : _GEN_18;
  wire  nextIsLast = beatsBeforeLastReg == 28'h1;
  wire [27:0] _beatsBeforeLastReg_T_1 = beatsBeforeLastReg - 28'h1;
  wire [15:0] _expectedKeepReg_T_1 = nextIsLast ? finalKeepReg : 16'hffff;
  wire [27:0] _GEN_21 = expectedLastReg ? 28'h0 : _beatsBeforeLastReg_T_1;
  wire [15:0] _GEN_23 = expectedLastReg ? 16'h0 : _expectedKeepReg_T_1;
  wire  _GEN_24 = expectedLastReg ? 1'h0 : nextIsLast;
  wire  _GEN_25 = expectedLastReg ? 1'h0 : needRealInputReg;
  wire  _GEN_26 = ~firstInputSeen | firstInputSeen;
  wire [63:0] _GEN_27 = ~firstInputSeen ? totalCycles : firstInputCycle;
  wire [27:0] _GEN_28 = _inputMismatch_T_1 & inputAcceptable ? _GEN_21 : beatsBeforeLastReg;
  wire [15:0] _GEN_30 = _inputMismatch_T_1 & inputAcceptable ? _GEN_23 : expectedKeepReg;
  wire  _GEN_31 = _inputMismatch_T_1 & inputAcceptable ? _GEN_24 : expectedLastReg;
  wire  _GEN_32 = _inputMismatch_T_1 & inputAcceptable ? _GEN_25 : needRealInputReg;
  wire  _GEN_33 = _inputMismatch_T_1 & inputAcceptable ? _GEN_26 : firstInputSeen;
  wire [63:0] _GEN_34 = _inputMismatch_T_1 & inputAcceptable ? _GEN_27 : firstInputCycle;
  wire [24:0] _captureTile_T_1 = captureTile + 25'h1;
  wire [24:0] _tilesBeforeLastReg_T_1 = tilesBeforeLastReg - 25'h1;
  wire  _GEN_35 = frameEnds | allSamplesLaunched;
  wire [24:0] _GEN_36 = frameEnds ? captureTile : _captureTile_T_1;
  wire  _GEN_37 = frameEnds ? captureLastTileReg : tilesBeforeLastReg == 25'h1;
  wire [24:0] _GEN_38 = frameEnds ? tilesBeforeLastReg : _tilesBeforeLastReg_T_1;
  wire [3:0] _inputRow_T_1 = inputRow + 4'h1;
  wire [3:0] _GEN_39 = tileEnds ? 4'h0 : _inputRow_T_1;
  wire  _GEN_40 = tileEnds ? _GEN_35 : allSamplesLaunched;
  wire [24:0] _GEN_41 = tileEnds ? _GEN_36 : captureTile;
  wire  _GEN_42 = tileEnds ? _GEN_37 : captureLastTileReg;
  wire [24:0] _GEN_43 = tileEnds ? _GEN_38 : tilesBeforeLastReg;
  wire [3:0] _GEN_44 = launchFire ? _GEN_39 : inputRow;
  wire  _GEN_45 = launchFire ? _GEN_40 : allSamplesLaunched;
  wire [24:0] _GEN_46 = launchFire ? _GEN_41 : captureTile;
  wire  _GEN_47 = launchFire ? _GEN_42 : captureLastTileReg;
  wire [24:0] _GEN_48 = launchFire ? _GEN_43 : tilesBeforeLastReg;
  wire  _GEN_49 = _inputMismatch_T ? _GEN_19 : inputFaultValid;
  wire [3:0] _GEN_50 = _inputMismatch_T ? _GEN_20 : inputFaultCode;
  wire [27:0] _GEN_51 = _inputMismatch_T ? _GEN_28 : beatsBeforeLastReg;
  wire [15:0] _GEN_53 = _inputMismatch_T ? _GEN_30 : expectedKeepReg;
  wire  _GEN_54 = _inputMismatch_T ? _GEN_31 : expectedLastReg;
  wire  _GEN_55 = _inputMismatch_T ? _GEN_32 : needRealInputReg;
  wire  _GEN_56 = _inputMismatch_T ? _GEN_33 : firstInputSeen;
  wire [63:0] _GEN_57 = _inputMismatch_T ? _GEN_34 : firstInputCycle;
  wire [3:0] _GEN_58 = _inputMismatch_T ? _GEN_44 : inputRow;
  wire  _GEN_59 = _inputMismatch_T ? _GEN_45 : allSamplesLaunched;
  wire [24:0] _GEN_60 = _inputMismatch_T ? _GEN_46 : captureTile;
  wire  _GEN_61 = _inputMismatch_T ? _GEN_47 : captureLastTileReg;
  wire [24:0] _GEN_62 = _inputMismatch_T ? _GEN_48 : tilesBeforeLastReg;
  wire  _T_37 = io_cfg_ready & io_cfg_valid;
  wire [32:0] nWide = {1'h0,io_cfg_bits_n};
  wire [32:0] _tiles_T_1 = nWide + 33'hff;
  wire [24:0] tiles = _tiles_T_1[32:8];
  wire [7:0] exponent = io_cfg_bits_ebBits[30:23];
  wire [22:0] fraction = io_cfg_bits_ebBits[22:0];
  wire  _supportedSubnormalBound_T = exponent == 8'h0;
  wire  _supportedSubnormalBound_T_2 = |fraction[22:21];
  wire  supportedSubnormalBound = exponent == 8'h0 & _supportedSubnormalBound_T_2;
  wire  supportedNormalBound = exponent >= 8'h1 & exponent <= 8'hfd;
  wire  _supportedPowerOfTwoBound_T_2 = supportedSubnormalBound | supportedNormalBound;
  wire  supportedPowerOfTwoBound = ~io_cfg_bits_ebBits[31] & _supportedPowerOfTwoBound_T_2;
  wire [8:0] _configuredStepExponentOffset_T_3 = {{1'd0}, exponent};
  wire [8:0] _configuredStepExponentOffset_T_5 = _configuredStepExponentOffset_T_3 + 9'h17;
  wire  _initialLaneCount_T = io_cfg_bits_n >= 32'h10;
  wire [4:0] initialLaneCount = _initialLaneCount_T ? 5'h10 : io_cfg_bits_n[4:0];
  wire [3:0] finalRemainder = io_cfg_bits_n[3:0];
  wire  _finalLaneCount_T = finalRemainder == 4'h0;
  wire [4:0] _finalLaneCount_T_1 = {{1'd0}, finalRemainder};
  wire [4:0] finalLaneCount = _finalLaneCount_T ? 5'h10 : _finalLaneCount_T_1;
  wire [47:0] _finalKeep_wide_T = 48'h1 << finalLaneCount;
  wire [47:0] _finalKeep_wide_T_2 = _finalKeep_wide_T - 48'h1;
  wire [15:0] finalKeep_wide = _finalKeep_wide_T_2[15:0];
  wire [32:0] _beatsBeforeLast_T_1 = nWide - 33'h1;
  wire [27:0] beatsBeforeLast = _beatsBeforeLast_T_1[31:4];
  wire [47:0] _expectedKeepReg_wide_T = 48'h1 << initialLaneCount;
  wire [47:0] _expectedKeepReg_wide_T_2 = _expectedKeepReg_wide_T - 48'h1;
  wire [15:0] expectedKeepReg_wide = _expectedKeepReg_wide_T_2[15:0];
  wire [24:0] _tilesBeforeLastReg_T_4 = tiles - 25'h1;
  wire [2:0] _GEN_63 = io_cfg_bits_outputCapacityBytes < 64'h18 ? 3'h4 : 3'h0;
  wire [2:0] _GEN_64 = io_cfg_bits_outputCapacityBytes < 64'h18 ? 3'h4 : 3'h1;
  wire [2:0] _GEN_65 = ~supportedPowerOfTwoBound ? 3'h3 : _GEN_63;
  wire [2:0] _GEN_66 = ~supportedPowerOfTwoBound ? 3'h4 : _GEN_64;
  wire [3:0] _GEN_67 = io_cfg_bits_n > 32'h3f03f000 ? 4'hc : {{1'd0}, _GEN_65};
  wire [2:0] _GEN_68 = io_cfg_bits_n > 32'h3f03f000 ? 3'h4 : _GEN_66;
  wire [3:0] _GEN_69 = io_cfg_bits_n == 32'h0 ? 4'h2 : _GEN_67;
  wire [2:0] _GEN_70 = io_cfg_bits_n == 32'h0 ? 3'h4 : _GEN_68;
  wire [3:0] _GEN_108 = _analyzer_io_start_T_1 ? 4'h0 : _GEN_58;
  wire [24:0] _GEN_109 = _analyzer_io_start_T_1 ? 25'h0 : _GEN_60;
  wire  _GEN_110 = _analyzer_io_start_T_1 ? 1'h0 : _GEN_59;
  wire [2:0] _GEN_111 = _analyzer_io_start_T_1 ? 3'h2 : state;
  wire [3:0] _resultError_T = analyzer_io_selectedIntMin ? 4'h8 : 4'h4;
  wire [3:0] _resultError_T_1 = analyzer_io_quantizerError ? 4'h6 : _resultError_T;
  wire [3:0] _resultError_T_2 = inputFaultValid ? inputFaultCode : _resultError_T_1;
  wire [3:0] _resultError_T_3 = io_abort ? 4'hb : _resultError_T_2;
  wire  _GEN_117 = writer_io_done_valid | resultSuccess;
  wire [3:0] _GEN_118 = writer_io_done_valid ? 4'h0 : resultError;
  wire [63:0] _GEN_119 = writer_io_done_valid ? writer_io_done_bits : resultCompressedBytes;
  wire [2:0] _GEN_120 = writer_io_done_valid ? 3'h3 : state;
  wire  _GEN_121 = fatalNow ? 1'h0 : _GEN_117;
  wire [63:0] _GEN_122 = fatalNow ? 64'h0 : _GEN_119;
  wire [3:0] _GEN_123 = fatalNow ? _resultError_T_3 : _GEN_118;
  wire [2:0] _GEN_124 = fatalNow ? 3'h3 : _GEN_120;
  wire [2:0] _GEN_125 = _terminationBoundary_T_2 ? 3'h4 : state;
  wire  _T_58 = io_result_ready & io_result_valid;
  wire [2:0] _GEN_126 = _T_58 ? 3'h0 : state;
  wire [2:0] _GEN_127 = 3'h4 == state ? _GEN_126 : state;
  wire [2:0] _GEN_128 = 3'h3 == state ? _GEN_125 : _GEN_127;
  FlowSZBlockAnalyzer analyzer (
    .clock(analyzer_clock),
    .reset(analyzer_reset),
    .io_clear(analyzer_io_clear),
    .io_start(analyzer_io_start),
    .io_stepExponentOffset(analyzer_io_stepExponentOffset),
    .io_in_ready(analyzer_io_in_ready),
    .io_in_valid(analyzer_io_in_valid),
    .io_in_bits_values_0(analyzer_io_in_bits_values_0),
    .io_in_bits_values_1(analyzer_io_in_bits_values_1),
    .io_in_bits_values_2(analyzer_io_in_bits_values_2),
    .io_in_bits_values_3(analyzer_io_in_bits_values_3),
    .io_in_bits_values_4(analyzer_io_in_bits_values_4),
    .io_in_bits_values_5(analyzer_io_in_bits_values_5),
    .io_in_bits_values_6(analyzer_io_in_bits_values_6),
    .io_in_bits_values_7(analyzer_io_in_bits_values_7),
    .io_in_bits_values_8(analyzer_io_in_bits_values_8),
    .io_in_bits_values_9(analyzer_io_in_bits_values_9),
    .io_in_bits_values_10(analyzer_io_in_bits_values_10),
    .io_in_bits_values_11(analyzer_io_in_bits_values_11),
    .io_in_bits_values_12(analyzer_io_in_bits_values_12),
    .io_in_bits_values_13(analyzer_io_in_bits_values_13),
    .io_in_bits_values_14(analyzer_io_in_bits_values_14),
    .io_in_bits_values_15(analyzer_io_in_bits_values_15),
    .io_in_bits_realMask(analyzer_io_in_bits_realMask),
    .io_in_bits_row(analyzer_io_in_bits_row),
    .io_in_bits_tile(analyzer_io_in_bits_tile),
    .io_in_bits_lastFrameTile(analyzer_io_in_bits_lastFrameTile),
    .io_block_ready(analyzer_io_block_ready),
    .io_block_valid(analyzer_io_block_valid),
    .io_block_bits_residuals_0(analyzer_io_block_bits_residuals_0),
    .io_block_bits_residuals_1(analyzer_io_block_bits_residuals_1),
    .io_block_bits_residuals_2(analyzer_io_block_bits_residuals_2),
    .io_block_bits_residuals_3(analyzer_io_block_bits_residuals_3),
    .io_block_bits_residuals_4(analyzer_io_block_bits_residuals_4),
    .io_block_bits_residuals_5(analyzer_io_block_bits_residuals_5),
    .io_block_bits_residuals_6(analyzer_io_block_bits_residuals_6),
    .io_block_bits_residuals_7(analyzer_io_block_bits_residuals_7),
    .io_block_bits_residuals_8(analyzer_io_block_bits_residuals_8),
    .io_block_bits_residuals_9(analyzer_io_block_bits_residuals_9),
    .io_block_bits_residuals_10(analyzer_io_block_bits_residuals_10),
    .io_block_bits_residuals_11(analyzer_io_block_bits_residuals_11),
    .io_block_bits_residuals_12(analyzer_io_block_bits_residuals_12),
    .io_block_bits_residuals_13(analyzer_io_block_bits_residuals_13),
    .io_block_bits_residuals_14(analyzer_io_block_bits_residuals_14),
    .io_block_bits_residuals_15(analyzer_io_block_bits_residuals_15),
    .io_block_bits_residuals_16(analyzer_io_block_bits_residuals_16),
    .io_block_bits_residuals_17(analyzer_io_block_bits_residuals_17),
    .io_block_bits_residuals_18(analyzer_io_block_bits_residuals_18),
    .io_block_bits_residuals_19(analyzer_io_block_bits_residuals_19),
    .io_block_bits_residuals_20(analyzer_io_block_bits_residuals_20),
    .io_block_bits_residuals_21(analyzer_io_block_bits_residuals_21),
    .io_block_bits_residuals_22(analyzer_io_block_bits_residuals_22),
    .io_block_bits_residuals_23(analyzer_io_block_bits_residuals_23),
    .io_block_bits_residuals_24(analyzer_io_block_bits_residuals_24),
    .io_block_bits_residuals_25(analyzer_io_block_bits_residuals_25),
    .io_block_bits_residuals_26(analyzer_io_block_bits_residuals_26),
    .io_block_bits_residuals_27(analyzer_io_block_bits_residuals_27),
    .io_block_bits_residuals_28(analyzer_io_block_bits_residuals_28),
    .io_block_bits_residuals_29(analyzer_io_block_bits_residuals_29),
    .io_block_bits_residuals_30(analyzer_io_block_bits_residuals_30),
    .io_block_bits_residuals_31(analyzer_io_block_bits_residuals_31),
    .io_block_bits_rate(analyzer_io_block_bits_rate),
    .io_block_bits_address(analyzer_io_block_bits_address),
    .io_tileHeader_ready(analyzer_io_tileHeader_ready),
    .io_tileHeader_valid(analyzer_io_tileHeader_valid),
    .io_tileHeader_bits_address(analyzer_io_tileHeader_bits_address),
    .io_tileHeader_bits_endAddress(analyzer_io_tileHeader_bits_endAddress),
    .io_tileHeader_bits_descriptors(analyzer_io_tileHeader_bits_descriptors),
    .io_tileHeader_bits_anchor(analyzer_io_tileHeader_bits_anchor),
    .io_tileHeader_bits_anchored(analyzer_io_tileHeader_bits_anchored),
    .io_done_valid(analyzer_io_done_valid),
    .io_done_bits_compressedBytes(analyzer_io_done_bits_compressedBytes),
    .io_quantizerError(analyzer_io_quantizerError),
    .io_selectedIntMin(analyzer_io_selectedIntMin),
    .io_busy(analyzer_io_busy)
  );
  FlowSZRecordPacker packer (
    .clock(packer_clock),
    .reset(packer_reset),
    .io_clear(packer_io_clear),
    .io_in_ready(packer_io_in_ready),
    .io_in_valid(packer_io_in_valid),
    .io_in_bits_residuals_0(packer_io_in_bits_residuals_0),
    .io_in_bits_residuals_1(packer_io_in_bits_residuals_1),
    .io_in_bits_residuals_2(packer_io_in_bits_residuals_2),
    .io_in_bits_residuals_3(packer_io_in_bits_residuals_3),
    .io_in_bits_residuals_4(packer_io_in_bits_residuals_4),
    .io_in_bits_residuals_5(packer_io_in_bits_residuals_5),
    .io_in_bits_residuals_6(packer_io_in_bits_residuals_6),
    .io_in_bits_residuals_7(packer_io_in_bits_residuals_7),
    .io_in_bits_residuals_8(packer_io_in_bits_residuals_8),
    .io_in_bits_residuals_9(packer_io_in_bits_residuals_9),
    .io_in_bits_residuals_10(packer_io_in_bits_residuals_10),
    .io_in_bits_residuals_11(packer_io_in_bits_residuals_11),
    .io_in_bits_residuals_12(packer_io_in_bits_residuals_12),
    .io_in_bits_residuals_13(packer_io_in_bits_residuals_13),
    .io_in_bits_residuals_14(packer_io_in_bits_residuals_14),
    .io_in_bits_residuals_15(packer_io_in_bits_residuals_15),
    .io_in_bits_residuals_16(packer_io_in_bits_residuals_16),
    .io_in_bits_residuals_17(packer_io_in_bits_residuals_17),
    .io_in_bits_residuals_18(packer_io_in_bits_residuals_18),
    .io_in_bits_residuals_19(packer_io_in_bits_residuals_19),
    .io_in_bits_residuals_20(packer_io_in_bits_residuals_20),
    .io_in_bits_residuals_21(packer_io_in_bits_residuals_21),
    .io_in_bits_residuals_22(packer_io_in_bits_residuals_22),
    .io_in_bits_residuals_23(packer_io_in_bits_residuals_23),
    .io_in_bits_residuals_24(packer_io_in_bits_residuals_24),
    .io_in_bits_residuals_25(packer_io_in_bits_residuals_25),
    .io_in_bits_residuals_26(packer_io_in_bits_residuals_26),
    .io_in_bits_residuals_27(packer_io_in_bits_residuals_27),
    .io_in_bits_residuals_28(packer_io_in_bits_residuals_28),
    .io_in_bits_residuals_29(packer_io_in_bits_residuals_29),
    .io_in_bits_residuals_30(packer_io_in_bits_residuals_30),
    .io_in_bits_residuals_31(packer_io_in_bits_residuals_31),
    .io_in_bits_rate(packer_io_in_bits_rate),
    .io_in_bits_address(packer_io_in_bits_address),
    .io_out_ready(packer_io_out_ready),
    .io_out_valid(packer_io_out_valid),
    .io_out_bits_address(packer_io_out_bits_address),
    .io_out_bits_endAddress(packer_io_out_bits_endAddress),
    .io_out_bits_data_0(packer_io_out_bits_data_0),
    .io_out_bits_data_1(packer_io_out_bits_data_1),
    .io_out_bits_data_2(packer_io_out_bits_data_2),
    .io_out_bits_data_3(packer_io_out_bits_data_3),
    .io_out_bits_data_4(packer_io_out_bits_data_4),
    .io_out_bits_data_5(packer_io_out_bits_data_5),
    .io_out_bits_data_6(packer_io_out_bits_data_6),
    .io_out_bits_data_7(packer_io_out_bits_data_7),
    .io_out_bits_data_8(packer_io_out_bits_data_8),
    .io_out_bits_data_9(packer_io_out_bits_data_9),
    .io_out_bits_data_10(packer_io_out_bits_data_10),
    .io_out_bits_data_11(packer_io_out_bits_data_11),
    .io_out_bits_data_12(packer_io_out_bits_data_12),
    .io_out_bits_data_13(packer_io_out_bits_data_13),
    .io_out_bits_data_14(packer_io_out_bits_data_14),
    .io_out_bits_data_15(packer_io_out_bits_data_15),
    .io_out_bits_data_16(packer_io_out_bits_data_16),
    .io_out_bits_data_17(packer_io_out_bits_data_17),
    .io_out_bits_data_18(packer_io_out_bits_data_18),
    .io_out_bits_data_19(packer_io_out_bits_data_19),
    .io_out_bits_data_20(packer_io_out_bits_data_20),
    .io_out_bits_data_21(packer_io_out_bits_data_21),
    .io_out_bits_data_22(packer_io_out_bits_data_22),
    .io_out_bits_data_23(packer_io_out_bits_data_23),
    .io_out_bits_data_24(packer_io_out_bits_data_24),
    .io_out_bits_data_25(packer_io_out_bits_data_25),
    .io_out_bits_data_26(packer_io_out_bits_data_26),
    .io_out_bits_data_27(packer_io_out_bits_data_27),
    .io_out_bits_data_28(packer_io_out_bits_data_28),
    .io_out_bits_data_29(packer_io_out_bits_data_29),
    .io_out_bits_data_30(packer_io_out_bits_data_30),
    .io_out_bits_data_31(packer_io_out_bits_data_31),
    .io_out_bits_keepWords(packer_io_out_bits_keepWords),
    .io_busy(packer_io_busy)
  );
  FlowSZAddressWriter writer (
    .clock(writer_clock),
    .reset(writer_reset),
    .io_clear(writer_io_clear),
    .io_halt(writer_io_halt),
    .io_start_ready(writer_io_start_ready),
    .io_start_valid(writer_io_start_valid),
    .io_start_bits_n(writer_io_start_bits_n),
    .io_start_bits_ebBits(writer_io_start_bits_ebBits),
    .io_start_bits_numTiles(writer_io_start_bits_numTiles),
    .io_start_bits_outputCapacityBytes(writer_io_start_bits_outputCapacityBytes),
    .io_chunk_ready(writer_io_chunk_ready),
    .io_chunk_valid(writer_io_chunk_valid),
    .io_chunk_bits_address(writer_io_chunk_bits_address),
    .io_chunk_bits_endAddress(writer_io_chunk_bits_endAddress),
    .io_chunk_bits_data_0(writer_io_chunk_bits_data_0),
    .io_chunk_bits_data_1(writer_io_chunk_bits_data_1),
    .io_chunk_bits_data_2(writer_io_chunk_bits_data_2),
    .io_chunk_bits_data_3(writer_io_chunk_bits_data_3),
    .io_chunk_bits_data_4(writer_io_chunk_bits_data_4),
    .io_chunk_bits_data_5(writer_io_chunk_bits_data_5),
    .io_chunk_bits_data_6(writer_io_chunk_bits_data_6),
    .io_chunk_bits_data_7(writer_io_chunk_bits_data_7),
    .io_chunk_bits_data_8(writer_io_chunk_bits_data_8),
    .io_chunk_bits_data_9(writer_io_chunk_bits_data_9),
    .io_chunk_bits_data_10(writer_io_chunk_bits_data_10),
    .io_chunk_bits_data_11(writer_io_chunk_bits_data_11),
    .io_chunk_bits_data_12(writer_io_chunk_bits_data_12),
    .io_chunk_bits_data_13(writer_io_chunk_bits_data_13),
    .io_chunk_bits_data_14(writer_io_chunk_bits_data_14),
    .io_chunk_bits_data_15(writer_io_chunk_bits_data_15),
    .io_chunk_bits_data_16(writer_io_chunk_bits_data_16),
    .io_chunk_bits_data_17(writer_io_chunk_bits_data_17),
    .io_chunk_bits_data_18(writer_io_chunk_bits_data_18),
    .io_chunk_bits_data_19(writer_io_chunk_bits_data_19),
    .io_chunk_bits_data_20(writer_io_chunk_bits_data_20),
    .io_chunk_bits_data_21(writer_io_chunk_bits_data_21),
    .io_chunk_bits_data_22(writer_io_chunk_bits_data_22),
    .io_chunk_bits_data_23(writer_io_chunk_bits_data_23),
    .io_chunk_bits_data_24(writer_io_chunk_bits_data_24),
    .io_chunk_bits_data_25(writer_io_chunk_bits_data_25),
    .io_chunk_bits_data_26(writer_io_chunk_bits_data_26),
    .io_chunk_bits_data_27(writer_io_chunk_bits_data_27),
    .io_chunk_bits_data_28(writer_io_chunk_bits_data_28),
    .io_chunk_bits_data_29(writer_io_chunk_bits_data_29),
    .io_chunk_bits_data_30(writer_io_chunk_bits_data_30),
    .io_chunk_bits_data_31(writer_io_chunk_bits_data_31),
    .io_chunk_bits_keepWords(writer_io_chunk_bits_keepWords),
    .io_finish_valid(writer_io_finish_valid),
    .io_finish_bits(writer_io_finish_bits),
    .io_write_ready(writer_io_write_ready),
    .io_write_valid(writer_io_write_valid),
    .io_write_bits_address(writer_io_write_bits_address),
    .io_write_bits_data(writer_io_write_bits_data),
    .io_write_bits_keep(writer_io_write_bits_keep),
    .io_done_valid(writer_io_done_valid),
    .io_done_bits(writer_io_done_bits),
    .io_error_valid(writer_io_error_valid),
    .io_busy(writer_io_busy)
  );
  Queue analysisQueue (
    .clock(analysisQueue_clock),
    .reset(analysisQueue_reset),
    .io_enq_ready(analysisQueue_io_enq_ready),
    .io_enq_valid(analysisQueue_io_enq_valid),
    .io_enq_bits_values_0(analysisQueue_io_enq_bits_values_0),
    .io_enq_bits_values_1(analysisQueue_io_enq_bits_values_1),
    .io_enq_bits_values_2(analysisQueue_io_enq_bits_values_2),
    .io_enq_bits_values_3(analysisQueue_io_enq_bits_values_3),
    .io_enq_bits_values_4(analysisQueue_io_enq_bits_values_4),
    .io_enq_bits_values_5(analysisQueue_io_enq_bits_values_5),
    .io_enq_bits_values_6(analysisQueue_io_enq_bits_values_6),
    .io_enq_bits_values_7(analysisQueue_io_enq_bits_values_7),
    .io_enq_bits_values_8(analysisQueue_io_enq_bits_values_8),
    .io_enq_bits_values_9(analysisQueue_io_enq_bits_values_9),
    .io_enq_bits_values_10(analysisQueue_io_enq_bits_values_10),
    .io_enq_bits_values_11(analysisQueue_io_enq_bits_values_11),
    .io_enq_bits_values_12(analysisQueue_io_enq_bits_values_12),
    .io_enq_bits_values_13(analysisQueue_io_enq_bits_values_13),
    .io_enq_bits_values_14(analysisQueue_io_enq_bits_values_14),
    .io_enq_bits_values_15(analysisQueue_io_enq_bits_values_15),
    .io_enq_bits_realMask(analysisQueue_io_enq_bits_realMask),
    .io_enq_bits_row(analysisQueue_io_enq_bits_row),
    .io_enq_bits_tile(analysisQueue_io_enq_bits_tile),
    .io_enq_bits_lastFrameTile(analysisQueue_io_enq_bits_lastFrameTile),
    .io_enq_bits_nonFinite(analysisQueue_io_enq_bits_nonFinite),
    .io_deq_ready(analysisQueue_io_deq_ready),
    .io_deq_valid(analysisQueue_io_deq_valid),
    .io_deq_bits_values_0(analysisQueue_io_deq_bits_values_0),
    .io_deq_bits_values_1(analysisQueue_io_deq_bits_values_1),
    .io_deq_bits_values_2(analysisQueue_io_deq_bits_values_2),
    .io_deq_bits_values_3(analysisQueue_io_deq_bits_values_3),
    .io_deq_bits_values_4(analysisQueue_io_deq_bits_values_4),
    .io_deq_bits_values_5(analysisQueue_io_deq_bits_values_5),
    .io_deq_bits_values_6(analysisQueue_io_deq_bits_values_6),
    .io_deq_bits_values_7(analysisQueue_io_deq_bits_values_7),
    .io_deq_bits_values_8(analysisQueue_io_deq_bits_values_8),
    .io_deq_bits_values_9(analysisQueue_io_deq_bits_values_9),
    .io_deq_bits_values_10(analysisQueue_io_deq_bits_values_10),
    .io_deq_bits_values_11(analysisQueue_io_deq_bits_values_11),
    .io_deq_bits_values_12(analysisQueue_io_deq_bits_values_12),
    .io_deq_bits_values_13(analysisQueue_io_deq_bits_values_13),
    .io_deq_bits_values_14(analysisQueue_io_deq_bits_values_14),
    .io_deq_bits_values_15(analysisQueue_io_deq_bits_values_15),
    .io_deq_bits_realMask(analysisQueue_io_deq_bits_realMask),
    .io_deq_bits_row(analysisQueue_io_deq_bits_row),
    .io_deq_bits_tile(analysisQueue_io_deq_bits_tile),
    .io_deq_bits_lastFrameTile(analysisQueue_io_deq_bits_lastFrameTile),
    .io_deq_bits_nonFinite(analysisQueue_io_deq_bits_nonFinite),
    .io_count(analysisQueue_io_count)
  );
  Queue_1 blockQueue (
    .clock(blockQueue_clock),
    .reset(blockQueue_reset),
    .io_enq_ready(blockQueue_io_enq_ready),
    .io_enq_valid(blockQueue_io_enq_valid),
    .io_enq_bits_residuals_0(blockQueue_io_enq_bits_residuals_0),
    .io_enq_bits_residuals_1(blockQueue_io_enq_bits_residuals_1),
    .io_enq_bits_residuals_2(blockQueue_io_enq_bits_residuals_2),
    .io_enq_bits_residuals_3(blockQueue_io_enq_bits_residuals_3),
    .io_enq_bits_residuals_4(blockQueue_io_enq_bits_residuals_4),
    .io_enq_bits_residuals_5(blockQueue_io_enq_bits_residuals_5),
    .io_enq_bits_residuals_6(blockQueue_io_enq_bits_residuals_6),
    .io_enq_bits_residuals_7(blockQueue_io_enq_bits_residuals_7),
    .io_enq_bits_residuals_8(blockQueue_io_enq_bits_residuals_8),
    .io_enq_bits_residuals_9(blockQueue_io_enq_bits_residuals_9),
    .io_enq_bits_residuals_10(blockQueue_io_enq_bits_residuals_10),
    .io_enq_bits_residuals_11(blockQueue_io_enq_bits_residuals_11),
    .io_enq_bits_residuals_12(blockQueue_io_enq_bits_residuals_12),
    .io_enq_bits_residuals_13(blockQueue_io_enq_bits_residuals_13),
    .io_enq_bits_residuals_14(blockQueue_io_enq_bits_residuals_14),
    .io_enq_bits_residuals_15(blockQueue_io_enq_bits_residuals_15),
    .io_enq_bits_residuals_16(blockQueue_io_enq_bits_residuals_16),
    .io_enq_bits_residuals_17(blockQueue_io_enq_bits_residuals_17),
    .io_enq_bits_residuals_18(blockQueue_io_enq_bits_residuals_18),
    .io_enq_bits_residuals_19(blockQueue_io_enq_bits_residuals_19),
    .io_enq_bits_residuals_20(blockQueue_io_enq_bits_residuals_20),
    .io_enq_bits_residuals_21(blockQueue_io_enq_bits_residuals_21),
    .io_enq_bits_residuals_22(blockQueue_io_enq_bits_residuals_22),
    .io_enq_bits_residuals_23(blockQueue_io_enq_bits_residuals_23),
    .io_enq_bits_residuals_24(blockQueue_io_enq_bits_residuals_24),
    .io_enq_bits_residuals_25(blockQueue_io_enq_bits_residuals_25),
    .io_enq_bits_residuals_26(blockQueue_io_enq_bits_residuals_26),
    .io_enq_bits_residuals_27(blockQueue_io_enq_bits_residuals_27),
    .io_enq_bits_residuals_28(blockQueue_io_enq_bits_residuals_28),
    .io_enq_bits_residuals_29(blockQueue_io_enq_bits_residuals_29),
    .io_enq_bits_residuals_30(blockQueue_io_enq_bits_residuals_30),
    .io_enq_bits_residuals_31(blockQueue_io_enq_bits_residuals_31),
    .io_enq_bits_rate(blockQueue_io_enq_bits_rate),
    .io_enq_bits_address(blockQueue_io_enq_bits_address),
    .io_deq_ready(blockQueue_io_deq_ready),
    .io_deq_valid(blockQueue_io_deq_valid),
    .io_deq_bits_residuals_0(blockQueue_io_deq_bits_residuals_0),
    .io_deq_bits_residuals_1(blockQueue_io_deq_bits_residuals_1),
    .io_deq_bits_residuals_2(blockQueue_io_deq_bits_residuals_2),
    .io_deq_bits_residuals_3(blockQueue_io_deq_bits_residuals_3),
    .io_deq_bits_residuals_4(blockQueue_io_deq_bits_residuals_4),
    .io_deq_bits_residuals_5(blockQueue_io_deq_bits_residuals_5),
    .io_deq_bits_residuals_6(blockQueue_io_deq_bits_residuals_6),
    .io_deq_bits_residuals_7(blockQueue_io_deq_bits_residuals_7),
    .io_deq_bits_residuals_8(blockQueue_io_deq_bits_residuals_8),
    .io_deq_bits_residuals_9(blockQueue_io_deq_bits_residuals_9),
    .io_deq_bits_residuals_10(blockQueue_io_deq_bits_residuals_10),
    .io_deq_bits_residuals_11(blockQueue_io_deq_bits_residuals_11),
    .io_deq_bits_residuals_12(blockQueue_io_deq_bits_residuals_12),
    .io_deq_bits_residuals_13(blockQueue_io_deq_bits_residuals_13),
    .io_deq_bits_residuals_14(blockQueue_io_deq_bits_residuals_14),
    .io_deq_bits_residuals_15(blockQueue_io_deq_bits_residuals_15),
    .io_deq_bits_residuals_16(blockQueue_io_deq_bits_residuals_16),
    .io_deq_bits_residuals_17(blockQueue_io_deq_bits_residuals_17),
    .io_deq_bits_residuals_18(blockQueue_io_deq_bits_residuals_18),
    .io_deq_bits_residuals_19(blockQueue_io_deq_bits_residuals_19),
    .io_deq_bits_residuals_20(blockQueue_io_deq_bits_residuals_20),
    .io_deq_bits_residuals_21(blockQueue_io_deq_bits_residuals_21),
    .io_deq_bits_residuals_22(blockQueue_io_deq_bits_residuals_22),
    .io_deq_bits_residuals_23(blockQueue_io_deq_bits_residuals_23),
    .io_deq_bits_residuals_24(blockQueue_io_deq_bits_residuals_24),
    .io_deq_bits_residuals_25(blockQueue_io_deq_bits_residuals_25),
    .io_deq_bits_residuals_26(blockQueue_io_deq_bits_residuals_26),
    .io_deq_bits_residuals_27(blockQueue_io_deq_bits_residuals_27),
    .io_deq_bits_residuals_28(blockQueue_io_deq_bits_residuals_28),
    .io_deq_bits_residuals_29(blockQueue_io_deq_bits_residuals_29),
    .io_deq_bits_residuals_30(blockQueue_io_deq_bits_residuals_30),
    .io_deq_bits_residuals_31(blockQueue_io_deq_bits_residuals_31),
    .io_deq_bits_rate(blockQueue_io_deq_bits_rate),
    .io_deq_bits_address(blockQueue_io_deq_bits_address),
    .io_count(blockQueue_io_count)
  );
  Queue_2 headerQueue (
    .clock(headerQueue_clock),
    .reset(headerQueue_reset),
    .io_enq_ready(headerQueue_io_enq_ready),
    .io_enq_valid(headerQueue_io_enq_valid),
    .io_enq_bits_address(headerQueue_io_enq_bits_address),
    .io_enq_bits_endAddress(headerQueue_io_enq_bits_endAddress),
    .io_enq_bits_descriptors(headerQueue_io_enq_bits_descriptors),
    .io_enq_bits_anchor(headerQueue_io_enq_bits_anchor),
    .io_enq_bits_anchored(headerQueue_io_enq_bits_anchored),
    .io_deq_ready(headerQueue_io_deq_ready),
    .io_deq_valid(headerQueue_io_deq_valid),
    .io_deq_bits_address(headerQueue_io_deq_bits_address),
    .io_deq_bits_endAddress(headerQueue_io_deq_bits_endAddress),
    .io_deq_bits_descriptors(headerQueue_io_deq_bits_descriptors),
    .io_deq_bits_anchor(headerQueue_io_deq_bits_anchor),
    .io_deq_bits_anchored(headerQueue_io_deq_bits_anchored),
    .io_count(headerQueue_io_count)
  );
  Arbiter chunkArbiter (
    .io_in_0_ready(chunkArbiter_io_in_0_ready),
    .io_in_0_valid(chunkArbiter_io_in_0_valid),
    .io_in_0_bits_address(chunkArbiter_io_in_0_bits_address),
    .io_in_0_bits_endAddress(chunkArbiter_io_in_0_bits_endAddress),
    .io_in_0_bits_data_0(chunkArbiter_io_in_0_bits_data_0),
    .io_in_0_bits_data_1(chunkArbiter_io_in_0_bits_data_1),
    .io_in_0_bits_data_2(chunkArbiter_io_in_0_bits_data_2),
    .io_in_0_bits_keepWords(chunkArbiter_io_in_0_bits_keepWords),
    .io_in_1_ready(chunkArbiter_io_in_1_ready),
    .io_in_1_valid(chunkArbiter_io_in_1_valid),
    .io_in_1_bits_address(chunkArbiter_io_in_1_bits_address),
    .io_in_1_bits_endAddress(chunkArbiter_io_in_1_bits_endAddress),
    .io_in_1_bits_data_0(chunkArbiter_io_in_1_bits_data_0),
    .io_in_1_bits_data_1(chunkArbiter_io_in_1_bits_data_1),
    .io_in_1_bits_data_2(chunkArbiter_io_in_1_bits_data_2),
    .io_in_1_bits_data_3(chunkArbiter_io_in_1_bits_data_3),
    .io_in_1_bits_data_4(chunkArbiter_io_in_1_bits_data_4),
    .io_in_1_bits_data_5(chunkArbiter_io_in_1_bits_data_5),
    .io_in_1_bits_data_6(chunkArbiter_io_in_1_bits_data_6),
    .io_in_1_bits_data_7(chunkArbiter_io_in_1_bits_data_7),
    .io_in_1_bits_data_8(chunkArbiter_io_in_1_bits_data_8),
    .io_in_1_bits_data_9(chunkArbiter_io_in_1_bits_data_9),
    .io_in_1_bits_data_10(chunkArbiter_io_in_1_bits_data_10),
    .io_in_1_bits_data_11(chunkArbiter_io_in_1_bits_data_11),
    .io_in_1_bits_data_12(chunkArbiter_io_in_1_bits_data_12),
    .io_in_1_bits_data_13(chunkArbiter_io_in_1_bits_data_13),
    .io_in_1_bits_data_14(chunkArbiter_io_in_1_bits_data_14),
    .io_in_1_bits_data_15(chunkArbiter_io_in_1_bits_data_15),
    .io_in_1_bits_data_16(chunkArbiter_io_in_1_bits_data_16),
    .io_in_1_bits_data_17(chunkArbiter_io_in_1_bits_data_17),
    .io_in_1_bits_data_18(chunkArbiter_io_in_1_bits_data_18),
    .io_in_1_bits_data_19(chunkArbiter_io_in_1_bits_data_19),
    .io_in_1_bits_data_20(chunkArbiter_io_in_1_bits_data_20),
    .io_in_1_bits_data_21(chunkArbiter_io_in_1_bits_data_21),
    .io_in_1_bits_data_22(chunkArbiter_io_in_1_bits_data_22),
    .io_in_1_bits_data_23(chunkArbiter_io_in_1_bits_data_23),
    .io_in_1_bits_data_24(chunkArbiter_io_in_1_bits_data_24),
    .io_in_1_bits_data_25(chunkArbiter_io_in_1_bits_data_25),
    .io_in_1_bits_data_26(chunkArbiter_io_in_1_bits_data_26),
    .io_in_1_bits_data_27(chunkArbiter_io_in_1_bits_data_27),
    .io_in_1_bits_data_28(chunkArbiter_io_in_1_bits_data_28),
    .io_in_1_bits_data_29(chunkArbiter_io_in_1_bits_data_29),
    .io_in_1_bits_data_30(chunkArbiter_io_in_1_bits_data_30),
    .io_in_1_bits_data_31(chunkArbiter_io_in_1_bits_data_31),
    .io_in_1_bits_keepWords(chunkArbiter_io_in_1_bits_keepWords),
    .io_out_ready(chunkArbiter_io_out_ready),
    .io_out_valid(chunkArbiter_io_out_valid),
    .io_out_bits_address(chunkArbiter_io_out_bits_address),
    .io_out_bits_endAddress(chunkArbiter_io_out_bits_endAddress),
    .io_out_bits_data_0(chunkArbiter_io_out_bits_data_0),
    .io_out_bits_data_1(chunkArbiter_io_out_bits_data_1),
    .io_out_bits_data_2(chunkArbiter_io_out_bits_data_2),
    .io_out_bits_data_3(chunkArbiter_io_out_bits_data_3),
    .io_out_bits_data_4(chunkArbiter_io_out_bits_data_4),
    .io_out_bits_data_5(chunkArbiter_io_out_bits_data_5),
    .io_out_bits_data_6(chunkArbiter_io_out_bits_data_6),
    .io_out_bits_data_7(chunkArbiter_io_out_bits_data_7),
    .io_out_bits_data_8(chunkArbiter_io_out_bits_data_8),
    .io_out_bits_data_9(chunkArbiter_io_out_bits_data_9),
    .io_out_bits_data_10(chunkArbiter_io_out_bits_data_10),
    .io_out_bits_data_11(chunkArbiter_io_out_bits_data_11),
    .io_out_bits_data_12(chunkArbiter_io_out_bits_data_12),
    .io_out_bits_data_13(chunkArbiter_io_out_bits_data_13),
    .io_out_bits_data_14(chunkArbiter_io_out_bits_data_14),
    .io_out_bits_data_15(chunkArbiter_io_out_bits_data_15),
    .io_out_bits_data_16(chunkArbiter_io_out_bits_data_16),
    .io_out_bits_data_17(chunkArbiter_io_out_bits_data_17),
    .io_out_bits_data_18(chunkArbiter_io_out_bits_data_18),
    .io_out_bits_data_19(chunkArbiter_io_out_bits_data_19),
    .io_out_bits_data_20(chunkArbiter_io_out_bits_data_20),
    .io_out_bits_data_21(chunkArbiter_io_out_bits_data_21),
    .io_out_bits_data_22(chunkArbiter_io_out_bits_data_22),
    .io_out_bits_data_23(chunkArbiter_io_out_bits_data_23),
    .io_out_bits_data_24(chunkArbiter_io_out_bits_data_24),
    .io_out_bits_data_25(chunkArbiter_io_out_bits_data_25),
    .io_out_bits_data_26(chunkArbiter_io_out_bits_data_26),
    .io_out_bits_data_27(chunkArbiter_io_out_bits_data_27),
    .io_out_bits_data_28(chunkArbiter_io_out_bits_data_28),
    .io_out_bits_data_29(chunkArbiter_io_out_bits_data_29),
    .io_out_bits_data_30(chunkArbiter_io_out_bits_data_30),
    .io_out_bits_data_31(chunkArbiter_io_out_bits_data_31),
    .io_out_bits_keepWords(chunkArbiter_io_out_bits_keepWords)
  );
  Queue_3 chunkBuffer (
    .clock(chunkBuffer_clock),
    .reset(chunkBuffer_reset),
    .io_enq_ready(chunkBuffer_io_enq_ready),
    .io_enq_valid(chunkBuffer_io_enq_valid),
    .io_enq_bits_address(chunkBuffer_io_enq_bits_address),
    .io_enq_bits_endAddress(chunkBuffer_io_enq_bits_endAddress),
    .io_enq_bits_data_0(chunkBuffer_io_enq_bits_data_0),
    .io_enq_bits_data_1(chunkBuffer_io_enq_bits_data_1),
    .io_enq_bits_data_2(chunkBuffer_io_enq_bits_data_2),
    .io_enq_bits_data_3(chunkBuffer_io_enq_bits_data_3),
    .io_enq_bits_data_4(chunkBuffer_io_enq_bits_data_4),
    .io_enq_bits_data_5(chunkBuffer_io_enq_bits_data_5),
    .io_enq_bits_data_6(chunkBuffer_io_enq_bits_data_6),
    .io_enq_bits_data_7(chunkBuffer_io_enq_bits_data_7),
    .io_enq_bits_data_8(chunkBuffer_io_enq_bits_data_8),
    .io_enq_bits_data_9(chunkBuffer_io_enq_bits_data_9),
    .io_enq_bits_data_10(chunkBuffer_io_enq_bits_data_10),
    .io_enq_bits_data_11(chunkBuffer_io_enq_bits_data_11),
    .io_enq_bits_data_12(chunkBuffer_io_enq_bits_data_12),
    .io_enq_bits_data_13(chunkBuffer_io_enq_bits_data_13),
    .io_enq_bits_data_14(chunkBuffer_io_enq_bits_data_14),
    .io_enq_bits_data_15(chunkBuffer_io_enq_bits_data_15),
    .io_enq_bits_data_16(chunkBuffer_io_enq_bits_data_16),
    .io_enq_bits_data_17(chunkBuffer_io_enq_bits_data_17),
    .io_enq_bits_data_18(chunkBuffer_io_enq_bits_data_18),
    .io_enq_bits_data_19(chunkBuffer_io_enq_bits_data_19),
    .io_enq_bits_data_20(chunkBuffer_io_enq_bits_data_20),
    .io_enq_bits_data_21(chunkBuffer_io_enq_bits_data_21),
    .io_enq_bits_data_22(chunkBuffer_io_enq_bits_data_22),
    .io_enq_bits_data_23(chunkBuffer_io_enq_bits_data_23),
    .io_enq_bits_data_24(chunkBuffer_io_enq_bits_data_24),
    .io_enq_bits_data_25(chunkBuffer_io_enq_bits_data_25),
    .io_enq_bits_data_26(chunkBuffer_io_enq_bits_data_26),
    .io_enq_bits_data_27(chunkBuffer_io_enq_bits_data_27),
    .io_enq_bits_data_28(chunkBuffer_io_enq_bits_data_28),
    .io_enq_bits_data_29(chunkBuffer_io_enq_bits_data_29),
    .io_enq_bits_data_30(chunkBuffer_io_enq_bits_data_30),
    .io_enq_bits_data_31(chunkBuffer_io_enq_bits_data_31),
    .io_enq_bits_keepWords(chunkBuffer_io_enq_bits_keepWords),
    .io_deq_ready(chunkBuffer_io_deq_ready),
    .io_deq_valid(chunkBuffer_io_deq_valid),
    .io_deq_bits_address(chunkBuffer_io_deq_bits_address),
    .io_deq_bits_endAddress(chunkBuffer_io_deq_bits_endAddress),
    .io_deq_bits_data_0(chunkBuffer_io_deq_bits_data_0),
    .io_deq_bits_data_1(chunkBuffer_io_deq_bits_data_1),
    .io_deq_bits_data_2(chunkBuffer_io_deq_bits_data_2),
    .io_deq_bits_data_3(chunkBuffer_io_deq_bits_data_3),
    .io_deq_bits_data_4(chunkBuffer_io_deq_bits_data_4),
    .io_deq_bits_data_5(chunkBuffer_io_deq_bits_data_5),
    .io_deq_bits_data_6(chunkBuffer_io_deq_bits_data_6),
    .io_deq_bits_data_7(chunkBuffer_io_deq_bits_data_7),
    .io_deq_bits_data_8(chunkBuffer_io_deq_bits_data_8),
    .io_deq_bits_data_9(chunkBuffer_io_deq_bits_data_9),
    .io_deq_bits_data_10(chunkBuffer_io_deq_bits_data_10),
    .io_deq_bits_data_11(chunkBuffer_io_deq_bits_data_11),
    .io_deq_bits_data_12(chunkBuffer_io_deq_bits_data_12),
    .io_deq_bits_data_13(chunkBuffer_io_deq_bits_data_13),
    .io_deq_bits_data_14(chunkBuffer_io_deq_bits_data_14),
    .io_deq_bits_data_15(chunkBuffer_io_deq_bits_data_15),
    .io_deq_bits_data_16(chunkBuffer_io_deq_bits_data_16),
    .io_deq_bits_data_17(chunkBuffer_io_deq_bits_data_17),
    .io_deq_bits_data_18(chunkBuffer_io_deq_bits_data_18),
    .io_deq_bits_data_19(chunkBuffer_io_deq_bits_data_19),
    .io_deq_bits_data_20(chunkBuffer_io_deq_bits_data_20),
    .io_deq_bits_data_21(chunkBuffer_io_deq_bits_data_21),
    .io_deq_bits_data_22(chunkBuffer_io_deq_bits_data_22),
    .io_deq_bits_data_23(chunkBuffer_io_deq_bits_data_23),
    .io_deq_bits_data_24(chunkBuffer_io_deq_bits_data_24),
    .io_deq_bits_data_25(chunkBuffer_io_deq_bits_data_25),
    .io_deq_bits_data_26(chunkBuffer_io_deq_bits_data_26),
    .io_deq_bits_data_27(chunkBuffer_io_deq_bits_data_27),
    .io_deq_bits_data_28(chunkBuffer_io_deq_bits_data_28),
    .io_deq_bits_data_29(chunkBuffer_io_deq_bits_data_29),
    .io_deq_bits_data_30(chunkBuffer_io_deq_bits_data_30),
    .io_deq_bits_data_31(chunkBuffer_io_deq_bits_data_31),
    .io_deq_bits_keepWords(chunkBuffer_io_deq_bits_keepWords),
    .io_count(chunkBuffer_io_count)
  );
  assign io_cfg_ready = state == 3'h0;
  assign io_in_ready = _inputMismatch_T & captureReady & needRealInputReg;
  assign io_write_valid = writer_io_write_valid;
  assign io_write_bits_address = writer_io_write_bits_address;
  assign io_write_bits_data = writer_io_write_bits_data;
  assign io_write_bits_keep = writer_io_write_bits_keep;
  assign io_result_valid = state == 3'h4;
  assign io_result_bits_success = resultSuccess;
  assign io_result_bits_error = resultError;
  assign io_result_bits_compressedBytes = resultCompressedBytes;
  assign io_result_bits_totalCycles = totalCycles;
  assign io_result_bits_firstInputToDoneCycles = firstInputSeen ? _io_result_bits_firstInputToDoneCycles_T_1 : 64'h0;
  assign io_result_bits_inputCycles = inputCycles;
  assign io_result_bits_sourceStallCycles = sourceStallCycles;
  assign io_result_bits_inputBackpressureCycles = inputBackpressureCycles;
  assign io_result_bits_paddingCycles = paddingCycles;
  assign io_result_bits_finalizerBusyCycles = analyzerBusyCycles;
  assign io_result_bits_replayBusyCycles = 64'h0;
  assign io_result_bits_packerBusyCycles = packerBusyCycles;
  assign io_result_bits_outputCycles = outputCycles;
  assign io_result_bits_outputStallCycles = outputStallCycles;
  assign io_result_bits_tileBankStallCycles = 64'h0;
  assign io_result_bits_groupBankStallCycles = 64'h0;
  assign io_result_bits_acceptedValues = acceptedValues;
  assign io_result_bits_launchedTiles = launchedTiles;
  assign io_result_bits_emittedBeats = emittedBeats;
  assign io_result_bits_emittedBytes = emittedBytes;
  assign io_busy = state != 3'h0;
  assign analyzer_clock = clock;
  assign analyzer_reset = reset;
  assign analyzer_io_clear = datapathClear;
  assign analyzer_io_start = state == 3'h1 & _analyzer_io_start_T_1;
  assign analyzer_io_stepExponentOffset = stepExponentOffsetReg;
  assign analyzer_io_in_valid = analysisQueue_io_deq_valid;
  assign analyzer_io_in_bits_values_0 = analysisQueue_io_deq_bits_values_0;
  assign analyzer_io_in_bits_values_1 = analysisQueue_io_deq_bits_values_1;
  assign analyzer_io_in_bits_values_2 = analysisQueue_io_deq_bits_values_2;
  assign analyzer_io_in_bits_values_3 = analysisQueue_io_deq_bits_values_3;
  assign analyzer_io_in_bits_values_4 = analysisQueue_io_deq_bits_values_4;
  assign analyzer_io_in_bits_values_5 = analysisQueue_io_deq_bits_values_5;
  assign analyzer_io_in_bits_values_6 = analysisQueue_io_deq_bits_values_6;
  assign analyzer_io_in_bits_values_7 = analysisQueue_io_deq_bits_values_7;
  assign analyzer_io_in_bits_values_8 = analysisQueue_io_deq_bits_values_8;
  assign analyzer_io_in_bits_values_9 = analysisQueue_io_deq_bits_values_9;
  assign analyzer_io_in_bits_values_10 = analysisQueue_io_deq_bits_values_10;
  assign analyzer_io_in_bits_values_11 = analysisQueue_io_deq_bits_values_11;
  assign analyzer_io_in_bits_values_12 = analysisQueue_io_deq_bits_values_12;
  assign analyzer_io_in_bits_values_13 = analysisQueue_io_deq_bits_values_13;
  assign analyzer_io_in_bits_values_14 = analysisQueue_io_deq_bits_values_14;
  assign analyzer_io_in_bits_values_15 = analysisQueue_io_deq_bits_values_15;
  assign analyzer_io_in_bits_realMask = analysisQueue_io_deq_bits_realMask;
  assign analyzer_io_in_bits_row = analysisQueue_io_deq_bits_row;
  assign analyzer_io_in_bits_tile = analysisQueue_io_deq_bits_tile;
  assign analyzer_io_in_bits_lastFrameTile = analysisQueue_io_deq_bits_lastFrameTile;
  assign analyzer_io_block_ready = blockQueue_io_enq_ready;
  assign analyzer_io_tileHeader_ready = headerQueue_io_enq_ready;
  assign packer_clock = clock;
  assign packer_reset = reset;
  assign packer_io_clear = datapathClear;
  assign packer_io_in_valid = blockQueue_io_deq_valid;
  assign packer_io_in_bits_residuals_0 = blockQueue_io_deq_bits_residuals_0;
  assign packer_io_in_bits_residuals_1 = blockQueue_io_deq_bits_residuals_1;
  assign packer_io_in_bits_residuals_2 = blockQueue_io_deq_bits_residuals_2;
  assign packer_io_in_bits_residuals_3 = blockQueue_io_deq_bits_residuals_3;
  assign packer_io_in_bits_residuals_4 = blockQueue_io_deq_bits_residuals_4;
  assign packer_io_in_bits_residuals_5 = blockQueue_io_deq_bits_residuals_5;
  assign packer_io_in_bits_residuals_6 = blockQueue_io_deq_bits_residuals_6;
  assign packer_io_in_bits_residuals_7 = blockQueue_io_deq_bits_residuals_7;
  assign packer_io_in_bits_residuals_8 = blockQueue_io_deq_bits_residuals_8;
  assign packer_io_in_bits_residuals_9 = blockQueue_io_deq_bits_residuals_9;
  assign packer_io_in_bits_residuals_10 = blockQueue_io_deq_bits_residuals_10;
  assign packer_io_in_bits_residuals_11 = blockQueue_io_deq_bits_residuals_11;
  assign packer_io_in_bits_residuals_12 = blockQueue_io_deq_bits_residuals_12;
  assign packer_io_in_bits_residuals_13 = blockQueue_io_deq_bits_residuals_13;
  assign packer_io_in_bits_residuals_14 = blockQueue_io_deq_bits_residuals_14;
  assign packer_io_in_bits_residuals_15 = blockQueue_io_deq_bits_residuals_15;
  assign packer_io_in_bits_residuals_16 = blockQueue_io_deq_bits_residuals_16;
  assign packer_io_in_bits_residuals_17 = blockQueue_io_deq_bits_residuals_17;
  assign packer_io_in_bits_residuals_18 = blockQueue_io_deq_bits_residuals_18;
  assign packer_io_in_bits_residuals_19 = blockQueue_io_deq_bits_residuals_19;
  assign packer_io_in_bits_residuals_20 = blockQueue_io_deq_bits_residuals_20;
  assign packer_io_in_bits_residuals_21 = blockQueue_io_deq_bits_residuals_21;
  assign packer_io_in_bits_residuals_22 = blockQueue_io_deq_bits_residuals_22;
  assign packer_io_in_bits_residuals_23 = blockQueue_io_deq_bits_residuals_23;
  assign packer_io_in_bits_residuals_24 = blockQueue_io_deq_bits_residuals_24;
  assign packer_io_in_bits_residuals_25 = blockQueue_io_deq_bits_residuals_25;
  assign packer_io_in_bits_residuals_26 = blockQueue_io_deq_bits_residuals_26;
  assign packer_io_in_bits_residuals_27 = blockQueue_io_deq_bits_residuals_27;
  assign packer_io_in_bits_residuals_28 = blockQueue_io_deq_bits_residuals_28;
  assign packer_io_in_bits_residuals_29 = blockQueue_io_deq_bits_residuals_29;
  assign packer_io_in_bits_residuals_30 = blockQueue_io_deq_bits_residuals_30;
  assign packer_io_in_bits_residuals_31 = blockQueue_io_deq_bits_residuals_31;
  assign packer_io_in_bits_rate = blockQueue_io_deq_bits_rate;
  assign packer_io_in_bits_address = blockQueue_io_deq_bits_address;
  assign packer_io_out_ready = chunkArbiter_io_in_1_ready;
  assign writer_clock = clock;
  assign writer_reset = reset;
  assign writer_io_clear = datapathClear;
  assign writer_io_halt = state == 3'h3;
  assign writer_io_start_valid = _analyzer_io_start_T & ~datapathClear;
  assign writer_io_start_bits_n = nReg;
  assign writer_io_start_bits_ebBits = ebReg;
  assign writer_io_start_bits_numTiles = numTilesReg;
  assign writer_io_start_bits_outputCapacityBytes = capacityReg;
  assign writer_io_chunk_valid = chunkBuffer_io_deq_valid;
  assign writer_io_chunk_bits_address = chunkBuffer_io_deq_bits_address;
  assign writer_io_chunk_bits_endAddress = chunkBuffer_io_deq_bits_endAddress;
  assign writer_io_chunk_bits_data_0 = chunkBuffer_io_deq_bits_data_0;
  assign writer_io_chunk_bits_data_1 = chunkBuffer_io_deq_bits_data_1;
  assign writer_io_chunk_bits_data_2 = chunkBuffer_io_deq_bits_data_2;
  assign writer_io_chunk_bits_data_3 = chunkBuffer_io_deq_bits_data_3;
  assign writer_io_chunk_bits_data_4 = chunkBuffer_io_deq_bits_data_4;
  assign writer_io_chunk_bits_data_5 = chunkBuffer_io_deq_bits_data_5;
  assign writer_io_chunk_bits_data_6 = chunkBuffer_io_deq_bits_data_6;
  assign writer_io_chunk_bits_data_7 = chunkBuffer_io_deq_bits_data_7;
  assign writer_io_chunk_bits_data_8 = chunkBuffer_io_deq_bits_data_8;
  assign writer_io_chunk_bits_data_9 = chunkBuffer_io_deq_bits_data_9;
  assign writer_io_chunk_bits_data_10 = chunkBuffer_io_deq_bits_data_10;
  assign writer_io_chunk_bits_data_11 = chunkBuffer_io_deq_bits_data_11;
  assign writer_io_chunk_bits_data_12 = chunkBuffer_io_deq_bits_data_12;
  assign writer_io_chunk_bits_data_13 = chunkBuffer_io_deq_bits_data_13;
  assign writer_io_chunk_bits_data_14 = chunkBuffer_io_deq_bits_data_14;
  assign writer_io_chunk_bits_data_15 = chunkBuffer_io_deq_bits_data_15;
  assign writer_io_chunk_bits_data_16 = chunkBuffer_io_deq_bits_data_16;
  assign writer_io_chunk_bits_data_17 = chunkBuffer_io_deq_bits_data_17;
  assign writer_io_chunk_bits_data_18 = chunkBuffer_io_deq_bits_data_18;
  assign writer_io_chunk_bits_data_19 = chunkBuffer_io_deq_bits_data_19;
  assign writer_io_chunk_bits_data_20 = chunkBuffer_io_deq_bits_data_20;
  assign writer_io_chunk_bits_data_21 = chunkBuffer_io_deq_bits_data_21;
  assign writer_io_chunk_bits_data_22 = chunkBuffer_io_deq_bits_data_22;
  assign writer_io_chunk_bits_data_23 = chunkBuffer_io_deq_bits_data_23;
  assign writer_io_chunk_bits_data_24 = chunkBuffer_io_deq_bits_data_24;
  assign writer_io_chunk_bits_data_25 = chunkBuffer_io_deq_bits_data_25;
  assign writer_io_chunk_bits_data_26 = chunkBuffer_io_deq_bits_data_26;
  assign writer_io_chunk_bits_data_27 = chunkBuffer_io_deq_bits_data_27;
  assign writer_io_chunk_bits_data_28 = chunkBuffer_io_deq_bits_data_28;
  assign writer_io_chunk_bits_data_29 = chunkBuffer_io_deq_bits_data_29;
  assign writer_io_chunk_bits_data_30 = chunkBuffer_io_deq_bits_data_30;
  assign writer_io_chunk_bits_data_31 = chunkBuffer_io_deq_bits_data_31;
  assign writer_io_chunk_bits_keepWords = chunkBuffer_io_deq_bits_keepWords;
  assign writer_io_finish_valid = _inputMismatch_T & allWorkDrained;
  assign writer_io_finish_bits = analyzer_io_done_bits_compressedBytes;
  assign writer_io_write_ready = io_write_ready;
  assign analysisQueue_clock = clock;
  assign analysisQueue_reset = reset | datapathClear;
  assign analysisQueue_io_enq_valid = _io_in_ready_T_1 & _analysisQueue_io_enq_valid_T_2;
  assign analysisQueue_io_enq_bits_values_0 = _analysisQueue_io_enq_bits_values_0_T_1 ? io_in_bits_values_0 : 32'h0;
  assign analysisQueue_io_enq_bits_values_1 = _analysisQueue_io_enq_bits_values_1_T_1 ? io_in_bits_values_1 : 32'h0;
  assign analysisQueue_io_enq_bits_values_2 = _analysisQueue_io_enq_bits_values_2_T_1 ? io_in_bits_values_2 : 32'h0;
  assign analysisQueue_io_enq_bits_values_3 = _analysisQueue_io_enq_bits_values_3_T_1 ? io_in_bits_values_3 : 32'h0;
  assign analysisQueue_io_enq_bits_values_4 = _analysisQueue_io_enq_bits_values_4_T_1 ? io_in_bits_values_4 : 32'h0;
  assign analysisQueue_io_enq_bits_values_5 = _analysisQueue_io_enq_bits_values_5_T_1 ? io_in_bits_values_5 : 32'h0;
  assign analysisQueue_io_enq_bits_values_6 = _analysisQueue_io_enq_bits_values_6_T_1 ? io_in_bits_values_6 : 32'h0;
  assign analysisQueue_io_enq_bits_values_7 = _analysisQueue_io_enq_bits_values_7_T_1 ? io_in_bits_values_7 : 32'h0;
  assign analysisQueue_io_enq_bits_values_8 = _analysisQueue_io_enq_bits_values_8_T_1 ? io_in_bits_values_8 : 32'h0;
  assign analysisQueue_io_enq_bits_values_9 = _analysisQueue_io_enq_bits_values_9_T_1 ? io_in_bits_values_9 : 32'h0;
  assign analysisQueue_io_enq_bits_values_10 = _analysisQueue_io_enq_bits_values_10_T_1 ? io_in_bits_values_10 : 32'h0;
  assign analysisQueue_io_enq_bits_values_11 = _analysisQueue_io_enq_bits_values_11_T_1 ? io_in_bits_values_11 : 32'h0;
  assign analysisQueue_io_enq_bits_values_12 = _analysisQueue_io_enq_bits_values_12_T_1 ? io_in_bits_values_12 : 32'h0;
  assign analysisQueue_io_enq_bits_values_13 = _analysisQueue_io_enq_bits_values_13_T_1 ? io_in_bits_values_13 : 32'h0;
  assign analysisQueue_io_enq_bits_values_14 = _analysisQueue_io_enq_bits_values_14_T_1 ? io_in_bits_values_14 : 32'h0;
  assign analysisQueue_io_enq_bits_values_15 = _analysisQueue_io_enq_bits_values_15_T_1 ? io_in_bits_values_15 : 32'h0;
  assign analysisQueue_io_enq_bits_realMask = needRealInputReg ? expectedKeepReg : 16'h0;
  assign analysisQueue_io_enq_bits_row = inputRow;
  assign analysisQueue_io_enq_bits_tile = captureTile;
  assign analysisQueue_io_enq_bits_lastFrameTile = captureLastTileReg;
  assign analysisQueue_io_enq_bits_nonFinite = sourceNonFinite & inputAcceptable;
  assign analysisQueue_io_deq_ready = analyzer_io_in_ready;
  assign blockQueue_clock = clock;
  assign blockQueue_reset = reset | datapathClear;
  assign blockQueue_io_enq_valid = analyzer_io_block_valid;
  assign blockQueue_io_enq_bits_residuals_0 = analyzer_io_block_bits_residuals_0;
  assign blockQueue_io_enq_bits_residuals_1 = analyzer_io_block_bits_residuals_1;
  assign blockQueue_io_enq_bits_residuals_2 = analyzer_io_block_bits_residuals_2;
  assign blockQueue_io_enq_bits_residuals_3 = analyzer_io_block_bits_residuals_3;
  assign blockQueue_io_enq_bits_residuals_4 = analyzer_io_block_bits_residuals_4;
  assign blockQueue_io_enq_bits_residuals_5 = analyzer_io_block_bits_residuals_5;
  assign blockQueue_io_enq_bits_residuals_6 = analyzer_io_block_bits_residuals_6;
  assign blockQueue_io_enq_bits_residuals_7 = analyzer_io_block_bits_residuals_7;
  assign blockQueue_io_enq_bits_residuals_8 = analyzer_io_block_bits_residuals_8;
  assign blockQueue_io_enq_bits_residuals_9 = analyzer_io_block_bits_residuals_9;
  assign blockQueue_io_enq_bits_residuals_10 = analyzer_io_block_bits_residuals_10;
  assign blockQueue_io_enq_bits_residuals_11 = analyzer_io_block_bits_residuals_11;
  assign blockQueue_io_enq_bits_residuals_12 = analyzer_io_block_bits_residuals_12;
  assign blockQueue_io_enq_bits_residuals_13 = analyzer_io_block_bits_residuals_13;
  assign blockQueue_io_enq_bits_residuals_14 = analyzer_io_block_bits_residuals_14;
  assign blockQueue_io_enq_bits_residuals_15 = analyzer_io_block_bits_residuals_15;
  assign blockQueue_io_enq_bits_residuals_16 = analyzer_io_block_bits_residuals_16;
  assign blockQueue_io_enq_bits_residuals_17 = analyzer_io_block_bits_residuals_17;
  assign blockQueue_io_enq_bits_residuals_18 = analyzer_io_block_bits_residuals_18;
  assign blockQueue_io_enq_bits_residuals_19 = analyzer_io_block_bits_residuals_19;
  assign blockQueue_io_enq_bits_residuals_20 = analyzer_io_block_bits_residuals_20;
  assign blockQueue_io_enq_bits_residuals_21 = analyzer_io_block_bits_residuals_21;
  assign blockQueue_io_enq_bits_residuals_22 = analyzer_io_block_bits_residuals_22;
  assign blockQueue_io_enq_bits_residuals_23 = analyzer_io_block_bits_residuals_23;
  assign blockQueue_io_enq_bits_residuals_24 = analyzer_io_block_bits_residuals_24;
  assign blockQueue_io_enq_bits_residuals_25 = analyzer_io_block_bits_residuals_25;
  assign blockQueue_io_enq_bits_residuals_26 = analyzer_io_block_bits_residuals_26;
  assign blockQueue_io_enq_bits_residuals_27 = analyzer_io_block_bits_residuals_27;
  assign blockQueue_io_enq_bits_residuals_28 = analyzer_io_block_bits_residuals_28;
  assign blockQueue_io_enq_bits_residuals_29 = analyzer_io_block_bits_residuals_29;
  assign blockQueue_io_enq_bits_residuals_30 = analyzer_io_block_bits_residuals_30;
  assign blockQueue_io_enq_bits_residuals_31 = analyzer_io_block_bits_residuals_31;
  assign blockQueue_io_enq_bits_rate = analyzer_io_block_bits_rate;
  assign blockQueue_io_enq_bits_address = analyzer_io_block_bits_address;
  assign blockQueue_io_deq_ready = packer_io_in_ready;
  assign headerQueue_clock = clock;
  assign headerQueue_reset = reset | datapathClear;
  assign headerQueue_io_enq_valid = analyzer_io_tileHeader_valid;
  assign headerQueue_io_enq_bits_address = analyzer_io_tileHeader_bits_address;
  assign headerQueue_io_enq_bits_endAddress = analyzer_io_tileHeader_bits_endAddress;
  assign headerQueue_io_enq_bits_descriptors = analyzer_io_tileHeader_bits_descriptors;
  assign headerQueue_io_enq_bits_anchor = analyzer_io_tileHeader_bits_anchor;
  assign headerQueue_io_enq_bits_anchored = analyzer_io_tileHeader_bits_anchored;
  assign headerQueue_io_deq_ready = chunkArbiter_io_in_0_ready;
  assign chunkArbiter_io_in_0_valid = headerQueue_io_deq_valid;
  assign chunkArbiter_io_in_0_bits_address = headerQueue_io_deq_bits_address;
  assign chunkArbiter_io_in_0_bits_endAddress = headerQueue_io_deq_bits_endAddress;
  assign chunkArbiter_io_in_0_bits_data_0 = headerQueue_io_deq_bits_descriptors[31:0];
  assign chunkArbiter_io_in_0_bits_data_1 = headerQueue_io_deq_bits_descriptors[63:32];
  assign chunkArbiter_io_in_0_bits_data_2 = headerQueue_io_deq_bits_anchor;
  assign chunkArbiter_io_in_0_bits_keepWords = headerQueue_io_deq_bits_anchored ? 32'h7 : 32'h3;
  assign chunkArbiter_io_in_1_valid = packer_io_out_valid;
  assign chunkArbiter_io_in_1_bits_address = packer_io_out_bits_address;
  assign chunkArbiter_io_in_1_bits_endAddress = packer_io_out_bits_endAddress;
  assign chunkArbiter_io_in_1_bits_data_0 = packer_io_out_bits_data_0;
  assign chunkArbiter_io_in_1_bits_data_1 = packer_io_out_bits_data_1;
  assign chunkArbiter_io_in_1_bits_data_2 = packer_io_out_bits_data_2;
  assign chunkArbiter_io_in_1_bits_data_3 = packer_io_out_bits_data_3;
  assign chunkArbiter_io_in_1_bits_data_4 = packer_io_out_bits_data_4;
  assign chunkArbiter_io_in_1_bits_data_5 = packer_io_out_bits_data_5;
  assign chunkArbiter_io_in_1_bits_data_6 = packer_io_out_bits_data_6;
  assign chunkArbiter_io_in_1_bits_data_7 = packer_io_out_bits_data_7;
  assign chunkArbiter_io_in_1_bits_data_8 = packer_io_out_bits_data_8;
  assign chunkArbiter_io_in_1_bits_data_9 = packer_io_out_bits_data_9;
  assign chunkArbiter_io_in_1_bits_data_10 = packer_io_out_bits_data_10;
  assign chunkArbiter_io_in_1_bits_data_11 = packer_io_out_bits_data_11;
  assign chunkArbiter_io_in_1_bits_data_12 = packer_io_out_bits_data_12;
  assign chunkArbiter_io_in_1_bits_data_13 = packer_io_out_bits_data_13;
  assign chunkArbiter_io_in_1_bits_data_14 = packer_io_out_bits_data_14;
  assign chunkArbiter_io_in_1_bits_data_15 = packer_io_out_bits_data_15;
  assign chunkArbiter_io_in_1_bits_data_16 = packer_io_out_bits_data_16;
  assign chunkArbiter_io_in_1_bits_data_17 = packer_io_out_bits_data_17;
  assign chunkArbiter_io_in_1_bits_data_18 = packer_io_out_bits_data_18;
  assign chunkArbiter_io_in_1_bits_data_19 = packer_io_out_bits_data_19;
  assign chunkArbiter_io_in_1_bits_data_20 = packer_io_out_bits_data_20;
  assign chunkArbiter_io_in_1_bits_data_21 = packer_io_out_bits_data_21;
  assign chunkArbiter_io_in_1_bits_data_22 = packer_io_out_bits_data_22;
  assign chunkArbiter_io_in_1_bits_data_23 = packer_io_out_bits_data_23;
  assign chunkArbiter_io_in_1_bits_data_24 = packer_io_out_bits_data_24;
  assign chunkArbiter_io_in_1_bits_data_25 = packer_io_out_bits_data_25;
  assign chunkArbiter_io_in_1_bits_data_26 = packer_io_out_bits_data_26;
  assign chunkArbiter_io_in_1_bits_data_27 = packer_io_out_bits_data_27;
  assign chunkArbiter_io_in_1_bits_data_28 = packer_io_out_bits_data_28;
  assign chunkArbiter_io_in_1_bits_data_29 = packer_io_out_bits_data_29;
  assign chunkArbiter_io_in_1_bits_data_30 = packer_io_out_bits_data_30;
  assign chunkArbiter_io_in_1_bits_data_31 = packer_io_out_bits_data_31;
  assign chunkArbiter_io_in_1_bits_keepWords = packer_io_out_bits_keepWords;
  assign chunkArbiter_io_out_ready = chunkBuffer_io_enq_ready;
  assign chunkBuffer_clock = clock;
  assign chunkBuffer_reset = reset | datapathClear;
  assign chunkBuffer_io_enq_valid = chunkArbiter_io_out_valid;
  assign chunkBuffer_io_enq_bits_address = chunkArbiter_io_out_bits_address;
  assign chunkBuffer_io_enq_bits_endAddress = chunkArbiter_io_out_bits_endAddress;
  assign chunkBuffer_io_enq_bits_data_0 = chunkArbiter_io_out_bits_data_0;
  assign chunkBuffer_io_enq_bits_data_1 = chunkArbiter_io_out_bits_data_1;
  assign chunkBuffer_io_enq_bits_data_2 = chunkArbiter_io_out_bits_data_2;
  assign chunkBuffer_io_enq_bits_data_3 = chunkArbiter_io_out_bits_data_3;
  assign chunkBuffer_io_enq_bits_data_4 = chunkArbiter_io_out_bits_data_4;
  assign chunkBuffer_io_enq_bits_data_5 = chunkArbiter_io_out_bits_data_5;
  assign chunkBuffer_io_enq_bits_data_6 = chunkArbiter_io_out_bits_data_6;
  assign chunkBuffer_io_enq_bits_data_7 = chunkArbiter_io_out_bits_data_7;
  assign chunkBuffer_io_enq_bits_data_8 = chunkArbiter_io_out_bits_data_8;
  assign chunkBuffer_io_enq_bits_data_9 = chunkArbiter_io_out_bits_data_9;
  assign chunkBuffer_io_enq_bits_data_10 = chunkArbiter_io_out_bits_data_10;
  assign chunkBuffer_io_enq_bits_data_11 = chunkArbiter_io_out_bits_data_11;
  assign chunkBuffer_io_enq_bits_data_12 = chunkArbiter_io_out_bits_data_12;
  assign chunkBuffer_io_enq_bits_data_13 = chunkArbiter_io_out_bits_data_13;
  assign chunkBuffer_io_enq_bits_data_14 = chunkArbiter_io_out_bits_data_14;
  assign chunkBuffer_io_enq_bits_data_15 = chunkArbiter_io_out_bits_data_15;
  assign chunkBuffer_io_enq_bits_data_16 = chunkArbiter_io_out_bits_data_16;
  assign chunkBuffer_io_enq_bits_data_17 = chunkArbiter_io_out_bits_data_17;
  assign chunkBuffer_io_enq_bits_data_18 = chunkArbiter_io_out_bits_data_18;
  assign chunkBuffer_io_enq_bits_data_19 = chunkArbiter_io_out_bits_data_19;
  assign chunkBuffer_io_enq_bits_data_20 = chunkArbiter_io_out_bits_data_20;
  assign chunkBuffer_io_enq_bits_data_21 = chunkArbiter_io_out_bits_data_21;
  assign chunkBuffer_io_enq_bits_data_22 = chunkArbiter_io_out_bits_data_22;
  assign chunkBuffer_io_enq_bits_data_23 = chunkArbiter_io_out_bits_data_23;
  assign chunkBuffer_io_enq_bits_data_24 = chunkArbiter_io_out_bits_data_24;
  assign chunkBuffer_io_enq_bits_data_25 = chunkArbiter_io_out_bits_data_25;
  assign chunkBuffer_io_enq_bits_data_26 = chunkArbiter_io_out_bits_data_26;
  assign chunkBuffer_io_enq_bits_data_27 = chunkArbiter_io_out_bits_data_27;
  assign chunkBuffer_io_enq_bits_data_28 = chunkArbiter_io_out_bits_data_28;
  assign chunkBuffer_io_enq_bits_data_29 = chunkArbiter_io_out_bits_data_29;
  assign chunkBuffer_io_enq_bits_data_30 = chunkArbiter_io_out_bits_data_30;
  assign chunkBuffer_io_enq_bits_data_31 = chunkArbiter_io_out_bits_data_31;
  assign chunkBuffer_io_enq_bits_keepWords = chunkArbiter_io_out_bits_keepWords;
  assign chunkBuffer_io_deq_ready = writer_io_chunk_ready;
  always @(posedge clock) begin
    if (reset) begin
      state <= 3'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        if (io_cfg_bits_version != 8'h2) begin
          state <= 3'h4;
        end else begin
          state <= _GEN_70;
        end
      end
    end else if (3'h1 == state) begin
      if (io_abort) begin
        state <= 3'h3;
      end else begin
        state <= _GEN_111;
      end
    end else if (3'h2 == state) begin
      state <= _GEN_124;
    end else begin
      state <= _GEN_128;
    end
    if (3'h0 == state) begin
      if (_T_37) begin
        nReg <= io_cfg_bits_n;
      end
    end
    if (3'h0 == state) begin
      if (_T_37) begin
        ebReg <= io_cfg_bits_ebBits;
      end
    end
    if (3'h0 == state) begin
      if (_T_37) begin
        capacityReg <= io_cfg_bits_outputCapacityBytes;
      end
    end
    if (3'h0 == state) begin
      if (_T_37) begin
        numTilesReg <= tiles;
      end
    end
    if (3'h0 == state) begin
      if (_T_37) begin
        if (_supportedSubnormalBound_T) begin
          if (fraction[22]) begin
            stepExponentOffsetReg <= 9'h17;
          end else begin
            stepExponentOffsetReg <= 9'h16;
          end
        end else begin
          stepExponentOffsetReg <= _configuredStepExponentOffset_T_5;
        end
      end
    end
    datapathClear <= reset | (state == 3'h0 | state == 3'h4 | terminationBoundary);
    if (reset) begin
      inputRow <= 4'h0;
    end else if (3'h0 == state) begin
      inputRow <= _GEN_58;
    end else if (3'h1 == state) begin
      if (io_abort) begin
        inputRow <= _GEN_58;
      end else begin
        inputRow <= _GEN_108;
      end
    end else begin
      inputRow <= _GEN_58;
    end
    if (reset) begin
      captureTile <= 25'h0;
    end else if (3'h0 == state) begin
      captureTile <= _GEN_60;
    end else if (3'h1 == state) begin
      if (io_abort) begin
        captureTile <= _GEN_60;
      end else begin
        captureTile <= _GEN_109;
      end
    end else begin
      captureTile <= _GEN_60;
    end
    if (reset) begin
      tilesBeforeLastReg <= 25'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        if (tiles == 25'h0) begin
          tilesBeforeLastReg <= 25'h0;
        end else begin
          tilesBeforeLastReg <= _tilesBeforeLastReg_T_4;
        end
      end else begin
        tilesBeforeLastReg <= _GEN_62;
      end
    end else begin
      tilesBeforeLastReg <= _GEN_62;
    end
    if (reset) begin
      captureLastTileReg <= 1'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        captureLastTileReg <= tiles == 25'h1;
      end else begin
        captureLastTileReg <= _GEN_61;
      end
    end else begin
      captureLastTileReg <= _GEN_61;
    end
    if (reset) begin
      allSamplesLaunched <= 1'h0;
    end else if (3'h0 == state) begin
      allSamplesLaunched <= _GEN_59;
    end else if (3'h1 == state) begin
      if (io_abort) begin
        allSamplesLaunched <= _GEN_59;
      end else begin
        allSamplesLaunched <= _GEN_110;
      end
    end else begin
      allSamplesLaunched <= _GEN_59;
    end
    if (reset) begin
      beatsBeforeLastReg <= 28'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        beatsBeforeLastReg <= beatsBeforeLast;
      end else begin
        beatsBeforeLastReg <= _GEN_51;
      end
    end else begin
      beatsBeforeLastReg <= _GEN_51;
    end
    if (reset) begin
      finalKeepReg <= 16'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        if (finalLaneCount == 5'h0) begin
          finalKeepReg <= 16'h0;
        end else begin
          finalKeepReg <= finalKeep_wide;
        end
      end
    end
    if (reset) begin
      expectedKeepReg <= 16'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        if (initialLaneCount == 5'h0) begin
          expectedKeepReg <= 16'h0;
        end else begin
          expectedKeepReg <= expectedKeepReg_wide;
        end
      end else begin
        expectedKeepReg <= _GEN_53;
      end
    end else begin
      expectedKeepReg <= _GEN_53;
    end
    if (reset) begin
      expectedLastReg <= 1'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        expectedLastReg <= beatsBeforeLast == 28'h0;
      end else begin
        expectedLastReg <= _GEN_54;
      end
    end else begin
      expectedLastReg <= _GEN_54;
    end
    if (reset) begin
      needRealInputReg <= 1'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        needRealInputReg <= io_cfg_bits_n != 32'h0;
      end else begin
        needRealInputReg <= _GEN_55;
      end
    end else begin
      needRealInputReg <= _GEN_55;
    end
    if (reset) begin
      inputFaultValid <= 1'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        inputFaultValid <= 1'h0;
      end else begin
        inputFaultValid <= _GEN_49;
      end
    end else begin
      inputFaultValid <= _GEN_49;
    end
    if (reset) begin
      inputFaultCode <= 4'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        inputFaultCode <= 4'h0;
      end else begin
        inputFaultCode <= _GEN_50;
      end
    end else begin
      inputFaultCode <= _GEN_50;
    end
    if (reset) begin
      totalCycles <= 64'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        totalCycles <= 64'h0;
      end else begin
        totalCycles <= _GEN_4;
      end
    end else begin
      totalCycles <= _GEN_4;
    end
    if (reset) begin
      inputCycles <= 64'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        inputCycles <= 64'h0;
      end else begin
        inputCycles <= _GEN_5;
      end
    end else begin
      inputCycles <= _GEN_5;
    end
    if (reset) begin
      sourceStallCycles <= 64'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        sourceStallCycles <= 64'h0;
      end else begin
        sourceStallCycles <= _GEN_6;
      end
    end else begin
      sourceStallCycles <= _GEN_6;
    end
    if (reset) begin
      inputBackpressureCycles <= 64'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        inputBackpressureCycles <= 64'h0;
      end else begin
        inputBackpressureCycles <= _GEN_7;
      end
    end else begin
      inputBackpressureCycles <= _GEN_7;
    end
    if (reset) begin
      paddingCycles <= 64'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        paddingCycles <= 64'h0;
      end else begin
        paddingCycles <= _GEN_8;
      end
    end else begin
      paddingCycles <= _GEN_8;
    end
    if (reset) begin
      analyzerBusyCycles <= 64'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        analyzerBusyCycles <= 64'h0;
      end else begin
        analyzerBusyCycles <= _GEN_9;
      end
    end else begin
      analyzerBusyCycles <= _GEN_9;
    end
    if (reset) begin
      packerBusyCycles <= 64'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        packerBusyCycles <= 64'h0;
      end else begin
        packerBusyCycles <= _GEN_10;
      end
    end else begin
      packerBusyCycles <= _GEN_10;
    end
    if (reset) begin
      outputCycles <= 64'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        outputCycles <= 64'h0;
      end else begin
        outputCycles <= _GEN_11;
      end
    end else begin
      outputCycles <= _GEN_11;
    end
    if (reset) begin
      outputStallCycles <= 64'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        outputStallCycles <= 64'h0;
      end else begin
        outputStallCycles <= _GEN_12;
      end
    end else begin
      outputStallCycles <= _GEN_12;
    end
    if (reset) begin
      acceptedValues <= 32'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        acceptedValues <= 32'h0;
      end else begin
        acceptedValues <= _GEN_13;
      end
    end else begin
      acceptedValues <= _GEN_13;
    end
    if (reset) begin
      launchedTiles <= 25'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        launchedTiles <= 25'h0;
      end else begin
        launchedTiles <= _GEN_14;
      end
    end else begin
      launchedTiles <= _GEN_14;
    end
    if (reset) begin
      emittedBeats <= 64'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        emittedBeats <= 64'h0;
      end else begin
        emittedBeats <= _GEN_15;
      end
    end else begin
      emittedBeats <= _GEN_15;
    end
    if (reset) begin
      emittedBytes <= 64'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        emittedBytes <= 64'h0;
      end else begin
        emittedBytes <= _GEN_16;
      end
    end else begin
      emittedBytes <= _GEN_16;
    end
    if (reset) begin
      firstInputCycle <= 64'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        firstInputCycle <= 64'h0;
      end else begin
        firstInputCycle <= _GEN_57;
      end
    end else begin
      firstInputCycle <= _GEN_57;
    end
    if (reset) begin
      firstInputSeen <= 1'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        firstInputSeen <= 1'h0;
      end else begin
        firstInputSeen <= _GEN_56;
      end
    end else begin
      firstInputSeen <= _GEN_56;
    end
    if (reset) begin
      resultSuccess <= 1'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        resultSuccess <= 1'h0;
      end
    end else if (!(3'h1 == state)) begin
      if (3'h2 == state) begin
        resultSuccess <= _GEN_121;
      end
    end
    if (reset) begin
      resultError <= 4'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        if (io_cfg_bits_version != 8'h2) begin
          resultError <= 4'h1;
        end else begin
          resultError <= _GEN_69;
        end
      end
    end else if (3'h1 == state) begin
      if (io_abort) begin
        resultError <= 4'hb;
      end
    end else if (3'h2 == state) begin
      resultError <= _GEN_123;
    end
    if (reset) begin
      resultCompressedBytes <= 64'h0;
    end else if (3'h0 == state) begin
      if (_T_37) begin
        resultCompressedBytes <= 64'h0;
      end
    end else if (!(3'h1 == state)) begin
      if (3'h2 == state) begin
        resultCompressedBytes <= _GEN_122;
      end
    end
    if (reset) begin
      sampleEventValid <= 1'h0;
    end else begin
      sampleEventValid <= sampleFire;
    end
    if (sampleFire) begin
      sampleEventValues <= _sampleEventValues_T_44;
    end
    if (sampleFire) begin
      sampleEventPadding <= _sampleEventPadding_T_47;
    end
    if (sampleFire) begin
      sampleEventRowZero <= _sampleEventRowZero_T;
    end
    if (reset) begin
      writeEventValid <= 1'h0;
    end else begin
      writeEventValid <= _writeEventValid_T;
    end
    if (_writeEventValid_T) begin
      writeEventBytes <= _writeEventBytes_T_380;
    end
    if (reset) begin
      writeStallEvent <= 1'h0;
    end else begin
      writeStallEvent <= io_write_valid & ~io_write_ready;
    end
  end
// Register and memory initialization
`ifdef RANDOMIZE_GARBAGE_ASSIGN
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_INVALID_ASSIGN
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_REG_INIT
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_MEM_INIT
`define RANDOMIZE
`endif
`ifndef RANDOM
`define RANDOM $random
`endif
`ifdef RANDOMIZE_MEM_INIT
  integer initvar;
`endif
`ifndef SYNTHESIS
`ifdef FIRRTL_BEFORE_INITIAL
`FIRRTL_BEFORE_INITIAL
`endif
initial begin
  `ifdef RANDOMIZE
    `ifdef INIT_RANDOM
      `INIT_RANDOM
    `endif
    `ifndef VERILATOR
      `ifdef RANDOMIZE_DELAY
        #`RANDOMIZE_DELAY begin end
      `else
        #0.002 begin end
      `endif
    `endif
`ifdef RANDOMIZE_REG_INIT
  _RAND_0 = {1{`RANDOM}};
  state = _RAND_0[2:0];
  _RAND_1 = {1{`RANDOM}};
  nReg = _RAND_1[31:0];
  _RAND_2 = {1{`RANDOM}};
  ebReg = _RAND_2[31:0];
  _RAND_3 = {2{`RANDOM}};
  capacityReg = _RAND_3[63:0];
  _RAND_4 = {1{`RANDOM}};
  numTilesReg = _RAND_4[24:0];
  _RAND_5 = {1{`RANDOM}};
  stepExponentOffsetReg = _RAND_5[8:0];
  _RAND_6 = {1{`RANDOM}};
  datapathClear = _RAND_6[0:0];
  _RAND_7 = {1{`RANDOM}};
  inputRow = _RAND_7[3:0];
  _RAND_8 = {1{`RANDOM}};
  captureTile = _RAND_8[24:0];
  _RAND_9 = {1{`RANDOM}};
  tilesBeforeLastReg = _RAND_9[24:0];
  _RAND_10 = {1{`RANDOM}};
  captureLastTileReg = _RAND_10[0:0];
  _RAND_11 = {1{`RANDOM}};
  allSamplesLaunched = _RAND_11[0:0];
  _RAND_12 = {1{`RANDOM}};
  beatsBeforeLastReg = _RAND_12[27:0];
  _RAND_13 = {1{`RANDOM}};
  finalKeepReg = _RAND_13[15:0];
  _RAND_14 = {1{`RANDOM}};
  expectedKeepReg = _RAND_14[15:0];
  _RAND_15 = {1{`RANDOM}};
  expectedLastReg = _RAND_15[0:0];
  _RAND_16 = {1{`RANDOM}};
  needRealInputReg = _RAND_16[0:0];
  _RAND_17 = {1{`RANDOM}};
  inputFaultValid = _RAND_17[0:0];
  _RAND_18 = {1{`RANDOM}};
  inputFaultCode = _RAND_18[3:0];
  _RAND_19 = {2{`RANDOM}};
  totalCycles = _RAND_19[63:0];
  _RAND_20 = {2{`RANDOM}};
  inputCycles = _RAND_20[63:0];
  _RAND_21 = {2{`RANDOM}};
  sourceStallCycles = _RAND_21[63:0];
  _RAND_22 = {2{`RANDOM}};
  inputBackpressureCycles = _RAND_22[63:0];
  _RAND_23 = {2{`RANDOM}};
  paddingCycles = _RAND_23[63:0];
  _RAND_24 = {2{`RANDOM}};
  analyzerBusyCycles = _RAND_24[63:0];
  _RAND_25 = {2{`RANDOM}};
  packerBusyCycles = _RAND_25[63:0];
  _RAND_26 = {2{`RANDOM}};
  outputCycles = _RAND_26[63:0];
  _RAND_27 = {2{`RANDOM}};
  outputStallCycles = _RAND_27[63:0];
  _RAND_28 = {1{`RANDOM}};
  acceptedValues = _RAND_28[31:0];
  _RAND_29 = {1{`RANDOM}};
  launchedTiles = _RAND_29[24:0];
  _RAND_30 = {2{`RANDOM}};
  emittedBeats = _RAND_30[63:0];
  _RAND_31 = {2{`RANDOM}};
  emittedBytes = _RAND_31[63:0];
  _RAND_32 = {2{`RANDOM}};
  firstInputCycle = _RAND_32[63:0];
  _RAND_33 = {1{`RANDOM}};
  firstInputSeen = _RAND_33[0:0];
  _RAND_34 = {1{`RANDOM}};
  resultSuccess = _RAND_34[0:0];
  _RAND_35 = {1{`RANDOM}};
  resultError = _RAND_35[3:0];
  _RAND_36 = {2{`RANDOM}};
  resultCompressedBytes = _RAND_36[63:0];
  _RAND_37 = {1{`RANDOM}};
  sampleEventValid = _RAND_37[0:0];
  _RAND_38 = {1{`RANDOM}};
  sampleEventValues = _RAND_38[4:0];
  _RAND_39 = {1{`RANDOM}};
  sampleEventPadding = _RAND_39[4:0];
  _RAND_40 = {1{`RANDOM}};
  sampleEventRowZero = _RAND_40[0:0];
  _RAND_41 = {1{`RANDOM}};
  writeEventValid = _RAND_41[0:0];
  _RAND_42 = {1{`RANDOM}};
  writeEventBytes = _RAND_42[7:0];
  _RAND_43 = {1{`RANDOM}};
  writeStallEvent = _RAND_43[0:0];
`endif // RANDOMIZE_REG_INIT
  `endif // RANDOMIZE
end // initial
`ifdef FIRRTL_AFTER_INITIAL
`FIRRTL_AFTER_INITIAL
`endif
`endif // SYNTHESIS
endmodule
module FlowSZRegisteredCore(
  input   clock,
  input   reset,
  output  io_signature
);
`ifdef RANDOMIZE_REG_INIT
  reg [31:0] _RAND_0;
  reg [1023:0] _RAND_1;
  reg [2335:0] _RAND_2;
`endif // RANDOMIZE_REG_INIT
  wire  core_clock;
  wire  core_reset;
  wire  core_io_cfg_ready;
  wire  core_io_cfg_valid;
  wire [31:0] core_io_cfg_bits_n;
  wire [31:0] core_io_cfg_bits_ebBits;
  wire [7:0] core_io_cfg_bits_version;
  wire [63:0] core_io_cfg_bits_outputCapacityBytes;
  wire  core_io_in_ready;
  wire  core_io_in_valid;
  wire [31:0] core_io_in_bits_values_0;
  wire [31:0] core_io_in_bits_values_1;
  wire [31:0] core_io_in_bits_values_2;
  wire [31:0] core_io_in_bits_values_3;
  wire [31:0] core_io_in_bits_values_4;
  wire [31:0] core_io_in_bits_values_5;
  wire [31:0] core_io_in_bits_values_6;
  wire [31:0] core_io_in_bits_values_7;
  wire [31:0] core_io_in_bits_values_8;
  wire [31:0] core_io_in_bits_values_9;
  wire [31:0] core_io_in_bits_values_10;
  wire [31:0] core_io_in_bits_values_11;
  wire [31:0] core_io_in_bits_values_12;
  wire [31:0] core_io_in_bits_values_13;
  wire [31:0] core_io_in_bits_values_14;
  wire [31:0] core_io_in_bits_values_15;
  wire [15:0] core_io_in_bits_keep;
  wire  core_io_in_bits_last;
  wire  core_io_write_ready;
  wire  core_io_write_valid;
  wire [63:0] core_io_write_bits_address;
  wire [1023:0] core_io_write_bits_data;
  wire [127:0] core_io_write_bits_keep;
  wire  core_io_result_ready;
  wire  core_io_result_valid;
  wire  core_io_result_bits_success;
  wire [3:0] core_io_result_bits_error;
  wire [63:0] core_io_result_bits_compressedBytes;
  wire [63:0] core_io_result_bits_totalCycles;
  wire [63:0] core_io_result_bits_firstInputToDoneCycles;
  wire [63:0] core_io_result_bits_inputCycles;
  wire [63:0] core_io_result_bits_sourceStallCycles;
  wire [63:0] core_io_result_bits_inputBackpressureCycles;
  wire [63:0] core_io_result_bits_paddingCycles;
  wire [63:0] core_io_result_bits_finalizerBusyCycles;
  wire [63:0] core_io_result_bits_replayBusyCycles;
  wire [63:0] core_io_result_bits_packerBusyCycles;
  wire [63:0] core_io_result_bits_outputCycles;
  wire [63:0] core_io_result_bits_outputStallCycles;
  wire [63:0] core_io_result_bits_tileBankStallCycles;
  wire [63:0] core_io_result_bits_groupBankStallCycles;
  wire [31:0] core_io_result_bits_acceptedValues;
  wire [24:0] core_io_result_bits_launchedTiles;
  wire [63:0] core_io_result_bits_emittedBeats;
  wire [63:0] core_io_result_bits_emittedBytes;
  wire  core_io_abort;
  wire  core_io_busy;
  reg [1:0] resetSync;
  wire [1:0] _resetSync_T_1 = {resetSync[0],1'h0};
  wire  localReset = |resetSync;
  reg [1023:0] sourceState;
  wire  _feedback_T_4 = sourceState[1023] ^ sourceState[1022] ^ sourceState[1017];
  wire  feedback = _feedback_T_4 ^ sourceState[1012];
  wire [1023:0] _sourceState_T_1 = {sourceState[1022:0],feedback};
  wire [250:0] capturedCoreOutputs_lo_lo = {core_io_result_bits_groupBankStallCycles,core_io_result_bits_acceptedValues,
    core_io_result_bits_launchedTiles,core_io_result_bits_emittedBeats,core_io_result_bits_emittedBytes,core_io_busy,
    localReset};
  wire [698:0] capturedCoreOutputs_lo = {core_io_result_bits_paddingCycles,core_io_result_bits_finalizerBusyCycles,
    core_io_result_bits_replayBusyCycles,core_io_result_bits_packerBusyCycles,core_io_result_bits_outputCycles,
    core_io_result_bits_outputStallCycles,core_io_result_bits_tileBankStallCycles,capturedCoreOutputs_lo_lo};
  wire [387:0] capturedCoreOutputs_hi_lo = {core_io_result_bits_error,core_io_result_bits_compressedBytes,
    core_io_result_bits_totalCycles,core_io_result_bits_firstInputToDoneCycles,core_io_result_bits_inputCycles,
    core_io_result_bits_sourceStallCycles,core_io_result_bits_inputBackpressureCycles};
  wire [2307:0] capturedCoreOutputs = {core_io_cfg_ready,core_io_in_ready,core_io_write_valid,core_io_write_bits_address
    ,core_io_write_bits_data,core_io_write_bits_keep,core_io_result_valid,core_io_result_bits_success,
    capturedCoreOutputs_hi_lo,capturedCoreOutputs_lo};
  reg [2307:0] sinkState;
  FlowSZCore core (
    .clock(core_clock),
    .reset(core_reset),
    .io_cfg_ready(core_io_cfg_ready),
    .io_cfg_valid(core_io_cfg_valid),
    .io_cfg_bits_n(core_io_cfg_bits_n),
    .io_cfg_bits_ebBits(core_io_cfg_bits_ebBits),
    .io_cfg_bits_version(core_io_cfg_bits_version),
    .io_cfg_bits_outputCapacityBytes(core_io_cfg_bits_outputCapacityBytes),
    .io_in_ready(core_io_in_ready),
    .io_in_valid(core_io_in_valid),
    .io_in_bits_values_0(core_io_in_bits_values_0),
    .io_in_bits_values_1(core_io_in_bits_values_1),
    .io_in_bits_values_2(core_io_in_bits_values_2),
    .io_in_bits_values_3(core_io_in_bits_values_3),
    .io_in_bits_values_4(core_io_in_bits_values_4),
    .io_in_bits_values_5(core_io_in_bits_values_5),
    .io_in_bits_values_6(core_io_in_bits_values_6),
    .io_in_bits_values_7(core_io_in_bits_values_7),
    .io_in_bits_values_8(core_io_in_bits_values_8),
    .io_in_bits_values_9(core_io_in_bits_values_9),
    .io_in_bits_values_10(core_io_in_bits_values_10),
    .io_in_bits_values_11(core_io_in_bits_values_11),
    .io_in_bits_values_12(core_io_in_bits_values_12),
    .io_in_bits_values_13(core_io_in_bits_values_13),
    .io_in_bits_values_14(core_io_in_bits_values_14),
    .io_in_bits_values_15(core_io_in_bits_values_15),
    .io_in_bits_keep(core_io_in_bits_keep),
    .io_in_bits_last(core_io_in_bits_last),
    .io_write_ready(core_io_write_ready),
    .io_write_valid(core_io_write_valid),
    .io_write_bits_address(core_io_write_bits_address),
    .io_write_bits_data(core_io_write_bits_data),
    .io_write_bits_keep(core_io_write_bits_keep),
    .io_result_ready(core_io_result_ready),
    .io_result_valid(core_io_result_valid),
    .io_result_bits_success(core_io_result_bits_success),
    .io_result_bits_error(core_io_result_bits_error),
    .io_result_bits_compressedBytes(core_io_result_bits_compressedBytes),
    .io_result_bits_totalCycles(core_io_result_bits_totalCycles),
    .io_result_bits_firstInputToDoneCycles(core_io_result_bits_firstInputToDoneCycles),
    .io_result_bits_inputCycles(core_io_result_bits_inputCycles),
    .io_result_bits_sourceStallCycles(core_io_result_bits_sourceStallCycles),
    .io_result_bits_inputBackpressureCycles(core_io_result_bits_inputBackpressureCycles),
    .io_result_bits_paddingCycles(core_io_result_bits_paddingCycles),
    .io_result_bits_finalizerBusyCycles(core_io_result_bits_finalizerBusyCycles),
    .io_result_bits_replayBusyCycles(core_io_result_bits_replayBusyCycles),
    .io_result_bits_packerBusyCycles(core_io_result_bits_packerBusyCycles),
    .io_result_bits_outputCycles(core_io_result_bits_outputCycles),
    .io_result_bits_outputStallCycles(core_io_result_bits_outputStallCycles),
    .io_result_bits_tileBankStallCycles(core_io_result_bits_tileBankStallCycles),
    .io_result_bits_groupBankStallCycles(core_io_result_bits_groupBankStallCycles),
    .io_result_bits_acceptedValues(core_io_result_bits_acceptedValues),
    .io_result_bits_launchedTiles(core_io_result_bits_launchedTiles),
    .io_result_bits_emittedBeats(core_io_result_bits_emittedBeats),
    .io_result_bits_emittedBytes(core_io_result_bits_emittedBytes),
    .io_abort(core_io_abort),
    .io_busy(core_io_busy)
  );
  assign io_signature = ^sinkState;
  assign core_clock = clock;
  assign core_reset = |resetSync;
  assign core_io_cfg_valid = sourceState[0];
  assign core_io_cfg_bits_n = sourceState[32:1];
  assign core_io_cfg_bits_ebBits = sourceState[64:33];
  assign core_io_cfg_bits_version = sourceState[72:65];
  assign core_io_cfg_bits_outputCapacityBytes = sourceState[136:73];
  assign core_io_in_valid = sourceState[137];
  assign core_io_in_bits_values_0 = sourceState[169:138];
  assign core_io_in_bits_values_1 = sourceState[201:170];
  assign core_io_in_bits_values_2 = sourceState[233:202];
  assign core_io_in_bits_values_3 = sourceState[265:234];
  assign core_io_in_bits_values_4 = sourceState[297:266];
  assign core_io_in_bits_values_5 = sourceState[329:298];
  assign core_io_in_bits_values_6 = sourceState[361:330];
  assign core_io_in_bits_values_7 = sourceState[393:362];
  assign core_io_in_bits_values_8 = sourceState[425:394];
  assign core_io_in_bits_values_9 = sourceState[457:426];
  assign core_io_in_bits_values_10 = sourceState[489:458];
  assign core_io_in_bits_values_11 = sourceState[521:490];
  assign core_io_in_bits_values_12 = sourceState[553:522];
  assign core_io_in_bits_values_13 = sourceState[585:554];
  assign core_io_in_bits_values_14 = sourceState[617:586];
  assign core_io_in_bits_values_15 = sourceState[649:618];
  assign core_io_in_bits_keep = sourceState[665:650];
  assign core_io_in_bits_last = sourceState[666];
  assign core_io_write_ready = sourceState[667];
  assign core_io_result_ready = sourceState[668];
  assign core_io_abort = sourceState[669];
  always @(posedge clock) begin
    if (reset) begin
      resetSync <= 2'h3;
    end else begin
      resetSync <= _resetSync_T_1;
    end
    if (localReset) begin
      sourceState <= 1024'h1;
    end else begin
      sourceState <= _sourceState_T_1;
    end
    if (localReset) begin
      sinkState <= 2308'h0;
    end else begin
      sinkState <= capturedCoreOutputs;
    end
  end
// Register and memory initialization
`ifdef RANDOMIZE_GARBAGE_ASSIGN
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_INVALID_ASSIGN
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_REG_INIT
`define RANDOMIZE
`endif
`ifdef RANDOMIZE_MEM_INIT
`define RANDOMIZE
`endif
`ifndef RANDOM
`define RANDOM $random
`endif
`ifdef RANDOMIZE_MEM_INIT
  integer initvar;
`endif
`ifndef SYNTHESIS
`ifdef FIRRTL_BEFORE_INITIAL
`FIRRTL_BEFORE_INITIAL
`endif
initial begin
  `ifdef RANDOMIZE
    `ifdef INIT_RANDOM
      `INIT_RANDOM
    `endif
    `ifndef VERILATOR
      `ifdef RANDOMIZE_DELAY
        #`RANDOMIZE_DELAY begin end
      `else
        #0.002 begin end
      `endif
    `endif
`ifdef RANDOMIZE_REG_INIT
  _RAND_0 = {1{`RANDOM}};
  resetSync = _RAND_0[1:0];
  _RAND_1 = {32{`RANDOM}};
  sourceState = _RAND_1[1023:0];
  _RAND_2 = {73{`RANDOM}};
  sinkState = _RAND_2[2307:0];
`endif // RANDOMIZE_REG_INIT
  `endif // RANDOMIZE
end // initial
`ifdef FIRRTL_AFTER_INITIAL
`FIRRTL_AFTER_INITIAL
`endif
`endif // SYNTHESIS
endmodule
