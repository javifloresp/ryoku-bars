#version 440
// The pill as a lava lamp: it and its drops are one shape that stretches and
// comes apart. What is under the pill itself is left to the pill.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float swell;
    vec2 size;
    vec4 pill;
    vec4 ground;
    vec4 tint;
    vec4 g0;
    vec4 g1;
    vec4 g2;
    vec4 g3;
    vec4 g4;
    vec4 g5;
    vec4 g6;
    vec4 g7;
};

float melt(float a, float b) { float h = max(16. - abs(a - b), 0.) / 16.; return min(a, b) - h * h * 4.; }
float drop(float d, vec2 p, vec4 g) { return g.z > .3 ? melt(d, length(p - g.xy) - g.z) : d; }

void main() {
    vec2 p = qt_TexCoord0 * size;
    // pill: its middle, half its straight part and its radius
    float body = length(max(abs(p - pill.xy) - vec2(pill.z, 0.), 0.)) - pill.w, d = body - swell;
    d = drop(drop(drop(drop(d, p, g0), p, g1), p, g2), p, g3);
    d = drop(drop(drop(drop(d, p, g4), p, g5), p, g6), p, g7);
    float a = clamp(.5 - d / max(fwidth(d), 1e-4), 0., 1.) * smoothstep(-1.5, -.5, body);
    // it warms up as it goes away, lighter at the rim
    float warm = smoothstep(-2., 34., body), rim = smoothstep(-5., 0., d) * smoothstep(2., 12., body);
    fragColor = vec4(mix(ground.rgb, tint.rgb, warm * .8 + rim * .2), 1.) * a * qt_Opacity;
}
