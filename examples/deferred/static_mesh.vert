#version 450
#extension GL_GOOGLE_include_directive : require
#include "bindings.glsl"
#include "static_surface.glsl"
layout(location=0) in vec3 pos;
layout(location=1) in vec2 texCoord;
layout(location=2) in vec4 color;
layout(location=3) in vec4 normal;
layout(location=4) in vec4 tangent;
layout(location=0) out vec3 world;
layout(location=1) out vec2 uv;
layout(location=2) out vec4 tint;
layout(location=3) out vec3 N;
layout(location=4) out vec4 T;
layout(location=5) out vec4 previousClip;
void main()
{
    vec4 p = Model.model * vec4(pos, 1);
    world = p.xyz;
    uv = texCoord;
    tint = normal.w > 0.5 ? vec4(1) : color;
    mat3 m = mat3(Model.model);
    float det = determinant(m);
    N = abs(det) > 1e-20 ? transpose(inverse(m)) * normal.xyz : vec3(0);
    T = vec4(m * tangent.xyz, tangent.w * sign(det));
    previousClip = Mat.previousMVP * vec4(pos, 1);
    gl_Position = View.proj * View.view * p;
}
