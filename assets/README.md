# Plug-and-Play Asset Slots

This project runs **100% out of the box** using high-detail procedural PBR meshes, noise-driven materials, and synthesized multi-layered audio. Whenever you want to upgrade any model, texture, or sound with custom assets, simply drop the file at the exact path below — `AssetLoader` and `AudioManager` detect and load it automatically without editing any code!

## 3D Models (`.glb`)

| Slot Path | Description | Recommended Orientation / Scale |
|---|---|---|
| `res://assets/models/bus/player_bus.glb` | Custom player sleeper/coach bus | Facing **+Z**, origin at chassis center, length ~11.6 m, width ~2.55 m |
| `res://assets/models/traffic/car.glb` | AI hatchback/sedan | Facing **+Z**, origin at ground center, length ~4.3 m |
| `res://assets/models/traffic/truck.glb` | AI Indian cargo truck | Facing **+Z**, origin at ground center, length ~8.2 m |
| `res://assets/models/traffic/auto_rickshaw.glb` | AI yellow-green auto-rickshaw | Facing **+Z**, origin at ground center, length ~2.8 m |
| `res://assets/models/traffic/bus.glb` | AI state/private bus | Facing **+Z**, origin at ground center, length ~11.0 m |
| `res://assets/models/environment/terminal.glb` | Starting city bus terminal canopy | Local origin at base center |
| `res://assets/models/environment/toll_plaza.glb` | Toll plaza canopy/booths | Local origin at road center |
| `res://assets/models/environment/dhaba.glb` | Roadside dhaba building | Local origin at base center |
| `res://assets/models/environment/shop.glb` | Town market shop building | Local origin at base center |
| `res://assets/models/environment/bus_stop.glb` | Passenger shelter | Local origin at base center |
| `res://assets/models/environment/tree_banyan.glb` | Banyan tree mesh | Local origin at trunk base |
| `res://assets/models/environment/tree_neem.glb` | Neem tree mesh | Local origin at trunk base |

## Textures (`.png` / `.jpg`)

Drop seamless PBR textures in `res://assets/textures/`:
- `asphalt_albedo.png` / `asphalt_normal.png` / `asphalt_roughness.png`
- `mud_albedo.png` / `mud_normal.png`
- `concrete_albedo.png` / `concrete_normal.png`
- `sky_hdri.hdr` (optional equirectangular sunset HDRI overriding `PhysicalSkyMaterial`)

Keep mobile textures ≤ 1024×1024 (ETC2/ASTC VRAM compression is enabled in `project.godot`).

## Audio (`.ogg` / `.wav`)

Drop custom audio loops/effects in `res://assets/audio/`:
- `engine_idle.ogg` — Looping heavy diesel idle rumble
- `engine_rpm.ogg` — Looping mid/high RPM diesel load sound
- `turbo.ogg` — Looping turbocharger whine
- `air_brake.ogg` — One-shot pneumatic air-brake hiss
- `horn.ogg` — Authentic Indian musical multi-tone bus horn
- `reverse_beep.ogg` — One-shot / looping reverse warning chime
- `indicator_tick.ogg` — Turn signal relay click
- `wind.ogg` — Ambient highway wind loop
- `tires.ogg` — Asphalt rolling tire noise loop
- `ambience.ogg` — Subtle Indian city/highway ambience loop
