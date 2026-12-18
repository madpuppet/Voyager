// Must match SurfaceUniforms in render/deferred_scene.vc.
layout(std140,set=1,binding=3) uniform SurfaceUniforms
{
    vec4 tint;
    vec4 factors;
    vec4 emission;
    vec4 eye;
    ivec4 resources;
    ivec4 maps;
    mat4 previousMVP;
    vec4 motionInfo;
} Mat;
