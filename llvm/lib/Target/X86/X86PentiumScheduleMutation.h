//===-- X86PentiumScheduleMutation.h - X86 Anti-AGI -------------*- C++ -*-===//
//
// Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
//===----------------------------------------------------------------------===//
//
// Prevent Address Generation Interlock (AGI) stalls on the P5 Pentium.
//
//===----------------------------------------------------------------------===//

#ifndef LLVM_LIB_TARGET_X86_X86PENTIUMSCHEDULEMUTATION_H
#define LLVM_LIB_TARGET_X86_X86PENTIUMSCHEDULEMUTATION_H

#include <memory>

namespace llvm {

class ScheduleDAGMutation;

std::unique_ptr<ScheduleDAGMutation> createX86PentiumScheduleMutation();

} // end namespace llvm

#endif
