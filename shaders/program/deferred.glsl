/////////////////////////////////////
// Nova Reimagined by ItsThatNova  //
// Complementary Base by EminGT    //
/////////////////////////////////////

// Half-resolution SSAO prepass.
// Runs before deferred1 with depthtex0 fully populated.
// Computes AO at 0.5x resolution and writes it to colortex13 (RG16F).
// R stores AO, G stores the representative linear depth for stable upsampling.

//Common//
#include "/lib/common.glsl"

//////////Fragment Shader//////////Fragment Shader//////////Fragment Shader//////////
#ifdef FRAGMENT_SHADER

/* RENDERTARGETS: 13 */

noperspective in vec2 texCoord;

//Common Variables//
float farMinusNear = far - near;
vec2 view = vec2(viewWidth, viewHeight);
vec2 halfView = 0.5 * view;

//Common Functions//
float GetLinearDepth(float depth) {
    return (2.0 * near) / (far + near - depth * farMinusNear);
}

#if CELL_SSAO_QUALI > 0
    vec2 OffsetDist(float x, int s) {
        float n = fract(x * 1.414) * 3.1415 * 2.0; // full circle avoids half-ring gaps
        float r = sqrt(x / float(s));               // area-preserving spacing, no pow2
        return vec2(cos(n), sin(n)) * r;
    }

    float DoAmbientOcclusion(float z0, float linearZ0, vec2 fullTexCoord, float dither) {
        if (z0 < 0.56) return 1.0;
        float ao = 0.0;

        #if CELL_SSAO_QUALI == 2
            int samples = 4;
            float scm = 0.17; // reduced from 0.4 — sqrt distribution has ~2.4x larger effective radius than the old pow2 version
        #elif CELL_SSAO_QUALI == 3
            int samples = 12;
            float scm = 0.25; // reduced from 0.6 — same reason
        #endif

        #define SSAO_I_FACTOR 0.004

        float sampleDepth = 0.0, angle = 0.0, dist = 0.0;
        float fovScale = gbufferProjection[1][1];
        float distScale = max(farMinusNear * linearZ0 + near, 3.0);
        vec2 scale = vec2(scm / aspectRatio, scm) * fovScale / distScale;

        for (int i = 1; i <= samples; i++) {
            vec2 offset = OffsetDist(i + dither, samples) * scale;
            if (i % 2 == 0) offset.y = -offset.y;

            vec2 coord1 = fullTexCoord + offset;
            vec2 coord2 = fullTexCoord - offset;

            sampleDepth = GetLinearDepth(texture2D(depthtex0, coord1).r);
            float aosample = farMinusNear * (linearZ0 - sampleDepth) * 2.0;
            angle = clamp(0.5 - aosample, 0.0, 1.0);
            dist = clamp(0.5 * aosample - 1.0, 0.0, 1.0);

            sampleDepth = GetLinearDepth(texture2D(depthtex0, coord2).r);
            aosample = farMinusNear * (linearZ0 - sampleDepth) * 2.0;
            angle += clamp(0.5 - aosample, 0.0, 1.0);
            dist += clamp(0.5 * aosample - 1.0, 0.0, 1.0);

            ao += clamp(angle + dist, 0.0, 1.0);
        }
        ao /= samples;

        #define SSAO_IM SSAO_I * SSAO_I_FACTOR
        return pow(ao, SSAO_IM);
    }
#endif

//Includes//
#include "/lib/util/dither.glsl"

//Program//
void main() {
    float ssao = 1.0;
    float repLinearDepth = 1.0;

    #if CELL_SSAO_QUALI > 0
        // Derive the full-res 2x2 footprint covered by this half-res texel.
        ivec2 baseTexel = ivec2(floor(texCoord * view - vec2(0.5)));
        baseTexel = clamp(baseTexel, ivec2(0), ivec2(viewWidth - 2, viewHeight - 2));

        ivec2 texels[4] = ivec2[4](
            baseTexel,
            baseTexel + ivec2(1, 0),
            baseTexel + ivec2(0, 1),
            baseTexel + ivec2(1, 1)
        );

        int bestIndex = -1;
        float bestLinearDepth = 1.0;
        float bestDepth = 1.0;

        // Pick the nearest real surface in the 2x2 footprint to stabilise edges.
        for (int i = 0; i < 4; i++) {
            float depth = texelFetch(depthtex0, texels[i], 0).r;
            if (depth < 1.0) {
                float linearDepth = GetLinearDepth(depth);
                if (bestIndex == -1 || linearDepth < bestLinearDepth) {
                    bestIndex = i;
                    bestLinearDepth = linearDepth;
                    bestDepth = depth;
                }
            }
        }

        if (bestIndex != -1) {
            ivec2 repTexel = texels[bestIndex];
            vec2 repTexCoord = (vec2(repTexel) + 0.5) / view;
            repLinearDepth = bestLinearDepth;

            // Keep the AO pattern spatially stable. Do not rotate it every frame.
            float dither = texture2DLod(noisetex, texCoord * halfView / 128.0, 0.0).b;
            ssao = DoAmbientOcclusion(bestDepth, repLinearDepth, repTexCoord, dither);
        }
    #endif

    gl_FragData[0] = vec4(ssao, repLinearDepth, 0.0, 1.0);
}

#endif

//////////Vertex Shader//////////Vertex Shader//////////Vertex Shader//////////
#ifdef VERTEX_SHADER

noperspective out vec2 texCoord;

//Program//
void main() {
    gl_Position = ftransform();
    texCoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
}

#endif
