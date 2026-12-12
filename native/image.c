/* What engine/assets/image.vc calls: stb_image (public domain, its licence is at its end), for PNG, JPEG, TGA and BMP. */
#define STB_IMAGE_IMPLEMENTATION
#define STBI_NO_STDIO
#define STBI_NO_THREAD_LOCALS          /* they need the C runtime. They are only for settings we leave alone */
#define STBI_ONLY_PNG
#define STBI_ONLY_JPEG
#define STBI_ONLY_TGA
#define STBI_ONLY_BMP
#include "stb_image.h"

/* The pixels of a picture file, or 0 if it can't be read. channelBytes is 1 or 2. Free them with voyager_image_free. */
void* voyager_image_load(const void* data, int size, int* width, int* height, int* channels, int* channelBytes)
{
    *channelBytes = stbi_is_16_bit_from_memory(data, size) ? 2 : 1;
    if (*channelBytes == 2) return stbi_load_16_from_memory(data, size, width, height, channels, 0);
    return stbi_load_from_memory(data, size, width, height, channels, 0);
}

void voyager_image_free(void* pixels) { stbi_image_free(pixels); }
