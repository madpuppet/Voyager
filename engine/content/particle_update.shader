// Spawns, moves and lights every particle (render/particles.vc). A group is a block of particles, which one emitter has.
UBO_ParticleStep Material;
PARTICLES
THREADS 64 1 1

COMPUTE_SHADER_CODE ==============================

uint mixBits(uint v)                   // PCG: O'Neill's hash, in Jarzynski and Olano's form
{
    v = v * 747796405u + 2891336453u;
    v = ((v >> ((v >> 28u) + 4u)) ^ v) * 277803737u;
    return (v >> 22u) ^ v;
}
float unit(uint bits) { return float(bits >> 9) / 8388608.0; }                  // 0 up to but not 1

// A particle's own random numbers. They come from the one it keeps, so only that is stored.
float own(float seed, uint which) { return unit(mixBits(floatBitsToUint(seed) + which * 7919u)); }

uvec3 mixBits3(uvec3 v)
{
    v = v * 1664525u + 1013904223u;
    v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
    v ^= v >> 16u;
    v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
    return v;
}

// The curl of smooth noise: a flow that swirls, and never gathers particles together. The noise has three numbers at each
// corner of a grid, and what it changes by in each direction is worked out from the same eight corners. Its length is 1 on average.
vec3 curl(vec3 p)
{
    ivec3 cell = ivec3(floor(p));
    vec3 f = p - vec3(cell);
    vec3 w = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
    vec3 dw = 30.0 * f * f * (f * (f - 2.0) + 1.0);
    vec3 dx = vec3(0.0), dy = vec3(0.0), dz = vec3(0.0);
    for (int i = 0; i < 8; i++)
    {
        ivec3 c = ivec3(i & 1, (i >> 1) & 1, i >> 2);
        vec3 v = vec3(mixBits3(uvec3(cell + c)) >> 9u) / 4194304.0 - 1.0;
        vec3 side = vec3(c * 2 - 1);
        vec3 near = mix(1.0 - w, w, vec3(c));
        dx += v * side.x * dw.x * near.y * near.z;
        dy += v * side.y * dw.y * near.x * near.z;
        dz += v * side.z * dw.z * near.x * near.y;
    }
    return vec3(dy.z - dz.y, dz.x - dx.z, dx.y - dy.x) * 0.535;
}

vec3 inSphere(vec3 r)                  // evenly over the inside of a sphere of radius 1
{
    float y = r.x * 2.0 - 1.0;
    float turn = r.y * 6.2831853;
    float across = sqrt(max(1.0 - y * y, 0.0));
    return vec3(across * cos(turn), y, across * sin(turn)) * pow(r.z, 1.0 / 3.0);
}

vec3 inCone(vec3 axis, float least, vec2 r)                        // evenly over the directions within the cone
{
    float along = mix(least, 1.0, r.x);
    float turn = r.y * 6.2831853;
    float across = sqrt(max(1.0 - along * along, 0.0));
    vec3 side = normalize(cross(axis, abs(axis.y) < 0.9 ? vec3(0, 1, 0) : vec3(1, 0, 0)));
    return axis * along + (side * cos(turn) + cross(axis, side) * sin(turn)) * across;
}

// Light from all round, as smoke and dust scatter it. The falloff is what's usual for a point light with a range.
vec3 lightAt(int e, vec3 at)
{
    vec3 total = emitters[e].ambient.rgb;
    for (int i = 0; i < emitters[e].ids.w; i++)
    {
        vec4 light = emitters[e].lights[i * 2];
        float d = length(light.xyz - at);
        float window = clamp(1.0 - pow(d / light.w, 4.0), 0.0, 1.0);
        total += emitters[e].lights[i * 2 + 1].rgb * window * window / (d * d + 0.5) * 0.25;     // a quarter: the half towards it, at a slant
    }
    return total;
}

// What the camera sees at a pixel, in its space. Further than anything if that's nothing.
vec3 seenAt(ivec2 pixel, ivec2 size)
{
    float depth = texelFetch(sampler2D(globalTextures2d[particleScene.x], globalSamplers[3]), clamp(pixel, ivec2(0), size - 1), 0).r;
    float z = depth < 1.0 ? View.proj[3][2] / (depth * View.proj[2][3] - View.proj[2][2]) : 100000.0;
    vec2 at = (vec2(pixel) + 0.5) / vec2(size) * 2.0 - 1.0;
    return vec3((at - View.proj[2].xy) * z / vec2(View.proj[0][0], View.proj[1][1]), z);
}

// Off something that faces `normal`, and that it's `away` from.
void bounce(inout Particle p, vec3 normal, float away, float radius, vec2 hits, float slow, float dt)
{
    p.place.xyz += normal * (radius - away);
    float into = dot(p.motion.xyz, normal);
    if (into >= 0.0) return;
    vec3 along = p.motion.xyz - normal * into;
    float off = -into * hits.x;
    if (off < slow) { off = 0.0; along *= exp(-10.0 * hits.y * dt); }                             // it has stopped bouncing, and slides
    else along *= 1.0 - hits.y;
    p.motion.xyz = along + normal * off;
}

// Bounces off what the camera sees near it, taking that to be flat there. Where it's behind something, or out of the picture,
// nothing is known but the floor.
void collide(inout Particle p, float floorHeight, float radius, vec2 hits, float slow, float dt)
{
    vec3 at = (View.view * vec4(p.place.xyz, 1.0)).xyz;
    if (particleScene.x >= 0 && at.z > 0.05)
    {
        vec4 clip = View.proj * vec4(at, 1.0);
        vec2 on = clip.xy / clip.w;
        if (max(abs(on.x), abs(on.y)) < 1.0)
        {
            ivec2 size = textureSize(sampler2D(globalTextures2d[particleScene.x], globalSamplers[3]), 0);
            ivec2 pixel = ivec2((on * 0.5 + 0.5) * vec2(size));
            vec3 here = seenAt(pixel, size);
            vec3 left = here - seenAt(pixel - ivec2(1, 0), size), right = seenAt(pixel + ivec2(1, 0), size) - here;
            vec3 up = here - seenAt(pixel - ivec2(0, 1), size), down = seenAt(pixel + ivec2(0, 1), size) - here;
            vec3 normal = cross(abs(left.z) < abs(right.z) ? left : right, abs(up.z) < abs(down.z) ? up : down);      // not across an edge
            normal = normalize(dot(normal, here) > 0.0 ? -normal : normal);
            float away = dot(at - here, normal);
            float thick = radius + 0.1 + length(p.motion.xyz) * dt;                                // how far in can still be pushed out
            if (here.z < 99999.0 && away < radius && away > -thick)
            {
                bounce(p, transpose(mat3(View.view)) * normal, away, radius, hits, slow, dt);
                return;
            }
            if (at.z < here.z) return;
        }
    }
    float above = p.place.y - floorHeight;
    if (above < radius) bounce(p, vec3(0, 1, 0), above, radius, hits, slow, dt);
}

void main()
{
    int e = particleOwners[gl_WorkGroupID.x];
    if (e < 0) return;
    uint slot = gl_GlobalInvocationID.x;
    int layer = emitters[e].ids.x;
    ivec4 range = emitters[e].range;
    vec4 times = emitters[e].times;
    int local = int(slot) - range.x;
    Particle p = particles[slot];
    float dt = times.x;

    int nth = (local - range.z + range.y) % range.y;               // how many spawn before it
    if (nth < range.w)
    {
        uint seed = mixBits(uint(emitters[e].ids.y) + uint(nth) * 2654435769u);
        vec3 r = vec3(unit(mixBits(seed + 1u)), unit(mixBits(seed + 2u)), unit(mixBits(seed + 3u)));
        vec4 r2 = vec4(unit(mixBits(seed + 4u)), unit(mixBits(seed + 5u)), unit(mixBits(seed + 6u)), unit(mixBits(seed + 7u)));
        int after = nth - int(times.w);                            // the first times.w are all at the start of the frame
        dt = after < 0 ? times.x : clamp(times.y - float(after) * times.z, 0.0, times.x);
        float along = times.x > 0.0 ? 1.0 - dt / times.x : 1.0;    // so a fast emitter leaves a trail and not clumps
        mat4 place = emitters[e].last * (1.0 - along) + emitters[e].place * along;
        vec3 offset = layers[layer].source.w > 0.5 ? r * 2.0 - 1.0 : inSphere(r);
        vec4 source = layers[layer].source;
        vec3 axis = layers[layer].cone.xyz;
        bool faces = dot(axis, axis) < 0.5;                        // it goes the way the surface does
        if (faces) axis = vec3(0, 1, 0);
        p.tint = vec4(1.0);
        if (source.w > 2.5)
        {
            offset = inSphere(r) * source.x;
            ivec4 surface = emitters[e].surface;
            if (surface.y > 0)
            {
                SurfacePoint on = surfaces[surface.x + int(mixBits(seed + 8u) % uint(surface.y))];
                offset += on.place.xyz;
                if (faces) axis = on.normal.xyz;
                if (layers[layer].hits.w > 0.5) p.tint.rgb = textureLod(sampler2D(globalTextures2d[nonuniformEXT(int(on.picture.z))], globalSamplers[2]), on.picture.xy, 0.0).rgb;
            }
        }
        else if (source.w > 1.5) offset = emitters[e].base.xyz + offset * vec3(max(emitters[e].scale.y + source.x, 0.0), source.y, max(emitters[e].scale.z + source.z, 0.0));
        else offset *= source.xyz;
        p.place = vec4((place * vec4(offset, 1.0)).xyz, 0.0);
        vec3 way = mat3(place) * inCone(axis, layers[layer].cone.w, r2.xy);      // its length is the place's scale
        if (layers[layer].more.y > 0.5) way = inCone(axis, layers[layer].cone.w, r2.xy) * emitters[e].scale.x;
        p.motion.xyz = way * mix(layers[layer].spinSpeed.z, layers[layer].spinSpeed.w, r2.z);
        p.shape.w = unit(mixBits(seed));
        p.motion.w = mix(layers[layer].lifeTurn.x, layers[layer].lifeTurn.y, r2.w);
    }
    else if (emitters[e].ids.z != 0) p.motion.w = 0.0;

    p.place.w += dt;
    if (p.motion.w <= 0.0 || p.place.w >= p.motion.w)
    {
        p.motion.w = 0.0;
        particles[slot] = p;
        particleOrder[slot] = uvec2(0u, slot);
        return;
    }

    float seed = p.shape.w;
    float life = p.place.w / p.motion.w;
    float key = life * 31.0;
    int k = min(int(key), 30);
    float between = key - float(k);
    float grow = mix(layers[layer].sizes[k >> 2][k & 3], layers[layer].sizes[(k + 1) >> 2][(k + 1) & 3], between);
    p.shape.x = mix(layers[layer].size.x, layers[layer].size.y, own(seed, 1u)) * grow * emitters[e].scale.x;

    vec3 push = layers[layer].force.xyz;
    vec4 noise = layers[layer].noise;
    if (noise.x > 0.0) push += curl(p.place.xyz * noise.y) * noise.x;
    p.motion.xyz += push * dt;
    p.motion.xyz *= exp(-layers[layer].force.w * dt);
    p.place.xyz += p.motion.xyz * dt;
    vec4 hits = layers[layer].hits;
    if (hits.z > 0.5) collide(p, emitters[e].base.w, p.shape.x * 0.5, hits.xy, max(0.1, 2.0 * length(push) * dt), dt);

    p.shape.y = mix(layers[layer].lifeTurn.z, layers[layer].lifeTurn.w, own(seed, 2u)) +
        mix(layers[layer].spinSpeed.x, layers[layer].spinSpeed.y, own(seed, 3u)) * p.place.w;
    float frames = layers[layer].flipbook.x * layers[layer].flipbook.y;
    p.shape.z = layers[layer].flipbook.z > 0.5 ? floor(own(seed, 4u) * frames) : life * (frames - 1.0);
    p.color = mix(layers[layer].colors[k], layers[layer].colors[k + 1], between);
    p.color.rgb *= layers[layer].flipbook.w * p.tint.rgb;
    if (noise.z > 0.5) p.color.rgb *= lightAt(e, p.place.xyz);

    particles[slot] = p;
    float away = (View.view * vec4(p.place.xyz, 1.0)).z;
    particleOrder[slot] = uvec2(floatBitsToUint(max(away, 0.0) + 1.0), slot);
}
