#version 450
layout(location=0) out vec3 tint;
const vec2 positions[3] = vec2[](vec2(0,0.65),vec2(-0.75,-0.65),vec2(0.75,-0.65));
const vec3 colors[3] = vec3[](vec3(0,1,0.7),vec3(0.2,0.4,1),vec3(1,0.4,0));
void main() {
    gl_Position=vec4(positions[gl_VertexIndex],0,1);
    tint=colors[gl_VertexIndex];
}
