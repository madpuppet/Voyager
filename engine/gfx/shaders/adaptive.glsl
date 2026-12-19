// Resolve pass uses rays.xyz for base lighting, current metadata and raw RGB/W.
// rays.w is time between acquired frames in microseconds. Descriptors are
// uniform across the draw. Only radiance is interpolated, never reservoir IDs.
vec4 readAt(int id, ivec2 p)
{
    return texelFetch(sampler2D(globalTextures2d[id], globalSamplers[3]), p, 0);
}

bool insideFrame(ivec2 p)
{
    return all(greaterThanEqual(p, ivec2(0))) && all(lessThan(p, Lights.counts.yz));
}

vec3 gatherHistory(vec4 motion, vec3 normal, inout int age)
{
    vec2 at = gl_FragCoord.xy - 0.5 - motion.xy * vec2(Lights.counts.yz);
    ivec2 origin = ivec2(floor(at));
    vec2 f = fract(at);
    vec3 colour = vec3(0);
    float total = 0.0;
    for (int i = 0; i < 4; ++i)
    {
        ivec2 d = ivec2(i & 1, i >> 1);
        ivec2 p = origin + d;
        vec2 w = mix(1.0 - f, f, vec2(d));
        float weight = w.x * w.y;
        if (weight <= 0.0 || !insideFrame(p)) continue;
        vec4 state = readAt(Lights.history.x, p);
        if (state.w <= 0.0 || abs(state.w - motion.z) > motion.z * 0.02) continue;
        ivec2 oct = ivec2(int(state.z) & 31, int(state.z) >> 5);
        if (dot(normal, decodeNormal(vec2(oct) / vec2(31,63))) < 0.85) continue;
        colour += readAt(Lights.history.y, p).rgb * weight;
        total += weight;
    }
    if (total < 0.25) { age = 1; return vec3(0); }
    return colour / total;
}

float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

void resolvePoints()
{
    ivec2 pixel = ivec2(gl_FragCoord.xy);
    vec3 base = readAt(Lights.rays.x, pixel).rgb;
    stateOut = readAt(Lights.rays.y, pixel);
    historyOut = readAt(Lights.rays.z, pixel);
    if (stateOut.w <= 0.0)
    {
        hdr = Lights.reuse.w == 0.0 ? base : vec3(0);
        return;
    }

    int packedAge = int(stateOut.y) + 2048;
    int count = (packedAge >> 6) + 1;
    int age = (packedAge & 63) + 1;
    vec4 material = readAt(Lights.textures.y, pixel);
    vec3 normal = decodeNormal(material.xy);
    float rough = smoothstep(0.1, 0.7, material.z);
    vec4 motion = readAt(Lights.history.z, pixel);
    vec3 prior = vec3(0);
    if (age > 1) prior = gatherHistory(motion, normal, age);

    // A depth/normal/roughness guided 3x3 neighbourhood of current samples.
    // Use the same accepted taps for the history envelope and spatial average.
    vec4 surface = readAt(Lights.textures.x, pixel);
    vec3 centre = historyOut.rgb;
    vec3 lo = centre, hi = centre, sum = centre;
    float total = 1.0;
    for (int y = -1; y <= 1; ++y)
    for (int x = -1; x <= 1; ++x)
    {
        ivec2 p = pixel + ivec2(x,y);
        if ((x == 0 && y == 0) || !insideFrame(p)) continue;
        float z = readAt(Lights.rays.y, p).w;
        float dz = abs(z - stateOut.w) / stateOut.w;
        if (dz >= 0.02) continue;
        vec4 m = readAt(Lights.textures.y, p);
        float dn = dot(normal, decodeNormal(m.xy));
        float dr = abs(m.z - material.z);
        if (dn <= 0.9 || dr >= 0.12) continue;
        vec4 delta = abs(readAt(Lights.textures.x, p) - surface);
        if (delta.a > 0.1 || max(max(delta.r, delta.g), delta.b) > 0.15) continue;
        vec3 tap = readAt(Lights.rays.z, p).rgb;
        lo = min(lo, tap);
        hi = max(hi, tap);
        float w = (x*y == 0 ? 0.5 : 0.25) * (1.0 - dz * 50.0)
                * smoothstep(0.90, 1.0, dn) * (1.0 - dr / 0.12);
        sum += w * tap;
        total += w;
    }
    vec3 mean = sum / total;
    float dt = max(float(Lights.rays.w) * 1e-6, 1e-6);
    float displacement = length(motion.xy * vec2(Lights.counts.yz));
    float moving = smoothstep(2.0, 60.0, displacement / dt);
    float change = abs(luma(prior) - luma(mean)) / max(max(luma(mean), luma(prior)), 0.01);
    float reactive = smoothstep(0.25, 0.85, change);
    if (age > 1)
    {
        // Bound the mean lag of the exponential filter in seconds and frames.
        float cap = min(mix(4.0, 16.0, rough), 1.0 + mix(0.025, 0.10, rough) / dt);
        cap = mix(float(age), min(float(age), cap), moving);
        cap = mix(cap, min(cap, mix(1.0, 4.0, rough)), reactive);
        age = max(1, int(round(cap)));
        vec3 margin = (hi - lo) * 0.25 + mean * 0.05;
        // Leave stable history alone when the current random draw is noisy.
        vec3 bounded = clamp(prior, max(vec3(0), lo - margin), hi + margin);
        prior = mix(prior, bounded, max(moving, reactive));
    }
    // Avoid blurring sharp highlights. Give short histories more spatial support.
    float spatial = mix(0.08, 0.85, rough) * (1.0 - smoothstep(1.0, 16.0, float(age)));
    vec3 filtered = mix(centre, mean, spatial);
    if (age > 1) filtered = prior + (filtered - prior) / float(age);
    stateOut.y = float((packedAge & ~63) | (age - 1)) - 2048.0;
    historyOut.rgb = filtered;
    hdr = clamp(base + filtered, vec3(0), vec3(64000));
    if (Lights.reuse.w == 1.0) hdr = vec3(float(count) / Lights.reuse.z);
    if (Lights.reuse.w == 2.0) hdr = count > 1 ? vec3(0,1,0) : vec3(1,0,0);
    if (Lights.reuse.w == 3.0) hdr = vec3(float(age) / 64.0);
}
