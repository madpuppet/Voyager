// Only geometry and integer metadata use RGBA16F. Every integer in
// [-2048,2047] is exact, enough for one light ID and two six-bit counters.
// Zero view Z marks an empty pixel. RGBA32F stores linear point RGB and W.
vec4 previousPixel(int id, ivec2 p)
{
    return texelFetch(sampler2D(globalTextures2d[id], globalSamplers[3]), p, 0);
}

bool previousPick(Surface s, out vec4 state, out vec4 history)
{
    if (Lights.history.w == 0) return false;
    vec4 motion = surfacePixel(Lights.history.z);
    if (motion.w < 0.5 || motion.z <= 0.0) return false;
    vec2 p = gl_FragCoord.xy - motion.xy * vec2(Lights.counts.yz);
    if (any(lessThan(p, vec2(0))) || any(greaterThanEqual(p, vec2(Lights.counts.yz)))) return false;
    state = previousPixel(Lights.history.x, ivec2(p));
    if (state.w <= 0.0 || abs(state.w - motion.z) > 0.02 * motion.z) return false;
    ivec2 oct = ivec2(int(state.z) & 31, int(state.z) >> 5);
    if (dot(s.normal, decodeNormal(vec2(oct) / vec2(31,63))) < 0.85) return false;
    history = previousPixel(Lights.history.y, ivec2(p));
    return true;
}

vec3 temporalPoints(Surface s, vec3 world, vec3 V, float depth)
{
    if (contributors == 0) return vec3(0);
    Pick pick = picks[0];
    float mass = pick.total;
    int count = 1, filterCount = 1;
    vec4 state, history;
    if (previousPick(s, state, history))
    {
        int id = int(state.x) + 2048;
        if (id < Lights.counts.x)
        {
            vec3 rgb = pointLight(id, s, world, V);
            float target = dot(abs(rgb), vec3(0.2126, 0.7152, 0.0722));
            float retargeted = target * history.a;
            // Both histories reject abrupt changes in relative importance.
            if (retargeted > 0.5 * mass && retargeted < 2.0 * mass)
            {
                int ages = int(state.y) + 2048;
                filterCount = min((ages & 63) + 2, Lights.history.w);
                int retained = min((ages >> 6) + 1, int(Lights.reuse.z) - 1);
                float oldMass = retargeted * float(retained);
                mass += oldMass;
                count += retained;
                if (sampleNoise(4096) * mass < oldMass)
                    pick = Pick(id, mass, target, rgb);
            }
        }
    }
    float W = mass / (float(count) * pick.weight);
    float viewZ = Lights.reuse.y / (depth - Lights.reuse.x);
    int ages = ((count - 1) << 6) | (filterCount - 1);
    ivec2 oct = ivec2(round(encodeNormal(s.normal) * vec2(31,63)));
    stateOut = vec4(pick.light - 2048, ages - 2048, oct.x | (oct.y << 5), viewZ);

    // Visibility is always current. Filter only the point term.
    float visible = pointVisibility(pick.light, world, s.normal);
    vec3 estimate = clamp(pick.rgb * (visible * W), vec3(0), vec3(64000));
    if (filterCount > 1 && (Lights.counts.w & 8) == 0)
        estimate = history.rgb + (estimate - history.rgb) / float(filterCount);
    historyOut = vec4(estimate, W);
    if (Lights.reuse.w == 1.0) return vec3(float(count) / Lights.reuse.z);
    if (Lights.reuse.w == 2.0) return count > 1 ? vec3(0,1,0) : vec3(1,0,0);
    if (Lights.reuse.w == 3.0) return vec3(float(filterCount) / 64.0);
    return estimate;
}
