# Graphics settings module notes

`src/systems/graphics_settings.gd` is now wired into `main.gd`, `hud.gd`, `weather.gd`, `world.gd`, and `district_detail.gd`. The game loads it before boot construction, reapplies it after weather/world installation, exposes preset cycling on title/pause, persists to `user://monsoon_display.cfg`, and samples adaptive frame time during play.

## Shape

Use it through a preload rather than an autoload:

```gdscript
const GRAPHICS_SETTINGS = preload("res://src/systems/graphics_settings.gd")
var graphics = GRAPHICS_SETTINGS.new()  # platform-dependent default
```

Presets are plain serializable dictionaries: `low`, `balanced`, `high`, and `adaptive` (`LOW`, `BALANCED`, `HIGH`, and `ADAPTIVE` aliases are also exposed). `resolution_scale` is the configured baseline; `render_scale` is the effective scale currently applied. Only the adaptive preset changes `render_scale` after initialization.

Platform defaults are deliberately conservative because no GPU benchmark is available at startup: web/mobile start at `low`; desktop starts at `balanced`.

## Applying

```gdscript
graphics.apply_to(
    get_tree().root,
    world_environment_node,   # optional; may be a WorldEnvironment-like object
    sun_light,                # optional; may be a DirectionalLight-like object
    {
        "camera": camera,                  # optional far-plane hook
        "weather": weather_node,           # optional generic quality target
        "detail_nodes": detail_geometry,   # optional Array or single object
        "materials": materials,            # optional Array or single material
        "quality_targets": quality_nodes,  # optional generic callbacks/properties
    }
)
```

All target arguments are optional. Missing, freed, or wrong-shaped values are skipped and reported instead of treated as errors. The application layer uses property/method reflection so callers do not need project-specific types.

Generic targets may implement any of these one-argument methods:

- `apply_graphics_settings(settings: Dictionary)`
- `set_detail_density(value: float)`
- `set_weather_detail(value: float)`
- `set_view_distance(value: float)`
- `set_render_scale(value: float)`

If a method is absent, same-named properties are used when they already exist. Detail geometry also receives `visibility_range_end`; a camera receives `far`; materials receive BaseMaterial3D-compatible `texture_filter` integer values.

The WorldEnvironment path deliberately stays within Compatibility-safe environment state: it toggles glow and sets an idempotent glow intensity from detail/weather richness. It does not touch renderer-exclusive environment features. The viewport path uses bilinear 3D scaling and 3D MSAA only. Vsync is feature-gated; `mailbox` is represented as enabled on this compatibility-focused path.

## Persistence and migration

Pure helpers:

- `GRAPHICS_SETTINGS.build_snapshot(settings) -> Dictionary`
- `GRAPHICS_SETTINGS.restore_snapshot(snapshot, platform_hint := "") -> Dictionary`
- `GRAPHICS_SETTINGS.flatten_for_config(settings) -> Dictionary`
- `graphics.snapshot() -> Dictionary`
- `graphics.restore_from_snapshot(snapshot)`

File helpers are also available through `save_to_file`/`load_from_file` and the static `save_settings_to_file`/`load_settings_from_file`. The default path is `user://graphics_settings.cfg`; callers can provide another path.

The old boolean config migrates as follows:

- `enhanced: true` -> `balanced`
- `enhanced: false` -> `low`

This intentionally does not map the old boolean to `high`: the legacy toggle only controlled supplemental detail, while `high` now also enables costlier shadows, resolution, filtering, and MSAA state.

## Adaptive feedback

The runtime does not sample frames by itself. The integration layer owns timing and feeds measured milliseconds:

```gdscript
var feedback: Dictionary = graphics.adaptive_feedback(frame_time_ms, delta)
if feedback.get("changed", false):
    graphics.apply_to(get_tree().root, world_environment_node, sun_light)
```

The returned dictionary is plain data containing `active`, `accepted`, `action`, `direction`, `reason`, measured/smoothed frame times, previous/current scales, and sample count. Scale movement is clamped by `adaptive_min_scale`/`adaptive_max_scale`; `adaptive_smoothing` controls response lag with hysteresis around the target frame budget.

## Verification

Run:

```bash
build/tools/Godot_v4.7.2-stable_win64_console.exe --headless --path . --fixed-fps 60 --script res://tests/graphics_settings.gd
```

The current test covers preset schema and purity, platform defaults, clamping, legacy migration, snapshot round-trips, compatibility API exclusions, adaptive decisions, and tolerant runtime application.

## Runtime integration verification

`tests/graphics_integration.gd` verifies the running game owns the service, viewport scale follows preset cycling, title remains on title after cycling, pause exposes the control and scale, adaptive selection applies, and weather receives the practical-light budget. Latest local result: 11 checks, 0 failures.
