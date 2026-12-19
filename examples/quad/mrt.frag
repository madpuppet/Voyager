#version 450
// Paired with triangle.vert in the quad regression test.
layout(location = 0) in vec3 color;
layout(location = 0) out vec4 first;
layout(location = 1) out vec4 second;
void main()
{
    first = vec4(1, 0, 0, color.r);
    second = vec4(0, 1, 0, color.g);
}
