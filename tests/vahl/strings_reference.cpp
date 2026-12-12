// Prints Vahl's own string results, which tests\run\strings_vahl.vc has to match. Each step has the same step there.
#include <cstdint>
#include <cstdio>
#include <string>
#include <vector>
#include <algorithm>
#include <cstring>
#include <random>
#include <sstream>
typedef uint64_t u64;
typedef uint32_t u32;
typedef int32_t i32;
typedef uint16_t u16;
typedef uint8_t u8;
typedef float f32;
using std::string;
template<typename T> using vector = std::vector<T>;
using stringlist = std::vector<string>;
#define PLATFORM_Windows
#include "StringUtils.h"
#include "stringutils_body.inc"

void List(const char* name, const stringlist& list)
{
    printf("%s %d:", name, (int)list.size());
    for (auto& s : list) printf(" [%s]", s.c_str());
    printf("\n");
}

int main()
{
    const char* words[] = { "", "a", "Hello World", "hello world", "UPPER_lower.123", "caf\xc3\xa9", "data:ui/Main.Font", "x=1", "  padded\t\r\n",
        "a,b,,c", "a, b ,c,", ",", "one two  three", "if(x>=10) y+=2;", "\tTab_1 -- 2.5f\r\n", "1", "true", "TRUE", "-12.5e2xyz", " 42abc", "ff", "1A2b", "DEADBEEF01", "12G4" };
    for (const char* w : words)
    {
        string s = w;
        printf("hash %016llx\n", (unsigned long long)StringHash64(s));
        printf("equal %d %d\n", StringEqual(s, "HELLO WORLD"), StringEqual(s, "true"));
        printf("any %d\n", StringContainsAny(s, "x:="));
        printf("replace [%s]\n", StringReplace(s, 'a', '/').c_str());
        printf("trim [%s]\n", StringTrim(s).c_str());
        printf("lower [%s]\n", StringToLowerCase(s).c_str());
        List("split", StringSplit(s, ','));
        List("tokens", StringSplitIntoTokens(s));
        string left = "?", right = "?";
        bool found = StringSplit(s, left, right, ' ');
        printf("split at %d [%s] [%s]\n", found, left.c_str(), right.c_str());
        printf("numbers %d %08x %d\n", StringToBool(s), [](f32 v) { u32 b; memcpy(&b, &v, 4); return b; }(StringToF32(s)), StringToI32(s));
        printf("hex %08x %016llx\n", StringToHex(s), (unsigned long long)StringToHex64(s));
        printf("find %d\n", StringFindInList(s, { "zero", "TRUE", "Ff", "a" }));
    }
    const char* paths[] = { "", "file", "file.txt", ".hidden", "data:file.txt", "data:ui/fonts/main.font", "data:/root.x", "a/b/c", "a\\b\\c.d.e", "dir.old/name", "fs:",
        "local:a/", "a/b:c" + 2, "x:y:z.w" };
    for (const char* p : paths)
    {
        string fs, dir, name, ext;
        StringSplitIntoFileParts(p, &fs, &dir, &name, &ext);
        printf("parts [%s] [%s] [%s] [%s]\n", fs.c_str(), dir.c_str(), name.c_str(), ext.c_str());
        StringSplitIntoFSAndPath(p, fs, name);
        printf("fs [%s] [%s]\n", fs.c_str(), name.c_str());
    }
    const char* texts[] = { "abc", "caf\xc3\xa9", "\xe2\x82\xac" "5", "\xf0\x9f\x9a\x82!", "" };
    for (const char* t : texts)
    {
        printf("unicode");
        for (u32 c : StringToUnicode(t)) printf(" %x", c);
        printf("\n");
    }
    printf("bytes %x %x %x\n", StringGetHexByteAt("A07F", 0), StringGetHexByteAt("A07F", 2), StringGetHexNibbleAt("A07F", 3));
    return 0;
}
