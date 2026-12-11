# Mahrousa - لعبة مدينة مصرية مفتوحة

An open-world Egyptian city game built with **Godot 4.8 (3D)**.

اللعبة لسه في أول مراحلها: فيه مدينة كاملة بشوارع ومباني وأسواق وكورنيش ونيل، وعربية بتتسوق بيها، وليل ونهار.
الحاجات اللي جاية: مهام، مواطنين بيمشوا، دخول المحلات من جوه، وعربيات تانية في الشوارع.

## Run it

1. Install [Godot 4.8](https://godotengine.org/download) (standard build, not .NET).
2. Open `project.godot` in Godot.
3. Press **F5**.

Runs on the Compatibility (OpenGL) renderer, so it also works on older machines.

## Controls

| Key | Action |
| --- | --- |
| W A S D | Walk |
| Shift | Run |
| Mouse | Look around |
| E | Get in / out of the car |
| W / S in car | Accelerate / brake and reverse |
| A / D in car | Steer |
| Esc | Release the mouse |

## What is in the build

- A grid city: streets, pavements, blocks of buildings, shop signs in Arabic, awnings, market stalls, kiosks, benches.
- The Nile with moving water, a corniche promenade, railings and palms.
- A drivable car (Godot `VehicleBody3D` physics) you can enter and leave.
- A full day/night cycle with a moving sun, sky and street lighting.

## Project layout

```
scenes/main.tscn      main scene
scripts/main.gd       world setup, lighting, day/night, HUD
scripts/city.gd       city generator: blocks, streets, props, Nile
scripts/player.gd     character controller and camera
scripts/car.gd        car physics and enter/exit
shaders/              building and water shaders
assets/kenney/        CC0 models (Kenney)
assets/textures/      CC0 PBR textures (ambientCG)
fonts/Cairo.ttf       OFL font for the Arabic signs
```

## Assets and licences

Every model, texture and font is free for commercial use and listed with its source in [LICENSES.md](LICENSES.md).
Nothing is taken from a commercial game.
