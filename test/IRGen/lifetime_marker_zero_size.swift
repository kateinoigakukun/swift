// RUN: %target-swift-frontend -emit-ir -disable-availability-checking -module-name main %s \
// RUN:   | %FileCheck %s --implicit-check-not='@llvm.lifetime.start.p0(i64 0,' \
// RUN:                   --implicit-check-not='@llvm.lifetime.end.p0(i64 0,'

// REQUIRES: concurrency

// A zero-length parameter pack allocates zero-sized buffers for the pack
// arguments. A lifetime marker for a zero-sized allocation describes no memory
// at all, and emitting one is actively harmful: LLVM's memory dependence
// analysis ignores the size operand of llvm.lifetime.start and treats the
// intrinsic as making the whole pointed-to object undefined. In a coroutine the
// zero-sized alloca ends up at the same offset of the coroutine frame as the
// following field -- for an async function, the slot holding the caller's async
// context -- so GVN replaces the reload of that slot with `undef`.

protocol P {
  associatedtype A
  var a: A { get }
}

func f<each T: P>(_ t: repeat each T) async -> (repeat (each T).A) {
  return (repeat (each t).a)
}

func g() async {
  _ = await f()
}

// CHECK: define {{.*}}@"$s4main1fy1AQzxQp_txxQpYaRvzAA1PRzlF"
// CHECK: define {{.*}}@"$s4main1gyyYaF"
