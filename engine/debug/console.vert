#version 450
layout(location=0) in vec2 position;
layout(location=1) in vec2 uv;
layout(location=2) in int leftBits;
layout(location=3) in int rightBits;
layout(location=4) in vec4 tint;

layout(location=0) out vec2 cell;
layout(location=1) flat out ivec2 columns;
layout(location=2) out vec4 color;

void main()
{
    gl_Position = vec4(position, 0, 1);
    cell = uv;
    columns = ivec2(leftBits, rightBits);
    color = tint;
}
