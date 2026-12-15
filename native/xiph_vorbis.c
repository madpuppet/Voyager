/* libvorbis 1.3.7 (BSD, xiph/vorbis/COPYING), without vorbisfile or the encoder's front end, as one file: see xiph_ogg.c. */
#include "xiph/vorbis/mdct.c"
#include "xiph/vorbis/smallft.c"
#include "xiph/vorbis/block.c"
#include "xiph/vorbis/envelope.c"
#include "xiph/vorbis/window.c"
#include "xiph/vorbis/lsp.c"
#include "xiph/vorbis/lpc.c"
#include "xiph/vorbis/analysis.c"
#include "xiph/vorbis/synthesis.c"
#include "xiph/vorbis/psy.c"
#include "xiph/vorbis/info.c"
#define FLOOR1_fromdB_LOOKUP floor1_fromdB_lookup      /* mapping0.c has one of these too */
#include "xiph/vorbis/floor1.c"
#undef FLOOR1_fromdB_LOOKUP
#include "xiph/vorbis/floor0.c"
#include "xiph/vorbis/res0.c"
#include "xiph/vorbis/mapping0.c"
#include "xiph/vorbis/registry.c"
#include "xiph/vorbis/codebook.c"
#define bitreverse sharedbook_bitreverse              /* and codebook.c this */
#include "xiph/vorbis/sharedbook.c"
#undef bitreverse
#include "xiph/vorbis/bitrate.c"
