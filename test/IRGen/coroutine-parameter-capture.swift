// RUN: %target-swift-frontend -parse-as-library -module-name main -emit-ir %s | %FileCheck %s

// A `yield_once` coroutine hands a pointer into one of its parameters to its
// caller: `llvm.coro.suspend.retcon` takes the yielded address, and after
// CoroSplit the ramp function returns it. Marking such a parameter
// `captures(none)` is therefore untrue, and it lets alias analysis conclude
// that a caller's non-escaping `alloca` cannot alias the pointer the call
// returns.

public struct Buf {
  public var storage: Int32
  public var count: Int8
}

public struct Holder {
  public var buf: Buf
  public mutating func mutate(_ x: Int32) { buf.storage = x }
}

public protocol P {
  var buf: Buf { get set }
}
extension Holder: P {}

public struct Big {
  public var a: Int64, b: Int64, c: Int64, d: Int64, e: Int64, f: Int64
  public var first: Int64 { _read { yield a } }
  public func plain() -> Int64 { a }
}

// The `modify` coroutine of a stored property yields `&self.buf`.
// CHECK-DAG: swiftcc { ptr, ptr } @"$s4main6HolderV3bufAA3BufVvM"(ptr noalias dereferenceable({{[0-9]+}}) %0, ptr noalias swiftself dereferenceable({{[0-9]+}}) %1)

// So does the witness thunk that dispatches it.
// CHECK-DAG: swiftcc { ptr, ptr } @"$s4main6HolderVAA1PA2aDP3bufAA3BufVvMTW"(ptr noalias dereferenceable({{[0-9]+}}) %0, ptr noalias swiftself dereferenceable({{[0-9]+}}) %1, ptr %Self, ptr %SelfWitnessTable)

// A `read` coroutine whose `self` is passed indirectly yields `&self.a`.
// CHECK-DAG: swiftcc { ptr, i64 } @"$s4main3BigV5firsts5Int64Vvr"(ptr noalias dereferenceable({{[0-9]+}}) %0, ptr noalias swiftself dereferenceable({{[0-9]+}}) %1)

// Ordinary functions are unaffected: an `inout` self...
// CHECK-DAG: swiftcc void @"$s4main6HolderV6mutateyys5Int32VF"(i32 %0, ptr noalias swiftself captures(none) dereferenceable({{[0-9]+}}) %1)

// ...and an indirectly passed guaranteed self.
// CHECK-DAG: swiftcc i64 @"$s4main3BigV5plains5Int64VyF"(ptr noalias swiftself captures(none) dereferenceable({{[0-9]+}}) %0)
