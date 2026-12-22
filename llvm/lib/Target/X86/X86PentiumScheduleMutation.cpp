//===-- X86PentiumScheduleMutation.cpp - X86 Anti-AGI ---------------------===//
//
// Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
//===----------------------------------------------------------------------===//
//
// Prevent Address Generation Interlock (AGI) stalls on the P5 Pentium by
// bumping data-dependency edge latencies by 1 cycle when a predecessor writes
// a register used for effective-address generation (base/index register of a
// memory operand or LEA, or implicit ESP/EBP on stack operations).
//
//===----------------------------------------------------------------------===//

#include "X86PentiumScheduleMutation.h"
#include "MCTargetDesc/X86BaseInfo.h"
#include "X86InstrInfo.h"
#include "X86RegisterInfo.h"
#include "llvm/CodeGen/MachineInstr.h"
#include "llvm/CodeGen/ScheduleDAGInstrs.h"
#include "llvm/CodeGen/ScheduleDAGMutation.h"

using namespace llvm;

namespace {

class X86PentiumScheduleMutation : public ScheduleDAGMutation {
  // Returns true if MI updates ESP via P5's dedicated stack-pointer prediction
  // hardware (PUSH, POP, CALL, or plain RET without an immediate adjustment),
  // which avoids AGI stalls on ESP in subsequent instructions.
  static bool hasPentiumESPBypass(const MachineInstr &MI) {
    switch (MI.getOpcode()) {
    case X86::PUSH16r:
    case X86::PUSH16rmr:
    case X86::PUSH16i8:
    case X86::PUSH16i:
    case X86::PUSH16rmm:
    case X86::PUSH32r:
    case X86::PUSH32rmr:
    case X86::PUSH32i8:
    case X86::PUSH32i:
    case X86::PUSH32rmm:
    case X86::PUSHF16:
    case X86::PUSHF32:
    case X86::POP16r:
    case X86::POP16rmr:
    case X86::POP16rmm:
    case X86::POP32r:
    case X86::POP32rmr:
    case X86::POP32rmm:
    case X86::POPF16:
    case X86::POPF32:
    case X86::CALLpcrel16:
    case X86::CALLpcrel32:
    case X86::CALL16r:
    case X86::CALL16m:
    case X86::CALL32r:
    case X86::CALL32m:
    case X86::RET16:
    case X86::RET32:
      return true;
    default:
      return false;
    }
  }

  // Returns true if MI implicitly uses ESP for stack memory addressing in D2.
  static bool usesImplicitESPAddr(const MachineInstr &MI) {
    switch (MI.getOpcode()) {
    case X86::PUSH16r:
    case X86::PUSH16rmr:
    case X86::PUSH16i8:
    case X86::PUSH16i:
    case X86::PUSH16rmm:
    case X86::PUSH32r:
    case X86::PUSH32rmr:
    case X86::PUSH32i8:
    case X86::PUSH32i:
    case X86::PUSH32rmm:
    case X86::PUSHF16:
    case X86::PUSHF32:
    case X86::PUSHA16:
    case X86::PUSHA32:
    case X86::POP16r:
    case X86::POP16rmr:
    case X86::POP16rmm:
    case X86::POP32r:
    case X86::POP32rmr:
    case X86::POP32rmm:
    case X86::POPF16:
    case X86::POPF32:
    case X86::POPA16:
    case X86::POPA32:
    case X86::CALLpcrel16:
    case X86::CALLpcrel32:
    case X86::CALL16r:
    case X86::CALL16m:
    case X86::CALL32r:
    case X86::CALL32m:
    case X86::RET16:
    case X86::RET32:
    case X86::RETI16:
    case X86::RETI32:
    case X86::RET:
      return true;
    default:
      return false;
    }
  }

  static void bumpEdgeLatency(SUnit &SU, SDep &PredDep, unsigned ExtraCycles) {
    unsigned NewLat = PredDep.getLatency() + ExtraCycles;
    PredDep.setLatency(NewLat);

    // Keep the matching Succ edge on the predecessor in sync.
    SUnit *PredSU = PredDep.getSUnit();
    for (SDep &SuccDep : PredSU->Succs) {
      if (SuccDep.getSUnit() == &SU &&
          SuccDep.getKind() == PredDep.getKind() &&
          SuccDep.getReg() == PredDep.getReg()) {
        SuccDep.setLatency(NewLat);
      }
    }

    SU.setDepthDirty();
    PredSU->setHeightDirty();
  }

public:
  void apply(ScheduleDAGInstrs *DAG) override {
    const TargetRegisterInfo *TRI = DAG->TRI;

    for (SUnit &SU : DAG->SUnits) {
      MachineInstr *MI = SU.getInstr();
      if (!MI || MI->isTransient())
        continue;

      Register BaseReg;
      Register IndexReg;
      const MCInstrDesc &Desc = MI->getDesc();
      int MemOp = X86II::getMemoryOperandNo(Desc.TSFlags);
      if (MemOp >= 0) {
        MemOp += X86II::getOperandBias(Desc);
        if (MemOp + X86::AddrIndexReg < (int)MI->getNumOperands()) {
          const MachineOperand &BaseMO =
              MI->getOperand(MemOp + X86::AddrBaseReg);
          const MachineOperand &IndexMO =
              MI->getOperand(MemOp + X86::AddrIndexReg);
          if (BaseMO.isReg())
            BaseReg = BaseMO.getReg();
          if (IndexMO.isReg())
            IndexReg = IndexMO.getReg();
        }
      }

      bool ImplicitESP = usesImplicitESPAddr(*MI);
      bool ImplicitEBP = MI->getOpcode() == X86::LEAVE;

      if (!BaseReg && !IndexReg && !ImplicitESP && !ImplicitEBP)
        continue;

      for (SDep &Dep : SU.Preds) {
        if (Dep.getKind() != SDep::Data)
          continue;

        Register DepReg = Dep.getReg();
        if (!DepReg)
          continue;

        MachineInstr *PredMI = Dep.getSUnit()->getInstr();
        if (!PredMI || PredMI->isTransient())
          continue;

        bool HitsBase = BaseReg && TRI->regsOverlap(DepReg, BaseReg);
        bool HitsIndex = IndexReg && TRI->regsOverlap(DepReg, IndexReg);
        bool HitsImplicitESP = ImplicitESP && DepReg.isPhysical() &&
                               TRI->regsOverlap(DepReg, X86::ESP);
        bool HitsImplicitEBP = ImplicitEBP && DepReg.isPhysical() &&
                               TRI->regsOverlap(DepReg, X86::EBP);
        if (!HitsBase && !HitsIndex && !HitsImplicitESP && !HitsImplicitEBP)
          continue;

        // P5 has dedicated ESP prediction hardware after PUSH/POP/CALL/RET.
        if (DepReg.isPhysical() && TRI->regsOverlap(DepReg, X86::ESP) &&
            hasPentiumESPBypass(*PredMI))
          continue;

        // Model the 1-cycle P5 AGI stall (D2 needs address registers 1 cycle
        // before E-stage results are ready).
        bumpEdgeLatency(SU, Dep, 1);
      }
    }
  }
};

} // end anonymous namespace

std::unique_ptr<ScheduleDAGMutation> llvm::createX86PentiumScheduleMutation() {
  return std::make_unique<X86PentiumScheduleMutation>();
}
