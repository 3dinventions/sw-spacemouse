# How it works

This document describes the logic of `src/SpaceMouse.bas`.

## Start

`main` gets the active document. If there is no document, the macro stops.

The macro records if `HOLD_KEY` is pressed at the start:

- **Key mode** (key pressed): the macro runs while the key is held.
- **Button mode** (key not pressed, for example a toolbar click): the macro
  waits up to 1 second for the left mouse button to release. Then it runs
  until a mouse button is pressed.

The pointer position at the start is the centre point.

## Main loop

Each pass of the loop does these steps:

1. Calculate the time step `dt` from `timeGetTime`. The maximum is 0.05 s, so
   a slow frame does not cause a large jump.
2. Call `TakeMessages` to read wheel input and remove keyboard input.
3. Find the mode from the modifier keys: `turn`, `pan` (Shift), `zoom` (Ctrl)
   or `roll` (Alt). In a drawing (`GetType = 3`) all modes except `zoom` become
   `pan`.
4. If the mode changed, or there was wheel input in the last 150 ms, move the
   centre point to the pointer. This prevents a jump after a modifier change or
   a 2-finger gesture.
5. Spring: if the pointer moved `STILL_PX` or more since the last check, record
   the time. If the pointer did not move for more than `SPRING_MS`, move the
   centre point toward the pointer:

   ```
   k = 1 - Exp(-dt * 1000 / SPRING_MS)
   centre = centre + (pointer - centre) * k
   ```

   The distance falls, so the speed falls smoothly to zero at the dead zone.
   The centre point is kept as `Double` values (`cx`, `cy`), so small steps
   are not lost.
6. Apply wheel input: pinch to `ZoomByFactor`, slide to `TranslateBy`.
7. Calculate the distance `d` from the centre point to the pointer.
8. If `d` is more than `DEAD_PX`, calculate the speed:

   ```
   v = clamp((d - DEAD_PX) / (FULL_PX - DEAD_PX), 0, 1) ^ EXPO * dt / d
   ```

   Then apply the speed to the view with `RotateAboutCenter`, `TranslateBy`,
   `ZoomByFactor` or `RollBy`. The factor `dt` makes the speed independent of
   the loop rate. The division by `d` makes `dx * v` and `dy * v` a direction
   vector with the correct length.
9. Sleep 1 ms when the view moves, or 8 ms when it does not.

The loop stops when one of these is true:

- SOLIDWORKS is not the front window (`InFront`).
- Esc is pressed.
- In key mode: `HOLD_KEY` is released.
- In button mode: a mouse button is pressed.

## Stop

After the loop, the macro waits up to 3 s until the hold key and the mouse
buttons are released. Then it removes the messages in the queue. This prevents
the key or the click from going to SOLIDWORKS after the macro stops.

## Message handling

`TakeMessages` uses `PeekMessageW` with `PM_REMOVE`:

- Keyboard messages (`WM_KEYFIRST` to `WM_KEYLAST`, `0x100` to `0x109`) are
  removed. This stops the key auto-repeat from typing into SOLIDWORKS.
- Mouse messages (`0x200` to `0x20E`) are removed. Wheel messages are counted:
  - `WM_MOUSEHWHEEL` (`0x20E`): horizontal slide.
  - `WM_MOUSEWHEEL` (`0x20A`) with `MK_CONTROL` (`8`) in `wParam`: pinch.
    Precision touchpads send a pinch as Ctrl + wheel.
  - `WM_MOUSEWHEEL` without Ctrl: vertical slide.

`WheelSteps` gets the signed 16-bit wheel delta from the high word of `wParam`
and divides it by 120 (`WHEEL_DELTA`).

## Windows API functions

| Function                     | DLL      | Use                                       |
| ---------------------------- | -------- | ----------------------------------------- |
| `GetAsyncKeyState`           | user32   | Read key and mouse button state.          |
| `GetCursorPos`               | user32   | Read pointer position.                    |
| `GetForegroundWindow`        | user32   | Find the front window.                    |
| `GetWindowThreadProcessId`   | user32   | Find the process of the front window.     |
| `GetCurrentProcessId`        | kernel32 | Find the SOLIDWORKS process.              |
| `PeekMessageW`               | user32   | Read and remove input messages.           |
| `timeGetTime`                | winmm    | Millisecond timer.                        |
| `Sleep`                      | kernel32 | Wait between passes.                      |

## SOLIDWORKS API functions

All functions are on `IModelView` (`doc.ActiveView`):

| Function             | Use                  |
| -------------------- | -------------------- |
| `RotateAboutCenter`  | Turn                 |
| `TranslateBy`        | Pan                  |
| `ZoomByFactor`       | Zoom                 |
| `RollBy`             | Roll                 |
