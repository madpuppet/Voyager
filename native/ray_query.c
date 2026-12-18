// VizC's Vulkan bindings omit VK_KHR_acceleration_structure. As in vulkan_ext.c,
// only the calls through loader function pointers live in C. One Voyager device.
typedef unsigned long long Handle;
typedef void (*Proc)(void);
#if defined(_WIN32)
__declspec(dllimport)
#endif
Proc vkGetDeviceProcAddr(void *device, const char *name);

static void (*sizes)(void *, int, const void *, const unsigned *, void *);
static int (*createAS)(void *, const void *, const void *, Handle *);
static void (*destroyAS)(void *, Handle, const void *);
static Handle (*addressAS)(void *, const void *);
static void (*build)(void *, unsigned, const void *, const void *const *);

int voyager_load_ray_query(void *device)
{
#define LOAD(field, name) field = (__typeof__(field))vkGetDeviceProcAddr(device, "vk" #name "KHR")
    LOAD(sizes, GetAccelerationStructureBuildSizes);
    LOAD(createAS, CreateAccelerationStructure);
    LOAD(destroyAS, DestroyAccelerationStructure);
    LOAD(addressAS, GetAccelerationStructureDeviceAddress);
    LOAD(build, CmdBuildAccelerationStructures);
#undef LOAD
    return sizes && createAS && destroyAS && addressAS && build;
}

void voyager_as_sizes(void *device, const void *info, unsigned count, void *out)
{
    sizes(device, 1 /* VK_ACCELERATION_STRUCTURE_BUILD_TYPE_DEVICE_KHR */, info, &count, out);
}
int voyager_as_create(void *device, const void *info, Handle *out)
{
    return createAS(device, info, 0, out);
}
void voyager_as_destroy(void *device, Handle handle) { destroyAS(device, handle, 0); }
Handle voyager_as_address(void *device, const void *info) { return addressAS(device, info); }
void voyager_as_build(void *commands, const void *info, const void *range)
{
    build(commands, 1, info, &range);
}
