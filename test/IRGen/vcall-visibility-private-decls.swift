// Tests that private and file-scope declarations do not get
// VCallVisibilityTranslationUnit. Their witness tables and class metadata do
// escape the translation unit: they are handed to generic code, and to
// overridden methods' call sites, in other modules, and those are where the
// matching llvm.type.checked.load is emitted. GlobalDCE honours
// VCallVisibilityTranslationUnit already in the per-module pipeline, so
// claiming it lets the frontend null out entries that are live.

// RUN: %target-swift-frontend -disable-objc-interop -enable-llvm-wme -enable-llvm-vfe \
// RUN:   -parse-as-library -module-name main %s -emit-ir -o - | %FileCheck %s

public protocol TheProtocol {
  func method()
}

fileprivate struct PrivateStruct: TheProtocol {
  func method() {}
}

// CHECK-DAG: @"$s4main13PrivateStruct{{[0-9]+}}_{{.*}}LLVAA11TheProtocolAAWP" = {{.*}}!vcall_visibility ![[WTABLE_VIS:[0-9]+]]

open class Base {
  public init() {}
  open func overridden() {}
}

fileprivate class PrivateSubclass: Base {
  override func overridden() {}
}

// CHECK-DAG: @"$s4main15PrivateSubclass{{[0-9]+}}_{{.*}}LLCMf" = {{.*}}!vcall_visibility ![[VTABLE_VIS:[0-9]+]]

public func use() -> (TheProtocol, Base) {
  return (PrivateStruct(), PrivateSubclass())
}

// VCallVisibilityLinkageUnit is 1; VCallVisibilityTranslationUnit (2) would be
// wrong here.
// CHECK-DAG: ![[WTABLE_VIS]] = !{i64 1,
// CHECK-DAG: ![[VTABLE_VIS]] = !{i64 1,
