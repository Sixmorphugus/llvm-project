//===-- X86PentiumScheduleMutation.h - X86 Anti-AGI -------------*- C++ -*-===//
//
// Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
//===----------------------------------------------------------------------===//

#ifndef LLVM_LIB_TARGET_X86_X86PENTIUMSCHEDULEMUTATION_H
#define LLVM_LIB_TARGET_X86_X86PENTIUMSCHEDULEMUTATION_H

#include "MCTargetDesc/X86BaseInfo.h"
#include "X86InstrInfo.h"
#include "X86RegisterInfo.h"
#include "llvm/CodeGen/MachineInstr.h"
#include "llvm/CodeGen/ScheduleDAGInstrs.h"
#include "llvm/CodeGen/ScheduleDAGMutation.h"

namespace llvm {
  // what this does is bump the predicted latency in the graph by 1 where an AGI
  // would happen, to model the lost clock cycle.
  // this makes the scheduler separate AGI pairs in generated code.
  class X86PentiumScheduleMutation : public ScheduleDAGMutation {
    static bool isStackPushPop(const MachineInstr &MI) {
      unsigned Opc = MI.getOpcode();
      switch (Opc) {
      case X86::PUSH32r:
      case X86::PUSH32i:
      case X86::PUSH32rmm:
      case X86::POP32r:
      case X86::POP32rmm:
      case X86::PUSH16r:
      case X86::POP16r:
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
    }

  public:
    void apply(ScheduleDAGInstrs *DAG) override {
      const TargetRegisterInfo *TRI = DAG->TRI;

      for (SUnit &SU : DAG->SUnits) {
        MachineInstr *MI = SU.getInstr();

        if (!MI)
          continue;

        const MCInstrDesc &Desc = MI->getDesc();
        int MemOp = X86II::getMemoryOperandNo(Desc.TSFlags);

        if (MemOp < 0)
          continue;

        // Account for tied/implicit operand bias before indexing into MI.
        MemOp += X86II::getOperandBias(Desc);

        if (MemOp + X86::AddrIndexReg >= (int)MI->getNumOperands())
          continue;

        const MachineOperand &BaseMO = MI->getOperand(MemOp + X86::AddrBaseReg);
        const MachineOperand &IndexMO = MI->getOperand(MemOp + X86::AddrIndexReg);

        Register BaseReg = BaseMO.isReg() ? BaseMO.getReg() : Register();
        Register IndexReg = IndexMO.isReg() ? IndexMO.getReg() : Register();

        if (!BaseReg && !IndexReg)
          continue;

        for (SDep &Dep : SU.Preds) {
          if (Dep.getKind() != SDep::Data)
            continue;

          Register DepReg = Dep.getReg();
          if (!DepReg)
            continue;

          bool HitsBase = BaseReg && TRI->regsOverlap(DepReg, BaseReg);
          bool HitsIndex = IndexReg && TRI->regsOverlap(DepReg, IndexReg);
          if (!HitsBase && !HitsIndex)
            continue;

          // P5 has dedicated ESP bypass hardware for back-to-back PUSH/POP.
          MachineInstr *PredMI = Dep.getSUnit()->getInstr();
          if (PredMI && isStackPushPop(*MI) && isStackPushPop(*PredMI) &&
              TRI->regsOverlap(DepReg, X86::ESP))
            continue;

          // Model the 1-cycle P5 AGI stall (D2 needs base/index 1 cycle early).
          bumpEdgeLatency(SU, Dep, 1);
        }
      }
    }
  };
}

#endif