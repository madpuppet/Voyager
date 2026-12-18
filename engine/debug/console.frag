#version 450
layout(location=0) in vec2 cell;
layout(location=1) flat in ivec2 columns;
layout(location=2) in vec4 color;
layout(location=0) out vec4 result;

void main()
{
    // Five columns of seven pixels, packed as three bytes and two bytes.
    ivec2 p = clamp(ivec2(cell), ivec2(0), ivec2(4, 6));
    int bits = p.x < 3 ? columns.x : columns.y;
    if ((bits & (1 << (8 * (p.x % 3) + p.y))) == 0) discard;
    result = color;
}
