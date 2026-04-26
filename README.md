# Nova Reimagined

**Nova Reimagined** is a Minecraft Java Edition shader pack by [ItsThatNova](https://github.com/ItsThatNova), built on top of [Complementary Reimagined](https://www.complementary.dev) by EminGT.

It extends Complementary's foundation with a suite of original systems — a complete procedural snow pipeline, full 3-pass SMAA, a rewritten cell/toon lighting mode, seven alternative tonemap operators, a greatly expanded fog and weather control system, and deep Distant Horizons integration.

---

## Requirements

| Requirement | Version |
|---|---|
| Minecraft Java Edition | 1.21.1 (primary target; 1.21.x compatible) |
| Mod loader | Fabric |
| Shader loader | [Iris Shaders](https://irisshaders.dev) ≥ 1.7.x |
| Optional | [Distant Horizons](https://modrinth.com/mod/distanthorizons) for extended LOD support |

> **OptiFine is not supported.** Iris is required. World Space Reflections and Coloured Lighting additionally require a GPU with OpenGL image load/store support (`GL_ARB_shader_image_load_store`), and are disabled automatically on macOS.

---

## Installation

1. Install [Fabric](https://fabricmc.net) for Minecraft 1.21.1.
2. Install [Iris Shaders](https://irisshaders.dev) (includes Sodium).
3. Download the latest `NovaReimagined_vX_X_X.zip` from [Releases](https://github.com/ItsThatNova/NovaReimagined/releases).
4. Place the `.zip` in your `.minecraft/shaderpacks/` folder — **do not unzip it**.
5. In-game: `Options → Video Settings → Shader Packs` → select **Nova Reimagined**.

---

## Performance Profiles

Seven presets are available in the **Profile** setting:

| Profile | Target Hardware | Shadows | Coloured Lighting | World Space Reflections |
|---|---|---|---|---|
| Potato | Very low-end / integrated | Off | Off | Off |
| Very Low | Low-end | Basic | Off | Off |
| Low | Budget GPU | Medium | Off | Off |
| Medium | Mid-range GPU | Good | Off | Off |
| High | High-end GPU | High | Off | Off |
| Very High | Enthusiast GPU | Ultra | 256 voxels | Off |
| Ultra | Top-end GPU | Max | 512 voxels | 256 voxels |

---

## Feature Highlights

### Nova Reimagined Original Features

#### Leaf & Terrain Snow System
Procedural snow accumulation written from scratch. Coverage is computed per-surface across leaves, foliage, terrain, wood, and structural blocks, with per-category intensity sliders and biome-aware falloff. Uses raw texture lookups (`textures/snow/`) for noise and is applied to both near geometry and Distant Horizons LOD terrain. A companion Complementary Snow resource pack provides the biome metadata textures the system reads.

#### SMAA Anti-Aliasing
A full 3-pass Subpixel Morphological Anti-Aliasing implementation — not present in Complementary at all. The three passes (luma edge detection → blending weight calculation → neighbourhood blending) run as dedicated programs and can be layered on top of TAA or used independently. Complementary ships TAA and FXAA only.

#### Cell / Toon Lighting
A Borderlands-style toon shading mode, absent from Complementary entirely. Includes `CellQuantize()` for banded direct light in 3, 4, or 5 tonal steps, `CellQuantizeBlocklight()` for banded block light, and `CellSpecular()` with three specular modes: Off, Reduced GGX (soft sheen), and Hard (crisp binary hotspot).

#### Alternative Tonemap Operators
A parallel tonemap pipeline with seven selectable operators, each with independent exposure, contrast, dark lift, highlight compression, and saturation controls. None of this exists in Complementary. Operators: Reinhard, Reinhard-Jodie, Hejl-Burgess (filmic), Hejl 2015, Uncharted 2/Hable, ACES (Stephen Hill approximation), Lottes 2016. The Complementary tonemap curve remains the default and is unchanged.

#### AMD FidelityFX CAS Sharpening
Sharpening Mode 1 uses AMD's Contrast Adaptive Sharpening, which reduces sharpening weight where contrast is already high. Complementary only ships one sharpener (the unsharp mask, which becomes Mode 2 in Nova).


#### Extended Distant Horizons Integration
The DH terrain program has been rewritten far beyond Complementary's version. Nova adds triplanar-projected material texture overlays for snow, dirt, stone, deepslate, and sand; 8 seasonal grass texture variants (early/mid/late for spring, summer, autumn, winter) with per-season hue and saturation tinting driven by companion resource pack metadata; snow accumulation on DH geometry; per-material roughness/metalness overrides; and configurable DH water colour with separate RGB and saturation sliders.

#### Expanded Fog System
Complementary exposes three fog controls: border fog toggle, cave fog toggle, and basic atmospheric fog multiplier/distance/altitude. Nova adds a full ground fog system with density, start height, falloff height, horizontal scale, and warmth; a border fog intensity slider; and separate cave fog intensity and behaviour sliders.

#### Expanded Weather & Lighting Controls
Complementary's weather settings are minimal (rain style, biome weather toggle, texture opacity, sun/moon visibility). Nova replaces this with per-weather-state lighting control: independent ambient level, light intensity, light warmth, ambient warmth, and per-fog-type brightness for each of six conditions (clear day/night/dusk, rain day/night/dusk, storm day/night/dusk). Sky colour sliders (RGB + saturation) and per-time-of-day light intensity sliders for clear weather are also Nova additions.

---

### Complementary Reimagined Foundation

The following features come from Complementary Reimagined, present in Nova with tuning adjustments:

- **Snowy World** — Global snow override that covers all blocks regardless of biome.
- **Nether Storm** — Atmospheric particle storm effect in the Nether with configurable altitude and intensity.
- **Pale Garden Lightshafts** — Special volumetric light shaft handling for the Pale Garden biome.
- **Screen Space Reflections (SSR)** — Ray-marched reflections on water and PBR surfaces, with a mirrored-image fallback at lower quality settings.
- **World Space Reflections (WSR)** — Voxel-grid ray tracing for accurate block surface reflections. Enabled at Ultra profile.
- **Coloured Lighting** — Voxel-based coloured block light propagation. Enabled at Very High and above.
- **Integrated PBR (IPBR)** — Material-specific PBR properties for hundreds of vanilla blocks and entities without a resource pack.
- **Two Visual Styles** — *Reimagined* (faithful) and *Unbound* (semi-realistic fantasy).
- **Volumetric Atmosphere** — Physically-based sky, atmospheric fog, god rays / light shafts, and aurora borealis.
- **Dynamic Clouds** — Multiple cloud styles with cloud shadows.
- **TAA + FXAA** — Temporal anti-aliasing with Catmull-Rom history sampling and movement improvement filter. FXAA also available.
- **Bloom, Depth of Field, Motion Blur, Lens Flare, Chromatic Aberration, Vignette** — Post-processing suite.
- **Complementary Tonemap** — Default curve with exposure, contrast, saturation, vibrance, dark desaturation, and colour grading controls.
- **Parallax Occlusion Mapping (POM)** — Depth-correct surface displacement for compatible resource packs.
- **Anisotropic Filtering** — In-shader up to 16×.
- **Rain Puddles & Refraction** — Dynamic puddle growth with refractive water.
- **Rainbows & Auroras** — Weather-conditional atmospheric effects.
- **Waving Blocks** — Wind-driven foliage, water surface, and lava animation.
- **Connected Glass** — Seamless glass rendering via Iris connected textures.
- **Pixelated Lighting / Shadows** — Optional retro-style pixelated shadow and blocklight modes.
- **Show Light Level** — Optional debug block light overlay.

---

## Compatibility Notes

- **Minecraft 1.21.1** is the primary tested target. A `MC_VERSION >= 12111 && IRIS_VERSION < 11005` guard activates a WSR texture LOD workaround for this version combination (fixed upstream in Iris ≥ 1.10.5).
- **Mac / Apple Silicon** — Coloured Lighting and WSR are disabled automatically via the `MC_OS_MAC` preprocessor guard.
- **Distant Horizons** — Tested with DH 2.x on Fabric 1.21.1. Enable `DH_OVERDRAW_PROTECTION` to prevent z-fighting at the DH transition boundary.
- **LabPBR / SEUS PBR resource packs** — Supported via the `RP_MODE` setting.

---

## Building / Contributing

The shader pack is a single `shaders/` directory that Iris loads directly. To test changes locally:

1. Clone or fork this repository.
2. Symlink or copy `shaders/` into `.minecraft/shaderpacks/NovaReimagined/`.
3. Press `F3 + R` in-game to reload shaders after edits.

To produce a release zip:
```bash
zip -r NovaReimagined_vX_X_X.zip shaders/
```

---

## Credits

| Role | Person |
|---|---|
| **Nova Reimagined** — developer | [ItsThatNova](https://github.com/ItsThatNova) |
| **Complementary Reimagined** — base shader | [EminGT](https://www.complementary.dev) |
| **BSL Shaders** — foundational work that made Complementary possible | Capt Tatsu |
| Special thanks | IMS212, sp614x, Chocapic13, Robobo1221, SixthSurge, null511, fayer3, catlikecoding, Builderb0y, Jessie, SpacEagle17, isuewo, flytrap, gri573, FoZy-STYLE |

---

## License

Nova Reimagined is based on Complementary Reimagined. Please respect EminGT's original licence terms when distributing or modifying this pack. See [Complementary's licence](https://www.complementary.dev) for details.
