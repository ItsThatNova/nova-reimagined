#ifndef INCLUDE_SKY_COLORS
    #define INCLUDE_SKY_COLORS

    #ifdef OVERWORLD
        // Biome sky tint strength. 1.0 preserves vanilla sky tinting. 0.0 now means
        // no biome sky influence at all: all biomes collapse to the same neutral base
        // sky, removing both hue shift and biome-dependent brightening. >1.0 amplifies
        // deviation from that neutral baseline. Clamp to avoid negative channels when
        // extrapolating above 1.0.
        vec3 neutralSkySqrt = vec3(0.63, 0.67, 0.73);
        vec3 neutralSky = neutralSkySqrt * neutralSkySqrt;
        vec3 skyColorRaw = max(skyColor, vec3(0.0));
        vec3 skyColorSqrtRaw = sqrt(skyColorRaw);
        vec3 skyColorSqrt = max(mix(neutralSkySqrt, skyColorSqrtRaw, BIOME_CLEAR_SKY_I), vec3(0.0));
        vec3 skyColorTinted = max(mix(neutralSky, skyColorRaw, BIOME_CLEAR_SKY_I), vec3(0.0));
        // Doing these things because vanilla skyColor gets to 0 during a thunderstorm
        float invRainStrength2 = (1.0 - rainStrength) * (1.0 - rainStrength);
        vec3 skyColorM = mix(max(skyColorSqrt, vec3(0.63, 0.67, 0.73)), skyColorSqrt, invRainStrength2);
        vec3 skyColorM2 = mix(max(skyColorTinted, sunFactor * vec3(0.265, 0.295, 0.35)), skyColorTinted, invRainStrength2);

        // Biome-specific sky colour shifts — always active, scaled by BIOME_WEATHER_COLOR_I.
        vec3 nmscSnowM = inSnowy * vec3(-0.1, 0.3, 0.6)   * BIOME_WEATHER_COLOR_I;
        vec3 nmscDryM  = inDry   * vec3(-0.1, -0.2, -0.3) * BIOME_WEATHER_COLOR_I;
        vec3 ndscSnowM = inSnowy * vec3(-0.25, -0.01, 0.25) * BIOME_WEATHER_COLOR_I;
        vec3 ndscDryM  = inDry   * vec3(-0.05, -0.09, -0.1) * BIOME_WEATHER_COLOR_I;
        // Sky colour shift during rain removed — use Sky Color Multipliers in Atmosphere settings.
        vec3 nmscRainM = vec3(0.0), ndscRainM = vec3(0.0);
        vec3 nuscWeatherM = vec3(0.1, 0.0, 0.1);
        vec3 nmscWeatherM = vec3(-0.1, -0.4, -0.6) + vec3(0.0, 0.06, 0.12) * noonFactor;
        vec3 ndscWeatherM = vec3(-0.15, -0.3, -0.42) + vec3(0.0, 0.02, 0.08) * noonFactor;

        vec3 noonUpSkyColor     = pow(skyColorM, vec3(2.9)) * (vec3(0.85, 0.92, 0.81) + rainFactor * nuscWeatherM);
        vec3 noonMiddleSkyColor = pow(skyColorM, vec3(1.5)) * (vec3(1.3) + rainFactor * (nmscWeatherM + nmscRainM + nmscSnowM + nmscDryM))
                                + noonUpSkyColor * 0.65;
        vec3 noonDownSkyColor   = skyColorM * (vec3(0.9) + rainFactor * (ndscWeatherM + ndscRainM + ndscSnowM + ndscDryM))
                                + noonUpSkyColor * 0.25;

        vec3 sunsetUpSkyColor     = skyColorM2 * (vec3(0.72, 0.522, 0.47) + vec3(0.1, 0.2, 0.35) * rainFactor2);
        vec3 sunsetMiddleSkyColor = skyColorM2 * (vec3(1.8, 1.3, 1.2) + vec3(0.15, 0.25, -0.05) * rainFactor2);
        vec3 sunsetDownSkyColorP  = vec3(1.45, 0.86, 0.5) - vec3(0.8, 0.3, 0.0) * rainFactor;
        vec3 sunsetDownSkyColor   = sunsetDownSkyColorP * 0.5 + 0.25 * sunsetMiddleSkyColor;

        vec3 dayUpSkyColor     = mix(noonUpSkyColor, sunsetUpSkyColor, invNoonFactor2);
        vec3 dayMiddleSkyColor = mix(noonMiddleSkyColor, sunsetMiddleSkyColor, invNoonFactor2);
        vec3 dayDownSkyColor   = mix(noonDownSkyColor, sunsetDownSkyColor, invNoonFactor2);

        vec3 nightColFactor      = 0.9 * vec3(0.07, 0.14, 0.24) * (1.0 - 0.5 * rainFactor) + skyColorTinted;
        vec3 nightUpSkyColor     = pow(nightColFactor, vec3(0.90)) * 0.45;
        vec3 nightMiddleSkyColor = sqrt(nightUpSkyColor) * 0.65;
        vec3 nightDownSkyColor   = nightMiddleSkyColor * vec3(0.82, 0.82, 0.88);
    #endif

#endif //INCLUDE_SKY_COLORS