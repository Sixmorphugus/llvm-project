//===-- X86PentiumScheduleMutation.cpp - X86 Anti-AGI -----------*- C++ -*-===//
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

