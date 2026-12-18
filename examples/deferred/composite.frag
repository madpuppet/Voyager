#version 450
#extension GL_GOOGLE_include_directive : require
#define USE_UBO_MATERIAL
#include "bindings.glsl"
#include "gbuffer.glsl"
#include "temporal.glsl"
layout(location=0) out vec4 colour;
void main()
{
    ivec2 pixel = ivec2(gl_FragCoord.xy);
    ivec4 ids = Material.tex[0];
    ivec4 history = Material.tex[1];
    int mode = Material.tex[2].x;
    float z = temporalFetch(ids.y, pixel).r;
    if (z >= 1.0) discard;
    gl_FragDepth = z;
    vec3 current = temporalFetch(ids.x, pixel).rgb;
    colour = vec4(current, 1);
    float weight = clamp(Material.blendColor.z, 0.0, 1.0);
    if (mode == 0 && weight == 0.0) return;
    vec4 motion = temporalFetch(ids.z, pixel);
    if (mode == 1)
    {
        colour.rgb = vec3(clamp(0.5 + motion.xy * 8.0, 0.0, 1.0), 0.0);
        return;
    }
    if (mode == 2)
    {
        colour.rgb = history.w == 0 ? vec3(0) : temporalFetch(history.x, pixel).rgb;
        return;
    }
    ivec2 size = textureSize(sampler2D(globalTextures2d[ids.x], globalSamplers[3]), 0);
    ivec2 previous;
    bool accepted = reprojectSurface(pixel, size, motion, Material.blendColor.xy, ids.w, history, previous);
    if (mode == 4) { colour.rgb = vec3(accepted ? 1.0 : 0.0); return; }
    if (accepted)
    {
        vec3 prior = temporalFetch(history.x, previous).rgb;
        colour.rgb = mode == 3 ? prior : mix(current, prior, weight);
    }
    else if (mode == 3) colour.rgb = vec3(0);
}
