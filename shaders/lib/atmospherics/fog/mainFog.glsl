#ifdef ATM_COLOR_MULTS
    #include "/lib/colors/colorMultipliers.glsl"
#endif
#ifdef MOON_PHASE_INF_ATMOSPHERE
    #include "/lib/colors/moonPhaseInfluence.glsl"
#endif

#ifdef BORDER_FOG
    #ifdef OVERWORLD
        #include "/lib/atmospherics/sky.glsl"
    #elif defined NETHER
        #include "/lib/colors/skyColors.glsl"
    #endif

    void DoBorderFog(inout vec4 color, inout float skyFade, float lPos, float VdotU, float VdotS, float dither) {
        #ifdef OVERWORLD
            float fog = lPos / renderDistance;
            fog = pow2(pow2(fog));
            #ifndef DISTANT_HORIZONS
                fog = pow2(pow2(fog));
            #endif
            fog = 1.0 - exp(-3.0 * fog);
        #endif
        #ifdef NETHER
            float farM = min(renderDistance, NETHER_VIEW_LIMIT); // consistency9023HFUE85JG
            float fog = lPos / farM;
            fog = fog * 0.3 + 0.7 * pow(fog, 256.0 / max(farM, 256.0));
        #endif
        #ifdef END
            float fog = lPos / renderDistance;
            fog = pow2(pow2(fog));
            fog = 1.0 - exp(-3.0 * fog);
        #endif

        #ifdef IRIS_FEATURE_FADE_VARIABLE
            #if defined GBUFFERS_WATER || defined DEFERRED1
                float chunkFadeM = mix(1.0, chunkFade, pow2(clamp01(lPos * 0.015))); // don't do fade very close to the player
                fog = mix(1.0, fog, chunkFadeM);
            #endif
        #endif

        if (fog > 0.0) {
            fog = clamp(fog, 0.0, 1.0) * BORDER_FOG_I;

            #ifdef OVERWORLD
                vec3 fogColorM = GetSky(VdotU, VdotS, dither, true, false);
                float thunderFactor = GetThunderFactor();
                float bfNightWeight = 1.0 - sunVisibility2;
                float bfDuskWeight  = sunVisibility2 * (1.0 - noonFactor);
                float bfDayWeight   = sunVisibility2 * noonFactor;
                float borderFogBrightness = mix(
                    bfDayWeight   * RAIN_DAY_BORDER_FOG_BRIGHTNESS  +
                    bfDuskWeight  * RAIN_DUSK_BORDER_FOG_BRIGHTNESS +
                    bfNightWeight * RAIN_NIGHT_BORDER_FOG_BRIGHTNESS,
                    bfDayWeight   * STORM_DAY_BORDER_FOG_BRIGHTNESS  +
                    bfDuskWeight  * STORM_DUSK_BORDER_FOG_BRIGHTNESS +
                    bfNightWeight * STORM_NIGHT_BORDER_FOG_BRIGHTNESS,
                    thunderFactor);
                // Clear-weather border fog brightness — time-of-day weighted, blending
                // toward rain/storm value as rainFactor increases. At rainFactor=0 the
                // clear scalar applies exclusively; at rainFactor=1 it's fully replaced
                // by the weather value, matching how sky brightness works.
                float clearBorderFogBrightness =
                    bfDayWeight   * CLEAR_DAY_BORDER_FOG_BRIGHTNESS  +
                    bfDuskWeight  * CLEAR_DUSK_BORDER_FOG_BRIGHTNESS +
                    bfNightWeight * CLEAR_NIGHT_BORDER_FOG_BRIGHTNESS;
                fogColorM *= mix(clearBorderFogBrightness, borderFogBrightness, rainFactor);

                if (isEyeInWater == 1) {
                    float uwbfNightWeight = 1.0 - sunVisibility2;
                    float uwbfDuskWeight  = sunVisibility2 * (1.0 - noonFactor);
                    float uwbfDayWeight   = sunVisibility2 * noonFactor;
                    float underwaterBorderFogBrightness =
                        uwbfDayWeight   * UNDERWATERBORDERFOG_DAY_BRIGHTNESS   * 0.01 +
                        uwbfDuskWeight  * UNDERWATERBORDERFOG_DUSK_BRIGHTNESS  * 0.01 +
                        uwbfNightWeight * UNDERWATERBORDERFOG_NIGHT_BRIGHTNESS * 0.01;
                    fogColorM *= underwaterBorderFogBrightness;
                }
            #elif defined NETHER
                vec3 fogColorM = netherColor;
            #else
                vec3 fogColorM = endSkyColor;
            #endif

            #ifdef ATM_COLOR_MULTS
                fogColorM *= atmColorMult;
            #endif
            #ifdef MOON_PHASE_INF_ATMOSPHERE
                fogColorM *= moonPhaseInfluence;
            #endif

            color = mix(color, vec4(fogColorM, 0.0), fog);

            #ifndef GBUFFERS_WATER
                skyFade = fog;
            #else
                skyFade = fog * (1.0 - isEyeInWater);
            #endif
        }
    }
#endif

#ifdef CAVE_FOG
    #include "/lib/atmospherics/fog/caveFactor.glsl"

    void DoCaveFog(inout vec4 color, float lViewPos) {
        float fog = clamp(GetCaveFactor() * (0.9 - 0.9 * exp(-lViewPos * 0.015 * CAVE_FOG_I)), 0.0, 1.0);
        color = mix(color, vec4(caveFogColor, 0.0), fog);
    }
#endif

#ifdef ATMOSPHERIC_FOG
    #include "/lib/colors/lightAndAmbientColors.glsl"
    #include "/lib/colors/skyColors.glsl"

    // SRATA: Atm. fog starts reducing above this altitude
    // CRFTM: Atm. fog continues reducing for this meters
    #ifdef OVERWORLD
        #define atmFogSRATA ATM_FOG_ALTITUDE + 0.1
        #ifndef DISTANT_HORIZONS
            float atmFogCRFTM = 60.0;
        #else
            float atmFogCRFTM = 90.0;
        #endif

        vec3 GetAtmFogColor(float altitudeFactorRaw, float VdotS) {
            float nightFogMult = 2.5 - 0.625 * max(pow2(pow2(altitudeFactorRaw)), rainFactor);
            float dayNightFogBlend = pow(invNightFactor, 4.0 - VdotS - 2.5 * sunVisibility2);
            return mix(
                nightUpSkyColor * (nightFogMult - dayNightFogBlend * nightFogMult),
                dayDownSkyColor * (0.9 + 0.3 * noonFactor),
                dayNightFogBlend
            );
        }
    #else
        float atmFogSRATA = 55.1;
        float atmFogCRFTM = 30.0;
    #endif

    float GetAtmFogAltitudeFactor(float altitude) {
        float altitudeFactor = pow2(1.0 - clamp(altitude - atmFogSRATA, 0.0, atmFogCRFTM) / atmFogCRFTM);
        #ifndef LIGHTSHAFTS_ACTIVE
            altitudeFactor = mix(altitudeFactor, 1.0, rainFactor * 0.2);
        #endif
        return altitudeFactor;
    }

    // Analytic integral of exp(-max(y - H, 0) / S) along a view ray.
    // Density is held at peak below H and falls off exponentially above it.
    // Shared by both the upper atmospheric layer and the ground fog layer so
    // both are physically consistent and can be tuned against each other.
    float FogAirmass(float y0, float y1, float rayLen, float H, float S) {
        float dy = abs(y1 - y0);
        if (dy < 0.001) {
            return rayLen * exp(-max(y0 - H, 0.0) / S);
        }
        float ya = min(y0, y1);
        float yb = max(y0, y1);
        float altIntegral;
        if (yb <= H) {
            altIntegral = yb - ya;
        } else if (ya >= H) {
            altIntegral = S * (exp(-max(ya - H, 0.0) / S) - exp(-(yb - H) / S));
        } else {
            altIntegral = (H - ya) + S * (1.0 - exp(-(yb - H) / S));
        }
        return altIntegral * rayLen / dy;
    }

    void GetAtmosphericFog(out float fogOut, out vec3 fogColorOut, vec3 playerPos, float lViewPos, float VdotS) {
        float worldY0 = cameraPosition.y;
        float worldY1 = playerPos.y + cameraPosition.y;

        #ifndef DISTANT_HORIZONS
            float renDisFactor = min1(192.0 / renderDistance);

            #if ATM_FOG_DISTANCE != 100
                #define ATM_FOG_DISTANCE_M 100.0 / ATM_FOG_DISTANCE;
                renDisFactor *= ATM_FOG_DISTANCE_M;
            #endif

            float thunderFactor = GetThunderFactor();
            // fogRainFactor: attenuate all rain fog contributions by cave depth so weather
            // settings have no effect underground. GetCaveFactor() returns 0 on the surface
            // and 1 in fully enclosed caves; partial values handle near-entrance gradients.
            // The #ifdef guard is required because GetCaveFactor() is only defined when
            // CAVE_FOG is active.
            #ifdef CAVE_FOG
                float fogRainFactor = rainFactor * (1.0 - GetCaveFactor());
            #else
                float fogRainFactor = rainFactor;
            #endif
            float rbf = fogRainFactor * RAIN_BASE_FOG;
            float invRbf = 1.0 - rbf;

            // Analytic height-fog integral — upper atmospheric layer (Rayleigh-like).
            // ATM_FOG_ALTITUDE is the falloff start; atmFogCRFTM is the scale height
            // (60 blocks standard, 90 with DH). Using FogAirmass means the upper layer
            // is physically consistent with the ground layer: a horizontal ray low in
            // the scene accumulates more density than one angled upward, giving the
            // eye genuine altitude-based depth cues rather than a flat distance haze.
            // Coefficient 0.010 calibrated to broadly match the old visual feel at
            // default ATM_FOG_MULT and typical render distances.
            float atmH = float(ATM_FOG_ALTITUDE) + 0.1;
            float airmass = FogAirmass(worldY0, worldY1, lViewPos, atmH, atmFogCRFTM);
            float atmDensity = max(ATM_FOG_MULT - 0.1 - 0.15 * invRbf, 0.0) * renDisFactor * 0.010;
            float fog = 1.0 - exp(-atmDensity * airmass);
        #else
            float thunderFactor = GetThunderFactor();
            #ifdef CAVE_FOG
                float fogRainFactor = rainFactor * (1.0 - GetCaveFactor());
            #else
                float fogRainFactor = rainFactor;
            #endif
            float rbf = fogRainFactor * RAIN_BASE_FOG;
            float invRbf = 1.0 - rbf;
            float fog = pow2(1.0 - exp(-max0(lViewPos - 40.0) * (0.7 + 0.7 * rbf) / ATM_FOG_DISTANCE));
            fog *= ATM_FOG_MULT - 0.1 - 0.15 * invRbf;
        #endif

        // altitudeFactorRaw is retained for GetAtmFogColor; the density is now
        // handled by the airmass integral so no fog *= altitudeFactor multiplication.
        float altitudeFactorRaw = GetAtmFogAltitudeFactor(worldY1);

        #ifdef OVERWORLD
            // Atmospheric fog density during rain — driven by RAIN_X_ATM_FOG sliders.
            // Default 0.0 matches original Style 1 (no extra fog).
            // Biome-specific fog (snowy/dry) adds on top, scaled by BIOME_WEATHER_FOG_I.
            // At 0.0 biome weather adds no extra fog. At 1.0 full original effect.
            float rainTimedAF  = mix(RAIN_NIGHT_ATM_FOG,  mix(RAIN_DUSK_ATM_FOG,  RAIN_DAY_ATM_FOG,  noonFactor), sunVisibility2);
            float stormTimedAF = mix(STORM_NIGHT_ATM_FOG, mix(STORM_DUSK_ATM_FOG, STORM_DAY_ATM_FOG, noonFactor), sunVisibility2);
            rainTimedAF = mix(rainTimedAF, stormTimedAF, thunderFactor);
            float biomeFog     = max(inSnowy, inDry) * BIOME_WEATHER_FOG_I;
            float atmFogFactor = clamp(rainTimedAF + biomeFog, 0.0, 2.0);
            #ifndef DISTANT_HORIZONS
                if (isEyeInWater == 0 && atmFogFactor > 0.001) {
                    float fogFactor = 4.0 + 2.0 * inDry * BIOME_WEATHER_FOG_I;
                    fogFactor *= 0.5 + 0.5 * sunVisibility;
                    float fogIntense = pow2(1.0 - exp(-lViewPos * fogFactor / ATM_FOG_DISTANCE));
                    fog = mix(fog, fogIntense, 0.8 * fogRainFactor * atmFogFactor);
                }
            #endif

            #ifdef CAVE_FOG
                fog *= 0.2 + 0.8 * sqrt2(eyeBrightnessM);
                fog *= 1.0 - GetCaveFactor();
            #else
                fog *= eyeBrightnessM;
            #endif
        #else
            fog *= 0.5;
        #endif

        fog = clamp(fog, 0.0, 1.0);
        fogOut = fog;
        fogColorOut = vec3(0.0);
        if (fog > 0.0) {
            #ifdef OVERWORLD
                vec3 fogColorM = GetAtmFogColor(altitudeFactorRaw, VdotS);

                // Per-time-of-day fog colour brightness — mirrors border fog pattern.
                float atmFogBrightClear = mix(CLEAR_NIGHT_ATM_FOG_BRIGHTNESS,
                    mix(CLEAR_DUSK_ATM_FOG_BRIGHTNESS, CLEAR_DAY_ATM_FOG_BRIGHTNESS, noonFactor),
                    sunVisibility2);
                float atmFogBrightRain  = mix(RAIN_NIGHT_ATM_FOG_BRIGHTNESS,
                    mix(RAIN_DUSK_ATM_FOG_BRIGHTNESS,  RAIN_DAY_ATM_FOG_BRIGHTNESS,  noonFactor),
                    sunVisibility2);
                float atmFogBrightStorm = mix(STORM_NIGHT_ATM_FOG_BRIGHTNESS,
                    mix(STORM_DUSK_ATM_FOG_BRIGHTNESS, STORM_DAY_ATM_FOG_BRIGHTNESS, noonFactor),
                    sunVisibility2);
                fogColorM *= mix(atmFogBrightClear,
                    mix(atmFogBrightRain, atmFogBrightStorm, thunderFactor),
                    fogRainFactor);
            #else
                vec3 fogColorM = endSkyColor * 1.5;
            #endif

            #ifdef ATM_COLOR_MULTS
                fogColorM *= atmColorMult;
            #endif
            #ifdef MOON_PHASE_INF_ATMOSPHERE
                fogColorM *= moonPhaseInfluence;
            #endif

            fogColorOut = fogColorM;
        }
    }

    #if defined OVERWORLD && GROUND_FOG_DENSITY > 0
        void GetGroundFog(out float fogOut, out vec3 fogColorOut, vec3 playerPos, float lViewPos, float VdotS) {
            float worldY0 = cameraPosition.y;
            float worldY1 = playerPos.y + cameraPosition.y;

            // Reuses FogAirmass with the ground layer's own height and scale height —
            // tight exponential falloff concentrated near GROUND_FOG_HEIGHT, virtually
            // absent well above it. Contrast with the upper layer's large scale height
            // (atmFogCRFTM) which keeps haze present at mid-altitude.
            float airmass = FogAirmass(worldY0, worldY1, lViewPos,
                                       float(GROUND_FOG_HEIGHT),
                                       max(float(GROUND_FOG_SCALE_H), 1.0));

            // Weather-override density: rain/storm values replace the base clear density
            // rather than stacking on top of it, using the same time-of-day blending
            // pattern as atmospheric fog. fogRainFactor is cave-attenuated so weather
            // settings have no effect underground (same guard as GetAtmosphericFog).
            float thunderFactor = GetThunderFactor();
            #ifdef CAVE_FOG
                float caveFac       = GetCaveFactor();
                float fogRainFactor = rainFactor * (1.0 - caveFac);
            #else
                float caveFac       = 0.0;
                float fogRainFactor = rainFactor;
            #endif
            float rainGF    = mix(float(RAIN_NIGHT_GROUND_FOG),  mix(float(RAIN_DUSK_GROUND_FOG),  float(RAIN_DAY_GROUND_FOG),  noonFactor), sunVisibility2);
            float stormGF   = mix(float(STORM_NIGHT_GROUND_FOG), mix(float(STORM_DUSK_GROUND_FOG), float(STORM_DAY_GROUND_FOG), noonFactor), sunVisibility2);
            float weatherGF = mix(rainGF, stormGF, thunderFactor);
            float effectiveDensity = mix(float(GROUND_FOG_DENSITY), weatherGF, fogRainFactor);

            // 2e-3 / GROUND_FOG_DISTANCE: at default (100) equals 2e-5, giving ~45% fog
            // at 300 blocks horizontal. Lower values spread the layer further; higher
            // values compress it closer, independent of density.
            float fog = 1.0 - exp(-effectiveDensity * (2e-3 / float(GROUND_FOG_DISTANCE)) * airmass);

            // Same eye-brightness and cave gating as the upper atmospheric layer
            #ifdef CAVE_FOG
                fog *= 0.2 + 0.8 * sqrt2(eyeBrightnessM);
                fog *= 1.0 - caveFac;
            #else
                fog *= eyeBrightnessM;
            #endif

            // Hard start: fog is exactly zero before GROUND_FOG_START blocks.
            // The transition window is 20% of the start distance (min 1 block)
            // so there is no sharp edge without the fog bleeding back toward zero.
            // At GROUND_FOG_START=0: smoothstep(0, 1, lViewPos) — no-op for any
            // real geometry, preserving the original behaviour.
            float gfStart = float(GROUND_FOG_START);
            fog *= smoothstep(gfStart, gfStart + max(gfStart * 0.2, 1.0), lViewPos);

            fog = clamp(fog, 0.0, 1.0);

            fogOut = fog;
            fogColorOut = vec3(0.0);
            if (fog > 0.0) {
                // Sky-toned color from the existing upper-layer function (altitude factor 1 = ground level)
                vec3 atmColor = GetAtmFogColor(1.0, VdotS);

                // Warm neutral: slightly warm horizon tone during day, cool grey at night
                vec3 warmNeutral = mix(
                    nightUpSkyColor * 2.0,
                    dayDownSkyColor * vec3(1.1, 1.0, 0.82) * (0.9 + 0.3 * noonFactor),
                    pow(invNightFactor, 2.0)
                );

                vec3 fogColorM = mix(atmColor, warmNeutral, GROUND_FOG_WARMTH * 0.01);

                // Forward scattering: warms and brightens the ground layer toward the sun.
                // pow3 lobe gives a tight directional burst; suppressed at night and in rain.
                float forwardScatter = pow(max(VdotS, 0.0), 3.0) * sunVisibility2 * (1.0 - rainFactor);
                fogColorM += dayDownSkyColor * vec3(1.1, 1.0, 0.7) * (0.35 * forwardScatter);

                // Per-time-of-day fog colour brightness — mirrors border fog and atm fog pattern.
                float gfBrightClear = mix(CLEAR_NIGHT_GROUND_FOG_BRIGHTNESS,
                    mix(CLEAR_DUSK_GROUND_FOG_BRIGHTNESS, CLEAR_DAY_GROUND_FOG_BRIGHTNESS, noonFactor),
                    sunVisibility2);
                float gfBrightRain  = mix(RAIN_NIGHT_GROUND_FOG_BRIGHTNESS,
                    mix(RAIN_DUSK_GROUND_FOG_BRIGHTNESS,  RAIN_DAY_GROUND_FOG_BRIGHTNESS,  noonFactor),
                    sunVisibility2);
                float gfBrightStorm = mix(STORM_NIGHT_GROUND_FOG_BRIGHTNESS,
                    mix(STORM_DUSK_GROUND_FOG_BRIGHTNESS, STORM_DAY_GROUND_FOG_BRIGHTNESS, noonFactor),
                    sunVisibility2);
                fogColorM *= mix(gfBrightClear,
                    mix(gfBrightRain, gfBrightStorm, thunderFactor),
                    fogRainFactor);

                #ifdef ATM_COLOR_MULTS
                    fogColorM *= atmColorMult;
                #endif
                #ifdef MOON_PHASE_INF_ATMOSPHERE
                    fogColorM *= moonPhaseInfluence;
                #endif

                fogColorOut = fogColorM;
            }
        }
    #endif // OVERWORLD && GROUND_FOG_DENSITY > 0
#endif // ATMOSPHERIC_FOG

#include "/lib/atmospherics/fog/waterFog.glsl"

void DoWaterFog(inout vec4 color, float lViewPos) {
    float fog = GetWaterFog(lViewPos);

    float uwfNightWeight = 1.0 - sunVisibility2;
    float uwfDuskWeight  = sunVisibility2 * (1.0 - noonFactor);
    float uwfDayWeight   = sunVisibility2 * noonFactor;
    float uwFogBrightMult = uwfDayWeight   * UNDERWATERFOG_DAY_BRIGHTNESS   * 0.01
                          + uwfDuskWeight  * UNDERWATERFOG_DUSK_BRIGHTNESS  * 0.01
                          + uwfNightWeight * UNDERWATERFOG_NIGHT_BRIGHTNESS * 0.01;

    color = mix(color, vec4(waterFogColor * uwFogBrightMult, 0), fog);
}

void DoLavaFog(inout vec4 color, float lViewPos) {
    float fog = (lViewPos * 3.0 - gl_Fog.start) * gl_Fog.scale;

    #ifdef LESS_LAVA_FOG
        fog = sqrt(fog) * 0.4;
    #endif

    fog = 1.0 - exp(-fog);

    fog = clamp(fog, 0.0, 1.0);
    color = mix(color, vec4(fogColor * 5.0, 0.0), fog);
}

void DoPowderSnowFog(inout vec4 color, float lViewPos) {
    float fog = lViewPos;

    #ifdef LESS_LAVA_FOG
        fog = sqrt(fog) * 0.4;
    #endif

    fog *= fog;
    fog = 1.0 - exp(-fog);

    fog = clamp(fog, 0.0, 1.0);
    color = mix(color, vec4(fogColor, 0.0), fog);
}

void DoBlindnessFog(inout vec4 color, float lViewPos) {
    float fog = lViewPos * 0.3 * blindness;
    fog *= fog;
    fog = 1.0 - exp(-fog);

    fog = clamp(fog, 0.0, 1.0);
    color *= 1.0 - fog;
}

void DoDarknessFog(inout vec4 color, float lViewPos) {
    float fog = lViewPos * 0.075 * darknessFactor;
    fog *= fog;
    fog *= fog;
    color *= exp(-fog);
}

void DoFog(inout vec4 color, inout float skyFade, float lViewPos, vec3 playerPos, float VdotU, float VdotS, float dither, bool isReflection, float lBlockPos) {
    #ifdef ATMOSPHERIC_FOG
        float lViewPosAtm = lViewPos;
        // Reduce fog if the reflecting block is already behind fog, and fogging the reflection would result in too much fog
        if (isReflection) lViewPosAtm *= 0.2 + 0.8 * sqrt1(max0(1.0 - lBlockPos / lViewPos));

        float atmFog = 0.0; vec3 atmFogColor = vec3(0.0);
        GetAtmosphericFog(atmFog, atmFogColor, playerPos, lViewPosAtm, VdotS);

        float groundFog = 0.0; vec3 groundFogColor = vec3(0.0);
        #if defined OVERWORLD && GROUND_FOG_DENSITY > 0
            GetGroundFog(groundFog, groundFogColor, playerPos, lViewPosAtm, VdotS);
        #endif

        // Multiplicative transmittance compositing: both layers extinguish scene light
        // independently. Ground layer is nearer (scene → ground fog → atm haze), so
        // ground scatter is attenuated by atm transmittance before reaching the eye.
        float atmTrans    = 1.0 - atmFog;
        float groundTrans = 1.0 - groundFog;
        float combinedTrans = atmTrans * groundTrans;
        float combinedFog   = 1.0 - combinedTrans;

        if (combinedFog > 0.0) {
            vec3 combinedFogColor = (atmFogColor * atmFog + groundFogColor * groundFog * atmTrans)
                                    / combinedFog;
            color = mix(color, vec4(combinedFogColor, 0.0), combinedFog);
        }
    #endif
    // Cave fog runs after atmospheric fog so it has final say on underground appearance.
    // Previously it ran first and got washed out by the sky-colored atmospheric fog on top.
    #ifdef CAVE_FOG
        DoCaveFog(color, lViewPos);
    #endif
    #ifdef BORDER_FOG
        DoBorderFog(color, skyFade, max(length(playerPos.xz), abs(playerPos.y)), VdotU, VdotS, dither);
    #endif

    if (isEyeInWater == 1) DoWaterFog(color, lViewPos);
    else if (isEyeInWater == 2) DoLavaFog(color, lViewPos);
    else if (isEyeInWater == 3) DoPowderSnowFog(color, lViewPos);

    if (blindness > 0.00001) DoBlindnessFog(color, lViewPos);
    if (darknessFactor > 0.00001) DoDarknessFog(color, lViewPos);
}