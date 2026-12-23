#version 440
// One direction of a gaussian blur whose radius grows from left to right.
// Rebuild after editing: /usr/lib/qt6/bin/qsb --qt6 -o frost.frag.qsb frost.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float strength;     // blur at the right edge, in px (one standard deviation)
    float solid;        // width on the right that gets all of it, in px
    float tint;         // how much of tintColor is mixed in there
    vec2 size;
    vec2 direction;     // (1, 0) then (0, 1)
    vec4 tintColor;
};
layout(binding = 1) uniform sampler2D source;

void main() {
    float t = solid >= size.x ? 1.0 : clamp(qt_TexCoord0.x * size.x / (size.x - solid), 0.0, 1.0);
    // cubed, because the first few pixels of blur are the most visible
    float sigma = strength * t * t * t;

    vec3 sum = texture(source, qt_TexCoord0).rgb;
    float total = 1.0;
    if (sigma > 0.05) {
        int taps = int(min(24.0, ceil(sigma * 2.5)));
        float spread = sigma * 2.5 / float(taps);
        float lod = log2(max(1.0, spread));     // no gaps between the samples
        for (int i = 1; i <= taps; i++) {
            float d = float(i) * spread;
            float w = exp(-0.5 * d * d / (sigma * sigma));
            vec2 o = direction * d / size;
            sum += w * (textureLod(source, qt_TexCoord0 + o, lod).rgb + textureLod(source, qt_TexCoord0 - o, lod).rgb);
            total += 2.0 * w;
        }
    }
    vec3 color = sum / total;

    float alpha = 1.0;
    if (direction.y > 0.5) {
        color = mix(color, tintColor.rgb, tint * t * t);
        // hides the banding of a wide blur
        color += (fract(sin(dot(gl_FragCoord.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 255.0;
        // where nothing is blurred yet, leave the live screen alone
        alpha = smoothstep(0.0, 0.6, sigma);
    }
    fragColor = vec4(color, 1.0) * alpha * qt_Opacity;
}
