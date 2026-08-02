# Echo Oasis

Echo Oasis is a single-player 2D isometric pixel-art survival puzzle game. This repository currently contains the Phase 1 walking and scene-transition prototype only.

## Required engine

- Godot Engine **4.7.1 stable**
- GDScript project; no C# runtime or third-party addons are required

## Open and run

1. Launch Godot 4.7.1 stable.
2. Import or open this folder by selecting `project.godot`.
3. Press **F6** to run an individual scene or **F5** to run the configured `Main.tscn` main scene.

The project uses a 1280x720 expanding viewport. Exterior and interior cameras follow the player's feet, stay inside their scene bounds, and use scene-specific zoom levels.

## Controls

| Action | Keyboard |
| --- | --- |
| Move up | W or Up Arrow |
| Move down | S or Down Arrow |
| Move left | A or Left Arrow |
| Move right | D or Right Arrow |
| Move toward pointer | Hold left mouse button |
| Interact | E or Space |
| Pause action (reserved) | Escape |

Movement uses normalized eight-direction input at an initial speed of 150 pixels per second. Holding the left mouse button continuously steers toward the current pointer position; releasing it stops mouse steering. WASD or arrow input takes priority while held. Mouse and keyboard movement share the same collision and walkability resolver, which searches for the nearest safe tangent when a requested direction meets a diagonal bridge edge so the player glides along it instead of becoming wedged.
The placeholder character is cropped to its visible pixels, flips horizontally, and uses a small feet-anchored vertical bob while walking. It uses a smaller exterior scale so it remains narrower than the bridge and a larger interior scale so room controls remain readable and reachable.

## Current scene hierarchy

```text
Main
`-- SceneContainer
    `-- ExteriorWorld (replaced at runtime)
        |-- ExteriorMap at 2x scale
        |-- WalkableSurface bridge mask
        |-- map boundary collisions
        `-- YSort
            |-- ControlRoomDoor
            |-- seven placeholder container entrances
            |-- Player
            |   |-- cropped placeholder sprite
            |   |-- feet collision
            |   |-- interaction detection Area2D
            |   |-- centered Camera2D
            |   `-- proximity interaction bubble
            `-- named Marker2D spawn points
```

`ControlRoom.tscn` is a separate world scene with its native-proportion flattened room image, wall/furniture collisions, an entrance marker, an exit SceneDoor, a Player instance, and non-functional control-panel and signal-lever Interactables. The control-panel proximity shape extends from its wall artwork to the nearest legal floor position.

## Exterior walkability

The playable exterior renders `assets/exterior-world.png` at 2x scale. It preserves the structure geometry from `assets/main-scene.png` while replacing the dark reference background with water suited to the prototype's bridge mask. `main-scene.png` is the authoritative layout reference for the seven marked container entrance anchors. `WalkableSurface` samples the painted bridge at multiple points around the player's feet before accepting a movement step. Water, transparent pixels, thin support pipes, and container surfaces are rejected; the central brown container also has an explicit isometric footprint exclusion so overlapping plank-coloured edge pixels cannot become walkable. Angle-aware edge sliding lets the player follow diagonal bridge boundaries without stepping into water or needing a separate inward key press. A narrow centre-line corridor follows the diagonal stair treads to the black Control Room landing without making the water or tower building walkable. The Control Room prompt begins on the final stair tread. Each of the six container structures has a non-functional entry prompt at its marked doorway, with two prompts on the brown container.

The Control Room combines furniture collision with an inset isometric floor polygon. The inset keeps the larger interior character's feet clear of the diagonal wall seam while preserving a narrow route behind the lever. The player cannot walk into the flattened wall artwork, shoes, signal-lever console, antenna equipment, or beyond the room edges. The lever boom and cables are treated as overhead artwork. Separate floor-keyed foreground crops let the solid lever body render in front of a player behind it without drawing either cable over the character.

## Transition architecture

All runtime world changes go through the `SceneTransitionManager` autoload. A `SceneDoor` requests a destination scene path and named spawn ID. The manager blocks repeat requests, fades the reusable `TransitionOverlay` to black, replaces the current child of `Main/SceneContainer`, moves the new scene's Player to the matching `Marker2D`, updates `GameSession`, and fades back in.

`GameSession` persists `current_scene_path`, `previous_scene_path`, and `last_spawn_id` across scene replacements. It is intentionally small so later run-state can be added without putting persistent data in world scenes.

## Placeholder assets and limitations

- `assets/exterior-world.png` is the flattened playable derivative of the supplied exterior reference. It is not a modular tile set, so most bridge walkability currently depends on its palette.
- `assets/main-scene.png` is retained and used as the authoritative exterior layout and entrance-placement reference; it is not rendered directly because `exterior-world.png` supplies the prototype's water background while preserving the same structure geometry.
- `assets/greenContainer.png` is a flattened 1024x1025 control-room illustration. Collisions approximate walls and major furniture and may need tuning after modular interior art exists. The signal-lever depth effect is derived from this flattened image rather than separate layered art.
- `assets/main-char.png` contains a 14x22 visible character inside a 64x64 transparent canvas. The prototype crops and nearest-neighbour scales that visible region; walking motion is a procedural bob/tilt rather than sprite-frame animation.
- The functional Control Room doorway is located at the black tower landing. Door and panel areas are invisible; a compact speech-bubble prompt eases into view only when the player is nearby.
- Container-entry prompts currently display `Enter Container (Not available right now)` and intentionally perform no action when E or Space is pressed.
- Pause is mapped but no pause menu is included in Phase 1.

## Deferred features

The musical frequency puzzle, six containers, louvers, transmitters, shared receiver, ultrasonic antenna calculations, logical monster coordinates, monster AI, inventory, repairs, animation polish, audio puzzles, and save/load systems are intentionally deferred to later phases.
