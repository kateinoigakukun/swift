#define CF_BRIDGED_TYPE(T) __attribute__((objc_bridge(T)))

typedef struct CF_BRIDGED_TYPE(id) __VFEForeignClass *VFEForeignClassRef;

__attribute__((cf_audited_transfer))
VFEForeignClassRef makeVFEForeignClass(void);
