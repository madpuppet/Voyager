// Matches LightUniforms and DeferredPoint in render/. One bit per point, plus
// a summary bit per nonempty word so empty groups of 32 lights are skipped.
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
    ivec4 rays; // point mode, budget, frame seed, directional shadow toggle
    ivec4 history; // previous state, previous RGB + W, motion, filter cap (0 invalid)
    vec4 reuse;    // projection A/B, history limit, debug mode
} Lights;

layout(std430, set=2, binding=0) readonly buffer PointBuffer { DeferredPoint points[]; };
#ifdef COMPUTE
layout(std430, set=2, binding=1) writeonly buffer TileBuffer { uint words[]; };
#else
layout(std430, set=2, binding=1) readonly buffer TileBuffer { uint words[]; };
#endif

int maskWords() { return (Lights.counts.x + 31) / 32; }
int summaryWords() { return (maskWords() + 31) / 32; }
int tileStart(ivec2 tile)
{
    int across = (Lights.counts.y + 15) / 16;
    return (tile.y * across + tile.x) * (summaryWords() + maskWords());
}
