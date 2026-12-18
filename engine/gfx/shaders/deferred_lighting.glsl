// Include bindings.glsl and gbuffer.glsl first.
struct DeferredPoint { vec4 positionRange; vec4 intensity; };
layout(std140, set=1, binding=3) uniform DeferredLights
{
    mat4 inverseVP;
    vec4 eye;
    vec4 sunDirection;
    vec4 sunRadiance;
    vec4 ambient;
    ivec4 textures;
    ivec4 counts;
    DeferredPoint points[32];
} Lights;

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
    sum += directLight(s, V, unitDirection(Lights.sunDirection.xyz), Lights.sunRadiance.rgb);
    for (int i = 0; i < Lights.counts.x; ++i)
    {
        DeferredPoint light = Lights.points[i];
        vec3 delta = light.positionRange.xyz - world;
        float r2 = light.positionRange.w * light.positionRange.w;
        float d2 = dot(delta, delta);
        if (d2 >= r2) continue;
        float fade = 1.0 - (d2 / r2) * (d2 / r2);
        vec3 incident = light.intensity.rgb * (fade * fade / max(d2, 0.01));
        sum += directLight(s, V, unitDirection(delta), incident);
    }
    return clamp(sum, vec3(0), vec3(64000));
}
