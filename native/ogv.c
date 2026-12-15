/* What engine/media/theora.vc calls: Ogg files (.ogv) with Theora video and Vorbis sound, decoded with libogg, libtheora and
   libvorbis (xiph_*.c). The caller reads the file and feeds it in; nothing here touches files or threads.

       VoyagerOgv* ogv = voyager_ogv_new();
       ... voyager_ogv_feed(ogv, bytes, n) until voyager_ogv_headers(ogv) is 1 (0: it needs more, -1: it isn't a movie)
       voyager_ogv_info(ogv, ...);
       ... voyager_ogv_video(ogv, y, cb, cr, &time) and voyager_ogv_audio(ogv, samples, most): 0 when they need more fed in
       voyager_ogv_free(ogv);

   Pages for the stream that isn't being asked for wait in that stream, so the two can be read at their own pace. */
#include <stdlib.h>
#include <string.h>
#include "xiph/theora/theora/theoradec.h"
#include "xiph/vorbis/vorbis/codec.h"

typedef struct VoyagerOgv
{
    ogg_sync_state sync;
    int headersDone;                   /* 0 while reading the first pages, 1 while reading the rest of the headers, 2 after */

    int hasVideo;
    ogg_stream_state video;
    th_info videoInfo;
    th_comment videoComment;
    th_setup_info* setup;
    th_dec_ctx* decoder;
    int videoHeaders;                  /* 3 once they're all read */

    int hasAudio;
    ogg_stream_state audio;
    vorbis_info audioInfo;
    vorbis_comment audioComment;
    vorbis_dsp_state dsp;
    vorbis_block block;
    int audioHeaders;
    int audioStarted;                  /* dsp and block are made */
} VoyagerOgv;

VoyagerOgv* voyager_ogv_new(void)
{
    VoyagerOgv* v = (VoyagerOgv*)calloc(1, sizeof(VoyagerOgv));
    if (!v) return 0;
    ogg_sync_init(&v->sync);
    th_info_init(&v->videoInfo);
    th_comment_init(&v->videoComment);
    vorbis_info_init(&v->audioInfo);
    vorbis_comment_init(&v->audioComment);
    return v;
}

void voyager_ogv_free(VoyagerOgv* v)
{
    if (!v) return;
    if (v->decoder) th_decode_free(v->decoder);
    if (v->setup) th_setup_free(v->setup);
    if (v->hasVideo) ogg_stream_clear(&v->video);
    th_comment_clear(&v->videoComment);
    th_info_clear(&v->videoInfo);
    if (v->audioStarted)
    {
        vorbis_block_clear(&v->block);
        vorbis_dsp_clear(&v->dsp);
    }
    if (v->hasAudio) ogg_stream_clear(&v->audio);
    vorbis_comment_clear(&v->audioComment);
    vorbis_info_clear(&v->audioInfo);
    ogg_sync_clear(&v->sync);
    free(v);
}

/* More of the file, in order. 0 if there's no memory for it. */
int voyager_ogv_feed(VoyagerOgv* v, const void* data, int size)
{
    char* to = ogg_sync_buffer(&v->sync, size);
    if (!to) return 0;
    memcpy(to, data, (size_t)size);
    ogg_sync_wrote(&v->sync, size);
    return 1;
}

/* A first page of a stream: is it Theora, Vorbis or something to leave alone? */
static void first_page(VoyagerOgv* v, ogg_page* page)
{
    ogg_stream_state stream;
    ogg_packet packet;
    ogg_stream_init(&stream, ogg_page_serialno(page));
    ogg_stream_pagein(&stream, page);
    if (ogg_stream_packetout(&stream, &packet) == 1)
    {
        if (!v->hasVideo && th_decode_headerin(&v->videoInfo, &v->videoComment, &v->setup, &packet) > 0)
        {
            v->video = stream;
            v->hasVideo = 1;
            v->videoHeaders = 1;
            return;
        }
        if (!v->hasAudio && vorbis_synthesis_headerin(&v->audioInfo, &v->audioComment, &packet) == 0)
        {
            v->audio = stream;
            v->hasAudio = 1;
            v->audioHeaders = 1;
            return;
        }
    }
    ogg_stream_clear(&stream);
}

/* Takes the next page out of what's been fed in, and gives it to its stream. 0 if a whole page hasn't been fed in yet. */
static int next_page(VoyagerOgv* v)
{
    ogg_page page;
    for (;;)
    {
        int got = ogg_sync_pageout(&v->sync, &page);
        if (got == 0) return 0;
        if (got < 0) continue;                                   /* skipped some bytes to find the next page */
        if (v->headersDone == 0)
        {
            if (ogg_page_bos(&page)) { first_page(v, &page); return 1; }
            v->headersDone = 1;                                  /* the streams have all started */
        }
        if (v->hasVideo && ogg_page_serialno(&page) == v->video.serialno) ogg_stream_pagein(&v->video, &page);
        else if (v->hasAudio && ogg_page_serialno(&page) == v->audio.serialno) ogg_stream_pagein(&v->audio, &page);
        return 1;
    }
}

/* 1 once the headers have been read, 0 if it needs more fed in, -1 if it isn't a Theora or Vorbis file or is damaged. */
int voyager_ogv_headers(VoyagerOgv* v)
{
    ogg_packet packet;
    while (v->headersDone < 2)
    {
        int more = 0;
        if (v->headersDone == 1)
        {
            if (!v->hasVideo && !v->hasAudio) return -1;
            while (v->hasVideo && v->videoHeaders < 3 && ogg_stream_packetpeek(&v->video, &packet) == 1)
            {
                int got = th_decode_headerin(&v->videoInfo, &v->videoComment, &v->setup, &packet);
                if (got < 0) return -1;
                if (got == 0) { v->videoHeaders = 3; break; }    /* the first frame: the headers are done, and it stays */
                ogg_stream_packetout(&v->video, &packet);
                v->videoHeaders++;
            }
            while (v->hasAudio && v->audioHeaders < 3 && ogg_stream_packetout(&v->audio, &packet) == 1)
            {
                if (vorbis_synthesis_headerin(&v->audioInfo, &v->audioComment, &packet) != 0) return -1;
                v->audioHeaders++;
            }
            more = (v->hasVideo && v->videoHeaders < 3) || (v->hasAudio && v->audioHeaders < 3);
            if (!more)
            {
                if (v->hasVideo)
                {
                    v->decoder = th_decode_alloc(&v->videoInfo, v->setup);
                    if (!v->decoder) return -1;
                    th_setup_free(v->setup);
                    v->setup = 0;
                }
                if (v->hasAudio)
                {
                    if (vorbis_synthesis_init(&v->dsp, &v->audioInfo) != 0) return -1;
                    vorbis_block_init(&v->dsp, &v->block);
                    v->audioStarted = 1;
                }
                v->headersDone = 2;
                return 1;
            }
        }
        if (!next_page(v)) return 0;
    }
    return 1;
}

/* What's in it. The picture is width by height; the two colour planes are chromaWidth by chromaHeight. */
void voyager_ogv_info(VoyagerOgv* v, int* hasVideo, int* width, int* height, int* chromaWidth, int* chromaHeight, double* fps,
    int* hasAudio, int* channels, int* frequency)
{
    th_info* t = &v->videoInfo;
    int xdec = t->pixel_fmt == TH_PF_444 ? 0 : 1;
    int ydec = t->pixel_fmt == TH_PF_420 ? 1 : 0;
    *hasVideo = v->hasVideo;
    *width = (int)t->pic_width;
    *height = (int)t->pic_height;
    *chromaWidth = (int)(((t->pic_x + t->pic_width + xdec) >> xdec) - (t->pic_x >> xdec));
    *chromaHeight = (int)(((t->pic_y + t->pic_height + ydec) >> ydec) - (t->pic_y >> ydec));
    *fps = t->fps_denominator ? (double)t->fps_numerator / (double)t->fps_denominator : 0.0;
    *hasAudio = v->hasAudio;
    *channels = v->audioInfo.channels;
    *frequency = (int)v->audioInfo.rate;
}

static void copy_plane(th_img_plane* from, int x, int y, int width, int height, unsigned char* to)
{
    for (int row = 0; row < height; row++) memcpy(to + (size_t)row * width, from->data + (ptrdiff_t)(y + row) * from->stride + x, (size_t)width);
}

/* The next frame, as three planes from the top left with no gaps, and the time it shows from in seconds. 1 if there was one,
   0 if it needs more fed in, -1 if there's no video. */
int voyager_ogv_video(VoyagerOgv* v, unsigned char* y, unsigned char* cb, unsigned char* cr, double* time)
{
    ogg_packet packet;
    if (!v->decoder) return -1;
    for (;;)
    {
        if (ogg_stream_packetout(&v->video, &packet) == 1)
        {
            ogg_int64_t granule = -1;
            int got = th_decode_packetin(v->decoder, &packet, &granule);
            if (got != 0 && got != TH_DUPFRAME) continue;        /* a damaged packet: skip it */
            th_ycbcr_buffer planes;
            th_decode_ycbcr_out(v->decoder, planes);
            th_info* t = &v->videoInfo;
            int xdec = t->pixel_fmt == TH_PF_444 ? 0 : 1;
            int ydec = t->pixel_fmt == TH_PF_420 ? 1 : 0;
            int cx = (int)(t->pic_x >> xdec);
            int cy = (int)(t->pic_y >> ydec);
            int cw = (int)(((t->pic_x + t->pic_width + xdec) >> xdec) - (t->pic_x >> xdec));
            int ch = (int)(((t->pic_y + t->pic_height + ydec) >> ydec) - (t->pic_y >> ydec));
            copy_plane(&planes[0], (int)t->pic_x, (int)t->pic_y, (int)t->pic_width, (int)t->pic_height, y);
            copy_plane(&planes[1], cx, cy, cw, ch, cb);
            copy_plane(&planes[2], cx, cy, cw, ch, cr);
            ogg_int64_t frame = th_granule_frame(v->decoder, granule);
            *time = frame < 0 ? 0.0 : (double)frame * (double)t->fps_denominator / (double)t->fps_numerator;
            return 1;
        }
        if (!next_page(v)) return 0;
    }
}

/* Up to `most` moments of sound into `to`, each with one float for each channel, from -1 to 1. The number of moments, or
   0 if it needs more fed in, or -1 if there's no sound. */
int voyager_ogv_audio(VoyagerOgv* v, float* to, int most)
{
    ogg_packet packet;
    if (!v->audioStarted) return -1;
    for (;;)
    {
        float** pcm;
        int ready = vorbis_synthesis_pcmout(&v->dsp, &pcm);
        if (ready > 0)
        {
            int count = ready < most ? ready : most;
            int channels = v->audioInfo.channels;
            for (int i = 0; i < count; i++)
                for (int c = 0; c < channels; c++) to[i * channels + c] = pcm[c][i];
            vorbis_synthesis_read(&v->dsp, count);
            return count;
        }
        if (ogg_stream_packetout(&v->audio, &packet) == 1)
        {
            if (vorbis_synthesis(&v->block, &packet) == 0) vorbis_synthesis_blockin(&v->dsp, &v->block);
            continue;
        }
        if (!next_page(v)) return 0;
    }
}
