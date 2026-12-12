// Prints what TrainDefense2's own Terrain.cpp makes, which tests\run\terrain_vahl.vc has to match bit for bit: heights, the
// squares drawn from each place, and the triangles. make_reference.ps1 takes those parts of the file, and changes the height
// of the plains in them to what TrainDefense2's shaders use (see README.md).
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <functional>
#include <memory>
#include <string>
#include <unordered_map>
#include <vector>

typedef uint32_t u32;
typedef int32_t i32;
typedef float f32;
using std::string;
using std::array;
using std::min;
using std::max;
template<typename T> using vector = std::vector<T>;
template<typename K, typename V> using hashtable = std::unordered_map<K, V>;
constexpr float PI = 3.14159265358979323846264338327950288f;
#define REFLECT
#include "VMath.h"
#include "vmath_body.inc"

struct Mutex {};
struct ScopedMutexLock { ScopedMutexLock(Mutex&) {} };
struct { bool Value() { return false; } } CLV_TerrainLock;
void Assert(bool, const char*) {}
void Error(const char*) {}
struct Vertex_p3f_t2f_c4b { vec3 pos; vec2 texCoord; u32 color; };
struct TextureRef {};
struct MaterialRef {};
struct BitmapFontRef {};
u32 Bits(f32 v) { u32 b; memcpy(&b, &v, 4); return b; }
u32 gHash;
void Add(u32 v) { gHash = (gHash ^ v) * 16777619u; }
struct StaticMeshRef
{
    void CreateFromData(const char*, vector<Vertex_p3f_t2f_c4b>& verts, vector<u32>& indices, const char*)
    {
        gHash = 2166136261u;
        for (auto& v : verts) { Add(Bits(v.pos.x)); Add(Bits(v.pos.y)); Add(Bits(v.pos.z)); Add(Bits(v.texCoord.x)); Add(Bits(v.texCoord.y)); Add(v.color); }
        printf("%d vertices %08x\n", (int)verts.size(), gHash);
        gHash = 2166136261u;
        for (u32 i : indices) Add(i);
        printf("%d indices %08x\n", (int)indices.size(), gHash);
    }
};
#define private public
#include "terrain_h.inc"
#include "terrain_body.inc"
Terrain::Terrain() { CreateMesh(); m_nodeTree.maxPos = vec3(WorldSize, 0, WorldSize); m_nodeTree.uniqueIdx = 0; }
Terrain::~Terrain() {}

int main()
{
    for (int z = -1; z <= 33; z++)
    {
        gHash = 2166136261u;
        for (int x = -5; x <= 165; x++) Add(Bits(TerrainHeight(vec2(x * 100.7f, z * 500.3f))));
        printf("heights %d %08x %08x\n", z, Bits(TerrainHeight(vec2(z * 480.1f, z * 500.3f))), gHash);
    }
    auto terrain = new Terrain;
    terrain->m_nodeTree.scale = 256;         // the game leaves it at 1, so the land vanishes when the camera is far outside it
    for (int i = 0; i < 16; i++) printf("part %d %d %d\n", i, terrain->m_terrainMeshIndiceStart[i], terrain->m_terrainMeshIndiceCount[i]);
    for (int i = 0; i < 400; i++)
    {
        vec2 at((i * 7919 % 17000) - 300.0f, (i * 5417 % 17000) - 300.0f);
        float above[8] = { 2, 17, 50, 130, 400, 1000, 3000, 20000 };
        vec3 pos(at.x, TerrainHeight(at) + above[i % 8], at.y);
        terrain->CalcTreeVis(pos);
        gHash = 2166136261u;
        for (auto n : terrain->m_flatNodes)
        {
            Add(n->uniqueIdx); Add(n->level); Add(n->stitchMask);
            Add(Bits(n->minPos.x)); Add(Bits(n->minPos.z)); Add(Bits(n->maxPos.x)); Add(Bits(n->maxPos.z)); Add(Bits(n->scale));
        }
        printf("squares %d: %d %08x\n", i, (int)terrain->m_flatNodes.size(), gHash);
    }
}
