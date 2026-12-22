//===-- X86SchedPentium.td - X86 P5 Pentium Scheduling -----*- tablegen -*-===//
//
// Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
//===----------------------------------------------------------------------===//
//
// This file defines the scheduling model for the Intel P5 Pentium (i586).
//
//===----------------------------------------------------------------------===//

def PentiumModel : SchedMachineModel {
  let IssueWidth = 2;
  let MicroOpBufferSize = 0; // Forces in-order scheduling
  let LoadLatency = 1;
  let HighLatency = 10;
  let CompleteModel = 0;     // Unlisted instructions fall back
  let PostRAScheduler = 1;   // Enable Post-RA scheduling (U/V pairing + AGI)
}

let SchedModel = PentiumModel in {
  // P5's D1 pairing logic stalls on any RAW register dependency regardless of
  // whether the instruction has a folded load, so ReadAfterLd must be 0.
  def : ReadAdvance<ReadAfterLd, 0>;
  def : ReadAdvance<ReadAfterVecLd, 0>;
  def : ReadAdvance<ReadAfterVecXLd, 0>;
  def : ReadAdvance<ReadAfterVecYLd, 0>;
  def : ReadAdvance<ReadInt2Fpu, 0>;

  // BufferSize = 0 enables strict in-order resource hazard tracking in
  // MachineScheduler for U-pipe, V-pipe, and the x87 FP pipeline.
  let BufferSize = 0 in {
    def P5PipeU  : ProcResource<1>;
    def P5PipeV  : ProcResource<1>;
    def P5PipeUV : ProcResGroup<[P5PipeU, P5PipeV]>;
    def P5PipeFP : ProcResource<1>;
  }

  // Helper for non-pairable integer instructions that block both U and V pipes
  // for their full execution duration.
  multiclass P5WriteResNP<SchedWrite SchedRW, int Lat> {
    def : WriteRes<SchedRW, [P5PipeU, P5PipeV]> {
      let Latency = Lat;
      let ReleaseAtCycles = [Lat, Lat];
      let SingleIssue = 1;
    }
  }

  //===--------------------------------------------------------------------===//
  // Pairable in either U or V (UV-pairable)
  //===--------------------------------------------------------------------===//
  def : WriteRes<WriteALU,   [P5PipeUV]> { let Latency = 1; }
  def : WriteRes<WriteLoad,  [P5PipeUV]> { let Latency = 1; }
  def : WriteRes<WriteStore, [P5PipeUV]> { let Latency = 1; }
  def : WriteRes<WriteMove,  [P5PipeUV]> { let Latency = 1; }
  def : WriteRes<WriteLEA,   [P5PipeUV]> { let Latency = 1; }
  def : WriteRes<WriteNop,   [P5PipeUV]> { let Latency = 1; }
  def : WriteRes<WriteZero,  [P5PipeUV]> { let Latency = 1; }
  def : WriteRes<WriteALULd, [P5PipeUV]> {
    let Latency = 2;
    let ReleaseAtCycles = [2];
  }

  // WriteRMW is appended to WriteALULd / WriteADCLd / WriteBitTestSet*Ld in
  // WriteSequence (e.g. WriteALURMW = [WriteALULd, WriteRMW] -> Latency 3).
  // Use NumMicroOps = 0 and no extra ProcResources to avoid double-counting
  // micro-ops or mixing group/subunit resources on WriteADCRMW / shifts.
  def : WriteRes<WriteRMW, []> {
    let Latency = 1;
    let NumMicroOps = 0;
  }

  //===--------------------------------------------------------------------===//
  // U-pipe only (must be first in pair; can pair with V or UV in V-pipe)
  //===--------------------------------------------------------------------===//
  let BeginGroup = 1 in {
    def : WriteRes<WriteShift,  [P5PipeU]> { let Latency = 1; }
    def : WriteRes<WriteADC,    [P5PipeU]> { let Latency = 1; }
    def : WriteRes<WriteRotate, [P5PipeU]> { let Latency = 1; }
    def : WriteRes<WriteADCLd,  [P5PipeU]> {
      let Latency = 2;
      let ReleaseAtCycles = [2];
    }
  }

  //===--------------------------------------------------------------------===//
  // V-pipe only (must end pair; can pair in V-pipe after U or UV)
  //===--------------------------------------------------------------------===//
  let EndGroup = 1 in {
    def : WriteRes<WriteJump, [P5PipeV]> { let Latency = 1; }
  }

  //===--------------------------------------------------------------------===//
  // Non-pairable integer instructions (SingleIssue, occupy both U and V)
  //===--------------------------------------------------------------------===//
  defm : P5WriteResNP<WriteSystem,          100>;
  defm : P5WriteResNP<WriteMicrocoded,      100>;
  defm : P5WriteResNP<WriteJumpLd,          2>;

  defm : P5WriteResNP<WriteShiftLd,         3>;
  defm : P5WriteResNP<WriteShiftCL,         4>;
  defm : P5WriteResNP<WriteShiftCLLd,       4>;
  defm : P5WriteResNP<WriteRotateLd,        3>;
  defm : P5WriteResNP<WriteRotateCL,        4>;
  defm : P5WriteResNP<WriteRotateCLLd,      4>;
  defm : P5WriteResNP<WriteSHDrri,          4>;
  defm : P5WriteResNP<WriteSHDrrcl,         4>;
  defm : P5WriteResNP<WriteSHDmri,          4>;
  defm : P5WriteResNP<WriteSHDmrcl,         5>;

  defm : P5WriteResNP<WriteIMul8Ld,         11>;
  defm : P5WriteResNP<WriteIMul8,           11>;
  defm : P5WriteResNP<WriteIMul16Ld,        10>;
  defm : P5WriteResNP<WriteIMul16,          10>;
  defm : P5WriteResNP<WriteIMul16ImmLd,     10>;
  defm : P5WriteResNP<WriteIMul16Imm,       10>;
  defm : P5WriteResNP<WriteIMul16RegLd,     10>;
  defm : P5WriteResNP<WriteIMul16Reg,       10>;
  defm : P5WriteResNP<WriteIMul32Ld,        10>;
  defm : P5WriteResNP<WriteIMul32,          10>;
  defm : P5WriteResNP<WriteIMul32ImmLd,     10>;
  defm : P5WriteResNP<WriteIMul32Imm,       10>;
  defm : P5WriteResNP<WriteIMul32RegLd,     10>;
  defm : P5WriteResNP<WriteIMul32Reg,       10>;

  defm : P5WriteResNP<WriteDiv8Ld,          17>;
  defm : P5WriteResNP<WriteDiv8,            17>;
  defm : P5WriteResNP<WriteDiv16Ld,         25>;
  defm : P5WriteResNP<WriteDiv16,           25>;
  defm : P5WriteResNP<WriteDiv32Ld,         41>;
  defm : P5WriteResNP<WriteDiv32,           41>;
  defm : P5WriteResNP<WriteIDiv8Ld,         22>;
  defm : P5WriteResNP<WriteIDiv8,           22>;
  defm : P5WriteResNP<WriteIDiv16Ld,        30>;
  defm : P5WriteResNP<WriteIDiv16,          30>;
  defm : P5WriteResNP<WriteIDiv32Ld,        46>;
  defm : P5WriteResNP<WriteIDiv32,          46>;

  defm : P5WriteResNP<WriteBSFLd,           19>;
  defm : P5WriteResNP<WriteBSF,             18>;
  defm : P5WriteResNP<WriteBSRLd,           26>;
  defm : P5WriteResNP<WriteBSR,             25>;
  defm : P5WriteResNP<WriteBSWAP32,         1>;
  defm : P5WriteResNP<WriteBitTestImmLd,    4>;
  defm : P5WriteResNP<WriteBitTestRegLd,    9>;
  defm : P5WriteResNP<WriteBitTest,         4>;
  defm : P5WriteResNP<WriteBitTestSetImmLd, 8>;
  defm : P5WriteResNP<WriteBitTestSetRegLd, 13>;
  defm : P5WriteResNP<WriteBitTestSet,      7>;
  defm : P5WriteResNP<WriteXCHG,            3>;
  defm : P5WriteResNP<WriteCMPXCHG,         5>;
  defm : P5WriteResNP<WriteCMPXCHGLd,       6>;
  defm : P5WriteResNP<WriteCMPXCHGRMW,      10>;
  defm : P5WriteResNP<WriteSETCC,           1>;
  defm : P5WriteResNP<WriteSETCCStore,      2>;
  defm : P5WriteResNP<WriteLAHFSAHF,        2>;

  //===--------------------------------------------------------------------===//
  // x87 Floating-Point (non-pairable with integer ops; FADD/FMUL pipelined,
  // FDIV/FSQRT non-pipelined on P5PipeFP but can overlap with integer ops)
  //===--------------------------------------------------------------------===//
  multiclass P5WriteResFP<SchedWrite SchedRW, int Lat, int IssueCyc = 1,
                          int FPCyc = 1> {
    def : WriteRes<SchedRW, [P5PipeU, P5PipeV, P5PipeFP]> {
      let Latency = Lat;
      let ReleaseAtCycles = [IssueCyc, IssueCyc, FPCyc];
      let SingleIssue = 1;
    }
  }

  defm : P5WriteResFP<WriteFLoad,     1, 1, 1>;
  defm : P5WriteResFP<WriteFStore,    2, 2, 2>;
  defm : P5WriteResFP<WriteFMove,     1, 1, 1>;
  defm : P5WriteResFP<WriteFLD0,      2, 2, 2>;
  defm : P5WriteResFP<WriteFLD1,      2, 2, 2>;
  defm : P5WriteResFP<WriteFLDC,      2, 2, 2>;
  defm : P5WriteResFP<WriteFSign,     1, 1, 1>;
  defm : P5WriteResFP<WriteFSignLd,   1, 1, 1>;
  defm : P5WriteResFP<WriteFCom,      1, 1, 1>;
  defm : P5WriteResFP<WriteFComLd,    2, 1, 1>;
  defm : P5WriteResFP<WriteFAdd,      3, 1, 1>;
  defm : P5WriteResFP<WriteFAddLd,    3, 1, 1>;
  defm : P5WriteResFP<WriteFAdd64,    3, 1, 1>;
  defm : P5WriteResFP<WriteFAdd64Ld,  3, 1, 1>;
  defm : P5WriteResFP<WriteFMul,      3, 1, 1>;
  defm : P5WriteResFP<WriteFMulLd,    3, 1, 1>;
  defm : P5WriteResFP<WriteFMul64,    3, 1, 1>;
  defm : P5WriteResFP<WriteFMul64Ld,  3, 1, 1>;
  defm : P5WriteResFP<WriteFDiv,      39, 1, 39>;
  defm : P5WriteResFP<WriteFDivLd,    39, 1, 39>;
  defm : P5WriteResFP<WriteFDiv64,    39, 1, 39>;
  defm : P5WriteResFP<WriteFDiv64Ld,  39, 1, 39>;
  defm : P5WriteResFP<WriteFSqrt,     70, 1, 70>;
  defm : P5WriteResFP<WriteFSqrtLd,   70, 1, 70>;
  defm : P5WriteResFP<WriteFSqrt64,   70, 1, 70>;
  defm : P5WriteResFP<WriteFSqrt64Ld, 70, 1, 70>;
  defm : P5WriteResFP<WriteFSqrt80,   70, 1, 70>;
  defm : P5WriteResFP<WriteFSqrt80Ld, 70, 1, 70>;

  //===--------------------------------------------------------------------===//
  // P5-specific instruction overrides (instructions whose generic SchedRW
  // assumes modern/pairable execution unlike P5)
  //===--------------------------------------------------------------------===//
  def P5WriteNP1c : SchedWriteRes<[P5PipeU, P5PipeV]> {
    let Latency = 1;
    let ReleaseAtCycles = [1, 1];
    let SingleIssue = 1;
  }
  def P5WriteNP2c : SchedWriteRes<[P5PipeU, P5PipeV]> {
    let Latency = 2;
    let ReleaseAtCycles = [2, 2];
    let SingleIssue = 1;
  }
  def P5WriteNP3c : SchedWriteRes<[P5PipeU, P5PipeV]> {
    let Latency = 3;
    let ReleaseAtCycles = [3, 3];
    let SingleIssue = 1;
  }
  def P5WriteFLD : SchedWriteRes<[P5PipeU, P5PipeV, P5PipeFP]> {
    let Latency = 1;
    let ReleaseAtCycles = [1, 1, 1];
    let SingleIssue = 1;
  }
  def P5WriteFLD80 : SchedWriteRes<[P5PipeU, P5PipeV, P5PipeFP]> {
    let Latency = 3;
    let ReleaseAtCycles = [3, 3, 3];
    let SingleIssue = 1;
  }
  def P5WriteFST : SchedWriteRes<[P5PipeU, P5PipeV, P5PipeFP]> {
    let Latency = 2;
    let ReleaseAtCycles = [2, 2, 2];
    let SingleIssue = 1;
  }
  def P5WriteFST80 : SchedWriteRes<[P5PipeU, P5PipeV, P5PipeFP]> {
    let Latency = 3;
    let ReleaseAtCycles = [3, 3, 3];
    let SingleIssue = 1;
  }
  def P5WriteFILD : SchedWriteRes<[P5PipeU, P5PipeV, P5PipeFP]> {
    let Latency = 3;
    let ReleaseAtCycles = [1, 1, 1];
    let SingleIssue = 1;
  }
  def P5WriteFIST : SchedWriteRes<[P5PipeU, P5PipeV, P5PipeFP]> {
    let Latency = 6;
    let ReleaseAtCycles = [6, 6, 6];
    let SingleIssue = 1;
  }
  def P5WriteFXCH : SchedWriteRes<[P5PipeV]> {
    let Latency = 1;
    let EndGroup = 1;
  }

  // MOVZX / MOVSX are 3 cycles and non-pairable on P5.
  def : InstRW<[P5WriteNP3c],
               (instrs MOVZX16rr8, MOVZX16rm8, MOVZX32rr8, MOVZX32rm8,
                       MOVZX32rr16, MOVZX32rm16, MOVZX16rr16, MOVZX16rm16,
                       MOVSX16rr8, MOVSX16rm8, MOVSX32rr8, MOVSX32rm8,
                       MOVSX32rr16, MOVSX32rm16, MOVSX16rr16, MOVSX16rm16)>;

  // NEG / NOT are non-pairable on P5 (1 cycle reg, 3 cycles mem).
  def : InstRW<[P5WriteNP1c],
               (instrs NEG8r, NEG16r, NEG32r, NOT8r, NOT16r, NOT32r)>;
  def : InstRW<[P5WriteNP3c],
               (instrs NEG8m, NEG16m, NEG32m, NOT8m, NOT16m, NOT32m)>;

  // Sign-extension instructions on AL/AX/EAX are non-pairable on P5.
  def : InstRW<[P5WriteNP3c], (instrs CBW, CWDE)>;
  def : InstRW<[P5WriteNP2c], (instrs CWD, CDQ)>;

  // x87 memory loads, stores, integer conversions, and FXCH (generic X86
  // definitions tag these with integer WriteLoad/WriteStore/WriteMove).
  def : InstRW<[P5WriteFLD],
               (instrs LD_F32m, LD_F64m, LD_Frr,
                       LD_Fp32m, LD_Fp64m, LD_Fp32m64, LD_Fp64m80, LD_Fp32m80)>;
  def : InstRW<[P5WriteFLD80], (instrs LD_F80m, LD_Fp80m)>;
  def : InstRW<[P5WriteFST],
               (instrs ST_F32m, ST_F64m, ST_FP32m, ST_FP64m, ST_Frr, ST_FPrr,
                       ST_Fp32m, ST_Fp64m32, ST_Fp64m, ST_Fp80m32, ST_Fp80m64,
                       ST_FpP32m, ST_FpP64m32, ST_FpP64m, ST_FpP80m32,
                       ST_FpP80m64)>;
  def : InstRW<[P5WriteFST80], (instrs ST_FP80m, ST_FpP80m)>;
  def : InstRW<[P5WriteFILD],
               (instrs ILD_F16m, ILD_F32m, ILD_F64m,
                       ILD_Fp16m32, ILD_Fp32m32, ILD_Fp64m32,
                       ILD_Fp16m64, ILD_Fp32m64, ILD_Fp64m64,
                       ILD_Fp16m80, ILD_Fp32m80, ILD_Fp64m80)>;
  def : InstRW<[P5WriteFIST],
               (instrs IST_F16m, IST_F32m, IST_FP16m, IST_FP32m, IST_FP64m,
                       IST_Fp16m32, IST_Fp32m32, IST_Fp64m32,
                       IST_Fp16m64, IST_Fp32m64, IST_Fp64m64,
                       IST_Fp16m80, IST_Fp32m80, IST_Fp64m80)>;
  def : InstRW<[P5WriteFXCH], (instrs XCH_F)>;

  //===--------------------------------------------------------------------===//
  // Unsupported on non-MMX P5 (x86-64, P6+, MMX, SSE, AVX, BMI, AES, etc.)
  //===--------------------------------------------------------------------===//

  // 64-bit, P6+, BMI, system/fence
  defm : X86WriteResUnsupported<WriteStoreNT>;
  defm : X86WriteResUnsupported<WriteVecMaskedGatherWriteback>;
  defm : X86WriteResPairUnsupported<WriteIMul64>;
  defm : X86WriteResPairUnsupported<WriteIMul64Imm>;
  defm : X86WriteResPairUnsupported<WriteIMul64Reg>;
  defm : X86WriteResPairUnsupported<WriteMULX32>;
  defm : X86WriteResPairUnsupported<WriteMULX64>;
  defm : X86WriteResUnsupported<WriteIMulH>;
  defm : X86WriteResUnsupported<WriteIMulHLd>;
  defm : X86WriteResUnsupported<WriteBSWAP64>;
  defm : X86WriteResPairUnsupported<WriteDiv64>;
  defm : X86WriteResPairUnsupported<WriteIDiv64>;
  defm : X86WriteResPairUnsupported<WritePOPCNT>;
  defm : X86WriteResPairUnsupported<WriteLZCNT>;
  defm : X86WriteResPairUnsupported<WriteTZCNT>;
  defm : X86WriteResPairUnsupported<WriteCMOV>;
  defm : X86WriteResUnsupported<WriteFCMOV>;
  defm : X86WriteResPairUnsupported<WriteBEXTR>;
  defm : X86WriteResPairUnsupported<WriteBLS>;
  defm : X86WriteResPairUnsupported<WriteBZHI>;
  defm : X86WriteResUnsupported<WriteFence>;

  // SSE/AVX floating-point
  defm : X86WriteResUnsupported<WriteFLoadX>;
  defm : X86WriteResUnsupported<WriteFLoadY>;
  defm : X86WriteResUnsupported<WriteFMaskedLoad>;
  defm : X86WriteResUnsupported<WriteFMaskedLoadY>;
  defm : X86WriteResUnsupported<WriteFStoreX>;
  defm : X86WriteResUnsupported<WriteFStoreY>;
  defm : X86WriteResUnsupported<WriteFStoreNT>;
  defm : X86WriteResUnsupported<WriteFStoreNTX>;
  defm : X86WriteResUnsupported<WriteFStoreNTY>;
  defm : X86WriteResUnsupported<WriteFMaskedStore32>;
  defm : X86WriteResUnsupported<WriteFMaskedStore64>;
  defm : X86WriteResUnsupported<WriteFMaskedStore32Y>;
  defm : X86WriteResUnsupported<WriteFMaskedStore64Y>;
  defm : X86WriteResUnsupported<WriteFMoveX>;
  defm : X86WriteResUnsupported<WriteFMoveY>;
  defm : X86WriteResUnsupported<WriteFMoveZ>;

  defm : X86WriteResPairUnsupported<WriteFAddX>;
  defm : X86WriteResPairUnsupported<WriteFAddY>;
  defm : X86WriteResPairUnsupported<WriteFAddZ>;
  defm : X86WriteResPairUnsupported<WriteFAdd64X>;
  defm : X86WriteResPairUnsupported<WriteFAdd64Y>;
  defm : X86WriteResPairUnsupported<WriteFAdd64Z>;
  defm : X86WriteResPairUnsupported<WriteFCmp>;
  defm : X86WriteResPairUnsupported<WriteFCmpX>;
  defm : X86WriteResPairUnsupported<WriteFCmpY>;
  defm : X86WriteResPairUnsupported<WriteFCmpZ>;
  defm : X86WriteResPairUnsupported<WriteFCmp64>;
  defm : X86WriteResPairUnsupported<WriteFCmp64X>;
  defm : X86WriteResPairUnsupported<WriteFCmp64Y>;
  defm : X86WriteResPairUnsupported<WriteFCmp64Z>;
  defm : X86WriteResPairUnsupported<WriteFComX>;
  defm : X86WriteResPairUnsupported<WriteFMulX>;
  defm : X86WriteResPairUnsupported<WriteFMulY>;
  defm : X86WriteResPairUnsupported<WriteFMulZ>;
  defm : X86WriteResPairUnsupported<WriteFMul64X>;
  defm : X86WriteResPairUnsupported<WriteFMul64Y>;
  defm : X86WriteResPairUnsupported<WriteFMul64Z>;
  defm : X86WriteResPairUnsupported<WriteFDivX>;
  defm : X86WriteResPairUnsupported<WriteFDivY>;
  defm : X86WriteResPairUnsupported<WriteFDivZ>;
  defm : X86WriteResPairUnsupported<WriteFDiv64X>;
  defm : X86WriteResPairUnsupported<WriteFDiv64Y>;
  defm : X86WriteResPairUnsupported<WriteFDiv64Z>;
  defm : X86WriteResPairUnsupported<WriteFSqrtX>;
  defm : X86WriteResPairUnsupported<WriteFSqrtY>;
  defm : X86WriteResPairUnsupported<WriteFSqrtZ>;
  defm : X86WriteResPairUnsupported<WriteFSqrt64X>;
  defm : X86WriteResPairUnsupported<WriteFSqrt64Y>;
  defm : X86WriteResPairUnsupported<WriteFSqrt64Z>;
  defm : X86WriteResPairUnsupported<WriteFRcp>;
  defm : X86WriteResPairUnsupported<WriteFRcpX>;
  defm : X86WriteResPairUnsupported<WriteFRcpY>;
  defm : X86WriteResPairUnsupported<WriteFRcpZ>;
  defm : X86WriteResPairUnsupported<WriteFRsqrt>;
  defm : X86WriteResPairUnsupported<WriteFRsqrtX>;
  defm : X86WriteResPairUnsupported<WriteFRsqrtY>;
  defm : X86WriteResPairUnsupported<WriteFRsqrtZ>;
  defm : X86WriteResPairUnsupported<WriteFMA>;
  defm : X86WriteResPairUnsupported<WriteFMAX>;
  defm : X86WriteResPairUnsupported<WriteFMAY>;
  defm : X86WriteResPairUnsupported<WriteFMAZ>;
  defm : X86WriteResPairUnsupported<WriteDPPD>;
  defm : X86WriteResPairUnsupported<WriteDPPS>;
  defm : X86WriteResPairUnsupported<WriteDPPSY>;
  defm : X86WriteResPairUnsupported<WriteFRnd>;
  defm : X86WriteResPairUnsupported<WriteFRndY>;
  defm : X86WriteResPairUnsupported<WriteFRndZ>;
  defm : X86WriteResPairUnsupported<WriteFLogic>;
  defm : X86WriteResPairUnsupported<WriteFLogicY>;
  defm : X86WriteResPairUnsupported<WriteFLogicZ>;
  defm : X86WriteResPairUnsupported<WriteFTest>;
  defm : X86WriteResPairUnsupported<WriteFTestY>;
  defm : X86WriteResPairUnsupported<WriteFTestZ>;
  defm : X86WriteResPairUnsupported<WriteFShuffle>;
  defm : X86WriteResPairUnsupported<WriteFShuffleY>;
  defm : X86WriteResPairUnsupported<WriteFShuffleZ>;
  defm : X86WriteResPairUnsupported<WriteFVarShuffle>;
  defm : X86WriteResPairUnsupported<WriteFVarShuffleY>;
  defm : X86WriteResPairUnsupported<WriteFVarShuffleZ>;
  defm : X86WriteResPairUnsupported<WriteFBlend>;
  defm : X86WriteResPairUnsupported<WriteFBlendY>;
  defm : X86WriteResPairUnsupported<WriteFBlendZ>;
  defm : X86WriteResPairUnsupported<WriteFVarBlend>;
  defm : X86WriteResPairUnsupported<WriteFVarBlendY>;
  defm : X86WriteResPairUnsupported<WriteFVarBlendZ>;
  defm : X86WriteResPairUnsupported<WriteFHAdd>;
  defm : X86WriteResPairUnsupported<WriteFHAddY>;
  defm : X86WriteResPairUnsupported<WriteFHAddZ>;

  // MMX/SSE/AVX vector integer
  defm : X86WriteResPairUnsupported<WritePHAdd>;
  defm : X86WriteResPairUnsupported<WritePHAddX>;
  defm : X86WriteResPairUnsupported<WritePHAddY>;
  defm : X86WriteResPairUnsupported<WritePHAddZ>;
  defm : X86WriteResUnsupported<WriteVecLoad>;
  defm : X86WriteResUnsupported<WriteVecLoadX>;
  defm : X86WriteResUnsupported<WriteVecLoadY>;
  defm : X86WriteResUnsupported<WriteVecLoadNT>;
  defm : X86WriteResUnsupported<WriteVecLoadNTY>;
  defm : X86WriteResUnsupported<WriteVecMaskedLoad>;
  defm : X86WriteResUnsupported<WriteVecMaskedLoadY>;
  defm : X86WriteResUnsupported<WriteVecStore>;
  defm : X86WriteResUnsupported<WriteVecStoreX>;
  defm : X86WriteResUnsupported<WriteVecStoreY>;
  defm : X86WriteResUnsupported<WriteVecStoreNT>;
  defm : X86WriteResUnsupported<WriteVecStoreNTY>;
  defm : X86WriteResUnsupported<WriteVecMaskedStore32>;
  defm : X86WriteResUnsupported<WriteVecMaskedStore64>;
  defm : X86WriteResUnsupported<WriteVecMaskedStore32Y>;
  defm : X86WriteResUnsupported<WriteVecMaskedStore64Y>;
  defm : X86WriteResUnsupported<WriteVecMove>;
  defm : X86WriteResUnsupported<WriteVecMoveX>;
  defm : X86WriteResUnsupported<WriteVecMoveY>;
  defm : X86WriteResUnsupported<WriteVecMoveZ>;
  defm : X86WriteResUnsupported<WriteVecMoveToGpr>;
  defm : X86WriteResUnsupported<WriteVecMoveFromGpr>;

  defm : X86WriteResPairUnsupported<WriteVecALU>;
  defm : X86WriteResPairUnsupported<WriteVecALUX>;
  defm : X86WriteResPairUnsupported<WriteVecALUY>;
  defm : X86WriteResPairUnsupported<WriteVecALUZ>;
  defm : X86WriteResPairUnsupported<WriteVecLogic>;
  defm : X86WriteResPairUnsupported<WriteVecLogicX>;
  defm : X86WriteResPairUnsupported<WriteVecLogicY>;
  defm : X86WriteResPairUnsupported<WriteVecLogicZ>;
  defm : X86WriteResPairUnsupported<WriteVecTest>;
  defm : X86WriteResPairUnsupported<WriteVecTestY>;
  defm : X86WriteResPairUnsupported<WriteVecTestZ>;
  defm : X86WriteResPairUnsupported<WriteVecShift>;
  defm : X86WriteResPairUnsupported<WriteVecShiftX>;
  defm : X86WriteResPairUnsupported<WriteVecShiftY>;
  defm : X86WriteResPairUnsupported<WriteVecShiftZ>;
  defm : X86WriteResPairUnsupported<WriteVecShiftImm>;
  defm : X86WriteResPairUnsupported<WriteVecShiftImmX>;
  defm : X86WriteResPairUnsupported<WriteVecShiftImmY>;
  defm : X86WriteResPairUnsupported<WriteVecShiftImmZ>;
  defm : X86WriteResPairUnsupported<WriteVecIMul>;
  defm : X86WriteResPairUnsupported<WriteVecIMulX>;
  defm : X86WriteResPairUnsupported<WriteVecIMulY>;
  defm : X86WriteResPairUnsupported<WriteVecIMulZ>;
  defm : X86WriteResPairUnsupported<WritePMULLD>;
  defm : X86WriteResPairUnsupported<WritePMULLDY>;
  defm : X86WriteResPairUnsupported<WritePMULLDZ>;
  defm : X86WriteResPairUnsupported<WriteShuffle>;
  defm : X86WriteResPairUnsupported<WriteShuffleX>;
  defm : X86WriteResPairUnsupported<WriteShuffleY>;
  defm : X86WriteResPairUnsupported<WriteShuffleZ>;
  defm : X86WriteResPairUnsupported<WriteVarShuffle>;
  defm : X86WriteResPairUnsupported<WriteVarShuffleX>;
  defm : X86WriteResPairUnsupported<WriteVarShuffleY>;
  defm : X86WriteResPairUnsupported<WriteVarShuffleZ>;
  defm : X86WriteResPairUnsupported<WriteBlend>;
  defm : X86WriteResPairUnsupported<WriteBlendY>;
  defm : X86WriteResPairUnsupported<WriteBlendZ>;
  defm : X86WriteResPairUnsupported<WriteVarBlend>;
  defm : X86WriteResPairUnsupported<WriteVarBlendY>;
  defm : X86WriteResPairUnsupported<WriteVarBlendZ>;
  defm : X86WriteResPairUnsupported<WritePSADBW>;
  defm : X86WriteResPairUnsupported<WritePSADBWX>;
  defm : X86WriteResPairUnsupported<WritePSADBWY>;
  defm : X86WriteResPairUnsupported<WritePSADBWZ>;
  defm : X86WriteResPairUnsupported<WriteMPSAD>;
  defm : X86WriteResPairUnsupported<WriteMPSADY>;
  defm : X86WriteResPairUnsupported<WriteMPSADZ>;
  defm : X86WriteResPairUnsupported<WritePHMINPOS>;

  defm : X86WriteResPairUnsupported<WriteVecInsert>;
  defm : X86WriteResUnsupported<WriteVecExtract>;
  defm : X86WriteResUnsupported<WriteVecExtractSt>;

  defm : X86WriteResUnsupported<WriteFMOVMSK>;
  defm : X86WriteResUnsupported<WriteVecMOVMSK>;
  defm : X86WriteResUnsupported<WriteVecMOVMSKY>;
  defm : X86WriteResUnsupported<WriteMMXMOVMSK>;

  // SSE/AVX conversions
  defm : X86WriteResPairUnsupported<WriteCvtSD2I>;
  defm : X86WriteResPairUnsupported<WriteCvtPD2I>;
  defm : X86WriteResPairUnsupported<WriteCvtPD2IY>;
  defm : X86WriteResPairUnsupported<WriteCvtPD2IZ>;
  defm : X86WriteResPairUnsupported<WriteCvtSS2I>;
  defm : X86WriteResPairUnsupported<WriteCvtPS2I>;
  defm : X86WriteResPairUnsupported<WriteCvtPS2IY>;
  defm : X86WriteResPairUnsupported<WriteCvtPS2IZ>;
  defm : X86WriteResPairUnsupported<WriteCvtI2SD>;
  defm : X86WriteResPairUnsupported<WriteCvtI2PD>;
  defm : X86WriteResPairUnsupported<WriteCvtI2PDY>;
  defm : X86WriteResPairUnsupported<WriteCvtI2PDZ>;
  defm : X86WriteResPairUnsupported<WriteCvtI2SS>;
  defm : X86WriteResPairUnsupported<WriteCvtI2PS>;
  defm : X86WriteResPairUnsupported<WriteCvtI2PSY>;
  defm : X86WriteResPairUnsupported<WriteCvtI2PSZ>;
  defm : X86WriteResPairUnsupported<WriteCvtSS2SD>;
  defm : X86WriteResPairUnsupported<WriteCvtPS2PD>;
  defm : X86WriteResPairUnsupported<WriteCvtPS2PDY>;
  defm : X86WriteResPairUnsupported<WriteCvtPS2PDZ>;
  defm : X86WriteResPairUnsupported<WriteCvtSD2SS>;
  defm : X86WriteResPairUnsupported<WriteCvtPD2PS>;
  defm : X86WriteResPairUnsupported<WriteCvtPD2PSY>;
  defm : X86WriteResPairUnsupported<WriteCvtPD2PSZ>;
  defm : X86WriteResPairUnsupported<WriteCvtPH2PS>;
  defm : X86WriteResPairUnsupported<WriteCvtPH2PSY>;
  defm : X86WriteResPairUnsupported<WriteCvtPH2PSZ>;
  defm : X86WriteResUnsupported<WriteCvtPS2PH>;
  defm : X86WriteResUnsupported<WriteCvtPS2PHY>;
  defm : X86WriteResUnsupported<WriteCvtPS2PHZ>;
  defm : X86WriteResUnsupported<WriteCvtPS2PHSt>;
  defm : X86WriteResUnsupported<WriteCvtPS2PHYSt>;
  defm : X86WriteResUnsupported<WriteCvtPS2PHZSt>;

  // CRC32, SSE4.2 strings, AES, PCLMUL, MMX/SSE control, AVX2
  defm : X86WriteResPairUnsupported<WriteCRC32>;
  defm : X86WriteResPairUnsupported<WritePCmpIStrM>;
  defm : X86WriteResPairUnsupported<WritePCmpEStrM>;
  defm : X86WriteResPairUnsupported<WritePCmpIStrI>;
  defm : X86WriteResPairUnsupported<WritePCmpEStrI>;
  defm : X86WriteResPairUnsupported<WriteAESDecEnc>;
  defm : X86WriteResPairUnsupported<WriteAESIMC>;
  defm : X86WriteResPairUnsupported<WriteAESKeyGen>;
  defm : X86WriteResPairUnsupported<WriteCLMul>;
  defm : X86WriteResUnsupported<WriteEMMS>;
  defm : X86WriteResUnsupported<WriteLDMXCSR>;
  defm : X86WriteResUnsupported<WriteSTMXCSR>;
  defm : X86WriteResPairUnsupported<WriteFShuffle256>;
  defm : X86WriteResPairUnsupported<WriteFVarShuffle256>;
  defm : X86WriteResPairUnsupported<WriteShuffle256>;
  defm : X86WriteResPairUnsupported<WriteVPMOV256>;
  defm : X86WriteResPairUnsupported<WriteVarShuffle256>;
  defm : X86WriteResPairUnsupported<WriteVarVecShift>;
  defm : X86WriteResPairUnsupported<WriteVarVecShiftY>;
  defm : X86WriteResPairUnsupported<WriteVarVecShiftZ>;
}
