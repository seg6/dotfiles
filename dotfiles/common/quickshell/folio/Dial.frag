#version 440
// Rebuild after editing: qsb --qt6 -o Dial.frag.qsb Dial.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float colour;
    float rise;
    float set;
    float now;
    float played;
    vec2 size;
    vec2 center;
    vec4 ink;
    vec4 paper;
    vec4 low;
    vec4 high;
    vec4 signal;
};

// One dot's colour: ink or ground, or in colour a dither between two
// neighbours of ground, low, high and ink.
vec4 shade(float tone, float order) {
    if (colour < 0.5)
        return tone > order ? ink : paper;
    float t = clamp(tone, 0.0, 1.0) * 3.0;
    if (t < 1.0)
        return t > order ? low : paper;
    if (t < 2.0)
        return t - 1.0 > order ? high : low;
    return t - 2.0 > order ? ink : high;
}
// The day as a strip, midnight to midnight: the tone of the desk in use, clear when none was.
layout(binding = 1) uniform sampler2D spans;

const float TURN = 6.28318530718;

// Whether the dot is on the stroke from `from` to `to` out from the middle, at this part of the day.
bool spoke(vec2 d, float part, float from, float to, float width) {
    float a = part * TURN - TURN / 4.0;
    vec2 out_ = vec2(cos(a), sin(a));
    float along = dot(d, out_);
    return abs(dot(d, vec2(-out_.y, out_.x))) <= width * 0.5 && along >= from && along <= to;
}

void main() {
    vec2 dot_ = floor(qt_TexCoord0 * size);
    vec2 d = dot_ + 0.5 - center;
    float r = length(d);
    float part = fract(atan(d.y, d.x) / TURN + 0.25);
    float tone = 0.0;

    float tick = mod(floor(part * 96.0 + 0.5), 96.0);
    float reach = mod(tick, 24.0) < 0.5 ? 150.0 : (mod(tick, 4.0) < 0.5 ? 143.0 : 138.0);
    if (spoke(d, tick / 96.0, 134.0, reach, 1.3))
        tone = 1.0;

    if (abs(r - 125.0) <= 4.0)
        tone = set > rise && part >= max(0.0, rise) / 24.0 && part <= min(24.0, set) / 24.0 ? 0.5 : 0.07;

    if (abs(r - 93.0) <= 0.5 || abs(r - 115.0) <= 0.5)
        tone = 0.16;

    if (abs(r - 104.0) <= 10.0) {
        vec4 desk = texture(spans, vec2(part, 0.5));
        if (desk.a > 0.5)
            tone = desk.r / desk.a;
    }

    if (played >= 0.0) {
        if (abs(r - 72.0) <= 0.5)
            tone = 0.3;
        if (abs(r - 72.0) <= 1.2 && part <= max(0.004, played))
            tone = 1.0;
    }

    float order = fract(dot(dot_, vec2(0.7548776662, 0.5698402910)));
    vec4 color = shade(tone, order);
    if (now >= 0.0 && spoke(d, now, 80.0, 154.0, 1.2))
        color = signal;
    fragColor = color * qt_Opacity;
}
