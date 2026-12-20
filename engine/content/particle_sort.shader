// One step of sorting the particles of each sorted emitter, the furthest first and dead ones last: a bitonic sort, as it's the
// same steps whatever the order is. An emitter has a power of two blocks. Material.step.x is which step:
//     0    sorts each block
//     1    compares across groups of step.y particles, each with the one as far from the other end
//     2    compares each with the one step.y further on
//     3    finishes each block, once those have done everything further apart
// and step.z is how many particles are being merged into one run.
UBO_ParticleStep Material;
PARTICLES
THREADS 64 1 1

COMPUTE_SHADER_CODE ==============================

shared uvec2 block[64];

void compareShared(int i, int other)   // with `other` after i
{
    if (block[i].x < block[other].x) { uvec2 t = block[i]; block[i] = block[other]; block[other] = t; }
}

void halves(int i, int from)           // merges two sorted halves that only need comparing straight across
{
    for (int apart = from; apart > 0; apart >>= 1)
    {
        barrier();
        if ((i & apart) == 0) compareShared(i, i + apart);
    }
}

void main()
{
    int e = particleOwners[gl_WorkGroupID.x];
    if (e < 0) return;
    ivec4 range = emitters[e].range;
    if (layers[emitters[e].ids.x].noise.w < 0.5) return;
    int slot = int(gl_GlobalInvocationID.x);
    int mode = Material.step.x;
    int size = Material.step.y;
    if (Material.step.z > range.y) return;                         // it's already in order: its own sort was smaller than this
    if (mode == 1 || mode == 2)
    {
        int local = slot - range.x;
        int other = local + size;
        if (mode == 1)
        {
            int at = local & (size - 1);
            if (at >= size / 2) return;
            other = local - at + size - 1 - at;
        }
        else if ((local & size) != 0) return;
        uvec2 a = particleOrder[slot], b = particleOrder[range.x + other];
        if (a.x < b.x) { particleOrder[slot] = b; particleOrder[range.x + other] = a; }
        return;
    }
    int i = int(gl_LocalInvocationID.x);
    block[i] = particleOrder[slot];
    if (mode == 0)
    {
        for (int group = 2; group <= 64; group <<= 1)
        {
            barrier();
            int at = i & (group - 1);
            if (at < group / 2) compareShared(i, i - at + group - 1 - at);
            halves(i, group / 4);
        }
    }
    else halves(i, 32);
    barrier();
    particleOrder[slot] = block[i];
}
