#version 440
// Rebuild after editing: /usr/lib/qt6/bin/qsb --qt6 -o Flock.frag.qsb Flock.frag
layout(location = 0) in float keep;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float most;
    float count;
    float travel;
    float gathering;
    float seed;
    float far;
    float cell;
    float fromAt;
    float toAt;
    vec2 origin;
    vec2 near;
    vec4 from;
    vec4 to;
    vec4 ink;
};

void main() {
    if (keep < 0.99)
        discard;
    fragColor = ink * qt_Opacity;
}
