#version 460
#extension GL_GOOGLE_include_directive : require
#include "bindings.glsl"
#include "gbuffer.glsl"
#include "light_buffers.glsl"
layout(location=0) out vec3 hdr;
layout(location=1) out vec4 stateOut;
layout(location=2) out vec4 historyOut;
#include "adaptive.glsl"
void main() { resolvePoints(); }
