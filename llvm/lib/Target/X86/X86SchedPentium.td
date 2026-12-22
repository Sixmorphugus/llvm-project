def PentiumModel : SchedMachineModel {
  let IssueWidth = 2;
  let MicroOpBufferSize = 0; // Forces in-order scheduling
  let LoadLatency = 1;
  let HighLatency = 10;
  let CompleteModel = 0;     // Unlisted instructions fall back
  let PostRAScheduler = 1;   // enable post-run AGI pass
}

let SchedModel = PentiumModel in {
  def : ReadAdvance<ReadAfterLd, 1>;
  def : ReadAdvance<ReadAfterVecLd, 0>;
  def : ReadAdvance<ReadAfterVecXLd, 0>;
  def : ReadAdvance<ReadAfterVecYLd, 0>;
  def : ReadAdvance<ReadInt2Fpu, 0>;

  def P5PipeU  : ProcResource<1>;
  def P5PipeV  : ProcResource<1>;
  def P5PipeUV : ProcResGroup<[P5PipeU, P5PipeV]>;

  //===--------------------------------------------------------------------===//
  // Pairable in either U or V (1 cycle)
  //===--------------------------------------------------------------------===//
  def : WriteRes<WriteALU,   [P5PipeUV]> { let Latency = 1; }
  def : WriteRes<WriteLoad,  [P5PipeUV]> { let Latency = 1; }
  def : WriteRes<WriteStore, [P5PipeUV]> { let Latency = 1; }
  def : WriteRes<WriteMove,  [P5PipeUV]> { let Latency = 1; }
  def : WriteRes<WriteLEA,   [P5PipeUV]> { let Latency = 1; }
  def : WriteRes<WriteNop,   [P5PipeUV]> { let Latency = 1; }
  def : WriteRes<WriteZero,  [P5PipeUV]> { let Latency = 1; }
  def : WriteRes<WriteALULd, [P5PipeUV]> { let Latency = 2; }

  //===--------------------------------------------------------------------===//
  // U-pipe only (can pair with V-pipe, not another U-pipe)
  //===--------------------------------------------------------------------===//
  def : WriteRes<WriteShift,  [P5PipeU]> { let Latency = 1; }
  def : WriteRes<WriteADC,    [P5PipeU]> { let Latency = 1; }
  def : WriteRes<WriteRotate, [P5PipeU]> { let Latency = 1; }
  def : WriteRes<WriteADCLd,  [P5PipeU]> { let Latency = 2; }

  //===--------------------------------------------------------------------===//
  // V-pipe only (can pair with U-pipe, not another V-pipe)
  //===--------------------------------------------------------------------===//
  def : WriteRes<WriteJump,   [P5PipeV]> { let Latency = 1; }

  //===--------------------------------------------------------------------===//
  // Non-pairable integer instructions (occupy both U and V)
  //===--------------------------------------------------------------------===//
  def : WriteRes<WriteRMW,            [P5PipeU, P5PipeV]> { let Latency = 3; }
  def : WriteRes<WriteSystem,         [P5PipeU, P5PipeV]> { let Latency = 100; }
  def : WriteRes<WriteMicrocoded,     [P5PipeU, P5PipeV]> { let Latency = 100; }
  def : WriteRes<WriteJumpLd,         [P5PipeU, P5PipeV]> { let Latency = 2; }

  def : WriteRes<WriteShiftLd,        [P5PipeU, P5PipeV]> { let Latency = 3; }
  def : WriteRes<WriteShiftCL,        [P5PipeU, P5PipeV]> { let Latency = 4; }
  def : WriteRes<WriteShiftCLLd,      [P5PipeU, P5PipeV]> { let Latency = 4; }
  def : WriteRes<WriteRotateLd,       [P5PipeU, P5PipeV]> { let Latency = 3; }
  def : WriteRes<WriteRotateCL,       [P5PipeU, P5PipeV]> { let Latency = 4; }
  def : WriteRes<WriteRotateCLLd,     [P5PipeU, P5PipeV]> { let Latency = 4; }
  def : WriteRes<WriteSHDrri,         [P5PipeU, P5PipeV]> { let Latency = 4; }
  def : WriteRes<WriteSHDrrcl,        [P5PipeU, P5PipeV]> { let Latency = 4; }
  def : WriteRes<WriteSHDmri,         [P5PipeU, P5PipeV]> { let Latency = 4; }
  def : WriteRes<WriteSHDmrcl,        [P5PipeU, P5PipeV]> { let Latency = 5; }

  def : WriteRes<WriteIMul8Ld,        [P5PipeU, P5PipeV]> { let Latency = 11; }
  def : WriteRes<WriteIMul8,          [P5PipeU, P5PipeV]> { let Latency = 11; }
  def : WriteRes<WriteIMul16Ld,       [P5PipeU, P5PipeV]> { let Latency = 10; }
  def : WriteRes<WriteIMul16,         [P5PipeU, P5PipeV]> { let Latency = 10; }
  def : WriteRes<WriteIMul16ImmLd,    [P5PipeU, P5PipeV]> { let Latency = 10; }
  def : WriteRes<WriteIMul16Imm,      [P5PipeU, P5PipeV]> { let Latency = 10; }
  def : WriteRes<WriteIMul16RegLd,    [P5PipeU, P5PipeV]> { let Latency = 10; }
  def : WriteRes<WriteIMul16Reg,      [P5PipeU, P5PipeV]> { let Latency = 10; }
  def : WriteRes<WriteIMul32Ld,       [P5PipeU, P5PipeV]> { let Latency = 10; }
  def : WriteRes<WriteIMul32,         [P5PipeU, P5PipeV]> { let Latency = 10; }
  def : WriteRes<WriteIMul32ImmLd,    [P5PipeU, P5PipeV]> { let Latency = 10; }
  def : WriteRes<WriteIMul32Imm,      [P5PipeU, P5PipeV]> { let Latency = 10; }
  def : WriteRes<WriteIMul32RegLd,    [P5PipeU, P5PipeV]> { let Latency = 10; }
  def : WriteRes<WriteIMul32Reg,      [P5PipeU, P5PipeV]> { let Latency = 10; }

  def : WriteRes<WriteDiv8Ld,         [P5PipeU, P5PipeV]> { let Latency = 17; }
  def : WriteRes<WriteDiv8,           [P5PipeU, P5PipeV]> { let Latency = 17; }
  def : WriteRes<WriteDiv16Ld,        [P5PipeU, P5PipeV]> { let Latency = 25; }
  def : WriteRes<WriteDiv16,          [P5PipeU, P5PipeV]> { let Latency = 25; }
  def : WriteRes<WriteDiv32Ld,        [P5PipeU, P5PipeV]> { let Latency = 41; }
  def : WriteRes<WriteDiv32,          [P5PipeU, P5PipeV]> { let Latency = 41; }
  def : WriteRes<WriteIDiv8Ld,        [P5PipeU, P5PipeV]> { let Latency = 22; }
  def : WriteRes<WriteIDiv8,          [P5PipeU, P5PipeV]> { let Latency = 22; }
  def : WriteRes<WriteIDiv16Ld,       [P5PipeU, P5PipeV]> { let Latency = 30; }
  def : WriteRes<WriteIDiv16,         [P5PipeU, P5PipeV]> { let Latency = 30; }
  def : WriteRes<WriteIDiv32Ld,       [P5PipeU, P5PipeV]> { let Latency = 46; }
  def : WriteRes<WriteIDiv32,         [P5PipeU, P5PipeV]> { let Latency = 46; }

  def : WriteRes<WriteBSFLd,          [P5PipeU, P5PipeV]> { let Latency = 19; }
  def : WriteRes<WriteBSF,            [P5PipeU, P5PipeV]> { let Latency = 18; }
  def : WriteRes<WriteBSRLd,          [P5PipeU, P5PipeV]> { let Latency = 26; }
  def : WriteRes<WriteBSR,            [P5PipeU, P5PipeV]> { let Latency = 25; }
  def : WriteRes<WriteBSWAP32,        [P5PipeU, P5PipeV]> { let Latency = 1; }
  def : WriteRes<WriteBitTestImmLd,   [P5PipeU, P5PipeV]> { let Latency = 4; }
  def : WriteRes<WriteBitTestRegLd,   [P5PipeU, P5PipeV]> { let Latency = 9; }
  def : WriteRes<WriteBitTest,        [P5PipeU, P5PipeV]> { let Latency = 4; }
  def : WriteRes<WriteBitTestSetImmLd,[P5PipeU, P5PipeV]> { let Latency = 8; }
  def : WriteRes<WriteBitTestSetRegLd,[P5PipeU, P5PipeV]> { let Latency = 13; }
  def : WriteRes<WriteBitTestSet,     [P5PipeU, P5PipeV]> { let Latency = 7; }
  def : WriteRes<WriteXCHG,           [P5PipeU, P5PipeV]> { let Latency = 3; }
  def : WriteRes<WriteCMPXCHG,        [P5PipeU, P5PipeV]> { let Latency = 5; }
  def : WriteRes<WriteCMPXCHGLd,      [P5PipeU, P5PipeV]> { let Latency = 6; }
  def : WriteRes<WriteCMPXCHGRMW,     [P5PipeU, P5PipeV]> { let Latency = 10; }
  def : WriteRes<WriteSETCC,          [P5PipeU, P5PipeV]> { let Latency = 1; }
  def : WriteRes<WriteSETCCStore,     [P5PipeU, P5PipeV]> { let Latency = 2; }
  def : WriteRes<WriteLAHFSAHF,       [P5PipeU, P5PipeV]> { let Latency = 2; }

  //===--------------------------------------------------------------------===//
  // x87 Floating-Point (non-pairable with integer ops)
  //===--------------------------------------------------------------------===//
  def : WriteRes<WriteFLoad,          [P5PipeU, P5PipeV]> { let Latency = 1; }
  def : WriteRes<WriteFStore,         [P5PipeU, P5PipeV]> { let Latency = 2; }
  def : WriteRes<WriteFMove,          [P5PipeU, P5PipeV]> { let Latency = 1; }
  def : WriteRes<WriteFLD0,           [P5PipeU, P5PipeV]> { let Latency = 2; }
  def : WriteRes<WriteFLD1,           [P5PipeU, P5PipeV]> { let Latency = 2; }
  def : WriteRes<WriteFLDC,           [P5PipeU, P5PipeV]> { let Latency = 2; }
  def : WriteRes<WriteFSign,          [P5PipeU, P5PipeV]> { let Latency = 1; }
  def : WriteRes<WriteFSignLd,        [P5PipeU, P5PipeV]> { let Latency = 1; }
  def : WriteRes<WriteFCom,           [P5PipeU, P5PipeV]> { let Latency = 1; }
  def : WriteRes<WriteFComLd,         [P5PipeU, P5PipeV]> { let Latency = 2; }
  def : WriteRes<WriteFAdd,           [P5PipeU, P5PipeV]> { let Latency = 3; }
  def : WriteRes<WriteFAddLd,         [P5PipeU, P5PipeV]> { let Latency = 3; }
  def : WriteRes<WriteFAdd64,         [P5PipeU, P5PipeV]> { let Latency = 3; }
  def : WriteRes<WriteFAdd64Ld,       [P5PipeU, P5PipeV]> { let Latency = 3; }
  def : WriteRes<WriteFMul,           [P5PipeU, P5PipeV]> { let Latency = 3; }
  def : WriteRes<WriteFMulLd,         [P5PipeU, P5PipeV]> { let Latency = 3; }
  def : WriteRes<WriteFMul64,         [P5PipeU, P5PipeV]> { let Latency = 3; }
  def : WriteRes<WriteFMul64Ld,       [P5PipeU, P5PipeV]> { let Latency = 3; }
  def : WriteRes<WriteFDiv,           [P5PipeU, P5PipeV]> { let Latency = 39; }
  def : WriteRes<WriteFDivLd,         [P5PipeU, P5PipeV]> { let Latency = 39; }
  def : WriteRes<WriteFDiv64,         [P5PipeU, P5PipeV]> { let Latency = 39; }
  def : WriteRes<WriteFDiv64Ld,       [P5PipeU, P5PipeV]> { let Latency = 39; }
  def : WriteRes<WriteFSqrt,          [P5PipeU, P5PipeV]> { let Latency = 70; }
  def : WriteRes<WriteFSqrtLd,        [P5PipeU, P5PipeV]> { let Latency = 70; }
  def : WriteRes<WriteFSqrt64,        [P5PipeU, P5PipeV]> { let Latency = 70; }
  def : WriteRes<WriteFSqrt64Ld,      [P5PipeU, P5PipeV]> { let Latency = 70; }
  def : WriteRes<WriteFSqrt80,        [P5PipeU, P5PipeV]> { let Latency = 70; }
  def : WriteRes<WriteFSqrt80Ld,      [P5PipeU, P5PipeV]> { let Latency = 70; }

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
  defm : X86WriteResPairUnsupported<WritePack>;
  defm : X86WriteResPairUnsupported<WritePackX>;
  defm : X86WriteResPairUnsupported<WritePackY>;
  defm : X86WriteResPairUnsupported<WritePackZ>;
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