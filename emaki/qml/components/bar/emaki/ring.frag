#version 440
// The ensō painted up to a level: the stroke starts at the upper left and goes
// round by the left, and what is not painted yet stays as a faint trace.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float level;
    float lit;
};
layout(binding = 1) uniform sampler2D source;

void main() {
    vec2 v = qt_TexCoord0 - vec2(.507, .5);
    float turn = fract((degrees(atan(-v.y, v.x)) - 111.) / 360.) * 360. / 322.;
    // each bristle runs dry a little before or after the others
    float dry = (fract(sin(floor(length(v) * 210.) * 12.9898) * 43758.5453) - .5) * .035 * step(.001, level) * step(level, .999);
    float on = 1. - smoothstep(level + dry - .004, level + dry + .004, turn);
    if (level >= .999) on = 1.;
    fragColor = texture(source, qt_TexCoord0) * mix(.13, lit, on) * qt_Opacity;
}
