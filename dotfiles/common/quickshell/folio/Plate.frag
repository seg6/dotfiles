#version 440
// Rebuild after editing: qsb --qt6 -o Plate.frag.qsb Plate.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float colour;
    float time;
    vec2 first;
    vec2 second;
    vec2 third;
    vec3 rates;
    vec2 size;
    vec4 ink;
    vec4 paper;
    vec4 low;
    vec4 high;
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

void main() {
    vec2 dot_ = floor(qt_TexCoord0 * size);
    float a = length(dot_ - first), b = length(dot_ - second), c = length(dot_ - third);
    float wave = (sin(a * rates.x - time * 0.55) + sin(b * rates.y - time * 0.45) + sin(c * rates.z + time * 0.2)) / 3.0;
    vec2 from = (dot_ - vec2(size.x * 0.5, size.y * 0.49)) / vec2(size.x * 0.455, size.y * 0.345);
    float edge = clamp(1.0 - pow(abs(from.x), 6.0) - pow(abs(from.y), 6.0), 0.0, 1.0);
    float tone = pow(0.5 + 0.5 * wave, 1.6) * edge;
    if (min(a, b) < 1.6 || (c < 1.6 && third.y < size.y))
        tone = 1.0;
    float order = fract(dot(dot_, vec2(0.7548776662, 0.5698402910)));
    fragColor = shade(tone, order) * qt_Opacity;
}
