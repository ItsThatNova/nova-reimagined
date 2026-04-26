/////////////////////////////////////
// Nova Reimagined by ItsThatNova  //
// Complementary Base by EminGT    //
/////////////////////////////////////

//Common//
#include "/lib/common.glsl"

//////////Fragment Shader//////////Fragment Shader//////////Fragment Shader//////////
#ifdef FRAGMENT_SHADER

noperspective in vec2 texCoord;

//Pipeline Constants//
#include "/lib/pipelineSettings.glsl"

//Common Variables//
#if WORLD_BLUR > 0 && WORLD_BLUR == 2 && WB_DOF_FOCUS == 0
    uniform float centerDepthSmooth;
#endif

vec2 view = vec2(viewWidth, viewHeight);

#if WORLD_BLUR > 0
    const bool colortex3MipmapEnabled = true;
#endif

#if defined MC_ANISOTROPIC_FILTERING || COLORED_LIGHTING > 0 || WORLD_SPACE_REFLECTIONS > 0 && COLORED_LIGHTING == 0
    #define ANY_ERROR_MESSAGE
#endif

#ifdef MC_ANISOTROPIC_FILTERING
    #define OPTIFINE_AF_ERROR
#endif

#if COLORED_LIGHTING > 0 && defined MC_OS_MAC
    #define APPLE_ACT_ERROR
#endif

#if COLORED_LIGHTING > 0 && (!defined IS_IRIS || !defined IRIS_FEATURE_CUSTOM_IMAGES)
    #define OPTIFINE_ACT_ERROR
#endif

#if COLORED_LIGHTING > 0
    #define COORDINATES_ACT_ERROR
    #define SHADOWDISTANCE_ACT_ERROR
#endif

// WSR no longer requires ACT — the dependency check has been removed.
// WSR-only mode runs the scene voxelization without the colored lighting floodfill.

#if WORLD_SPACE_REFLECTIONS_INTERNAL > 0
    #include "/lib/voxelization/SSBOs/clearSSBOs.glsl"
#endif

//Common Functions//
float GetLinearDepth(float depth) {
    return (2.0 * near) / (far + near - depth * (far - near));
}


#if WORLD_BLUR > 0
    float GetWorldBlurCoC(float z1, float lViewPos0, float sunFactor) {
        if (z1 < 0.56) return 0.0;

        #if WORLD_BLUR == 1 // Distance Blur
            #ifdef OVERWORLD
                float dbMult;
                if (isEyeInWater == 0) {
                    dbMult = mix(WB_DB_NIGHT_I, WB_DB_DAY_I, sunFactor * eyeBrightnessM);
                    dbMult = mix(dbMult, WB_DB_RAIN_I, rainFactor * eyeBrightnessM);
                } else dbMult = WB_DB_WATER_I;
            #elif defined NETHER
                float dbMult = WB_DB_NETHER_I;
            #elif defined END
                float dbMult = WB_DB_END_I;
            #endif
            float blurDistance = max(lViewPos0 - WB_DB_START, 0.0);
            float coc = clamp(blurDistance * 0.001, 0.0, 0.1) * dbMult * 0.03;
        #elif WORLD_BLUR == 2 // Depth Of Field
            #if WB_DOF_FOCUS >= 0
                #if WB_DOF_FOCUS == 0
                    float centerDepthSmoothWb = centerDepthSmooth;
                #else
                    float centerDepthSmoothWb = (far * (WB_DOF_FOCUS - near)) / (WB_DOF_FOCUS * (far - near));
                #endif
                float coc = max(abs(z1 - centerDepthSmoothWb) * 0.125 * WB_DOF_I - 0.0001, 0.0);
            #elif WB_DOF_FOCUS == -1
                float coc = clamp(abs(lViewPos0 * 0.005 - pow2(vsBrightness)), 0.0, 0.1) * WB_DOF_I * 0.03;
            #endif
        #endif

        coc = coc / sqrt(coc * coc + 0.1);

        #ifdef WB_FOV_SCALED
            coc *= gbufferProjection[1][1] * 0.8;
        #endif

        return coc;
    }

    void ApplyWorldBlurPostTAA(inout vec3 color, vec2 uv) {
        float z1 = texelFetch(depthtex1, texelCoord, 0).r;
        float z0 = texelFetch(depthtex0, texelCoord, 0).r;

        vec3 upVecWb = normalize(gbufferModelView[1].xyz);
        const vec2 sunRotationDataWb = vec2(cos(sunPathRotation * 0.01745329251994), -sin(sunPathRotation * 0.01745329251994));
        #ifdef OVERWORLD
            float angWb = fract(timeAngle - 0.25);
            angWb = (angWb + (cos(angWb * 3.14159265358979) * -0.5 + 0.5 - angWb) / 3.0) * 6.28318530717959;
            vec3 sunVecWb = normalize((gbufferModelView * vec4(vec3(-sin(angWb), cos(angWb) * sunRotationDataWb) * 2000.0, 1.0)).xyz);
        #elif defined END
            vec3 sunVecWb = normalize((gbufferModelView * vec4(vec3(0.0, sunRotationDataWb * 2000.0), 1.0)).xyz);
        #else
            vec3 sunVecWb = vec3(0.0);
        #endif
        float SdotUWb = dot(sunVecWb, upVecWb);
        float sunFactorWb = SdotUWb < 0.0 ? clamp(SdotUWb + 0.375, 0.0, 0.75) / 0.75 : clamp(SdotUWb + 0.03125, 0.0, 0.0625) / 0.0625;

        vec4 screenPos = vec4(uv, z0, 1.0);
        vec4 viewPos = gbufferProjectionInverse * (screenPos * 2.0 - 1.0);
        viewPos /= viewPos.w;
        float lViewPos = length(viewPos.xyz);

        #if defined DISTANT_HORIZONS && defined NETHER
            float z0DH = texelFetch(dhDepthTex, texelCoord, 0).r;
            vec4 screenPosDH = vec4(uv, z0DH, 1.0);
            vec4 viewPosDH = dhProjectionInverse * (screenPosDH * 2.0 - 1.0);
            viewPosDH /= viewPosDH.w;
            lViewPos = min(lViewPos, length(viewPosDH.xyz));
        #endif

        float coc = GetWorldBlurCoC(z1, lViewPos, sunFactorWb);
        if (coc * 0.5 <= 1.0 / max(viewWidth, viewHeight)) return;

        vec2 dofScale = vec2(1.0, viewHeight / viewWidth);
        #ifdef WB_ANAMORPHIC
            dofScale *= vec2(0.5, 1.5);
        #endif

        float centerLinear = max(GetLinearDepth(z0) * far, 0.001);
        float depthTolerance = max(1.25, centerLinear * 0.018) + coc * far * 0.3;
        float lod = max(log2(viewHeight * aspectRatio * coc * 0.65 / 320.0), 0.0);

        vec2 offsets[18] = vec2[18](
            vec2( 0.0    ,  0.25  ),
            vec2(-0.2165 ,  0.125 ),
            vec2(-0.2165 , -0.125 ),
            vec2( 0.0    , -0.25  ),
            vec2( 0.2165 , -0.125 ),
            vec2( 0.2165 ,  0.125 ),
            vec2( 0.0    ,  0.5   ),
            vec2(-0.25   ,  0.433 ),
            vec2(-0.433  ,  0.25  ),
            vec2(-0.5    ,  0.0   ),
            vec2(-0.433  , -0.25  ),
            vec2(-0.25   , -0.433 ),
            vec2( 0.0    , -0.5   ),
            vec2( 0.25   , -0.433 ),
            vec2( 0.433  , -0.25  ),
            vec2( 0.5    ,  0.0   ),
            vec2( 0.433  ,  0.25  ),
            vec2( 0.25   ,  0.433 )
        );

        vec3 blurAccum = color;
        float weightSum = 1.0;

        #ifdef WB_CHROMATIC
            vec2 chromaticScale = uv - 0.5;
            chromaticScale = sign(chromaticScale) * sqrt(abs(chromaticScale));
            chromaticScale *= vec2(1.0, viewHeight / viewWidth);
            vec2 aberration = (15.0 / vec2(viewWidth, viewHeight)) * chromaticScale * coc;
        #endif

        for (int i = 0; i < 18; i++) {
            vec2 sampleCoord = uv + offsets[i] * coc * 0.00775 * dofScale;
            float sampleLinear = GetLinearDepth(texture2D(depthtex0, sampleCoord).r) * far;
            float depthDelta = abs(sampleLinear - centerLinear);
            float depthWeight = 1.0 - clamp(depthDelta / depthTolerance, 0.0, 1.0);
            depthWeight *= depthWeight;
            if (depthWeight < 0.0001) continue;

            #ifndef WB_CHROMATIC
                vec3 sampleColor = texture2DLod(colortex3, sampleCoord, lod).rgb;
            #else
                vec3 sampleColor = vec3(
                    texture2DLod(colortex3, sampleCoord + aberration, lod).r,
                    texture2DLod(colortex3, sampleCoord             , lod).g,
                    texture2DLod(colortex3, sampleCoord - aberration, lod).b
                );
            #endif
            blurAccum += sampleColor * depthWeight;
            weightSum += depthWeight;
        }

        color = blurAccum / weightSum;
    }
#endif

#if IMAGE_SHARPENING > 0
    vec2 viewD = 1.0 / vec2(viewWidth, viewHeight);

    #if SHARPENING_MODE == 1
        // AMD FidelityFX Contrast Adaptive Sharpening (CAS)
        // Core algorithm by Timothy Lottes, adapted for GLSL without upscaling.
        // Adaptive: high-contrast areas are sharpened less to avoid ringing/haloing.
        void SharpenImage(inout vec3 color, vec2 uv) {
            // Sample center and 4 cardinal neighbours
            vec3 a = texture2D(colortex3, uv + vec2( 0.0,     -viewD.y)).rgb; // N
            vec3 b = texture2D(colortex3, uv + vec2(-viewD.x,  0.0    )).rgb; // W
            vec3 c = color;                                                     // center
            vec3 d = texture2D(colortex3, uv + vec2( viewD.x,  0.0    )).rgb; // E
            vec3 e = texture2D(colortex3, uv + vec2( 0.0,      viewD.y)).rgb; // S

            // Min/max of the 5 samples per channel
            vec3 mnRGB = min(min(min(a, b), c), min(d, e));
            vec3 mxRGB = max(max(max(a, b), c), max(d, e));

            // Adaptive weight: reduces sharpening where contrast is already high.
            // clamp prevents division by zero on pure black.
            vec3 rcpMxRGB = 1.0 / max(mxRGB, 0.001);
            vec3 ampRGB = clamp(min(mnRGB, 2.0 - mxRGB) * rcpMxRGB, 0.0, 1.0);

            // IMAGE_SHARPENING 0-20 maps to 0.0-1.0 CAS strength (peak 0.0 to -0.125).
            float peak = -0.125 * (IMAGE_SHARPENING / 20.0);
            vec3 w = sqrt(ampRGB) * peak;

            // Apply filter and clamp to valid range
            color = max((c + w * (a + b + d + e)) / (1.0 + 4.0 * w), vec3(0.0));
        }
    #else
        // Original Complementary unsharp mask sharpener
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
#ifdef ANY_ERROR_MESSAGE
    #include "/lib/textRendering/textRenderer.glsl"

    void beginTextM(int textSize, vec2 offset) {
        float scale = 860;
        beginText(ivec2(vec2(scale * viewWidth / viewHeight, scale) * texCoord) / textSize, ivec2(0 + offset.x, scale / textSize - offset.y));
        text.bgCol = vec4(0.0);
    }
#endif

//Program//
void main() {
    vec2 texCoordM = texCoord;

    #ifdef UNDERWATER_DISTORTION
        if (isEyeInWater == 1)
            texCoordM += WATER_REFRACTION_INTENSITY * 0.00035 * sin((texCoord.x + texCoord.y) * 25.0 + frameTimeCounter * 3.0);
    #endif

    vec3 color = texture2D(colortex3, texCoordM).rgb;

    #if WORLD_BLUR > 0
        ApplyWorldBlurPostTAA(color, texCoordM);
    #endif

    #if CHROMA_ABERRATION > 0
        vec2 scale = vec2(1.0, viewHeight / viewWidth);
        vec2 aberration = (texCoordM - 0.5) * (2.0 / vec2(viewWidth, viewHeight)) * scale * CHROMA_ABERRATION;
        color.rb = vec2(texture2D(colortex3, texCoordM + aberration).r, texture2D(colortex3, texCoordM - aberration).b);
    #endif

    #ifdef OPTIFINE_AF_ERROR
        #include "/lib/textRendering/error_optifine_af.glsl"
    #elif defined APPLE_ACT_ERROR
        #include "/lib/textRendering/error_apple_act.glsl"
    #elif defined OPTIFINE_ACT_ERROR
        #include "/lib/textRendering/error_optifine_act.glsl"
    #elif defined WSR_MISSING_ACT_ERROR
        #include "/lib/textRendering/error_wsr_missing_act.glsl"
    #else
        #ifdef COORDINATES_ACT_ERROR
            ivec2 absCameraPositionIntXZ = abs(cameraPositionInt.xz);
            if (max(absCameraPositionIntXZ.x, absCameraPositionIntXZ.y) > 8388550) {
                #include "/lib/textRendering/error_coordinates_act.glsl"
            }
        #endif
        #ifdef SHADOWDISTANCE_ACT_ERROR
            if (COLORED_LIGHTING_INTERNAL > shadowDistance*2) {
                #include "/lib/textRendering/error_shadowdistance_act.glsl"
            }
        #endif
    #endif

    #if WORLD_SPACE_REFLECTIONS_INTERNAL > 0
        clearSSBOs();
    #endif

    #ifdef VIGNETTE_R
        vec2 texCoordMin = texCoordM.xy - 0.5;
        float vignette = 1.0 - dot(texCoordMin, texCoordMin) * (1.0 - GetLuminance(color));
        color *= vignette;
    #endif

    float dither = texture2DLod(noisetex, texCoord * view / 128.0, 0.0).b;
    color += vec3((dither - 0.25) / 128.0);

    /* DRAWBUFFERS:0 */
    gl_FragData[0] = vec4(color, 1.0);
}

#endif

//////////Vertex Shader//////////Vertex Shader//////////Vertex Shader//////////
#ifdef VERTEX_SHADER

noperspective out vec2 texCoord;

//Attributes//

//Common Variables//

//Common Functions//

//Includes//

//Program//
void main() {
    gl_Position = ftransform();
    texCoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
}

#endif