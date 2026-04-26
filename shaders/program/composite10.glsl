/////////////////////////////////////
// Nova Reimagined by ItsThatNova  //
// Complementary Base by EminGT    //
/////////////////////////////////////

// SMAA Pass 3 — Neighbourhood Blending
// Reads:  colortex3  (post-TAA color), colortex10 (blend weights)
// Writes: colortex3  (final antialiased output)

//Common//
#include "/lib/common.glsl"

//////////Fragment Shader//////////Fragment Shader//////////Fragment Shader//////////
#ifdef FRAGMENT_SHADER

noperspective in vec2 texCoord;
noperspective in vec4 smaaOffset;

uniform sampler2D colortex3;  // color input
uniform sampler2D colortex8; // blend weights

//Common Variables//
vec2 view = vec2(viewWidth, viewHeight);
#define SMAA_RT_METRICS vec4(1.0 / viewWidth, 1.0 / viewHeight, viewWidth, viewHeight)


#if IMAGE_SHARPENING > 0
    vec2 viewD = 1.0 / vec2(viewWidth, viewHeight);

    #if SHARPENING_MODE == 1
        // AMD FidelityFX Contrast Adaptive Sharpening (CAS)
        void SharpenImage(inout vec3 color, vec2 uv) {
            vec3 a = texture2D(colortex3, uv + vec2( 0.0,     -viewD.y)).rgb;
            vec3 b = texture2D(colortex3, uv + vec2(-viewD.x,  0.0    )).rgb;
            vec3 c = color;
            vec3 d = texture2D(colortex3, uv + vec2( viewD.x,  0.0    )).rgb;
            vec3 e = texture2D(colortex3, uv + vec2( 0.0,      viewD.y)).rgb;

            vec3 mnRGB = min(min(min(a, b), c), min(d, e));
            vec3 mxRGB = max(max(max(a, b), c), max(d, e));
            vec3 rcpMxRGB = 1.0 / max(mxRGB, 0.001);
            vec3 ampRGB = clamp(min(mnRGB, 2.0 - mxRGB) * rcpMxRGB, 0.0, 1.0);
            float peak = -0.125 * (IMAGE_SHARPENING / 20.0);
            vec3 w = sqrt(ampRGB) * peak;
            color = max((c + w * (a + b + d + e)) / (1.0 + 4.0 * w), vec3(0.0));
        }
    #else
        vec2 sharpenOffsets[4] = vec2[4](
            vec2( viewD.x,  0.0),
            vec2( 0.0,  viewD.x),
            vec2(-viewD.x,  0.0),
            vec2( 0.0, -viewD.x)
        );

        void SharpenImage(inout vec3 color, vec2 texCoordM) {
            #ifdef TAA
                float sharpenMult = IMAGE_SHARPENING;
            #else
                float sharpenMult = IMAGE_SHARPENING * 0.5;
            #endif
            float mult = 0.0125 * sharpenMult;
            color *= 1.0 + 0.05 * sharpenMult;

            for (int i = 0; i < 4; i++) {
                color -= texture2D(colortex3, texCoordM + sharpenOffsets[i]).rgb * mult;
            }
        }
    #endif
#endif


//Includes//
#ifdef SMAA
    #include "/lib/antialiasing/smaa.glsl"
#endif

//Program//
void main() {
    #ifdef SMAA
        vec4 color = SMAANeighborhoodBlendingPS(texCoord, smaaOffset, colortex3, colortex8);
    #else
        vec4 color = texture2D(colortex3, texCoord);
    #endif

    #if IMAGE_SHARPENING > 0
        SharpenImage(color.rgb, texCoord);
    #endif

    /* DRAWBUFFERS:3 */
    gl_FragData[0] = color;
}

#endif

//////////Vertex Shader//////////Vertex Shader//////////Vertex Shader//////////
#ifdef VERTEX_SHADER

noperspective out vec2 texCoord;
noperspective out vec4 smaaOffset;

//Common Variables//
vec2 view = vec2(viewWidth, viewHeight);
#define SMAA_RT_METRICS vec4(1.0 / viewWidth, 1.0 / viewHeight, viewWidth, viewHeight)

//Includes//
#ifdef SMAA
    #include "/lib/antialiasing/smaa.glsl"
#endif

//Program//
void main() {
    gl_Position = ftransform();
    texCoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;

    #ifdef SMAA
        SMAANeighborhoodBlendingVS(texCoord, smaaOffset);
    #endif
}

#endif
