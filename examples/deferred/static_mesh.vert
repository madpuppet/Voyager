#version 450
#extension GL_GOOGLE_include_directive : require
#include "bindings.glsl"
layout(location=0) in vec3 pos;
layout(location=1) in vec2 texCoord;
layout(location=2) in vec4 color;
layout(location=0) out vec3 world;
layout(location=1) out vec2 uv;
layout(location=2) out vec4 tint;
void main()
{
    vec4 p = Model.model * vec4(pos, 1);
    world = p.xyz;
    uv = texCoord;
    tint = color;
    gl_Position = View.proj * View.view * p;
}
