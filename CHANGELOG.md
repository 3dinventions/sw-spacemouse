# Changelog

## Unreleased

- Add a spring (`SPRING_MS`, `STILL_PX`). When the finger stops, the motion
  stops smoothly. Before, the model continued to turn while the finger rested
  away from the start point. Set `SPRING_MS` to `0` for the old behaviour.
- Move the macro to `src/SpaceMouse.bas` so that it can be imported into the
  VBA editor.
- Add README, technical description, and repository settings.

## 0.1.0

- First version: turn, pan, zoom and roll with one hold key. Pinch and
  2-finger slide support for precision touchpads.
