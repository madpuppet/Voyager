#version 450
#extension GL_GOOGLE_include_directive : require
#include "bindings.glsl"
#include "gbuffer.glsl"
#include "light_buffers.glsl"
#include "deferred_lighting.glsl"
layout(location=0) out vec3 hdr;
void main() { hdr = deferredLighting(); }
