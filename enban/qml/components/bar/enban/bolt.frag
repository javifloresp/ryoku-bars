#version 440
// A bolt through ten points: it hits each of them and breaks up in between.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float edge;
    float head;
    float fade;
    vec2 size;
    float seed;
    vec4 topsA;
    vec4 topsB;
    vec2 topsC;
    vec4 ink;
};

const float LINK = 7.;

float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }

// one of four, without asking a vector for a place: not every driver takes it
float pick(vec4 v, float i) { return i < .5 ? v.x : i < 1.5 ? v.y : i < 2.5 ? v.z : v.w; }
float top(float i) { return i < 3.5 ? pick(topsA, i) : i < 7.5 ? pick(topsB, i - 4.) : i < 8.5 ? topsC.x : topsC.y; }

float wide() { return size.x - 2. * edge; }

// where it is in the middle, and how loose: x the height, y the slack
vec2 course(float x) {
    float u = clamp(x / wide() * 10. - .5, 0., 9.), f = fract(u);
    float i = floor(u);
    return vec2(mix(top(i), top(i + 1.), f), .12 + .88 * sin(3.14159 * f));
}

vec2 joint(float n, float s, float loose) {
    float x = n * LINK;
    vec2 c = course(x);
    return vec2(x, c.x + (hash(n + s * 57.) - .5) * loose * c.y);
}

float strand(vec2 p, float s, float loose) {
    float n = floor(p.x / LINK), d = 1e3;
    for (float j = -3.; j <= 3.; j++) {
        vec2 a = joint(n + j, s, loose), b = joint(n + j + 1., s, loose) - a, q = p - a;
        d = min(d, length(q - b * clamp(dot(q, b) / dot(b, b), 0., 1.)));
    }
    return d;
}

void main() {
    vec2 p = qt_TexCoord0 * size - edge;
    float tip = head * wide();
    float on = smoothstep(-2., 4., p.x) * (1. - smoothstep(tip - 3., tip + 1., p.x));
    // brightest just behind the tip
    float hot = mix(.55, 1., exp(-max(0., tip - p.x) / 80.)) * (.75 + .25 * hash(seed + 3.));
    float d = strand(p, seed, 26.), e = strand(p, seed + 11., 54.);
    float core = (1. - smoothstep(.6, 1.9, d)) * on;
    float thin = (1. - smoothstep(.2, 1.2, e)) * on * .5;
    float glow = (exp(-d / 5.) * .75 + exp(-e / 3.) * .2) * on * hot;
    float ahead = length(p - vec2(tip, course(tip).x));
    float spark = head > .001 && head < .999 ? exp(-ahead / 7.) : 0.;
    glow = min(1., glow + spark);
    core = min(1., core * mix(.7, 1., hot) + spark * spark);
    float a = min(1., glow * .7 + core + thin);
    vec3 c = min(vec3(1.), ink.rgb * (glow * .8 + thin) + vec3(core));
    fragColor = vec4(min(c, vec3(a)), a) * fade * fade * qt_Opacity;
}
