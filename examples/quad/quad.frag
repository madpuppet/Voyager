#version 450
#extension GL_GOOGLE_include_directive : require
#define USE_UBO_MATERIAL
#include "bindings.glsl"
layout(location = 0) in vec4 fragColor;
layout(location = 1) in vec2 fragTexCoord;
layout(location = 0) out vec4 outColor;
void main() { outColor = Sample2D(Material.tex[0].x, Material.smp[0].x, fragTexCoord) * fragColor * Material.blendColor; }
