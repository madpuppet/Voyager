// Current minus previous UV, with the origin at the top left.
// Motion.z is predicted previous view Z for this surface, even on moving meshes.
vec4 temporalFetch(int id, ivec2 pixel)
{
    return texelFetch(sampler2D(globalTextures2d[id], globalSamplers[3]), pixel, 0);
}

bool reprojectSurface(ivec2 pixel, ivec2 size, vec4 motion, vec2 projection,
                      int currentNormals, ivec4 history, out ivec2 previous)
{
    previous = pixel;
    if (history.w == 0 || motion.w < 0.5) return false;
    vec2 sampleAt = vec2(pixel) + 0.5 - motion.xy * vec2(size);
    if (any(lessThan(sampleAt, vec2(0))) || any(greaterThanEqual(sampleAt,vec2(size)))) return false;
    previous = ivec2(sampleAt);
    float z = temporalFetch(history.y, previous).r;
    if (z >= 1.0) return false;
    float priorZ = projection.y / (z - projection.x);
    if (abs(priorZ - motion.z) > 0.02 * motion.z) return false;
    vec3 n = decodeNormal(temporalFetch(currentNormals, pixel).xy);
    vec3 oldN = decodeNormal(temporalFetch(history.z, previous).xy);
    return dot(n, oldN) >= 0.85;
}
