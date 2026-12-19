#version 450
#extension GL_GOOGLE_include_directive : require

#include "bindings.glsl"
#include "gbuffer.glsl"
layout(set=1, binding=3) uniform Inspection { mat4 inverseVP; ivec4 textures; ivec4 options; vec4 exposure; } Inspect;
layout(location=0) out vec4 colour;

vec4 readPixel(int id)
{
    return texelFetch(sampler2D(globalTextures2d[id], globalSamplers[3]), ivec2(gl_FragCoord.xy), 0);
}

vec3 compressHDR(vec3 c) { return c / (1.0 + c); }

void main()
{
    ivec4 ids = Inspect.textures;
    int mode = Inspect.options.x;
    vec2 uv = gl_FragCoord.xy / vec2(Inspect.options.yz);
    if (mode == 9)
    {
        colour = vec4(readPixel(Inspect.options.w).rgb, 1);
        return;
    }
    float depth = readPixel(ids.w).r;
    if (depth >= 1.0)
    {
        colour = vec4(mode == 0 ? mix(vec3(0.045,0.068,0.11), vec3(0.006,0.01,0.02), uv.y) : vec3(0), 1);
        return;
    }
    if (mode == 0)
    {
        vec3 hdr = readPixel(Inspect.options.w).rgb;
        colour = vec4(compressHDR(hdr * clamp(Inspect.exposure.x, 0.0, 1000.0)), 1);
        return;
    }
    Surface s = decodeSurface(readPixel(ids.x), readPixel(ids.y), readPixel(ids.z).rgb);
    vec3 world = reconstructWorld(uv, depth, Inspect.inverseVP);
    vec3 result;
    switch (mode)
    {
        case 1: result = s.albedo; break;
        case 2: result = s.normal * 0.5 + 0.5; break;
        case 3: result = vec3(s.roughness); break;
        case 4: result = vec3(s.metallic); break;
        case 5: result = vec3(s.ao); break;
        case 6: result = compressHDR(s.emissive); break;
        case 7: result = vec3(depth); break;
        case 8: result = vec3(world.xy / 6.0 + 0.5, world.z / 10.0); break;
        default: result = vec3(0);
    }
    colour = vec4(result,1);
}
