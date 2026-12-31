# Bharat Simulator India

A next-generation 3D mobile bus driving simulation game built with **Godot Engine 4.3 (Mobile Renderer)**, engineered for smooth **60 FPS** performance on mid-range Android smartphones (Snapdragon 778G / 8 GB RAM class).

## Key Features

- **Photorealistic Golden-Hour Atmosphere**: ACES Filmic tonemapping, tuned `ProceduralSkyMaterial` Indian late-afternoon sky, subtle glow/bloom, crisp mobile-optimized `DirectionalLight3D` shadows, and depth distance haze.
- **Procedural PBR Materials & Custom Shaders**: Triplanar-mapped worn Indian asphalt with painted lane markings & rumble strips, dusty terracotta/mud shoulders, concrete dividers, brushed chrome, metallic W-beam guardrails, and Fresnel glass shaders.
- **Modular 3.6 km Indian Highway-to-Town Corridor**:
  - Starting **City Bus Terminal** with steel truss shelter, bays, pillars, benches, and departure markers.
  - **NH-48 4-Lane Highway** with central concrete median, electric poles with catenary overhead wires, kilometer milestones, overhead green highway gantry signboards, Banyan/Neem groves, and MultiMesh foliage clusters.
  - **FASTag Toll Plaza** with flared apron, booths, signage, and animated boom barriers.
  - **Sharma Ji Roadside Dhaba** with woven charpais, hanging warm lights, parked decorated cargo trucks, and water tower.
  - **Town Market / Village Stretch** with colorful shopfronts, awnings, speed breakers, zebra crossings, street lights, and bus stops.
  - Dynamic **chunk streaming** (loads ahead, unloads behind) + visibility ranges (HLOD) + occlusion culling hints for minimal RAM footprint.
- **Heavy Indian Coach/Sleeper Bus Physics**:
  - `VehicleBody3D` with 14,500 kg mass, 6 wheels (`VehicleWheel3D`), realistic suspension stiffness/damping, weight transfer, progressive air brakes, and D/N/R automatic transmission.
  - Interactive lights (low/high beam headlights, brake, reverse, left/right indicators), animated hydraulic passenger door, rotating wheels & steering wheel.
  - 3 Cameras: Smooth Chase Camera (touch orbit drag), Realistic Interior Cockpit Camera (live dashboard gauges + dual optimized `SubViewport` wing mirrors), and Bumper/Wheel Camera.
- **Intelligent Multi-Sensor Indian Traffic AI**:
  - Diverse vehicles: Cars, Decorated Cargo Trucks, Yellow-Green Auto-Rickshaws, and Buses.
  - Left-hand Indian traffic (RHD driving), spline lane following, forward/flank `RayCast3D` collision avoidance, dynamic overtaking/lane changing, toll barrier compliance, speed breaker slowdown, and **horn yield reaction**.
- **Procedural + Plug-and-Play Audio System**:
  - Synthesized `AudioStreamGenerator` fallbacks for diesel engine rumble, turbo whine, air-brake hiss, reverse chime, indicator relay click, authentic Indian multi-tone horn, wind, and tire rolling noise.
  - Drop custom `.ogg`/`.wav` files into `res://assets/audio/` to override seamlessly.
- **Glassmorphic Mobile HUD**:
  - 3 Steering Modes: Touch Steering Wheel (auto-center), Tilt (Gyroscope/Accelerometer), and Arrow Buttons.
  - Accelerator & Brake/Reverse pedals, Horn, Indicators, Headlights, Door, Camera Switch, and Pause / Graphics Quality (`Low` / `Medium` / `High`).
  - Analog/Digital Speedometer (KM/H), Gear (D/N/R), Live Mini-Map & Next Bus Stop Progress Bar.

## Desktop Keyboard Controls (Testing)

- `W` / `Up Arrow`: Accelerate
- `S` / `Down Arrow`: Brake / Reverse (when in `R`)
- `A` / `D` or `Left` / `Right Arrow`: Steer
- `Space`: Air/Handbrake
- `R`: Cycle Gear (`D` / `N` / `R`)
- `H`: Indian Multi-Tone Bus Horn
- `L`: Headlights (`Off` → `Low` → `High`)
- `Q` / `E`: Left / Right Turn Indicators
- `O`: Open / Close Passenger Door
- `C`: Switch Camera (`Chase` → `Cockpit` → `Bumper`)
- `Esc`: Pause & Settings Menu

## Plug-and-Play Assets

See [`assets/README.md`](assets/README.md) for drop-in `.glb` models, PBR textures, and `.ogg`/`.wav` audio override paths.

## Automated Android APK Builds

Every push to `main` triggers `.github/workflows/build_android.yml` using **Godot 4.3** export templates and **OpenJDK 17** to produce and upload `Bharat-Simulator-India.apk` (arm64-v8a) as a workflow artifact.

To enable signed **release** builds instead of the default signed debug keystore, add these GitHub repository secrets:
- `KEYSTORE_BASE64`
- `KEYSTORE_PASSWORD`
- `KEY_ALIAS`
- `KEY_ALIAS_PASSWORD`
