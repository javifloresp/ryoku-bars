#version 440
// A loose thread between two things: still at both ends, swaying in between.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float seed;
    vec2 size;
    vec4 ink;
};

float strand(vec2 p, float held, float s) {
    float y = size.y * .5 + held * (3.2 * sin(p.x * .06 + time * 1.7 + s) + 1.8 * sin(p.x * .13 - time * 1.1 + s * 2.3));
    return 1. - smoothstep(.5, 1.6, abs(p.y - y));
}

void main() {
    vec2 p = qt_TexCoord0 * size;
    float held = sin(3.14159 * qt_TexCoord0.x);
    float a = max(strand(p, held, seed), .4 * strand(p, held, seed + 1.9));
    fragColor = ink * a * qt_Opacity;
}
