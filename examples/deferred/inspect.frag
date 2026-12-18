#version 450
#extension GL_GOOGLE_include_directive : require

#include "bindings.glsl"
#include "gbuffer.glsl"
layout(set=1, binding=3) uniform Inspection { mat4 inverseVP; ivec4 textures; ivec4 options; } Inspect;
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
    float depth = readPixel(ids.w).r;
    if (depth >= 1.0)
    {
        colour = vec4(mode == 0 ? mix(vec3(0.045,0.068,0.11), vec3(0.006,0.01,0.02), uv.y) : vec3(0), 1);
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
        default:
            // A simple material preview while the PBR lighting pass is under development.
            vec3 l = normalize(vec3(-0.55,0.8,-0.65));
            vec3 v = normalize(-world);
            float diffuse = max(dot(s.normal,l), 0.0);
            float highlight = pow(max(dot(s.normal,normalize(l+v)), 0.0), mix(180.0,8.0,s.roughness));
            vec3 spec = mix(vec3(1),s.albedo,s.metallic) * highlight * 3.0;
            float rim = pow(1.0 - clamp(dot(s.normal,v),0.0,1.0), 3.0);
            result = compressHDR(s.albedo * (0.16 * s.ao + diffuse * (1.6 - s.metallic)) +
                                 spec + rim * vec3(0.24,0.42,0.65) + s.emissive);
    }
    colour = vec4(result,1);
}
