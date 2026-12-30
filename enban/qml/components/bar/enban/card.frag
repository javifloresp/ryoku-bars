#version 440
// A leaning card with soft corners, cut out of a picture that stays upright.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    // how far the top leans to the right
    float rake;
    float shade;
    float glow;
    float drift;
    // 0 until the picture is there
    float ready;
    vec2 size;
    vec2 pic;
    vec4 ground;
    vec4 edge;
};
layout(binding = 1) uniform sampler2D source;

void main() {
    vec2 p = qt_TexCoord0 * size;
    // stood up straight, it is a plain rounded box
    float slope = rake / size.y, flat_ = 1. / sqrt(1. + slope * slope);
    vec2 half_ = vec2((size.x - rake) * .5 * flat_, size.y * .5);
    vec2 q = vec2((p.x - rake * (1. - p.y / size.y) - (size.x - rake) * .5) * flat_, p.y - half_.y);
    float r = min(14., min(half_.x, half_.y));
    vec2 o = abs(q) - half_ + r;
    float d = length(max(o, 0.)) + min(max(o.x, o.y), 0.) - r;
    float a = 1. - smoothstep(-1., 0., d);
    // it covers the card, and what is left at the sides lets it drift
    vec2 shown = size / max(size.x / pic.x, size.y / pic.y) / pic;
    vec2 uv = .5 + (qt_TexCoord0 - .5) * shown;
    uv.x += clamp(drift, -1., 1.) * (1. - shown.x) * .5;
    vec3 c = mix(ground.rgb, texture(source, uv).rgb * shade, ready);
    c = mix(c, vec3(1.), glow * .55);
    c = mix(c, edge.rgb, edge.a * smoothstep(-3.6, -2.6, d));
    fragColor = vec4(c, 1.) * a * qt_Opacity;
}
