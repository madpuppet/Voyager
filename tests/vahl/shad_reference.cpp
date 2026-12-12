// Prints how Vahl's own Shad parses the files it's given, which tests\run\shad_vahl.vc has to match.
#include "serializer_prelude.h"
#include <fstream>
#include <iterator>
#define STR(...) std::format(__VA_ARGS__)
#include "shad_h.inc"
#include "shad_body.inc"

void Show(vector<ShadNode*>& nodes, int depth)
{
    for (auto node : nodes)
    {
        printf("%*s[%s] %d:", depth * 2, "", node->field.c_str(), node->indent);
        for (auto& value : node->values) printf(" [%s]", value.c_str());
        printf("\n");
        Show(node->children, depth + 1);
    }
}

int main(int argc, char** argv)
{
    for (int i = 1; i < argc; i++)
    {
        std::ifstream file(argv[i], std::ios::binary);
        string text((std::istreambuf_iterator<char>(file)), std::istreambuf_iterator<char>());
        Shad shad;
        shad.Parse(text.c_str(), (u32)text.size());
        Show(const_cast<vector<ShadNode*>&>(shad.GetRoots()), 0);
        Serializer_BinaryWriteGrow stream;
        shad.WriteStream(stream);
        u64 hash = 14695981039346656037ull;
        for (u32 b = 0; b < stream.DataSize(); b++) hash = (hash ^ stream.DataStart()[b]) * 1099511628211ull;
        printf("compiled %d %016llx\n", (int)stream.DataSize(), (unsigned long long)hash);
    }
    return 0;
}
