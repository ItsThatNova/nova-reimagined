#ifndef INCLUDE_LIGHT_AND_AMBIENT_COLORS
    #define INCLUDE_LIGHT_AND_AMBIENT_COLORS

    #if defined OVERWORLD
        #ifndef COMPOSITE1
            vec3 noonClearLightColor = vec3(0.65, 0.55, 0.375) * 2.05; //ground and cloud color
        #else
            vec3 noonClearLightColor = vec3(0.4, 0.75, 1.3); //light shaft color
        #endif
        // Derive ambient from a rain-compensated skyColor. Vanilla darkens the skyColor
        // uniform during rain and pushes it toward black in storms. Using raw skyColor
        // here would make clearAmbientColor already storm-dark before the intensity
        // slider applies — doubling the darkening. We mirror the skyColors.glsl approach:
        // floor the sqrt to a clear-sky minimum, mixing toward raw based on invRainFactor^2.
        // The floor is gated by eyeBrightnessM so it only activates where the player has
        // actual sky access. Underground, skyColor is naturally ~0 (no sky), and applying
        // the floor there would inject spurious ambient light into caves during rain.
        // Biome sky tint: at BIOME_CLEAR_SKY_I = 1.0 vanilla tinting, 0.0 = desaturated to
        // luminance (no biome hue shift), above 1.0 = amplified deviation. The rain path that
        // follows (rainFloorStrength) is unaffected — it has its own compensation logic.
        // Two declarations rather than declare-then-assign: GLSL forbids assignment statements
        // at file scope (only declarations with initialisers are legal here).
        vec3 neutralSkySqrtForAmb = vec3(0.63, 0.67, 0.73);
        vec3 skyColorSqrtForAmbRaw = sqrt(max(skyColor, vec3(0.0)));
        vec3 skyColorSqrtForAmb = max(mix(neutralSkySqrtForAmb, skyColorSqrtForAmbRaw, BIOME_CLEAR_SKY_I), vec3(0.0));
        float rainFloorStrength = (1.0 - invRainFactor * invRainFactor) * eyeBrightnessM;
        vec3 skyColorForAmb = pow(mix(skyColorSqrtForAmb, max(skyColorSqrtForAmb, vec3(0.63, 0.67, 0.73)), rainFloorStrength), vec3(2.0));
        vec3 noonClearAmbientColor = pow(skyColorForAmb, vec3(0.75)) * 0.85;

        #ifndef COMPOSITE1
            vec3 sunsetClearLightColor = pow(vec3(0.64, 0.45, 0.3), vec3(1.5 + invNoonFactor)) * 5.0; //ground and cloud color
        #else
            vec3 sunsetClearLightColor = pow(vec3(0.62, 0.39, 0.24), vec3(1.5 + invNoonFactor)) * 6.8; //light shaft color
        #endif
        vec3 sunsetClearAmbientColor   = noonClearAmbientColor * vec3(1.21, 0.92, 0.76) * 0.95;

        #if !defined COMPOSITE1 && !defined DEFERRED1
            vec3 nightClearLightColor = 0.9 * vec3(0.15, 0.14, 0.20) * (0.4 + vsBrightness * 0.4); //ground color
        #elif defined DEFERRED1
            vec3 nightClearLightColor = 0.9 * vec3(0.11, 0.14, 0.20); //cloud color
        #else
            vec3 nightClearLightColor = vec3(0.08, 0.12, 0.23); //light shaft color
        #endif
        vec3 nightClearAmbientColor   = 0.9 * vec3(0.09, 0.12, 0.17) * (1.55 + vsBrightness * 0.77);

        // Clear-weather intensity scalars are folded into the mix() blend declarations
        // below rather than applied as assignments — GLSL does not permit assignment
        // statements at file scope, only declarations. Folding them here keeps each
        // time-of-day fully independent: sunsetClearAmbientColor is derived from
        // noonClearAmbientColor above, so we never scale noonClearAmbientColor itself
        // (which would corrupt the dusk derivation). Instead both are scaled at the
        // point of blending where they are used as separate independent inputs.
        #ifndef COMPOSITE1
            float noonFactorDM = noonFactor; //ground and cloud color factor
        #else
            float noonFactorDM = noonFactor * noonFactor; //light shaft factor
        #endif
        vec3 dayLightColor   = mix(sunsetClearLightColor * CLEAR_DUSK_LIGHT_INTENSITY,     noonClearLightColor * CLEAR_DAY_LIGHT_INTENSITY,     noonFactorDM);
        vec3 dayAmbientColor = mix(sunsetClearAmbientColor * CLEAR_DUSK_AMBIENT_INTENSITY, noonClearAmbientColor * CLEAR_DAY_AMBIENT_INTENSITY, noonFactorDM);

        vec3 clearLightColor   = mix(nightClearLightColor * CLEAR_NIGHT_LIGHT_INTENSITY,     dayLightColor,   sunVisibility2);
        vec3 clearAmbientColor = mix(nightClearAmbientColor * CLEAR_NIGHT_AMBIENT_INTENSITY, dayAmbientColor, sunVisibility2);

        // Time-of-day weights: blend between night, dawn/dusk, and day.
        // duskWeight peaks when sun is up but not near noon (sunrise/sunset).
        float rainNightWeight = 1.0 - sunVisibility2;
        float rainDuskWeight  = sunVisibility2 * (1.0 - noonFactor);
        float rainDayWeight   = sunVisibility2 * noonFactor;

        // Blend rain and storm values per-slider based on thunderStrength.
        float thunderFactor = GetThunderFactor();

        // Warmth multipliers blended between rain and storm per time-of-day.
        // vec3(w, 1.0, 2.0-w): at w=1.0 neutral, below 1.0 cools, above 1.0 warms.
        float lightWarmthDayV   = mix(RAIN_DAY_LIGHT_WARMTH,   STORM_DAY_LIGHT_WARMTH,   thunderFactor);
        float lightWarmthDuskV  = mix(RAIN_DUSK_LIGHT_WARMTH,  STORM_DUSK_LIGHT_WARMTH,  thunderFactor);
        float lightWarmthNightV = mix(RAIN_NIGHT_LIGHT_WARMTH, STORM_NIGHT_LIGHT_WARMTH, thunderFactor);
        vec3 lightWarmthDay   = vec3(lightWarmthDayV,   1.0, 2.0 - lightWarmthDayV);
        vec3 lightWarmthDusk  = vec3(lightWarmthDuskV,  1.0, 2.0 - lightWarmthDuskV);
        vec3 lightWarmthNight = vec3(lightWarmthNightV, 1.0, 2.0 - lightWarmthNightV);

        float ambWarmthDayV   = mix(RAIN_DAY_AMBIENT_WARMTH,   STORM_DAY_AMBIENT_WARMTH,   thunderFactor);
        float ambWarmthDuskV  = mix(RAIN_DUSK_AMBIENT_WARMTH,  STORM_DUSK_AMBIENT_WARMTH,  thunderFactor);
        float ambWarmthNightV = mix(RAIN_NIGHT_AMBIENT_WARMTH, STORM_NIGHT_AMBIENT_WARMTH, thunderFactor);
        vec3 ambWarmthDay   = vec3(ambWarmthDayV,   1.0, 2.0 - ambWarmthDayV);
        vec3 ambWarmthDusk  = vec3(ambWarmthDuskV,  1.0, 2.0 - ambWarmthDuskV);
        vec3 ambWarmthNight = vec3(ambWarmthNightV, 1.0, 2.0 - ambWarmthNightV);

        // Intensity: time-of-day-weighted scalar, blended between rain and storm.
        float lightIntensity = mix(
            rainDayWeight * RAIN_DAY_LIGHT_INTENSITY   + rainDuskWeight * RAIN_DUSK_LIGHT_INTENSITY   + rainNightWeight * RAIN_NIGHT_LIGHT_INTENSITY,
            rainDayWeight * STORM_DAY_LIGHT_INTENSITY  + rainDuskWeight * STORM_DUSK_LIGHT_INTENSITY  + rainNightWeight * STORM_NIGHT_LIGHT_INTENSITY,
            thunderFactor);

        float ambIntensity = mix(
            rainDayWeight * RAIN_DAY_AMBIENT_INTENSITY  + rainDuskWeight * RAIN_DUSK_AMBIENT_INTENSITY  + rainNightWeight * RAIN_NIGHT_AMBIENT_INTENSITY,
            rainDayWeight * STORM_DAY_AMBIENT_INTENSITY + rainDuskWeight * STORM_DUSK_AMBIENT_INTENSITY + rainNightWeight * STORM_NIGHT_AMBIENT_INTENSITY,
            thunderFactor);

        // Rain/storm colors are derived from the clear-weather baseline.
        // Intensity sliders are multipliers: 1.0 = same as clear weather, 0.5 = half brightness.
        // Warmth is blended per time-of-day then applied as a hue tilt on top of the clear color.
        // No separate rain base colors — weather is expressed entirely as a departure from clear.
        vec3 lightWarmthBlended = lightWarmthDay * rainDayWeight + lightWarmthDusk * rainDuskWeight + lightWarmthNight * rainNightWeight;
        vec3 ambWarmthBlended   = ambWarmthDay   * rainDayWeight + ambWarmthDusk   * rainDuskWeight + ambWarmthNight   * rainNightWeight;

        vec3 rainLightColor   = lightIntensity * lightWarmthBlended * clearLightColor;
        vec3 rainAmbientColor = ambIntensity   * ambWarmthBlended   * clearAmbientColor;

        vec3 lightColor   = mix(clearLightColor,   rainLightColor,   rainFactor);
        vec3 ambientColor = mix(clearAmbientColor, rainAmbientColor, rainFactor);
    #elif defined NETHER
        vec3 lightColor   = vec3(0.0);
        vec3 ambientColor = (netherColor + 0.5 * lavaLightColor) * (0.9 + 0.45 * vsBrightness);
    #elif defined END
        vec3 endLightColor = vec3(0.68, 0.51, 1.07);
        vec3 endOrangeCol = vec3(1.0, 0.3, 0.0);
        float endLightBalancer = 0.2 * vsBrightness;
        vec3 lightColor    = endLightColor * (0.35 - endLightBalancer);
        vec3 ambientColor  = endLightColor * (0.2 + endLightBalancer);
    #endif

#endif //INCLUDE_LIGHT_AND_AMBIENT_COLORS