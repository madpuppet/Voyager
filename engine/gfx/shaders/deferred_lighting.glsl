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
    vec3 incident = light.intensity.rgb * (fade * fade / max(d2, 0.01));
    return directLight(s, V, unitDirection(delta), incident);
}

#ifdef SUN_SHADOWS
layout(set=3, binding=0) uniform accelerationStructureEXT shadowScene;

float sunVisibility(vec3 world, vec3 normal, vec3 L)
{
    if (dot(normal, L) <= 0.0) return 0.0;
    vec3 origin = world + normal * Lights.sunDirection.w;
    rayQueryEXT ray;
    rayQueryInitializeEXT(ray, shadowScene,
        gl_RayFlagsOpaqueEXT | gl_RayFlagsTerminateOnFirstHitEXT,
        0xff, origin, 0.0, L, Lights.sunRadiance.w);
    while (rayQueryProceedEXT(ray)) {}
    return rayQueryGetIntersectionTypeEXT(ray, true) == gl_RayQueryCommittedIntersectionNoneEXT ? 1.0 : 0.0;
}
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
#ifdef SUN_SHADOWS
    bool mask = (Lights.counts.w & 4) != 0;
    if (mask || any(greaterThan(sun, vec3(0))))
    {
        float visible = sunVisibility(world, s.normal, L);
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
            for (int i = 0; i < Lights.counts.x; ++i) sum += pointLight(i, s, world, V);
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
                    sum += pointLight(i, s, world, V);
                }
            }
        }
    }
    if (heat)
    {
        float t = clamp(log2(float(candidates) + 1.0) / 8.0, 0.0, 1.0);
        return vec3(max(2.0*t-1.0,0.0), 1.0-abs(2.0*t-1.0), max(1.0-2.0*t,0.0));
    }
    return clamp(sum, vec3(0), vec3(64000));
}
