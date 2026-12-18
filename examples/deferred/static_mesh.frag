#version 450
#extension GL_GOOGLE_include_directive : require
#include "bindings.glsl"
#include "gbuffer.glsl"
layout(location=0) in vec3 world;
layout(location=1) in vec2 uv;
layout(location=2) in vec4 tint;
layout(location=0) out vec4 a;
layout(location=1) out vec4 b;
layout(location=2) out vec3 c;
layout(std140,set=1,binding=3) uniform SurfaceUniforms
{
    vec4 tint;
    vec4 factors;
    vec4 emission;
    vec4 eye;
    ivec4 resources;
} Mat;

vec3 worldNormal()
{
    vec3 dx = dFdx(world), dy = dFdy(world);
    vec2 tx = dFdx(uv), ty = dFdy(uv);
    vec3 n = normalize(cross(dx,dy));
    if (dot(n, Mat.eye.xyz - world) < 0.0) n = -n;
    if (Mat.resources.w == 0) return n;
    vec3 m = Sample2D(Mat.resources.z, Mat.resources.y, uv).xyz * 2.0 - 1.0;
    float det = tx.x * ty.y - tx.y * ty.x;
    if (abs(det) < 1e-12 || dot(m,m) < 1e-8) return n;
    vec3 t = normalize((dx * ty.y - dy * tx.y) * sign(det));
    vec3 bitangent = cross(n,t);
    if (dot(bitangent, (dy * tx.x - dx * ty.x) * sign(det)) < 0.0) bitangent = -bitangent;
    return normalize(mat3(t,bitangent,n) * m);
}

void main()
{
    vec3 base = tint.rgb * Mat.tint.rgb * Sample2D(Mat.resources.x, Mat.resources.y, uv).rgb;
    encodeSurface(Surface(base, Mat.factors.y, worldNormal(), Mat.factors.x,
                          Mat.factors.z, Mat.emission.rgb), a, b, c);
}
