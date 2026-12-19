#version 460
#extension GL_EXT_ray_query : require
#extension GL_GOOGLE_include_directive : require
#define RAY_SHADOWS
#define TEMPORAL_RESERVOIR
#include "bindings.glsl"
#include "gbuffer.glsl"
#include "light_buffers.glsl"
layout(location=0) out vec3 hdr;
layout(location=1) out vec4 stateOut;
layout(location=2) out vec4 historyOut;
#include "deferred_lighting.glsl"
void main()
{
    stateOut = historyOut = vec4(0);
    hdr = deferredLighting();
}
