// RGBA16F represents integers through 2048 exactly. Split a 12-bit light
// index over two channels, sharing the second with the capped sample count.
// Store log2(normalization), view Z and an 11-bit oct normal alongside RGB.
vec4 previousPixel(int id, ivec2 p)
{
    return texelFetch(sampler2D(globalTextures2d[id], globalSamplers[3]), p, 0);
}

bool previousPick(Surface s, out vec4 state, out vec4 history)
{
    if (Lights.history.w == 0 || Lights.reuse.z <= 1.0) return false;
    vec4 motion = surfacePixel(Lights.history.z);
    if (motion.w < 0.5 || motion.z <= 0.0) return false;
    vec2 p = gl_FragCoord.xy - motion.xy * vec2(Lights.counts.yz);
    if (any(lessThan(p, vec2(0))) || any(greaterThanEqual(p, vec2(Lights.counts.yz)))) return false;
    state = previousPixel(Lights.history.x, ivec2(p));
    if (state.y < 16.0 || abs(state.w - motion.z) > 0.02 * motion.z) return false;
    history = previousPixel(Lights.history.y, ivec2(p));
    ivec2 oct = ivec2(int(history.a) & 31, int(history.a) >> 5);
    return dot(s.normal, decodeNormal(vec2(oct) / vec2(31,63))) >= 0.85;
}

vec3 temporalPoints(Surface s, vec3 world, vec3 V, float depth)
{
    if (contributors == 0) return vec3(0);
    Pick pick = picks[0];
    float mass = pick.total;
    int count = 1;
    vec4 state, history;
    if (previousPick(s, state, history))
    {
        int id = int(state.x) + ((int(state.y) & 15) << 8);
        if (id < Lights.counts.x)
        {
            vec3 rgb = pointLight(id, s, world, V);
            float target = dot(abs(rgb), vec3(0.2126, 0.7152, 0.0722));
            float retargeted = target * exp2(state.z);
            // Discard stale proposals after large changes in relative importance.
            if (retargeted > 0.5 * mass && retargeted < 2.0 * mass)
            {
                int retained = min(int(state.y) >> 4, int(Lights.reuse.z) - 1);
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
    stateOut = vec4(pick.light & 255, (count << 4) | (pick.light >> 8), log2(W), viewZ);
    // Trace the winner every frame. Only the point term is filtered.
    float visible = pointVisibility(pick.light, world, s.normal);
    vec3 estimate = clamp(pick.rgb * (visible * W), vec3(0), vec3(64000));
    if (count > 1 && (Lights.counts.w & 8) == 0)
        estimate = mix(history.rgb, estimate, 1.0 / float(count));
    ivec2 oct = ivec2(round(encodeNormal(s.normal) * vec2(31,63)));
    historyOut = vec4(estimate, float(oct.x | (oct.y << 5)));
    if (Lights.reuse.w == 1.0) return vec3(float(count) / Lights.reuse.z);
    if (Lights.reuse.w == 2.0) return count > 1 ? vec3(0,1,0) : vec3(1,0,0);
    return estimate;
}
