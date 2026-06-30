// RUN: %swift -target wasm32-unknown-wasi -parse-stdlib -module-name A -enable-relative-protocol-witness-tables -emit-ir -o - %s | %FileCheck %s

// REQUIRES: CODEGENERATOR=WebAssembly

// Wasm enables compact absolute function pointers (CompactAbsoluteFunctionPointer),
// which requires function-valued constants to be emitted as a plain `ptrtoint`
// rather than the relative-offset `sub` form ConstantAggregateBuilderBase::
// addRelativeAddress otherwise uses (see the assertion in ConstantBuilder.h).
// Relative protocol witness tables store their method witnesses as 32-bit
// relative references, so under this combination each function witness must
// go through addCompactFunctionReference instead of addRelativeAddress.
// This is a regression test for that combination: without the fix the
// frontend used to assert while emitting AStruct's witness table below.

protocol FuncOnly {
    func a()
    func b()
}

struct AStruct : FuncOnly {
    func a() {}
    func b() {}
}

protocol WithAssoc {
    associatedtype AssocType
    func a()
}

struct CStruct : WithAssoc {
    typealias AssocType = AStruct
    func a() {}
}

// A mix of a non-function witness (the associated-type symbolic reference,
// which keeps using the relative-offset path) and a function witness (which
// becomes a compact function reference) in the same table. This conformance
// is emitted before AStruct's below because CStruct's associated-type
// metadata references AStruct's type descriptor.
// CHECK: @"$s1A7CStructVAA9WithAssocAAWP" = hidden constant [3 x i32]
// CHECK-SAME: [i32 sub (i32 ptrtoint (ptr @"$s1A7CStructVAA9WithAssocAAMc" to i32),
// CHECK-SAME:                        i32 ptrtoint (ptr @"$s1A7CStructVAA9WithAssocAAWP" to i32)),
// CHECK-SAME:  i32 sub (i32 ptrtoint (ptr getelementptr inbounds (i8, ptr @"symbolic _____ 1A7AStructV", i32 1) to i32),
// CHECK-SAME:                        i32 ptrtoint (ptr getelementptr inbounds ([3 x i32], ptr @"$s1A7CStructVAA9WithAssocAAWP", i32 0, i32 1) to i32)),
// CHECK-SAME:  i32 ptrtoint (ptr @"$s1A7CStructVAA9WithAssocA2aDP1ayyFTW" to i32)
// CHECK-SAME: ], align 4

// Both method witnesses are compact (ptrtoint) function references; only the
// conformance descriptor entry uses the relative-offset (sub) form.
// CHECK: @"$s1A7AStructVAA8FuncOnlyAAWP" = hidden constant [3 x i32]
// CHECK-SAME: [i32 sub (i32 ptrtoint (ptr @"$s1A7AStructVAA8FuncOnlyAAMc" to i32),
// CHECK-SAME:                        i32 ptrtoint (ptr @"$s1A7AStructVAA8FuncOnlyAAWP" to i32)),
// CHECK-SAME:  i32 ptrtoint (ptr @"$s1A7AStructVAA8FuncOnlyA2aDP1ayyFTW" to i32),
// CHECK-SAME:  i32 ptrtoint (ptr @"$s1A7AStructVAA8FuncOnlyA2aDP1byyFTW" to i32)
// CHECK-SAME: ], align 4
