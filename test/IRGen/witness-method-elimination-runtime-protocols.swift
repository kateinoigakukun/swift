// Tests that a conformance whose witnesses the Swift runtime reads out of the
// witness table itself is kept out of witness method elimination.
//
// `-enable-llvm-wme` proves a witness table entry live from the
// `llvm.type.checked.load` intrinsics Swift call sites emit, and GlobalDCE nulls
// out every entry it cannot reach that way. The C++ runtime is invisible to that
// analysis: `_tryCastFromClassToObjCBridgeable`
// (stdlib/public/runtime/DynamicCast.cpp) looks a `_ObjectiveCBridgeable`
// conformance up with `swift_conformsToProtocol` and then calls
// `_bridgeToObjectiveC` / `_forceBridgeFromObjectiveC` /
// `_conditionallyBridgeFromObjectiveC` straight out of the table it gets back.
// So such a table must carry no `!type` metadata, and a witness method call to
// one of its requirements must be a plain load rather than a checked one.
//
// The protocol is declared here rather than imported so that the test does not
// depend on how the standard library it is built against was configured: a
// resilient standard library gives a conformance to `_ObjectiveCBridgeable` no
// static witness table at all.

// RUN: %target-swift-frontend -parse-stdlib -parse-as-library -module-name Swift \
// RUN:   -disable-objc-interop -enable-llvm-wme %s -emit-ir -o - | %FileCheck %s

public typealias AnyObject = Builtin.AnyObject

public protocol _ObjectiveCBridgeable {
  associatedtype _ObjectiveCType: AnyObject
  func _bridgeToObjectiveC() -> _ObjectiveCType
}

public class BridgedObject {}

public struct Bridgeable: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = BridgedObject
  public init() {}
  public func _bridgeToObjectiveC() -> BridgedObject { return BridgedObject() }
}

public protocol Ordinary { func f() }
public struct Plain: Ordinary {
  public init() {}
  public func f() {}
}

// The runtime-read conformance's witness table carries no type metadata at all,
// so GlobalDCE never considers its entries for elimination.
// CHECK-DAG: @"$ss10BridgeableVs21_ObjectiveCBridgeablesWP" = {{.*}}align {{[0-9]+$}}

// An ordinary conformance is still eliminable and keeps both attachments.
// CHECK-DAG: @"$ss5PlainVs8OrdinarysWP" = {{.*}}!type {{![0-9]+}}, !vcall_visibility

@inline(never)
public func bridge<T: _ObjectiveCBridgeable>(x: T) -> AnyObject {
  return x._bridgeToObjectiveC()
}

@inline(never)
public func call<T: Ordinary>(x: T) {
  x.f()
}

public func useBoth() -> AnyObject {
  call(x: Plain())
  return bridge(x: Bridgeable())
}

// A witness method call to a runtime-read requirement loads the slot directly:
// there is no annotated table for the checked load to check against.
// CHECK-LABEL: define {{.*}} @"$ss6bridge1xyXlx_ts21_ObjectiveCBridgeableRzlF"
// CHECK-NOT:     llvm.type.checked.load
// CHECK:         ret ptr

// An ordinary requirement still goes through a checked load.
// CHECK-LABEL: define {{.*}} @"$ss4call1xyx_ts8OrdinaryRzlF"
// CHECK:         llvm.type.checked.load{{.*}}"$ss8OrdinaryP1fyyFTq"

// The same holds for the two dispatch thunks.
// CHECK-LABEL: define {{.*}} @"$ss21_ObjectiveCBridgeableP09_bridgeToA1C01_A5CTypeQzyFTj"
// CHECK-NOT:     llvm.type.checked.load
// CHECK:         ret ptr

// CHECK-LABEL: define {{.*}} @"$ss8OrdinaryP1fyyFTj"
// CHECK:         llvm.type.checked.load{{.*}}"$ss8OrdinaryP1fyyFTq"
