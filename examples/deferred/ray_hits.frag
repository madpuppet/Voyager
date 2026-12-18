#version 460
#extension GL_EXT_ray_query : require
#extension GL_GOOGLE_include_directive : require
#include "gbuffer.glsl"

layout(set=3, binding=0) uniform accelerationStructureEXT scene;
layout(set=1, binding=3) uniform Inspection { mat4 inverseVP; ivec4 textures; ivec4 options; vec4 exposure; } Inspect;
layout(location=0) out vec4 colour;

void main()
{
    vec2 uv = gl_FragCoord.xy / vec2(Inspect.options.yz);
    vec3 start = reconstructWorld(uv, 0.0, Inspect.inverseVP);
    vec3 end = reconstructWorld(uv, 1.0, Inspect.inverseVP);
    rayQueryEXT ray;
    rayQueryInitializeEXT(ray, scene, gl_RayFlagsOpaqueEXT, 0xff,
                          start, 0.0, normalize(end - start), length(end - start));
    while (rayQueryProceedEXT(ray)) {}
    colour = vec4(0,0,0,1);
    if (rayQueryGetIntersectionTypeEXT(ray, true) == gl_RayQueryCommittedIntersectionNoneEXT) return;
    int id = rayQueryGetIntersectionInstanceCustomIndexEXT(ray, true);
    vec3 tint = vec3(float(id % 3 + 1) * 0.25, float(id / 3 + 1) * 0.25, 1);
    float distanceFromNear = rayQueryGetIntersectionTEXT(ray, true);
    if (Inspect.options.x == 2) tint = vec3(clamp((6.0 - distanceFromNear) / 4.0, 0.0, 1.0));
    colour = vec4(tint, 1);
}
