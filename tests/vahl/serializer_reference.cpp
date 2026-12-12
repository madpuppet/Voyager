// Prints the bytes Vahl's own Serializer and MemBlock make, which tests\run\serializer_vahl.vc has to match.
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <functional>
#include <string>
#include <vector>
#include "zlib.h"
typedef uint64_t u64; typedef uint32_t u32; typedef uint16_t u16; typedef uint8_t u8;
typedef int64_t i64; typedef int32_t i32; typedef int16_t i16; typedef int8_t i8;
typedef float f32; typedef double f64;
using std::string;
template<typename T> using vector = std::vector<T>;
constexpr float PI = 3.14159265358979323846264338327950288f;
#define REFLECT
#define Assert(test, text) do { if (!(test)) { printf("ASSERT %s\n", string(text).c_str()); exit(1); } } while (0)
#define Error(text) printf("ERROR %s\n", string(text).c_str())
#define LOG(type, text)
#include "VMath.h"
#include "MemBlock.h"
template<typename T> T Min(T a, T b) { return a < b ? a : b; }
template<typename T> T Max(T a, T b) { return a > b ? a : b; }
struct FileHandle { u64 size; };
struct FileManager                                // only the stream classes use it, and nothing uses them
{
    static FileManager& Instance() { static FileManager fm; return fm; }
    FileHandle* OpenFile(const string&, bool) { return nullptr; }
    bool Read(FileHandle*, void*, u64) { return false; }
    bool Write(FileHandle*, const void*, u64) { return false; }
    void CloseFile(FileHandle**) {}
};
#include "serializer_h.inc"
#include "memblock_body.inc"
#include "serializer_body.inc"

void Hex(const char* name, const u8* mem, size_t size)
{
    printf("%s %d:", name, (int)size);
    for (size_t i = 0; i < size; i++) printf("%s%02x", i % 4 == 0 ? " " : "", mem[i]);
    printf("\n");
}

void Squash(const char* name, int size, int kind)
{
    MemBlock data(size), packed, back;
    u32 seed = 12345;
    for (int i = 0; i < size; i++)
    {
        seed = seed * 1103515245 + 12345;
        data.Mem()[i] = kind == 0 ? (u8)(i % 7) : kind == 1 ? (u8)(seed >> 16) : (u8)((seed >> 16) % 5 + i / 100);
    }
    data.CompressTo(packed);
    u64 hash = 14695981039346656037ull;
    for (size_t i = 0; i < packed.Size(); i++) hash = (hash ^ packed.Mem()[i]) * 1099511628211ull;
    printf("%s %d -> %d %016llx\n", name, size, (int)packed.Size(), (unsigned long long)hash);
    if (packed.Size() <= 64) Hex("bytes", packed.Mem(), packed.Size());
}

int main()
{
    Serializer_BinaryWriteGrow s;
    s.WriteU8(200); s.WriteU16(0x1234); s.WriteU32(0xdeadbeef); s.WriteU64(0x0123456789abcdefull);
    s.WriteI8(-2); s.WriteI16(-300); s.WriteI32(-70000); s.WriteI64(-5000000000ll);
    s.WriteF32(1.5f); s.WriteF32(-0.1f); s.WriteF64(3.141592653589793); s.WriteBool(true); s.WriteBool(false);
    s.WriteString("hello"); s.WriteString(""); s.WriteStringChars("raw");
    Hex("values", s.DataStart(), s.DataSize());

    Serializer_BinaryWriteGrow v;
    v.WriteVec2({ 1, 2 }); v.WriteVec3({ 3, 4, 5 }); v.WriteVec4({ 6, 7, 8, 9 }); v.WriteColor({ 0.25f, 0.5f, 0.75f, 1 });
    v.WriteRect({ 1, 2, 30, 40 }); v.WriteIVec2({ -1, 2 }); v.WriteIVec3({ 3, -4, 5 }); v.WriteIVec4({ 6, 7, -8, 9 });
    Hex("vectors", v.DataStart(), v.DataSize());

    Serializer_BinaryWriteGrow b;
    u8 bytes[] = { 9, 8, 7 };
    b.WriteMemory(MemBlock(bytes, 3, true));
    b.StartBlock(); b.WriteU16(1); b.StartBlock(); b.WriteString("in"); b.EndBlock(); b.WriteU8(2); b.EndBlock();
    b.WriteBlockBool(7, true); b.WriteBlockI32(8, -9);
    Hex("blocks", b.DataStart(), b.DataSize());

    // a struct as hand written code saves it: BitmapFontAssetData's info and characters
    Serializer_BinaryWriteGrow f;
    f << (i32)2 << ivec2{ 512, 256 } << (i32)32 << (i32)40 << true;
    f.WriteU32(2);
    for (u32 c = 65; c < 67; c++) f << c << vec3{ 1.0f * c, 2, 3 } << (f32)0.5f << string("glyph") << (u16)c;
    Hex("struct", f.DataStart(), f.DataSize());

    int sizes[] = { 1, 3, 4, 5, 12, 64, 1000, 70000, 600000 };
    for (int size : sizes) { Squash("pattern", size, 0); Squash("noise", size, 1); Squash("mixed", size, 2); }
    MemBlock none, packed;
    none.CompressTo(packed);
    printf("empty -> %d\n", (int)packed.Size());
    return 0;
}
