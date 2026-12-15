/* libogg 1.3.6 (BSD, xiph/ogg/COPYING), built as one file so that both of Voyager's builds need only native\*.c. */
#include <string.h>

/* memchr is in vcruntime, which VIZC programs don't link (only kernel32 and the UCRT). */
static void* voyager_memchr(const void* from, int value, size_t size)
{
    const unsigned char* at = (const unsigned char*)from;
    for (size_t i = 0; i < size; i++) if (at[i] == (unsigned char)value) return (void*)(at + i);
    return 0;
}
#define memchr voyager_memchr

#include "xiph/ogg/bitwise.c"
#include "xiph/ogg/framing.c"
