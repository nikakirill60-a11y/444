#version 120
// Original MinETRO screen-space atmosphere. Not Metro Exodus game code.
#define QUALITY @QUALITY@
#define OVERWORLD @OVERWORLD@
#define ATMOSPHERE 0.75 // [0.0 0.35 0.75 1.0 1.4]
#define BLOOM_STRENGTH 0.18 // [0.0 0.10 0.18 0.28 0.40]
#define SATURATION 0.78 // [0.60 0.78 0.90 1.0]
#define VIGNETTE 0.18 // [0.0 0.10 0.18 0.28]
#define EXPOSURE 1.0 // [0.80 1.0 1.15 1.30]
#define AO_STRENGTH 0.22 // [0.0 0.12 0.22 0.32]
#define SUN_SHAFTS 0.16 // [0.0 0.08 0.16 0.24]
#define SHARPNESS 0.15 // [0.0 0.10 0.15 0.25]
#define SHADOW_LIFT 0.012 // [0.0 0.012 0.025 0.04]
#define GRAIN 0.003 // [0.0 0.003 0.006]
uniform sampler2D colortex0;
uniform sampler2D depthtex0;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferProjection;
uniform vec3 sunPosition;
uniform int worldTime;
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
    if (AO_STRENGTH > 0.0 && geometry && distanceToEye < 64.0) {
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
            float a = float(i) * 2.39996323;
            float r = sqrt((float(i) + 0.5) / float(AO_SAMPLES));
            vec2 q = uv + vec2(cos(a), sin(a)) * pixel * radius * r;
            if (q.x > 0.0 && q.y > 0.0 && q.x < 1.0 && q.y < 1.0) {
                float d = depthAt(q);
                if (d > 0.56 && d < 0.99999) {
                    float delta = z + viewPos(q, d).z;
                    occ += smoothstep(0.07, 0.32, delta) * (1.0 - smoothstep(0.7, 2.5, abs(delta)));
                    samples += 1.0;
                }
            }
        }
        c *= 1.0 - AO_STRENGTH * occ / max(samples, 1.0) * (1.0 - smoothstep(40.0, 64.0, distanceToEye));
    }
    // Sparse highlight blur. No claim of physical light scattering.
    if (BLOOM_STRENGTH > 0.0) {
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
    }
    // Restrained unsharp mask with luminance edge rejection; no depth halos.
    if (SHARPNESS > 0.0) {
        vec2 px = 1.0 / vec2(viewWidth, viewHeight);
        vec3 original = scene(uv);
        vec3 average = (scene(uv + vec2(px.x, 0.0)) + scene(uv - vec2(px.x, 0.0))
                      + scene(uv + vec2(0.0, px.y)) + scene(uv - vec2(0.0, px.y))) * 0.25;
        vec3 detail = original - average;
        float edgeReject = 1.0 - smoothstep(0.06, 0.22, abs(luma(detail)));
        c += clamp(detail, vec3(-0.035), vec3(0.035)) * SHARPNESS * edgeReject;
    }
#if OVERWORLD == 1
    // Screen-space radial sun streaks, NOT volumetric lighting or shadow maps.
    // Disabled at night, underwater, in other dimensions and deep interiors.
    float day = smoothstep(0.0, 1200.0, float(worldTime))
              * (1.0 - smoothstep(11500.0, 13000.0, float(worldTime)));
    if (SUN_SHAFTS > 0.0 && skyLight > 0.05 && day > 0.0 && isEyeInWater == 0 && sunPosition.z < -0.01) {
        vec4 projected = gbufferProjection * vec4(sunPosition, 1.0);
        vec2 sunUV = projected.xy / max(projected.w, 0.0001) * 0.5 + 0.5;
        // Fade before the sun reaches a screen edge; never clamp an offscreen sun.
        float edge = min(min(sunUV.x, sunUV.y), min(1.0 - sunUV.x, 1.0 - sunUV.y));
        if (edge > 0.0) {
            vec2 pixel = 1.0 / vec2(viewWidth, viewHeight);
            float visible = 0.0;
            // Four taps soften flicker at occluder silhouettes.
            for (int j = 0; j < 4; ++j) {
                float angle = float(j) * 1.5707963 + 0.785398;
                vec2 q = sunUV + vec2(cos(angle), sin(angle)) * pixel * 2.0;
                visible += step(0.99999, depthAt(q)) * 0.25;
            }
#if QUALITY == 2
            const int RAY_SAMPLES = 24;
#else
            const int RAY_SAMPLES = 12;
#endif
            float ray = 0.0;
            for (int j = 0; j < RAY_SAMPLES; ++j) {
                float t = (float(j) + 0.5) / float(RAY_SAMPLES);
                vec2 q = mix(uv, sunUV, t * 0.92);
                ray += step(0.99999, depthAt(q)) * (1.0 - t * 0.6);
            }
            vec2 separation = (uv - sunUV) * vec2(viewWidth / viewHeight, 1.0);
            float cone = exp(-dot(separation, separation) * 3.0);
            float power = ray / float(RAY_SAMPLES) * visible * cone
                        * smoothstep(0.0, 0.12, edge) * skyLight * day
                        * (1.0 - rainStrength * 0.85) * SUN_SHAFTS;
            // Leave the hand and near-depth first-person overlays untouched.
            if (depth > 0.56) c += (1.0 - clamp(c, 0.0, 1.0)) * vec3(1.0, 0.85, 0.63) * power;
        }
    }
#endif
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
    // Unlike a subtractive contrast curve this preserves details near black.
    c = max(c, vec3(0.0));
    c += vec3(SHADOW_LIFT * smoothstep(0.0, 0.08, y) * (1.0 - smoothstep(0.12, 0.45, y)));
    c = max(c, vec3(0.0)) * EXPOSURE;
    vec2 edge = uv * 2.0 - 1.0;
    c *= 1.0 - VIGNETTE * smoothstep(0.25, 1.8, dot(edge, edge));
#if QUALITY == 2
    float noise = fract(sin(dot(gl_FragCoord.xy + fract(frameTimeCounter) * 17.0, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
    c += noise * GRAIN;
#endif
    // Static sub-LSB dither reduces final 8-bit gradient banding without animation.
    float dither = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
    c += dither / 255.0;
    gl_FragColor = vec4(clamp(c, 0.0, 1.0), 1.0);
}
