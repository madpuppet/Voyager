// Vahl's own Serializer, MemBlock and StringUtils, with what they need from Vahl.h. For the reference programs here.
#include <algorithm>
#include <random>
#include <sstream>
#include <format>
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
using stringlist = vector<string>;
#define PLATFORM_Windows
#include "StringUtils.h"
#include "serializer_h.inc"
#include "memblock_body.inc"
#include "serializer_body.inc"
#include "stringutils_body.inc"
