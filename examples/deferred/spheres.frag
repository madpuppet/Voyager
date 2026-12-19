#version 450
#extension GL_GOOGLE_include_directive : require
#include "gbuffer.glsl"
layout(location=0) in vec3 normal;
layout(location=1) flat in int sphere;
layout(location=0) out vec4 albedoMetallic;
layout(location=1) out vec4 normalRoughnessAO;
layout(location=2) out vec3 emissive;

layout(location=2) in vec4 currentClip;
layout(location=3) in vec4 previousClip;
layout(location=3) out vec4 motion;

void main()
{
    motion = vec4(0);
    if (previousClip.w > 0.0)
    {
        vec2 delta = 0.5 * (currentClip.xy / currentClip.w - previousClip.xy / previousClip.w);
        motion = vec4(delta, previousClip.w, 1.0);
    }
    if (sphere == 9)
    {
        Surface floorSurface = Surface(vec3(0.45), 0.0, vec3(0,1,0), 0.85, 1.0, vec3(0));
        encodeSurface(floorSurface, albedoMetallic, normalRoughnessAO, emissive);
        return;
    }
    const vec3 colours[3] = vec3[](vec3(0.87,0.27,0.065), vec3(0.05,0.4,0.8), vec3(0.04,0.74,0.46));
    int row = sphere / 3;
    int col = sphere % 3;
    vec3 n = normalize(normal);
    vec3 glow = row == 2 && abs(n.y) < 0.12 ? colours[col] * 5.0 : vec3(0);
    Surface s = Surface(colours[col], row * 0.5, n, 0.1 + col * 0.3, 0.75 + 0.25 * n.y, glow);
    encodeSurface(s, albedoMetallic, normalRoughnessAO, emissive);
}
