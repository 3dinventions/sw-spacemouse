# sw-spacemouse

A SOLIDWORKS VBA macro that makes a touchpad or mouse act like a 3D SpaceMouse.

Hold one key. Move the pointer away from where you pressed the key. The model
turns. The further you move, the faster it turns. Release the key to stop.

No driver and no extra hardware are necessary. The macro uses only the
SOLIDWORKS API and the Windows API.

## Controls

| Input while the key is held        | Result                          |
| ---------------------------------- | ------------------------------- |
| Move pointer (1 finger)            | Turn the model                  |
| Shift + move pointer               | Pan                             |
| Ctrl + move pointer                | Zoom                            |
| Alt + move pointer                 | Roll                            |
| 2-finger slide (or mouse wheel)    | Pan                             |
| 2-finger pinch (or Ctrl + wheel)   | Zoom                            |
| Stop the finger                    | The motion stops smoothly       |
| Release the key                    | Stop                            |
| Esc                                | Cancel                          |

The speed is proportional to the distance from the start point (joystick
behaviour). Near the start point there is a small dead zone, so the model does
not drift.

A trackpad has no spring to return the pointer to the start point. Thus, when
the pointer stops for `SPRING_MS` milliseconds, the start point moves to the
pointer and the motion stops smoothly. To keep the model turning, keep the
finger moving. Set `SPRING_MS` to `0` for a true joystick, where the model
continues to turn while the finger rests away from the start point.

When you change modifier keys (Shift, Ctrl, Alt), the start point moves to the
current pointer position. This prevents a sudden jump.

In a drawing, turn and roll are not available. The pointer pans, and Ctrl zooms.

### Start from a button instead of a key

If you start the macro from a toolbar button (the hold key is not pressed), the
macro runs until you click a mouse button.

## Requirements

- SOLIDWORKS on Windows, 64-bit (the macro uses `PtrSafe` and `LongPtr`).
- A part, assembly or drawing open in the active window.
- For pinch and 2-finger slide: a precision touchpad. Windows sends a pinch as
  Ctrl + mouse wheel, and a 2-finger slide as mouse wheel messages.

## Installation

1. In SOLIDWORKS, select **Tools > Macro > New**. Save the macro as
   `spacemouse.swp`. The VBA editor opens.
2. Add the code. Do one of these:
   - Select **File > Import File** and select `src/SpaceMouse.bas`. Then delete
     the empty module that SOLIDWORKS made.
   - Or copy all text from `src/SpaceMouse.bas` **except the first line**
     (`Attribute VB_Name = ...`) and paste it into the empty module.
3. Save and close the VBA editor.
4. Select **Tools > Customize > Commands > Macro**. Drag **New Macro Button**
   onto a toolbar. Select `spacemouse.swp`, the module, and the procedure
   `main`.
5. On the **Keyboard** tab, find the macro and assign the shortcut key.
6. Make sure that `HOLD_KEY` in the code is the same key as the shortcut. The
   default is `&H41`, the **A** key. See [Configuration](#configuration).

## Configuration

All settings are constants at the top of `src/SpaceMouse.bas`.

| Constant          | Default | Function                                                          |
| ----------------- | ------- | ----------------------------------------------------------------- |
| `HOLD_KEY`        | `&H41`  | Virtual-key code of the shortcut key. Must match the SW shortcut. |
| `DEAD_PX`         | `10`    | Dead zone radius in pixels. No motion inside this radius.         |
| `FULL_PX`         | `250`   | Distance in pixels for full speed.                                |
| `EXPO`            | `1.6`   | Response curve. 1 = linear. Larger = finer control near centre.   |
| `TURN_SPEED`      | `2.5`   | Turn speed.                                                       |
| `ROLL_SPEED`      | `2`     | Roll speed.                                                       |
| `PAN_SPEED`       | `0.2`   | Pan speed (pointer mode).                                         |
| `ZOOM_SPEED`      | `1.5`   | Zoom speed (Ctrl mode).                                           |
| `SLIDE_PAN`       | `0.012` | Pan for each wheel step (2-finger slide).                         |
| `PINCH_ZOOM`      | `0.15`  | Zoom for each wheel step (pinch).                                 |
| `PUSH_ZOOMS_IN`   | `True`  | `True`: move pointer up to zoom in. `False`: move down to zoom in. |
| `SPRING_MS`       | `60`    | Time in ms after the pointer stops before the motion stops. Also the time constant of the stop. `0` = off. |
| `STILL_PX`        | `2`     | Pointer motion less than this (pixels) is "stopped".              |

Virtual-key codes for letters are `&H41` (A) to `&H5A` (Z). For other keys, see
the Microsoft list of
[virtual-key codes](https://learn.microsoft.com/windows/win32/inputdev/virtual-key-codes).

## Troubleshooting

| Problem                                   | Cause and remedy                                                         |
| ----------------------------------------- | ------------------------------------------------------------------------ |
| The macro stops immediately.              | `HOLD_KEY` is not the shortcut key. Set it to the correct code.          |
| The model does not move.                  | No document is open, or the pointer is inside the dead zone.             |
| The model moves too fast or too slow.     | Change the `*_SPEED` constants or `FULL_PX`.                             |
| The model drifts when the key is held.    | Increase `DEAD_PX`.                                                       |
| The model continues to turn after the finger stops. | `SPRING_MS` is `0`. Set it to `60`.                             |
| The motion stops too quickly.             | Increase `SPRING_MS`.                                                     |
| Pinch zooms in the wrong direction.       | Change the sign of `PINCH_ZOOM`.                                          |
| The macro stops when you change windows.  | This is correct. The macro stops when SOLIDWORKS is not the front window. |

## How it works

See [docs/how-it-works.md](docs/how-it-works.md).

## Author

Steven Bunting
