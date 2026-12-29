#version 440
// A cover as a record: round, turned, with its hole, and a shine that stays
// where it is because the light does not turn.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float turn;
    float record;
    vec2 size;
    vec2 fit;
    vec4 middle;
};
layout(binding = 1) uniform sampler2D source;

float arc(float a, float r, float at, float from, float to) {
    float over = max(max(from - a, a - to), 0.) * at;
    return length(vec2(r - at, over));
}

void main() {
    vec2 p = (qt_TexCoord0 - .5) * size;
    float r = length(p), edge = size.x * .5, soft = max(fwidth(r), 1e-4);
    float c = cos(turn), s = sin(turn);
    vec2 q = vec2(c * p.x + s * p.y, c * p.y - s * p.x);
    vec3 col = texture(source, q / size * fit + .5).rgb;
    float a = atan(p.y, p.x), line = min(arc(a, r, edge - 8., -2.5, -1.85), arc(a, r, edge - 8., -1.68, -1.6));
    col = mix(col, vec3(1.), record * .42 * (1. - smoothstep(1.5 - soft, 1.5 + soft, line)));
    col = mix(col, middle.rgb, record * (1. - smoothstep(edge * .1 - soft, edge * .1, r)));
    fragColor = vec4(col, 1.) * (1. - smoothstep(edge - soft, edge, r)) * qt_Opacity;
}
