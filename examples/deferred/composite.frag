#version 450
#extension GL_GOOGLE_include_directive : require
#define USE_UBO_MATERIAL
#include "bindings.glsl"
layout(location=0) out vec4 colour;
void main()
{
    ivec2 pixel = ivec2(gl_FragCoord.xy);
    float z = texelFetch(sampler2D(globalTextures2d[Material.tex[0].y], globalSamplers[3]), pixel, 0).r;
    if (z >= 1.0) discard;
    gl_FragDepth = z;
    colour = vec4(texelFetch(sampler2D(globalTextures2d[Material.tex[0].x], globalSamplers[3]), pixel, 0).rgb, 1);
}
