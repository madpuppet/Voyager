// Particles as flat pictures that face the camera (render/particles.vc). A material blends with `alpha`, or `additive` for what only glows,
// and has `zread: true` and `zwrite: false`.
// Material.tex.x is the picture, or a flipbook of them if the effect says so. Material.settings: x is 1 if the picture has no
// alpha and its brightness is how solid it is, and y is how much of the picture's own colour shows (0 for just the shape).
UBO_Particle Material;
PARTICLES

VS_TO_FS vec4 fragColor
VS_TO_FS vec2 fragUV
VS_TO_FS vec4 fragInfo
VS_TO_FS ivec2 fragFrames

FS_OUT vec4 outColor

VERTEX_SHADER_CODE ===============================

const vec2 corners[6] = vec2[6](vec2(-1, -1), vec2(-1, 1), vec2(1, 1), vec2(-1, -1), vec2(1, 1), vec2(1, -1));

void main()
{
    uint slot = uint(gl_InstanceIndex);
    int e = particleOwners[slot / 64u];
    int layer = emitters[e].ids.x;
    if (layers[layer].noise.w > 0.5) slot = particleOrder[slot].y;
    Particle p = particles[slot];
    fragColor = vec4(0.0);
    fragUV = vec2(0.0);
    fragInfo = vec4(0.0);
    fragFrames = ivec2(1);
    gl_Position = vec4(2.0, 2.0, 2.0, 1.0);                        // a dead one is all in one place, out of sight
    if (p.motion.w <= 0.0) return;

    vec2 corner = corners[gl_VertexIndex];
    vec3 at = (View.view * vec4(p.place.xyz, 1.0)).xyz;
    vec2 right = vec2(cos(p.shape.y), sin(p.shape.y));
    vec2 size = vec2(p.shape.x * 0.5);
    float streak = layers[layer].size.z;
    vec2 going = (mat3(View.view) * p.motion.xyz).xy;
    if (streak > 0.0 && dot(going, going) > 0.000001)              // along the way it's going
    {
        right = normalize(going);
        size.x += length(going) * streak * 0.5;
    }
    at.xy += right * corner.x * size.x + vec2(-right.y, right.x) * corner.y * size.y;
    gl_Position = View.proj * vec4(at, 1.0);
    fragColor = p.color;
    fragUV = corner * vec2(0.5, -0.5) + 0.5;
    fragInfo = vec4(p.shape.z, at.z, layers[layer].size.w, p.shape.w);
    fragFrames = ivec2(layers[layer].flipbook.xy);
}

FRAGMENT_SHADER_CODE =============================

vec4 page(int frame)
{
    vec2 cell = vec2(frame % fragFrames.x, frame / fragFrames.x);
    vec2 uv = (cell + clamp(fragUV, 0.002, 0.998)) / vec2(fragFrames);
    return textureGrad(sampler2D(globalTextures2d[nonuniformEXT(Material.tex.x)], globalSamplers[2]), uv,
        dFdx(fragUV) / vec2(fragFrames), dFdy(fragUV) / vec2(fragFrames));
}

void main()
{
    int last = fragFrames.x * fragFrames.y - 1;
    int frame = clamp(int(fragInfo.x), 0, last);
    vec4 picture = mix(page(frame), page(min(frame + 1, last)), fract(fragInfo.x));                // blends one frame into the next
    if (Material.settings.x > 0.5) picture.a = max(picture.r, max(picture.g, picture.b));
    vec3 color = mix(vec3(1.0), picture.rgb, Material.settings.y) * fragColor.rgb;
    float alpha = clamp(picture.a * fragColor.a, 0.0, 1.0);

    float z = fragInfo.y;
    if (fragInfo.z > 0.0)
    {
        alpha *= clamp((z - 0.05) / 0.25, 0.0, 1.0);               // and into the camera
        if (particleScene.x >= 0)
        {
            // what's behind it, as far as the camera sees
            float depth = texelFetch(sampler2D(globalTextures2d[particleScene.x], globalSamplers[3]), ivec2(gl_FragCoord.xy), 0).r;
            float behind = View.proj[3][2] / (depth * View.proj[2][3] - View.proj[2][2]);
            if (depth < 1.0) alpha *= clamp((behind - z) / fragInfo.z, 0.0, 1.0);
        }
    }
    outColor = vec4(color * alpha, alpha);
}
