#version 450
#extension GL_GOOGLE_include_directive : require
#include "bindings.glsl"
#include "gbuffer.glsl"
layout(location=0) in vec3 world;
layout(location=1) in vec2 uv;
layout(location=2) in vec4 tint;
layout(location=3) in vec3 N;
layout(location=4) in vec4 T;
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
    ivec4 maps;
} Mat;

vec3 worldNormal()
{
    vec3 face = cross(dFdx(world), dFdy(world));
    vec3 n = normalize(dot(N,N) > 1e-20 ? N : face);
    if (dot(n, Mat.eye.xyz - world) < 0.0) n = -n;
    if (Mat.resources.w == 0) return n;
    vec3 m = Sample2D(Mat.resources.z, Mat.resources.y, uv).xyz * 2.0 - 1.0;
    vec3 t = T.xyz - n * dot(n,T.xyz);
    if (dot(t,t) < 1e-20 || dot(m,m) < 1e-8 || abs(T.w) < 0.5) return n;
    t = normalize(t);
    return normalize(mat3(t,cross(n,t) * sign(T.w),n) * m);
}

float channel(int id) { return id == 0 ? 1.0 : Sample2D(id, 0, uv).r; }

void main()
{
    vec3 base = tint.rgb * Mat.tint.rgb * Sample2D(Mat.resources.x, Mat.resources.y, uv).rgb;
    vec3 factors = Mat.factors.xyz * vec3(channel(Mat.maps.x),channel(Mat.maps.y),channel(Mat.maps.z));
    vec3 emission = Mat.emission.rgb;
    if (Mat.maps.w != 0) emission *= Sample2D(Mat.maps.w, 0, uv).rgb;
    encodeSurface(Surface(base, factors.y, worldNormal(), factors.x, factors.z, emission), a, b, c);
}
