#version 460
#extension GL_EXT_ray_query : require
#extension GL_GOOGLE_include_directive : require
#define SUN_SHADOWS
#include "bindings.glsl"
#include "gbuffer.glsl"
#include "light_buffers.glsl"
#include "deferred_lighting.glsl"
layout(location=0) out vec3 hdr;
void main() { hdr = deferredLighting(); }
