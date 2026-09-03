// RUN: %target-swift-frontend -primary-file %s -emit-ir -gdwarf-types -module-name main -o - | %FileCheck %s

// Verify that we added a declaration for the key path accessor thunks of a
// computed property. Without it, LLVM's verifier rejects the module once ODR
// type uniquing is enabled (as it is during an LTO link) with "definition
// subprograms cannot be nested within DICompositeType when enabling ODR",
// because the definition's scope is the DICompositeType of the enclosing type.

// CHECK: define{{.*}}@"$s4main1SV8computedSivpACTK"{{.*}} !dbg ![[GETTER_DEF_DBG:[0-9]+]]
// CHECK: define{{.*}}@"$s4main1SV8computedSivpACTk"{{.*}} !dbg ![[SETTER_DEF_DBG:[0-9]+]]

// CHECK-DAG: ![[GETTER_DEF_DBG]] = distinct !DISubprogram(name: "computed.get", linkageName: "$s4main1SV8computedSivpACTK", scope: ![[STRUCT:[0-9]+]]{{.*}}DISPFlagDefinition{{.*}} declaration: ![[GETTER_DECL_DBG:[0-9]+]]
// CHECK-DAG: ![[GETTER_DECL_DBG]] = !DISubprogram(name: "computed.get", linkageName: "$s4main1SV8computedSivpACTK", scope: ![[STRUCT]]
// CHECK-DAG: ![[SETTER_DEF_DBG]] = distinct !DISubprogram(name: "computed.set", linkageName: "$s4main1SV8computedSivpACTk", scope: ![[STRUCT]]{{.*}}DISPFlagDefinition{{.*}} declaration: ![[SETTER_DECL_DBG:[0-9]+]]
// CHECK-DAG: ![[SETTER_DECL_DBG]] = !DISubprogram(name: "computed.set", linkageName: "$s4main1SV8computedSivpACTk", scope: ![[STRUCT]]

public struct S {
  public var stored: Int = 0
  public var computed: Int {
    get { stored }
    set { stored = newValue }
  }
}

public func keyPath() -> WritableKeyPath<S, Int> {
  return \S.computed
}
