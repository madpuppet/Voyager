// What bindings.vc and uniforms.vc give to shaders. #include it after #version 450. Compute shaders define COMPUTE first.
#extension GL_EXT_nonuniform_qualifier : require

layout(set = 0, binding = 0) uniform texture2D globalTextures2d[1024];
layout(set = 0, binding = 1) uniform sampler globalSamplers[32];
#ifdef COMPUTE
layout(set = 0, binding = 2, rgba8) uniform image2D globalImagesRGB8[512];
layout(set = 0, binding = 3, r16) uniform image2D globalImagesR16[512];
#endif

layout(set = 1, binding = 0) uniform UBO_Global { float time; } Global;
layout(set = 1, binding = 1) uniform UBO_View { mat4 view; mat4 proj; mat4 ortho; } View;
layout(set = 1, binding = 2) uniform UBO_Model { mat4 model; ivec4 data; } Model;

// A shader's material block is set 1, binding 3. These are the two in uniforms.vc, for shaders that define one of the names.
#ifdef USE_UBO_MATERIAL
layout(set = 1, binding = 3) uniform UBO_Material { vec4 blendColor; ivec4 tex[4]; ivec4 smp[4]; } Material;
#endif
#ifdef USE_UBO_COMPUTE
layout(set = 1, binding = 3) uniform UBO_Compute { vec4 fdata; ivec4 idata; ivec4 tex; ivec4 img; } Material;
#endif

vec4 Sample2D(int tex, int smp, vec2 uv) { return texture(sampler2D(globalTextures2d[tex], globalSamplers[smp]), uv); }
