#ifndef INCLUDE_CAVE_FACTOR
    #define INCLUDE_CAVE_FACTOR

    float GetCaveFactor() {
        // eyeBrightnessM is 0 in any enclosed space with no sky access, regardless of Y.
        // This makes cave fog work in the new 1.21 cave generation where large caves
        // regularly sit above Y=62, where the old Y-only formula returned 0.
        // The yFactor term prevents the effect firing at night above ground
        // (where eyeBrightnessM is also low but Y is high and open sky is overhead).
        float skyDark = 1.0 - eyeBrightnessM;
        float yFactor = clamp(1.0 - cameraPosition.y / (oceanAltitude * 2.5), 0.0, 1.0);
        return clamp(skyDark * (0.5 + 0.5 * yFactor), 0.0, 1.0);
    }
#endif