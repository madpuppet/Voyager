#version 450
#extension GL_GOOGLE_include_directive : require
#include "bindings.glsl"
layout(location = 0) in vec3 pos;
layout(location = 1) in vec2 texCoord;
layout(location = 2) in vec4 color;
layout(location = 0) out vec4 fragColor;
layout(location = 1) out vec2 fragTexCoord;
void main()
{
    gl_Position = View.ortho * Model.model * vec4(pos, 1.0);
    fragColor = color;
    fragTexCoord = texCoord;
}
