// Prints Vahl's own maths results, which tests\run\maths_vahl.vc has to match bit for bit. Built by make_reference.ps1,
// which puts Vahl's source folder on the include path and its random number functions in vahl_random.inc.
// Each step here has the same step, in the same order, in maths_vahl.vc.
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <functional>
#include <memory>
#include <string>
#include <vector>

// What VMath and MathUtils need from Vahl.h and the headers MathUtils.cpp includes.
typedef uint32_t u32;
typedef int32_t i32;
typedef float f32;
using std::string;
template<typename T> using vector = std::vector<T>;
constexpr float PI = 3.14159265358979323846264338327950288f;
#define REFLECT
float Random(u32& seed, float low, float high);      // MinMax, which nothing uses, needs a name to look up
#include "VMath.h"
#include "MathUtils.h"
struct ShadNode
{
    std::vector<ShadNode*> children;
    bool IsName(const char*) { return false; }
    string GetString(int) { return ""; }
    f32 GetF32(int) { return 0; }
};
class Serializer
{
public:
    int ReadI32() { return 0; }
    u32 ReadU32() { return 0; }
    f32 ReadF32() { return 0; }
    void WriteI32(int) {}
    void WriteU32(u32) {}
    void WriteF32(f32) {}
};
bool EnvelopeEvalFunction_StringToEnum(const string&, EnvelopeEvalFunction&) { return false; }
bool EnvelopeWeightFunction_StringToEnum(const string&, EnvelopeWeightFunction&) { return false; }
#include "vmath_body.inc"
#include "mathutils_body.inc"
#include "vahl_random.inc"

u32 seed = 12345;
f32 R() { return RandomF32(seed, -10.0f, 10.0f); }
vec2 R2() { f32 x = R(); f32 y = R(); return { x, y }; }
vec3 R3() { f32 x = R(); f32 y = R(); f32 z = R(); return { x, y, z }; }
vec4 R4() { f32 x = R(); f32 y = R(); f32 z = R(); f32 w = R(); return { x, y, z, w }; }
mat4x4 RM() { mat4x4 m; for (int i = 0; i < 4; i++) m[i] = R4(); return m; }

u32 Bits(f32 v) { u32 b; memcpy(&b, &v, 4); return b; }
void P(const char* name, f32 v) { printf("%s %08x\n", name, Bits(v)); }
void P(const char* name, vec2 v) { printf("%s %08x %08x\n", name, Bits(v.x), Bits(v.y)); }
void P(const char* name, vec3 v) { printf("%s %08x %08x %08x\n", name, Bits(v.x), Bits(v.y), Bits(v.z)); }
void P(const char* name, vec4 v) { printf("%s %08x %08x %08x %08x\n", name, Bits(v.x), Bits(v.y), Bits(v.z), Bits(v.w)); }
void P(const char* name, mat4x4 m) { for (int i = 0; i < 4; i++) P(name, m[i]); }
void PB(const char* name, bool v) { printf("%s %s\n", name, v ? "true" : "false"); }

int main()
{
    for (int i = 0; i < 4; i++)
    {
        vec2 a = R2(); vec2 b = R2(); vec2 c = R2(); f32 n = R();
        P("vec2 + - * /", a + b); P("vec2", a - b); P("vec2", a * b); P("vec2", a / b);
        P("vec2 + - * / f32", a + n); P("vec2", a - n); P("vec2", a * n); P("vec2", a / n);
        P("vec2 dot", dot(a, b)); P("vec2 length", length(a)); P("vec2 normalize", normalize(a));
        P("vec2 lerp", lerp(a, b, n)); P("vec2 lerp each", lerp(a, b, c)); P("vec2 min", min(a, b)); P("vec2 max", max(a, b));
    }
    for (int i = 0; i < 4; i++)
    {
        vec3 a = R3(); vec3 b = R3(); vec3 c = R3(); f32 n = R();
        P("vec3 + - * /", a + b); P("vec3", a - b); P("vec3", a * b); P("vec3", a / b);
        P("vec3 + - * / f32", a + n); P("vec3", a - n); P("vec3", a * n); P("vec3", a / n);
        P("vec3 dot", dot(a, b)); P("vec3 cross", cross(a, b)); P("vec3 length", length(a)); P("vec3 normalize", normalize(a));
        P("vec3 lerp", lerp(a, b, n)); P("vec3 lerp each", lerp(a, b, c)); P("vec3 min", min(a, b)); P("vec3 max", max(a, b));
        P("vec3 []", a[2]);
    }
    for (int i = 0; i < 4; i++)
    {
        vec4 a = R4(); vec4 b = R4(); vec4 c = R4(); f32 n = R();
        P("vec4 + - * /", a + b); P("vec4", a - b); P("vec4", a * b); P("vec4", a / b);
        P("vec4 + - * / f32", a + n); P("vec4", a - n); P("vec4", a * n); P("vec4", a / n);
        P("vec4 lerp", lerp(a, b, n)); P("vec4 lerp each", lerp(a, b, c)); P("vec4 min", min(a, b)); P("vec4 max", max(a, b));
        P("vec4 []", a[3]);
    }
    for (int i = 0; i < 8; i++)
    {
        mat4x4 a = RM(); mat4x4 b = RM(); vec4 v = R4();
        P("mat * mat", a * b); P("vec4 * mat", v * a); P("inverse", inverse(a)); P("mat [][]", a[1][2]);
        vec3 axis = R3(); vec3 angles = R3(); vec3 pos = R3();
        P("mat_rotate", mat_rotate(axis, angles.x)); P("mat_euler", mat_euler(angles.x, angles.y, angles.z));
        P("mat_translate", mat_translate(pos)); P("mat_scale", mat_scale(pos));
        vec2 pivot = R2(); vec2 scale = R2(); vec2 move = R2();
        P("mat_transform", mat_transform(pivot, scale, angles.x, move));
        f32 fov = RandomF32(seed, 0.2f, 2.5f); f32 aspect = RandomF32(seed, 0.5f, 2.0f); f32 farPlane = RandomF32(seed, 10.0f, 1000.0f);
        P("mat_perspective", mat_perspective(fov, aspect, 0.5f, farPlane));
        P("OrthoProj", OrthoProj({ pos.x, pos.y, 20.0f, 10.0f }, 0.25f, farPlane));
        vec3 eye = R3(); vec3 target = R3(); vec3 up = R3();
        mat4x4 look = LookAt(eye, target, up);
        look[2][1] = normalize(target - eye).y;       // Vahl's LookAt has x.y here by mistake
        P("LookAt", look);
        P("view", inverse(look));
    }
    for (int i = 0; i < 40; i++)
    {
        vec4 r = R4(); vec4 o = R4(); vec2 p = R2();
        rect a = { r.x, r.y, fabsf(r.z), fabsf(r.w) }; rect b = { o.x, o.y, fabsf(o.z), fabsf(o.w) };
        PB("rect contains", a.contains(p)); PB("rect overlaps", a.overlaps(b));
        P("rect x2 y2", vec2{ a.x2(), a.y2() }); P("rect centre", a.centrePos()); P("rect max", a.maxPos());
        vec2 corner = rectFromMinMax(a.minPos(), b.maxPos()).size(); P("rectFromMinMax", corner);
        vec3 at = R3(); vec3 size = R3(); vec3 q = R3();
        volume v = { at, max(size, vec3{ 0, 0, 0 }) };
        PB("volume contains", v.contains(q));
    }
    for (int i = 0; i < 20; i++)
    {
        f32 a = R(); f32 b = R(); f32 c = R(); f32 t = RandomF32(seed, 0.0f, 1.0f);
        P("Abs", Abs(a)); P("Clamp", Clamp(a, -2.0f, 3.0f)); P("DegToRad", DegToRad(a)); P("RadToDeg", RadToDeg(a));
        P("Interp", Interp(a, b, t)); P("Lerp", Lerp(a, b, t)); P("InvLerp", InvLerp(a, b, c));
        printf("Lerp int %d\n", Lerp(-50, 70, c)); P("InvLerp int", InvLerp(-5, 7, (int)c));
        P("NormaliseRange", NormaliseRange(c, -4.0f, 5.0f)); P("RemapRange", RemapRange(c, -4.0f, 5.0f, a, b));
        P("SmoothDS", SmoothDS(a, b, c, t)); P("InterpRadian", InterpRadian(a / 4.0f, b / 4.0f, t));
        P("NormaliseRadian", NormaliseRadian(a * 25.0f)); P("GetRadianDelta", GetRadianDelta(a, b / 2.0f));
        P("MoveToRadian", MoveToRadian(a / 4.0f, b / 4.0f, t)); P("SmoothToRadian", SmoothToRadian(a / 4.0f, b / 4.0f, t, 0.5f));
        int shift = 9; int power = 1 << i;
        PB("PowerOfTwo", PowerOfTwo(i)); PB("GetShiftEquivalent", GetShiftEquivalent(power, shift)); printf("shift %d\n", shift);
        u32 u = RandomU32(seed, 10, 5000);
        printf("random %u %d\n", u, RandomI32(seed, 0, 99));
    }
    for (int eval = 0; eval < 3; eval++)
    {
        for (int weight = 0; weight < 5; weight++)
        {
            Envelope e;
            P("Envelope empty", e.Evaluate(1.0f));
            vec4 a = R4(); vec4 b = R4();
            e.Add((EnvelopeEvalFunction)eval, (EnvelopeWeightFunction)weight, 1.0f, 2.0f, a.x, a.y, a.z, a.w);
            e.Add((EnvelopeEvalFunction)eval, (EnvelopeWeightFunction)weight, 2.5f, 4.0f, b.x, b.y, b.z, b.w);
            for (int t = 0; t <= 18; t++) P("Envelope", e.Evaluate((f32)t * 0.25f));
        }
    }
    return 0;
}
