// Virtual function elimination attaches a type identifier to every vtable slot
// of a class's context descriptor. A *foreign* class -- an imported CF type --
// has no Swift vtable and no method descriptors, but ForeignClassMetadataBuilder
// still emits a context descriptor for it, and IRGen used to assert
// ("no vtable?!") on the way. Emitting the descriptor with no type identifiers
// is the correct answer.

// RUN: %target-swift-frontend -disable-objc-interop -enable-llvm-vfe \
// RUN:   -I %S/Inputs -parse-as-library -module-name main %s -emit-ir -o - \
// RUN:   | %FileCheck %s

import VFEForeignClass

public func use() -> VFEForeignClass { return makeVFEForeignClass() }

// Referencing the metatype is what forces the foreign type metadata, and with
// it the context descriptor, to be emitted.
public func meta() -> Any.Type { return VFEForeignClass.self }

// The descriptor is emitted, and carries no !type attachments and no
// !vcall_visibility (there is no vtable slot to name).
// CHECK: @"$sSo18VFEForeignClassRefaMn" =
// CHECK-NOT: !vcall_visibility
