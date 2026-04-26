/////////////////////////////////////
// Nova Reimagined by ItsThatNova  //
// Complementary Base by EminGT    //
/////////////////////////////////////

//Common//
#include "/lib/common.glsl"

//////////Fragment Shader//////////Fragment Shader//////////Fragment Shader//////////
#ifdef FRAGMENT_SHADER

flat in int mat;

in vec2 lmCoord;

flat in vec3 upVec, sunVec, northVec, eastVec;
in vec3 normal;
in vec3 playerPos;

in vec4 glColor;

//Pipeline Constants//

//Common Variables//
float NdotU = dot(normal, upVec);
float NdotUmax0 = max(NdotU, 0.0);
float SdotU = dot(sunVec, upVec);
float sunFactor = SdotU < 0.0 ? clamp(SdotU + 0.375, 0.0, 0.75) / 0.75 : clamp(SdotU + 0.03125, 0.0, 0.0625) / 0.0625;
float sunVisibility = clamp(SdotU + 0.0625, 0.0, 0.125) / 0.125;
float sunVisibility2 = sunVisibility * sunVisibility;
float shadowTimeVar1 = abs(sunVisibility - 0.5) * 2.0;
float shadowTimeVar2 = shadowTimeVar1 * shadowTimeVar1;
float shadowTime = shadowTimeVar2 * shadowTimeVar2;

vec2 lmCoordM = lmCoord;

mat4 gbufferProjection = dhProjection;
mat4 gbufferProjectionInverse = dhProjectionInverse;

#ifdef OVERWORLD
    vec3 lightVec = sunVec * ((timeAngle < 0.5325 || timeAngle > 0.9675) ? 1.0 : -1.0);
#else
    vec3 lightVec = sunVec;
#endif

//Includes//
#include "/lib/util/spaceConversion.glsl"
#include "/lib/util/dither.glsl"

#ifdef ATM_COLOR_MULTS
    #include "/lib/colors/colorMultipliers.glsl"
#endif

#ifdef TAA
    #include "/lib/antialiasing/jitter.glsl"
#endif

#define GBUFFERS_TERRAIN
    #include "/lib/lighting/mainLighting.glsl"
#undef GBUFFERS_TERRAIN

#ifdef SNOWY_WORLD
    #include "/lib/materials/materialMethods/snowyWorld.glsl"
#endif

#ifdef ANY_SURFACE_SNOW
    #define DH_TERRAIN
    #include "/lib/materials/materialMethods/leafSnow.glsl"
    #undef DH_TERRAIN
#endif

#ifdef DH_MAT_TEXTURES
uniform sampler2D dhLodGrassTex1;
uniform sampler2D dhLodGrassTex2;
uniform sampler2D dhLodGrassTex3;
uniform sampler2D dhLodGrassTex4;
uniform sampler2D dhLodGrassTex5;
uniform sampler2D dhLodGrassTex6;
uniform sampler2D dhLodGrassTex7;
uniform sampler2D dhLodGrassTex8;
uniform sampler2D ssdhSeasonMeta;
uniform sampler2D ssdhSeasonPhase;
uniform sampler2D dhLodSnowTex;
uniform sampler2D dhLodDirtTex;
uniform sampler2D dhLodStoneTex;
uniform sampler2D dhLodDeepslateTex;
uniform sampler2D dhLodSandTex;

vec2 DhRepeatUv(vec2 uv) {
    return fract(uv);
}

vec3 SampleDhTri(sampler2D texSampler, vec3 worldPos, vec3 worldNormal, float scale) {
    vec3 blend = pow(abs(normalize(worldNormal)), vec3(4.0));
    blend /= max(dot(blend, vec3(1.0)), 0.0001);

    vec2 uvX = DhRepeatUv(worldPos.zy / scale);
    vec2 uvY = DhRepeatUv(worldPos.xz / scale);
    vec2 uvZ = DhRepeatUv(worldPos.xy / scale);

    vec3 tx = texture2D(texSampler, uvX).rgb;
    vec3 ty = texture2D(texSampler, uvY).rgb;
    vec3 tz = texture2D(texSampler, uvZ).rgb;

    return tx * blend.x + ty * blend.y + tz * blend.z;
}

vec3 SampleDhTopBiased(sampler2D texSampler, vec3 worldPos, vec3 worldNormal, float scale) {
    vec3 tri = SampleDhTri(texSampler, worldPos, worldNormal, scale);
    vec3 top = texture2D(texSampler, DhRepeatUv(worldPos.xz / scale)).rgb;
    float topBlend = smoothstep(0.30, 0.80, clamp(worldNormal.y, 0.0, 1.0));
    return mix(tri, top, topBlend);
}

float DhGrassHash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float DhGrassVariantNoise(vec2 worldXZ) {
    vec2 p = worldXZ / DH_GRASS_VARIANT_PATCH_SCALE;
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);

    float a = DhGrassHash(i);
    float b = DhGrassHash(i + vec2(1.0, 0.0));
    float c = DhGrassHash(i + vec2(0.0, 1.0));
    float d = DhGrassHash(i + vec2(1.0, 1.0));

    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

vec2 DhGrassRotateUv(vec2 uv, float rotIndex) {
    if (rotIndex < 0.5) return uv;
    else if (rotIndex < 1.5) return vec2(uv.y, 1.0 - uv.x);
    else if (rotIndex < 2.5) return vec2(1.0 - uv.x, 1.0 - uv.y);
    else return vec2(1.0 - uv.y, uv.x);
}

vec2 DhGrassVariantUv(vec2 worldXZ, float scale, vec2 cellSeed, float variantIdx) {
    vec2 uvBase = worldXZ / scale;

    float ox = DhGrassHash(cellSeed + vec2(11.3 + variantIdx * 1.7, 2.1));
    float oy = DhGrassHash(cellSeed + vec2(3.7, 17.9 + variantIdx * 2.3));
    float rot = floor(DhGrassHash(cellSeed + vec2(23.1 + variantIdx, 29.7)) * 4.0);

    vec2 uv = fract(uvBase + vec2(ox, oy) * 8.0);
    return DhGrassRotateUv(uv, rot);
}

vec3 SampleDhGrassVariantByIndex(float idx, vec2 uv) {
    if      (idx < 0.5) return texture2D(dhLodGrassTex1, uv).rgb;
    else if (idx < 1.5) return texture2D(dhLodGrassTex2, uv).rgb;
    else if (idx < 2.5) return texture2D(dhLodGrassTex3, uv).rgb;
    else if (idx < 3.5) return texture2D(dhLodGrassTex4, uv).rgb;
    else if (idx < 4.5) return texture2D(dhLodGrassTex5, uv).rgb;
    else if (idx < 5.5) return texture2D(dhLodGrassTex6, uv).rgb;
    else if (idx < 6.5) return texture2D(dhLodGrassTex7, uv).rgb;
    else                return texture2D(dhLodGrassTex8, uv).rgb;
}

vec3 SampleDhGrassTop(vec2 worldXZ, float scale) {
    vec2 primaryCell = floor(worldXZ / DH_GRASS_VARIANT_PATCH_SCALE);
    float primaryIdx = floor(DhGrassHash(primaryCell + vec2(0.13, 0.71)) * 8.0);

    vec2 secondaryScale = vec2(DH_GRASS_VARIANT_PATCH_SCALE * 1.85);
    vec2 secondaryCell = floor((worldXZ + vec2(DH_GRASS_VARIANT_PATCH_SCALE * 0.5)) / secondaryScale);
    float secondaryIdx = floor(DhGrassHash(secondaryCell + vec2(7.91, 3.27)) * 8.0);
    if (secondaryIdx == primaryIdx) {
        secondaryIdx = mod(primaryIdx + 3.0, 8.0);
    }

    vec2 uvA = DhGrassVariantUv(worldXZ, scale, primaryCell, primaryIdx);
    vec2 uvB = DhGrassVariantUv(worldXZ, scale, secondaryCell + vec2(19.0, 37.0), secondaryIdx);

    vec3 primaryTex = SampleDhGrassVariantByIndex(primaryIdx, uvA);
    vec3 secondaryTex = SampleDhGrassVariantByIndex(secondaryIdx, uvB);

    float blendField = DhGrassVariantNoise(worldXZ * 0.65 + vec2(31.7, -14.2));
    float secondaryWeight = 0.18 + 0.22 * smoothstep(0.30, 0.72, blendField);

    return mix(primaryTex, secondaryTex, secondaryWeight);
}

vec3 SampleDhGrassHybrid(vec3 worldPos, vec3 worldNormal, float scale) {
    vec3 side = SampleDhTri(dhLodDirtTex, worldPos, worldNormal, scale);
    vec3 top  = SampleDhGrassTop(worldPos.xz, scale);
    float topBlend = smoothstep(0.35, 0.82, clamp(worldNormal.y, 0.0, 1.0));
    return mix(side, top, topBlend);
}

vec3 DhAdjustMaterialTex(vec3 texColor, int materialId) {
    float lift = 1.0;

    #ifdef DH_BLOCK_SNOW
        if (materialId == DH_BLOCK_SNOW) {
            lift = DH_MAT_EXP_SNOW;
        } else
    #endif
    if (materialId == DH_BLOCK_DIRT) {
        lift = DH_MAT_EXP_DIRT;
    } else if (materialId == DH_BLOCK_STONE) {
        lift = DH_MAT_EXP_STONE;
    } else if (materialId == DH_BLOCK_DEEPSLATE) {
        lift = DH_MAT_EXP_DEEPSLATE;
    } else if (materialId == DH_BLOCK_SAND) {
        lift = DH_MAT_EXP_SAND;
    }

    return clamp(clamp(texColor, 0.0, 1.0) * lift, 0.0, 2.0);
}

vec4 DhSeasonMeta() {
    return texture2D(ssdhSeasonMeta, vec2(0.5)).rgba;
}

float DhGrassSeasonTintStrength(vec4 seasonMeta) {
    return clamp(
        seasonMeta.r * DH_GRASS_TINT_SPRING_I +
        seasonMeta.g * DH_GRASS_TINT_SUMMER_I +
        seasonMeta.b * DH_GRASS_TINT_AUTUMN_I +
        seasonMeta.a * DH_GRASS_TINT_WINTER_I,
        0.0, 1.0
    );
}

float DhGrassSeasonHueShift(vec4 seasonMeta) {
    return seasonMeta.r * DH_GRASS_HUE_SPRING +
           seasonMeta.g * DH_GRASS_HUE_SUMMER +
           seasonMeta.b * DH_GRASS_HUE_AUTUMN +
           seasonMeta.a * DH_GRASS_HUE_WINTER;
}

float DhGrassSeasonSaturation(vec4 seasonMeta) {
    return max(
        seasonMeta.r * DH_GRASS_SAT_SPRING +
        seasonMeta.g * DH_GRASS_SAT_SUMMER +
        seasonMeta.b * DH_GRASS_SAT_AUTUMN +
        seasonMeta.a * DH_GRASS_SAT_WINTER,
        0.0
    );
}

float DhGrassSeasonExposure(vec4 seasonMeta) {
    return max(
        seasonMeta.r * DH_MAT_EXP_GRASS_SPRING +
        seasonMeta.g * DH_MAT_EXP_GRASS_SUMMER +
        seasonMeta.b * DH_MAT_EXP_GRASS_AUTUMN +
        seasonMeta.a * DH_MAT_EXP_GRASS_WINTER,
        0.0
    );
}

vec4 DhPhaseMeta() {
    return texture2D(ssdhSeasonPhase, vec2(0.5)).rgba;
}

int DhSeasonIndex(vec4 seasonMeta) {
    if (seasonMeta.r > 0.5) return 0;
    if (seasonMeta.g > 0.5) return 1;
    if (seasonMeta.b > 0.5) return 2;
    return 3;
}

int DhPhaseIndex(vec4 phaseMeta) {
    if (phaseMeta.r > 0.5) return 0;
    if (phaseMeta.g > 0.5) return 1;
    return 2;
}

float DhGrassPhaseHueShift(int seasonIdx, int phaseIdx) {
    if (seasonIdx == 0) {
        if (phaseIdx == 0) return DH_GRASS_HUE_EARLY_SPRING;
        if (phaseIdx == 1) return DH_GRASS_HUE_MID_SPRING;
        return DH_GRASS_HUE_LATE_SPRING;
    } else if (seasonIdx == 1) {
        if (phaseIdx == 0) return DH_GRASS_HUE_EARLY_SUMMER;
        if (phaseIdx == 1) return DH_GRASS_HUE_MID_SUMMER;
        return DH_GRASS_HUE_LATE_SUMMER;
    } else if (seasonIdx == 2) {
        if (phaseIdx == 0) return DH_GRASS_HUE_EARLY_AUTUMN;
        if (phaseIdx == 1) return DH_GRASS_HUE_MID_AUTUMN;
        return DH_GRASS_HUE_LATE_AUTUMN;
    } else {
        if (phaseIdx == 0) return DH_GRASS_HUE_EARLY_WINTER;
        if (phaseIdx == 1) return DH_GRASS_HUE_MID_WINTER;
        return DH_GRASS_HUE_LATE_WINTER;
    }
}

float DhGrassPhaseSaturation(int seasonIdx, int phaseIdx) {
    if (seasonIdx == 0) {
        if (phaseIdx == 0) return DH_GRASS_SAT_EARLY_SPRING;
        if (phaseIdx == 1) return DH_GRASS_SAT_MID_SPRING;
        return DH_GRASS_SAT_LATE_SPRING;
    } else if (seasonIdx == 1) {
        if (phaseIdx == 0) return DH_GRASS_SAT_EARLY_SUMMER;
        if (phaseIdx == 1) return DH_GRASS_SAT_MID_SUMMER;
        return DH_GRASS_SAT_LATE_SUMMER;
    } else if (seasonIdx == 2) {
        if (phaseIdx == 0) return DH_GRASS_SAT_EARLY_AUTUMN;
        if (phaseIdx == 1) return DH_GRASS_SAT_MID_AUTUMN;
        return DH_GRASS_SAT_LATE_AUTUMN;
    } else {
        if (phaseIdx == 0) return DH_GRASS_SAT_EARLY_WINTER;
        if (phaseIdx == 1) return DH_GRASS_SAT_MID_WINTER;
        return DH_GRASS_SAT_LATE_WINTER;
    }
}

vec3 DhApplyGrassHueSat(vec3 color, float hueShift, float satMul) {
    vec3 hsv = rgb2hsv(clamp(color, 0.0, 1.0));
    hsv.x = fract(hsv.x + hueShift + 1.0);
    hsv.y = clamp(hsv.y * satMul, 0.0, 1.0);
    return clamp(hsv2rgb(hsv), 0.0, 2.0);
}

vec3 DhSeasonalizeGrassTexture(vec3 texColor, vec3 dhBaseColor) {
    vec4 seasonMeta = DhSeasonMeta();
    vec4 phaseMeta = DhPhaseMeta();
    int seasonIdx = DhSeasonIndex(seasonMeta);
    int phaseIdx = DhPhaseIndex(phaseMeta);
    float tintStrength = DhGrassSeasonTintStrength(seasonMeta);
    float dhLum = max(dot(dhBaseColor, vec3(0.299, 0.587, 0.114)), 0.0001);
    vec3 dhChroma = clamp(dhBaseColor / dhLum, 0.55, 1.45);

    float texLum = max(dot(texColor, vec3(0.299, 0.587, 0.114)), 0.0001);
    vec3 seasonized = clamp(dhChroma * texLum, 0.0, 2.0);
    vec3 tinted = mix(texColor, seasonized, tintStrength);
    tinted = DhApplyGrassHueSat(tinted, DhGrassSeasonHueShift(seasonMeta), DhGrassSeasonSaturation(seasonMeta));
    tinted *= DhGrassSeasonExposure(seasonMeta);

    return DhApplyGrassHueSat(tinted, DhGrassPhaseHueShift(seasonIdx, phaseIdx), DhGrassPhaseSaturation(seasonIdx, phaseIdx));
}

vec3 ApplyDhProjectedTexture(vec3 baseColor, vec3 texColor, float strength, int materialId) {
    vec3 texTint = DhAdjustMaterialTex(texColor, materialId);

    if (materialId == DH_BLOCK_GRASS) {
        texTint = DhSeasonalizeGrassTexture(texTint, baseColor);
    }

    return mix(baseColor, texTint, clamp(strength, 0.0, 1.0));
}
#endif

//Program//
void main() {
    vec4 color = vec4(glColor.rgb, 1.0);

    vec3 screenPos = vec3(gl_FragCoord.xy / vec2(viewWidth, viewHeight), gl_FragCoord.z);
    #ifdef TAA
        vec3 viewPos = ScreenToView(vec3(TAAJitter(screenPos.xy, -0.5), screenPos.z));
    #else
        vec3 viewPos = ScreenToView(screenPos);
    #endif
    float lViewPos = length(playerPos);
    vec3 nViewPos = normalize(viewPos);
    float VdotU = dot(nViewPos, upVec);
    float VdotS = dot(nViewPos, sunVec);

    float dither = Bayer64(gl_FragCoord.xy);
    #ifdef TAA
        dither = fract(dither + goldenRatio * mod(float(frameCounter), 3600.0));
    #endif

    #ifdef ATM_COLOR_MULTS
        atmColorMult = GetAtmColorMult();
    #endif

    vec3 playerPosAlt = ViewToPlayer(viewPos); // AMD has problems with vertex playerPos and DH
    float lengthCylinder = max(length(playerPosAlt.xz), abs(playerPosAlt.y));

    bool noSmoothLighting = false, noDirectionalShading = false, noVanillaAO = false, centerShadowBias = false;
    int subsurfaceMode = 0;
    float smoothnessG = 0.0, smoothnessD = 0.0, highlightMult = 1.0, emission = 0.0, snowFactor = 1.0, snowMinNdotU = 0.0;
    vec3 normalM = normal, geoNormal = normal, shadowMult = vec3(1.0);    
    vec3 worldGeoNormal = normalize(ViewToPlayer(geoNormal * 10000.0));
    vec3 worldPos = playerPos + cameraPosition;
    
    if (mat == DH_BLOCK_LEAVES) {
        #include "/lib/materials/specificMaterials/terrain/leaves.glsl"
    } else if (mat == DH_BLOCK_GRASS) {
        smoothnessG = pow2(color.g) * 0.85;
    } else if (mat == DH_BLOCK_ILLUMINATED) {
        emission = 2.5;
    } else if (mat == DH_BLOCK_LAVA) {
        emission = 1.5;
    }

    #ifdef DH_MAT_TEXTURES
        {
            float texStrength = 1.0;

            {
                vec3 texColor = vec3(1.0);
                bool applyTex = false;

                #ifdef DH_TEX_GRASS
                if (!applyTex && mat == DH_BLOCK_GRASS) {
                    texColor = SampleDhGrassHybrid(worldPos, worldGeoNormal, DH_MAT_TEX_SCALE);
                    applyTex = true;
                }
                #endif
                #ifdef DH_TEX_SNOW
                #ifdef DH_BLOCK_SNOW
                if (!applyTex && mat == DH_BLOCK_SNOW) {
                    texColor = SampleDhTopBiased(dhLodSnowTex, worldPos, worldGeoNormal, DH_MAT_TEX_SCALE);
                    applyTex = true;
                }
                #endif
                #endif
                #ifdef DH_TEX_DIRT
                if (!applyTex && mat == DH_BLOCK_DIRT) {
                    texColor = SampleDhTri(dhLodDirtTex, worldPos, worldGeoNormal, DH_MAT_TEX_SCALE);
                    applyTex = true;
                }
                #endif
                #ifdef DH_TEX_STONE
                if (!applyTex && mat == DH_BLOCK_STONE) {
                    texColor = SampleDhTri(dhLodStoneTex, worldPos, worldGeoNormal, DH_MAT_TEX_SCALE);
                    applyTex = true;
                }
                #endif
                #ifdef DH_TEX_DEEPSLATE
                if (!applyTex && mat == DH_BLOCK_DEEPSLATE) {
                    texColor = SampleDhTri(dhLodDeepslateTex, worldPos, worldGeoNormal, DH_MAT_TEX_SCALE);
                    applyTex = true;
                }
                #endif
                #ifdef DH_TEX_SAND
                if (!applyTex && mat == DH_BLOCK_SAND) {
                    texColor = SampleDhTopBiased(dhLodSandTex, worldPos, worldGeoNormal, DH_MAT_TEX_SCALE);
                    applyTex = true;
                }
                #endif

                if (applyTex) {
                    color.rgb = ApplyDhProjectedTexture(color.rgb, texColor, texStrength, mat);
                }
            }
        }
    #endif

    #ifdef SNOWY_WORLD
        DoSnowyWorld(color, smoothnessG, highlightMult, smoothnessD, emission,
                     playerPos, lmCoord, snowFactor, snowMinNdotU, NdotU, subsurfaceMode);
    #endif

    #ifdef ANY_SURFACE_SNOW
        DoSurfaceSnow(color, smoothnessG, highlightMult, smoothnessD, emission,
                      playerPosAlt, lmCoord, snowMinNdotU, NdotU, subsurfaceMode, mat);
    #endif
    highlightMult *= 0.5 + 0.5 * pow2(1.0 - smoothstep(far, far * 1.5, lengthCylinder));
    #ifdef DH_OVERDRAW_PROTECTION
        // Hard near cutoff: no DH inside vanilla render space
        float dhNearCutoff = clamp(far - float(DH_OVERDRAW_DISTANCE), 32.0, far);
        if (lengthCylinder < dhNearCutoff) discard;

        // Dither fade-in: DH dissolves in just beyond vanilla render distance
        float dhFade = smoothstep(far * 0.86, far * 0.9, lengthCylinder);
        if (dhFade < dither) discard;
    #endif

    vec3 noisePos = floor((playerPos + cameraPosition) * 4.0 + 0.001) / 32.0;
    float noiseTexture = Noise3D(noisePos) + 0.5;
    float noiseFactor = max0(1.0 - 0.3 * dot(color.rgb, color.rgb));
    color.rgb *= pow(noiseTexture, 0.6 * noiseFactor);

    DoLighting(color, shadowMult, playerPos, viewPos, lViewPos, geoNormal, normalM, 0.5,
               worldGeoNormal, lmCoordM, noSmoothLighting, noDirectionalShading, noVanillaAO,
               centerShadowBias, subsurfaceMode, smoothnessG, highlightMult, emission);

    /* DRAWBUFFERS:0 */
    gl_FragData[0] = color;
}

#endif

//////////Vertex Shader//////////Vertex Shader//////////Vertex Shader//////////
#ifdef VERTEX_SHADER

flat out int mat;

out vec2 lmCoord;

flat out vec3 upVec, sunVec, northVec, eastVec;
out vec3 normal;
out vec3 playerPos;

out vec4 glColor;

//Attributes//

//Common Variables//

//Common Functions//

//Includes//
#ifdef TAA
    #include "/lib/antialiasing/jitter.glsl"
#endif

//Program//
void main() {
    gl_Position = ftransform();
    #ifdef TAA
        gl_Position.xy = TAAJitter(gl_Position.xy, gl_Position.w);
    #endif

    mat = dhMaterialId;

    lmCoord  = GetLightMapCoordinates();
    
    normal = normalize(gl_NormalMatrix * gl_Normal);
    upVec = normalize(gbufferModelView[1].xyz);
    eastVec = normalize(gbufferModelView[0].xyz);
    northVec = normalize(gbufferModelView[2].xyz);
    sunVec = GetSunVector();

    playerPos = (gbufferModelViewInverse * gl_ModelViewMatrix * gl_Vertex).xyz;

    glColor = gl_Color;
}

#endif
