// RUN: %empty-directory(%t)

// A ThinLTO compile action's object-file output is the summary-carrying
// bitcode that the linker's ThinLTO backend consumes, not a native object.
// RUN: %target-swift-frontend -c -lto=llvm-thin -parse-as-library -module-name test -o %t/thin.o %s
// RUN: %llvm-bcanalyzer -dump %t/thin.o | %FileCheck %s

// Without -lto=, object-file output is still a native object, which
// llvm-bcanalyzer refuses to read.
// RUN: %target-swift-frontend -c -parse-as-library -module-name test -o %t/native.o %s
// RUN: not %llvm-bcanalyzer -dump %t/native.o

public func foo() {}

// The per-module summary index that the ThinLTO backend needs.
// CHECK: <GLOBALVAL_SUMMARY_BLOCK
// CHECK: <PERMODULE
// CHECK: </GLOBALVAL_SUMMARY_BLOCK
