#ifndef VOYAGER_GBUFFER
#define VOYAGER_GBUFFER
struct Surface
{
    vec3 albedo;
    float metallic;
    vec3 normal;
    float roughness;
    float ao;
    vec3 emissive;
};

// Pick +1 at zero so the lower pole maps to a corner, never the centre.
vec2 octFold(vec2 p)
{
    return (1.0 - abs(p.yx)) * mix(vec2(-1), vec2(1), greaterThanEqual(p, vec2(0)));
}

vec2 encodeNormal(vec3 n)
{
    vec2 p = n.xy / dot(abs(n), vec3(1));
    return (n.z < 0.0 ? octFold(p) : p) * 0.5 + 0.5;
}

vec3 decodeNormal(vec2 encoded)
{
    vec2 p = encoded * 2.0 - 1.0;
    vec3 n = vec3(p, 1.0 - abs(p.x) - abs(p.y));
    if (n.z < 0.0) n.xy = octFold(p);
    return normalize(n);
}

// Both interfaces use linear colour. The sRGB attachment converts RGB only.
void encodeSurface(Surface s, out vec4 a, out vec4 b, out vec3 c)
{
    a = vec4(s.albedo, s.metallic);
    b = vec4(encodeNormal(s.normal), s.roughness, s.ao);
    c = max(s.emissive, vec3(0));
}

Surface decodeSurface(vec4 a, vec4 b, vec3 c)
{
    return Surface(a.rgb, a.a, decodeNormal(b.xy), b.z, b.w, c);
}

// Top-left viewport UV at the pixel centre. Vulkan depth is already in [0,1].
vec3 reconstructWorld(vec2 uv, float depth, mat4 inverseViewProjection)
{
    vec4 world = inverseViewProjection * vec4(uv * 2.0 - 1.0, depth, 1.0);
    return world.xyz / world.w;
}
#endif
