// Tests that the globals whose `!type` metadata describes a table the runtime
// builds a copy of -- a class's context descriptor, whose method descriptors
// are copied into the class metadata, and a witness table pattern, of which
// the runtime instantiates one copy per set of generic arguments -- are marked
// `!vtable_pattern`. Without it, whole-program devirtualization rewrites a
// virtual call into a load or a comparison relative to the address it was
// given, which is the copy, not the global the constant was placed next to.
// The tables the call sites really load from are not marked.

// RUN: %target-swift-frontend -disable-objc-interop -enable-llvm-vfe -enable-llvm-wme \
// RUN:   -parse-as-library -module-name main %s -emit-ir -o - | %FileCheck %s

public class GenericBase<T> {
  public init() {}
  public func f() {}
}

// CHECK-DAG: @"$s4main11GenericBaseCMn" = {{.*}}!vtable_pattern

public class NonGeneric {
  public init() {}
  public func g() {}
}

// CHECK-DAG: @"$s4main10NonGenericCMn" = {{.*}}!vtable_pattern
// CHECK-DAG: @"$s4main10NonGenericCMf" = {{.*}}!typed_global_not_for_cfi !{{[0-9]+$}}

public protocol P { func h() }
public protocol Q { associatedtype A: P; func i() }

public struct S: P { public func h() {} }

// CHECK-DAG: @"$s4main1SVAA1PAAWP" = {{.*}}!typed_global_not_for_cfi !{{[0-9]+$}}

public struct G<T: P>: Q {
  public typealias A = T
  public func i() {}
}

// CHECK-DAG: @"$s4main1GVyxGAA1QAAWp" = {{.*}}!vtable_pattern
