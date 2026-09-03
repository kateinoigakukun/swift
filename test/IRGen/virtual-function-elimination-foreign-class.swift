// Virtual function elimination attaches a type identifier to every vtable slot
// of a class's context descriptor. A *foreign* class -- an imported CF type --
// has no Swift vtable and no method descriptors, but ForeignClassMetadataBuilder
// still emits a context descriptor for it, and IRGen used to assert
// ("no vtable?!") on the way. Emitting the descriptor with no type identifier
// at all is the correct answer.

// RUN: %target-swift-frontend -disable-objc-interop -enable-llvm-vfe \
// RUN:   -I %S/Inputs -parse-as-library -module-name main %s -emit-ir -o - \
// RUN:   | %FileCheck %s --implicit-check-not='!type' \
// RUN:       --implicit-check-not='!vcall_visibility'

import CFBridgedType

public func use() -> CFBridgedType { return returnsACFBridgedType() }

// Referencing the metatype is what forces the foreign type metadata, and with
// it the context descriptor, to be emitted.
public func meta() -> Any.Type { return CFBridgedType.self }

// The descriptor is emitted; the --implicit-check-not options above assert that
// nothing in the module carries a type identifier or a vcall visibility, since
// a foreign class has no vtable slot for one to name.
// CHECK: @"$sSo16CFBridgedTypeRefaMn" =
