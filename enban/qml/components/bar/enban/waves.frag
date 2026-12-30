#version 440
// Low water at the foot of the desktop, open in the middle for the dock.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    // from the middle to where the water starts
    float lane;
    float shore;
    vec2 size;
    vec4 ink;
    // the sound from the middle out: the bass first
    vec4 near;
    vec4 far;
};

vec4 weigh(vec4 at) { return .5 + .5 * cos(3.14159 * clamp(at, -1., 1.)); }

float layer(float up, float h, float a) {
    // thin at the foot, fuller at the crest
    return a * (1. - smoothstep(h - 1., h + .4, up)) * (.3 + .7 * clamp(up / max(h, 1.), 0., 1.)) * smoothstep(.3, 2., h);
}

void main() {
    vec2 p = qt_TexCoord0 * size;
    float run = size.x * .5, d = abs(p.x - run), up = size.y - p.y;
    float at = 7. * clamp((d - max(lane, 0.)) / max(1., run - max(lane, 0.)), 0., 1.);
    float loud = dot(near, weigh(at - vec4(0., 1., 2., 3.))) + dot(far, weigh(at - vec4(4., 5., 6., 7.)));
    float tall = loud * (size.y - 6.) * smoothstep(0., shore, d - lane) * (1. - .7 * smoothstep(.55, 1., d / run));
    // round in the middle, so the two sides meet without a corner
    float s = sqrt(d * d + 3600.);
    float back = tall * (.70 + .30 * sin(s * .011 - time * .8 + 1.3));
    float mid = tall * (.55 + .33 * sin(s * .017 - time * 1.2 + 4.1));
    float front = tall * (.38 + .26 * sin(s * .026 - time * 1.7));
    float a = layer(up, back, .26);
    a += (1. - a) * layer(up, mid, .34);
    a += (1. - a) * layer(up, front, .46);
    fragColor = vec4(ink.rgb, 1.) * a * qt_Opacity;
}
