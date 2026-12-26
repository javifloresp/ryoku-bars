#version 440
// A small hole seen from above: its shadow, and a ring of light that goes round
// from the top up to a level. What is not lit stays as a faint trace.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float level;
    float radius;
    float turn;
    vec2 size;
    vec4 tint;
};

float hash(vec2 p) { p = fract(p * vec2(.1031, .1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3. - 2. * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void main() {
    vec2 p = (qt_TexCoord0 - .5) * size;
    float d = length(p), r = d / radius, a = fract(atan(p.x, -p.y) / 6.2831853 + 1.);
    float on = level > .999 ? 1. : level < .001 ? 0. : 1. - smoothstep(level - .006, level + .006, a);
    // the light spills softly past both ends of the line
    float soft = level > .999 ? 1. : smoothstep(0., .07, a) * (1. - smoothstep(level - .07, level + .01, a)) * smoothstep(0., .1, level);
    float line = 1. - smoothstep(.6, 1.6, abs(d - radius) - radius * .012);
    vec2 c = vec2(cos(a * 6.2831853 + r * 1.6 + turn), sin(a * 6.2831853 + r * 1.6 + turn));
    float gas = .6 * noise(vec2(r * 7., 3.) + c * 2.2) + .4 * noise(vec2(r * 15., 9.) + c * 3.6);
    float far = max(d - radius, 0.) / radius;
    float glow = step(radius, d) * exp(-far * 7.) * (.2 + 1.7 * gas * gas) * (1. - smoothstep(.3, .5, far));
    float I = on * line * 1.25 + soft * glow + (1. - on) * line * .22;
    float inside = 1. - smoothstep(radius - .7, radius + .7, d);
    float shade = .6 * exp(-far * 5.) * (1. - smoothstep(.3, .5, far));
    vec3 col = mix(tint.rgb, vec3(1., .98, .98), smoothstep(.95, 1.8, I) * .7);
    float lit = clamp(I, 0., 1.), alpha = max(max(inside, shade), lit);
    fragColor = vec4(col * lit, alpha) * qt_Opacity;
}
