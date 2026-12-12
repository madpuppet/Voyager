/* What engine/core/compress.vc calls: one whole block through zlib. */
#include "zlib/zlib.h"

/* zlib-compresses a block. Gives the bytes used, or dstSize if they didn't fit. */
int voyager_compress(const void* src, int size, void* dst, int dstSize)
{
    z_stream strm = { 0 };
    if (deflateInit(&strm, Z_DEFAULT_COMPRESSION) != Z_OK) return dstSize;
    strm.next_in = (Bytef*)src;
    strm.avail_in = (uInt)size;
    strm.next_out = (Bytef*)dst;
    strm.avail_out = (uInt)dstSize;
    int result = deflate(&strm, Z_FINISH);
    int used = result == Z_STREAM_END ? dstSize - (int)strm.avail_out : dstSize;
    deflateEnd(&strm);
    return used;
}

/* 1 if the block decompresses to exactly dstSize bytes, 0 if it's damaged or some other size. */
int voyager_decompress(const void* src, int size, void* dst, int dstSize)
{
    z_stream strm = { 0 };
    if (inflateInit(&strm) != Z_OK) return 0;
    strm.next_in = (Bytef*)src;
    strm.avail_in = (uInt)size;
    strm.next_out = (Bytef*)dst;
    strm.avail_out = (uInt)dstSize;
    int result = inflate(&strm, Z_FINISH);
    int good = result == Z_STREAM_END && strm.avail_out == 0;
    inflateEnd(&strm);
    return good;
}
