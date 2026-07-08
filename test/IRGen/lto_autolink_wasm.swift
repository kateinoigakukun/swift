// RUN: %empty-directory(%t)
// RUN: %target-swift-frontend -target wasm32-unknown-wasi -emit-module -parse-stdlib -o %t -module-name Empty -module-link-name swiftEmpty -public-autolink-library anotherLib %S/../Inputs/empty.swift

// Under LTO the per-file outputs are bitcode, so the autolink entries have to
// go into "llvm.dependent-libraries", which lld reads directly out of the
// bitcode. swift-autolink-extract cannot be used there because it only scans
// the section of a native object file.
// RUN: %target-swift-frontend -target wasm32-unknown-wasi -emit-ir -lto=llvm-full -parse-stdlib -I %t %s | %FileCheck %s --check-prefix CHECK-LTO --implicit-check-not=llvm.linker.options --implicit-check-not=_swift1_autolink_entries
// RUN: %target-swift-frontend -target wasm32-unknown-wasi -emit-ir -lto=llvm-thin -parse-stdlib -I %t %s | %FileCheck %s --check-prefix CHECK-LTO --implicit-check-not=llvm.linker.options --implicit-check-not=_swift1_autolink_entries

// Without LTO, the entries keep going into the ".swift1_autolink_entries"
// section that swift-autolink-extract scans.
// RUN: %target-swift-frontend -target wasm32-unknown-wasi -emit-ir -parse-stdlib -I %t %s | %FileCheck %s --check-prefix CHECK-NO-LTO --implicit-check-not=llvm.dependent-libraries

// REQUIRES: CODEGENERATOR=WebAssembly

import Empty

// CHECK-LTO-DAG: !llvm.dependent-libraries = !{!{{[0-9]+}}, !{{[0-9]+}}}
// CHECK-LTO-DAG: !{{[0-9]+}} = !{!"swiftEmpty"}
// CHECK-LTO-DAG: !{{[0-9]+}} = !{!"anotherLib"}

// CHECK-NO-LTO: @_swift1_autolink_entries = private constant [26 x i8] c"-lswiftEmpty\00-lanotherLib\00", section ".swift1_autolink_entries"
