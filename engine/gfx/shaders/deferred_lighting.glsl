// Include bindings.glsl, gbuffer.glsl and light_buffers.glsl first.
vec3 unitDirection(vec3 v)
{
    return v * inversesqrt(max(dot(v,v), 1e-12));
}

// Cook-Torrance with GGX, height-correlated Smith visibility and Schlick Fresnel.
vec3 directLight(Surface s, vec3 V, vec3 L, vec3 radiance)
{
    float nl = clamp(dot(s.normal,L), 0.0, 1.0);
    float nv = clamp(dot(s.normal,V), 0.0, 1.0);
    if (nl <= 0.0 || nv <= 0.0) return vec3(0);
    vec3 H = unitDirection(V + L);
    float nh = clamp(dot(s.normal,H), 0.0, 1.0);
    float vh = clamp(dot(V,H), 0.0, 1.0);
    float alpha = max(s.roughness * s.roughness, 0.0025);
    float a2 = alpha * alpha;
    float d = nh * nh * (a2 - 1.0) + 1.0;
    const float pi = 3.14159265;
    float distribution = a2 / (pi * d * d);
    float visibility = 0.5 / max(nl * sqrt(nv * nv * (1.0 - a2) + a2)
                               + nv * sqrt(nl * nl * (1.0 - a2) + a2), 1e-6);
    vec3 f0 = mix(vec3(0.04), s.albedo, s.metallic);
    vec3 fresnel = f0 + (1.0 - f0) * pow(1.0 - vh, 5.0);
    vec3 diffuse = (1.0 - fresnel) * (1.0 - s.metallic) * s.albedo / pi;
    return (diffuse + distribution * visibility * fresnel) * radiance * nl;
}

vec4 surfacePixel(int id)
{
    return texelFetch(sampler2D(globalTextures2d[id], globalSamplers[3]), ivec2(gl_FragCoord.xy), 0);
}

vec3 pointLight(int i, Surface s, vec3 world, vec3 V)
{
    DeferredPoint light = points[i];
    vec3 delta = light.positionRange.xyz - world;
    float r2 = light.positionRange.w * light.positionRange.w;
    float d2 = dot(delta, delta);
    if (d2 >= r2) return vec3(0);
    float fade = 1.0 - (d2 / r2) * (d2 / r2);
    vec3 incident = light.intensity.rgb * (fade * fade / max(d2, max(light.intensity.w * light.intensity.w, 0.01)));
    return directLight(s, V, unitDirection(delta), incident);
}

#ifdef RAY_SHADOWS
layout(set=3, binding=0) uniform accelerationStructureEXT shadowScene;

float visibilityRay(vec3 origin, vec3 direction, float limit)
{
    rayQueryEXT ray;
    rayQueryInitializeEXT(ray, shadowScene,
        gl_RayFlagsOpaqueEXT | gl_RayFlagsTerminateOnFirstHitEXT,
        0xff, origin, 0.0, direction, limit);
    while (rayQueryProceedEXT(ray)) {}
    return rayQueryGetIntersectionTypeEXT(ray, true) == gl_RayQueryCommittedIntersectionNoneEXT ? 1.0 : 0.0;
}

float pointVisibility(int i, vec3 world, vec3 normal)
{
    vec3 delta = points[i].positionRange.xyz - world;
    // Limit the offset for nearby lights. Using the unnormalised segment makes
    // t=1 the light position even after displacing the origin.
    float bias = min(Lights.sunDirection.w, 0.25 * max(dot(delta, normal), 0.0));
    vec3 origin = world + normal * bias;
    vec3 segment = points[i].positionRange.xyz - origin;
    if (dot(segment, segment) < 1e-12) return 1.0;
    return visibilityRay(origin, segment, 0.999999);
}

// One independent weighted reservoir per stratum. Pixel, frame and light ID
// determine replacement, so skipping empty tile entries never shifts the noise.
float sampleNoise(int i)
{
    uvec2 p = uvec2(gl_FragCoord.xy);
    uint h = (p.x + p.y * uint(Lights.counts.y)) ^ (uint(i) * 0x9e3779b9u)
           ^ (uint(Lights.rays.z) * 0x85ebca6bu);
    h ^= h >> 16;
    h *= 0x7feb352du;
    h ^= h >> 15;
    h *= 0x846ca68bu;
    h ^= h >> 16;
    return float(h >> 8) * (1.0 / 16777216.0);
}

struct Pick { int light; float total; float weight; vec3 rgb; };
Pick picks[8];
int contributors = 0;
#endif

void accumulatePoint(int i, Surface s, vec3 world, vec3 V, inout vec3 sum)
{
    vec3 rgb = pointLight(i, s, world, V);
#ifdef RAY_SHADOWS
    if (Lights.rays.x != 0)
    {
        float weight = dot(abs(rgb), vec3(0.2126, 0.7152, 0.0722));
        if (weight <= 0.0) return;
        if (Lights.rays.x == 1)
        {
            sum += rgb * pointVisibility(i, world, s.normal);
            return;
        }
        int slot = contributors % Lights.rays.y;
        if (contributors < Lights.rays.y)
        {
            picks[slot] = Pick(i, weight, weight, rgb);
        }
        else
        {
            float total = picks[slot].total + weight;
            if (sampleNoise(i) * total < weight)
                picks[slot] = Pick(i, total, weight, rgb);
            else
                picks[slot].total = total;
        }
        ++contributors;
        return;
    }
#endif
    sum += rgb;
}

#ifdef TEMPORAL_RESERVOIR
#include "reservoir.glsl"
#endif

vec3 deferredLighting()
{
    ivec4 ids = Lights.textures;
    float depth = surfacePixel(ids.w).r;
    if (depth >= 1.0) return vec3(0);
    vec2 uv = gl_FragCoord.xy / vec2(Lights.counts.yz);
    vec3 world = reconstructWorld(uv, depth, Lights.inverseVP);
    Surface s = decodeSurface(surfacePixel(ids.x), surfacePixel(ids.y), surfacePixel(ids.z).rgb);
    vec3 V = unitDirection(Lights.eye.xyz - world);
    vec3 sum = s.emissive + Lights.ambient.rgb * s.albedo * (1.0 - s.metallic) * s.ao;
    vec3 L = unitDirection(Lights.sunDirection.xyz);
    vec3 sun = Lights.sunRadiance.rgb;
#ifdef RAY_SHADOWS
    bool mask = (Lights.counts.w & 4) != 0;
    if (mask || (Lights.rays.w != 0 && any(greaterThan(sun, vec3(0)))))
    {
        float visible = 0.0;
        if (dot(s.normal, L) > 0.0)
            visible = visibilityRay(world + s.normal * Lights.sunDirection.w, L, Lights.sunRadiance.w);
        if (mask) return vec3(visible);
        sun *= visible;
    }
#endif
    sum += directLight(s, V, L, sun);
    bool heat = (Lights.counts.w & 2) != 0;
    int candidates = 0;
    if ((Lights.counts.w & 1) == 0)
    {
        candidates = Lights.counts.x;
        if (!heat)
            for (int i = 0; i < Lights.counts.x; ++i) accumulatePoint(i, s, world, V, sum);
    }
    else
    {
        int start = tileStart(ivec2(gl_FragCoord.xy) / 16);
        for (int k = 0; k < summaryWords(); ++k)
        {
            uint groups = words[start + k];
            while (groups != 0u)
            {
                int group = k * 32 + findLSB(groups);
                groups &= groups - 1u;
                uint bits = words[start + summaryWords() + group];
                if (heat) { candidates += bitCount(bits); continue; }
                // Visit lights in submission order, exactly as in the reference path.
                while (bits != 0u)
                {
                    int i = group * 32 + findLSB(bits);
                    bits &= bits - 1u;
                    accumulatePoint(i, s, world, V, sum);
                }
            }
        }
    }
    if (heat)
    {
        float t = clamp(log2(float(candidates) + 1.0) / 8.0, 0.0, 1.0);
        return vec3(max(2.0*t-1.0,0.0), 1.0-abs(2.0*t-1.0), max(1.0-2.0*t,0.0));
    }
#ifdef TEMPORAL_RESERVOIR
    vec3 pointsRGB = temporalPoints(s, world, V, depth);
    // In two-pass mode the first attachment carries only current non-point light.
    if ((Lights.counts.w & 8) != 0) return clamp(sum, vec3(0), vec3(64000));
    if (Lights.reuse.w > 0.0) return pointsRGB;
    sum += pointsRGB;
#elif defined(RAY_SHADOWS)
    // Selection probability is weight / total within each disjoint stratum.
    // With at most budget contributors each is selected exactly once.
    for (int k = 0; k < min(contributors, Lights.rays.y); ++k)
    {
        Pick pick = picks[k];
        float visible = pointVisibility(pick.light, world, s.normal);
        sum += pick.rgb * (visible * (pick.total / pick.weight));
    }
#endif
    return clamp(sum, vec3(0), vec3(64000));
}
