smoothnessG = 0.2;
highlightMult = 1.0;
smoothnessD = 0.05;

#ifdef GBUFFERS_TERRAIN
    DoBrightBlockTweaks(color.rgb, 0.5, shadowMult, highlightMult);
#endif

#if RAIN_PUDDLES >= 1
    noPuddles = 1.0;
#endif