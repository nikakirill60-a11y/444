#version 120
// Original MinETRO screen-space atmosphere. Not Metro Exodus game code.
#define QUALITY @QUALITY@
#define ATMOSPHERE 0.75 // [0.0 0.35 0.75 1.0 1.4]
#define BLOOM_STRENGTH 0.18 // [0.0 0.10 0.18 0.28 0.40]
#define SATURATION 0.78 // [0.60 0.78 0.90 1.0]
#define VIGNETTE 0.18 // [0.0 0.10 0.18 0.28]
#define EXPOSURE 1.0 // [0.80 1.0 1.15 1.30]
#define GRAIN 0.003 // [0.0 0.003 0.006]
uniform sampler2D colortex0;
uniform sampler2D depthtex0;
uniform mat4 gbufferProjectionInverse;
uniform float viewWidth;
uniform float viewHeight;
uniform float frameTimeCounter;
uniform float rainStrength;
uniform int isEyeInWater;
uniform ivec2 eyeBrightnessSmooth;
uniform vec3 fogColor;
varying vec2 texcoord;
float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
vec2 safeUV(vec2 uv) {
    vec2 halfPixel = 0.5 / vec2(viewWidth, viewHeight);
    return clamp(uv, halfPixel, vec2(1.0) - halfPixel);
}
vec3 scene(vec2 uv) { return max(texture2D(colortex0, safeUV(uv)).rgb, vec3(0.0)); }
vec3 viewPos(vec2 uv, float depth) {
    vec4 p = gbufferProjectionInverse * vec4(uv * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
    return p.xyz / (abs(p.w) < 0.000001 ? 0.000001 : p.w);
}
float depthAt(vec2 uv) { return texture2D(depthtex0, safeUV(uv)).r; }
vec3 highlight(vec3 c) {
    // Soft-knee threshold in the LDR scene; this is not HDR lighting.
    return c * smoothstep(0.57, 0.98, luma(c));
}
void main() {
    vec2 uv = texcoord;
    vec3 c = scene(uv);
    float depth = depthAt(uv);
    bool geometry = depth > 0.56 && depth < 0.99999;
    float distanceToEye = length(viewPos(uv, min(depth, 0.99999)));
    float skyLight = clamp(float(eyeBrightnessSmooth.y) / 240.0, 0.0, 1.0);
#if QUALITY >= 1
    // Screen-space obscurance: ignores the hand, sky and off-screen samples.
    if (geometry && distanceToEye < 64.0) {
        float occ = 0.0;
        float samples = 0.0;
        vec2 pixel = 1.0 / vec2(viewWidth, viewHeight);
        float radius = clamp(80.0 / max(distanceToEye, 1.0), 2.0, 12.0);
#if QUALITY == 2
        const int AO_SAMPLES = 12;
#else
        const int AO_SAMPLES = 6;
#endif
        float z = -viewPos(uv, depth).z;
        for (int i = 0; i < AO_SAMPLES; ++i) {
            float a = (float(i) + 0.5) * 6.2831853 / float(AO_SAMPLES);
            vec2 q = uv + vec2(cos(a), sin(a)) * pixel * radius;
            if (q.x > 0.0 && q.y > 0.0 && q.x < 1.0 && q.y < 1.0) {
                float d = depthAt(q);
                if (d > 0.56 && d < 0.99999) {
                    float delta = z + viewPos(q, d).z;
                    occ += smoothstep(0.07, 0.32, delta) * (1.0 - smoothstep(0.7, 2.5, abs(delta)));
                    samples += 1.0;
                }
            }
        }
        c *= 1.0 - 0.22 * occ / max(samples, 1.0);
    }
    // Sparse highlight blur. No claim of physical light scattering.
    vec3 bloom = highlight(scene(uv)) * 2.0;
    float weight = 2.0;
#if QUALITY == 2
    const int BLOOM_SAMPLES = 32;
#else
    const int BLOOM_SAMPLES = 12;
#endif
    for (int i = 0; i < BLOOM_SAMPLES; ++i) {
        float t = (float(i) + 0.5) / float(BLOOM_SAMPLES);
        float angle = float(i) * 2.39996323;
        vec2 offset = vec2(cos(angle), sin(angle)) * sqrt(t) * 20.0 / vec2(viewWidth, viewHeight);
        float w = 1.0 - t * 0.6;
        bloom += highlight(scene(uv + offset)) * w;
        weight += w;
    }
    // Screen blend avoids adding a blown-out white layer.
    c += (vec3(1.0) - clamp(c, 0.0, 1.0)) * bloom / weight * BLOOM_STRENGTH;
#endif
    // Vanilla already supplies base fog; this adds a restrained aerial tint.
    // Preserve lava/water visibility rules by leaving submerged fog to vanilla.
    if (geometry && isEyeInWater == 0) {
        float density = mix(0.0010, 0.0024, skyLight) + rainStrength * 0.0020;
        float haze = (1.0 - exp(-max(distanceToEye - 12.0, 0.0) * density)) * ATMOSPHERE;
        vec3 hazeColor = mix(fogColor, vec3(0.34, 0.40, 0.43), 0.24 * skyLight);
        c = mix(c, hazeColor, clamp(haze, 0.0, 0.48));
    }
    // Cold shadows, restrained warm highlights; retain readable tunnel blacks.
    float y = luma(c);
    c = mix(vec3(y), c, SATURATION);
    c *= mix(vec3(0.94, 1.01, 1.045), vec3(1.035, 1.015, 0.97), smoothstep(0.15, 0.85, y));
    c = (c - 0.18) * 1.045 + 0.18;
    c = max(c, vec3(0.0)) * EXPOSURE;
    vec2 edge = uv * 2.0 - 1.0;
    c *= 1.0 - VIGNETTE * smoothstep(0.25, 1.8, dot(edge, edge));
#if QUALITY == 2
    float noise = fract(sin(dot(gl_FragCoord.xy + fract(frameTimeCounter) * 17.0, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
    c += noise * GRAIN;
#endif
    gl_FragColor = vec4(clamp(c, 0.0, 1.0), 1.0);
}
