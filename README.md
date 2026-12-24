# Nabd City — نبض المدينة

A first playable slice of an open-city 3D game for Windows, built with **Godot 4.8**.
Walk around a city block in third person, get in a car, drive it, and deliver orders
against a timer.

This is a slice, not a GTA clone: one city district, one car, one delivery loop.

## What is in it

- **Third-person character**: acceleration and braking, sprint, jump, mouse-orbit camera
  with collision, procedural walk cycle, footstep and jump sounds.
- **Drivable car**: `VehicleBody3D` with four suspension wheels, speed-sensitive steering,
  engine braking, brake lights, headlights, horn, and an `R` key that puts the car back on
  its wheels if you flip it. Walk up to it and press `E` to get in; `E` again to get out.
- **City**: generated at runtime from primitives — 16 blocks, roads with lane markings,
  raised sidewalks, ~50 buildings with a procedural window shader, street lamps, trees,
  benches, parked cars, and a distant skyline. ~190 m across.
- **Traffic**: ten AI cars drive the grid, turn at junctions and slow down for you.
- **People**: two dozen pedestrians walk the block perimeters.
- **Minimap**: bottom-left, drawn live — roads, blocks, the beacon and your arrow.
- **Delivery loop**: a golden marker with a light beam appears somewhere in the city,
  a countdown runs, and you earn money for reaching it. A new order follows.
- **HUD** in Arabic (Cairo font, SIL OFL), with money, objective, distance, speed and prompts.
- **Sound**: engine, horn, footsteps and the delivery chime are synthesised in code
  (`scripts/sfx.gd`) — the project ships no audio files.

## What is not in it

- No police, damage or weapons, and only the one delivery mission loop.
- Traffic is simple: cars follow the road grid and yield to you, they do not chase or park.
- No save/load, no menus or settings screen, no gamepad mapping (keyboard + mouse only).
- Character and car are built from boxes and cylinders. They read clearly but they are not
  modelled art. Proper models can drop in later without touching the gameplay scripts.
- The world is generated in code (`scripts/city.gd`), so the editor shows an empty scene
  until you press F5. Change the generator to change the city.

## Controls

| Key | Action |
| --- | --- |
| `W A S D` | Move / drive |
| `Shift` | Sprint (on foot) |
| `Space` | Jump (on foot) / handbrake (in car) |
| `E` | Get in / get out of the car |
| `R` | Flip the car back onto its wheels |
| `H` | Horn |
| Mouse | Look around |
| `Esc` | Release the mouse (click to capture again) |

## Run it

- **Editor**: open the folder in Godot 4.8, press F5.
- **Windows**: `build/NabdCity.exe` — a single file, no installer, no dependencies.

Rendering is set to **Forward+** (Vulkan). On an RTX 5060 it runs comfortably; if a machine
has no Vulkan, start Godot with `--rendering-method gl_compatibility` for a lighter renderer.

## Project layout

```
project.godot            settings, input actions are created in code (scripts/main.gd)
scenes/main.tscn         one node: the world is assembled by main.gd
main.gd                  lighting, input map, wiring, enter/exit car
city.gd                  procedural city generator + spawn points + road points
player.gd                third-person controller and character model
car.gd                   VehicleBody3D car, tuning and lights
camera_rig.gd            one camera for both modes (orbit on foot, chase in car)
mission.gd               delivery marker, timer, money
hud.gd                   Arabic HUD
minimap.gd               live city map drawn in the HUD
traffic.gd, traffic_car.gd  AI cars on the road grid
pedestrians.gd           people walking the sidewalks
sfx.gd                   runtime-synthesised audio
demo.gd                  scripted playthrough used only to record the showcase video
building.gdshader        world-space window grid, one material per building
Cairo-Regular.ttf        SIL Open Font License 1.1 (see OFL-font.txt)
```

## Licences

- Code: yours, do what you like with it.
- Cairo font: SIL Open Font License 1.1 — `assets/fonts/OFL.txt`.
- Everything else (models, textures, shaders, sounds) is generated in code or from Godot
  primitives. No third-party art assets are included.
