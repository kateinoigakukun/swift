// Tests that under -enable-llvm-vfe, an override reuses the type identifier of
// the vtable slot it overrides, while a declaration that only overrides
// something which has no vtable slot of its own -- a `required` convenience
// initializer overriding a non-required convenience initializer -- introduces
// and names a slot of its own.

// RUN: %target-build-swift -Xfrontend -disable-objc-interop -Xfrontend -enable-llvm-vfe \
// RUN:    %s -emit-ir -o - | %FileCheck %s

// UNSUPPORTED: OS=windows-msvc

class Base {
  init(x: Int) {}
  convenience init() { self.init(x: 0) }
  func foo() {}
}

class Derived: Base {
  // `Base.init()` is a convenience initializer and is not `required`, so it has
  // no vtable entry. This initializer is `required`, so it needs an entry of
  // its own and is the base method of that entry, even though the AST models it
  // as overriding `Base.init()`.
  required convenience init() { self.init(x: 1) }

  override init(x: Int) { super.init(x: x) }

  override func foo() { super.foo() }

  convenience init(y: Int) { self.init() }
}

// Derived's vtable: a new entry named after `Derived.init()`, and two override
// entries named after the `Base` declarations they override.
// CHECK:      @"$s4main7DerivedCMn" =
// CHECK-SAME:     !type ![[DERIVED_INIT_ID:[0-9]+]], !type ![[BASE_INIT_X_ID:[0-9]+]], !type ![[BASE_FOO_ID:[0-9]+]]

// The `super.foo()` in the override is statically dispatched, so it loads no
// vtable slot at all.
// CHECK:      define {{.*}}@"$s4main7DerivedC3fooyyF"
// CHECK-NOT:    llvm.type.checked.load
// CHECK:        call swiftcc void @"$s4main4BaseC3fooyyF"

// A delegating `self.init()` dispatches through the `required` initializer's
// own slot.
// CHECK:      define {{.*}}@"$s4main7DerivedC1yACSi_tcfC"
// CHECK:        call { ptr, i1 } @llvm.type.checked.load(ptr {{%.*}}, i32 0, metadata !"$s4main7DerivedCACycfCTq")

func callRequiredInit(_ t: Derived.Type) -> Derived {
  // CHECK: define {{.*}}@"$s4main16callRequiredInityAA7DerivedCADmF"
  return t.init()
  // CHECK: call { ptr, i1 } @llvm.type.checked.load(ptr {{%.*}}, i32 0, metadata !"$s4main7DerivedCACycfCTq")
}

func callFoo(_ o: Base) {
  // CHECK: define {{.*}}@"$s4main7callFooyyAA4BaseCF"
  o.foo()
  // An overridden method is loaded with the base method's identifier.
  // CHECK: call { ptr, i1 } @llvm.type.checked.load(ptr {{%.*}}, i32 0, metadata !"$s4main4BaseC3fooyyFTq")
}

// The dispatch thunks load the same slots.
// CHECK:      define {{.*}}@"$s4main4BaseC1xACSi_tcfCTj"
// CHECK:        call { ptr, i1 } @llvm.type.checked.load(ptr {{%.*}}, i32 0, metadata !"$s4main4BaseC1xACSi_tcfCTq")
// CHECK:      define {{.*}}@"$s4main4BaseC3fooyyFTj"
// CHECK:        call { ptr, i1 } @llvm.type.checked.load(ptr {{%.*}}, i32 0, metadata !"$s4main4BaseC3fooyyFTq")
// CHECK:      define {{.*}}@"$s4main7DerivedCACycfCTj"
// CHECK:        call { ptr, i1 } @llvm.type.checked.load(ptr {{%.*}}, i32 0, metadata !"$s4main7DerivedCACycfCTq")

// CHECK-DAG: ![[DERIVED_INIT_ID]] = !{i64 {{[0-9]+}}, !"$s4main7DerivedCACycfCTq"}
// CHECK-DAG: ![[BASE_INIT_X_ID]] = !{i64 {{[0-9]+}}, !"$s4main4BaseC1xACSi_tcfCTq"}
// CHECK-DAG: ![[BASE_FOO_ID]] = !{i64 {{[0-9]+}}, !"$s4main4BaseC3fooyyFTq"}
