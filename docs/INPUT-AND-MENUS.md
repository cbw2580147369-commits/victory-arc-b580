# Driving the title's menus from the keyboard, 2026-11-29

What this is: the title is an Xbox build, so the layer only sees XInput. Everything below
was found by experiment on this machine, and it is what made it possible to reach the
title's own screens at all without a gamepad.

## The title reads the keyboard; `SendKeys` does not

Two separate facts, and an earlier revision of this page merged them wrongly:

- The **title reads the keyboard itself**: WASD walks the character in the world (measured on
  this machine, 2026-11-29; heavy interiors are 4.9 fps at 7205 draws/frame, so the walking
  feels stuttery rather than broken).
- What fails is the **synthetic** keystroke. `[System.Windows.Forms.SendKeys]::SendWait` never
  reaches the game, which is why the menus below needed a different way in.

## Menus need raw key events

`[System.Windows.Forms.SendKeys]::SendWait('{ENTER}')` **does nothing** to the title: the
keystroke is swallowed by the Windows IME (a Chinese candidate window pops up in the
corner of the screen instead). Every earlier "we pressed Enter to get through the load"
in this repository was therefore cosmetic - the title advanced on its own timing.

Sending scan codes directly works:

```powershell
# keysend.ps1: keybd_event down, 60 ms, keybd_event up, to the game's HWND
[KS]::Tap(0x0D)   # RETURN
```

`scripts\keysend.ps1` in this repository does it, with a small name-to-VK map
(`RETURN SPACE ESC TAB UP DOWN LEFT RIGHT W A S D E Q X P SHIFT CTRL`), and photographs
the client area after the press so the result can be checked.

## What the keys do

| key | what it does in the title |
|---|---|
| `ENTER` | A: confirms. It got us past `ACCOUNT PICKER / PLAYER` on the account screen |
| `TAB` | not the pause button here - it did not open a menu (it started the game from the title screen) |
| `ESC` | **opens Photo Mode**, not the pause menu |
| `UP` / `DOWN` | moves the selection inside Photo Mode's panel |
| `E` / `Q` | the panel's RB / LB: cycles the tabs (camera, filters, lights, subject) |
| `W` / `A` / `S` / `D` | walks the character in the world - **and can kill the process, see below** |

## The input method can end the session

Measured 2026-11-30. With only `zh-Hans-CN` installed (no `en-US` layout), pressing `WASD`
in the world put a **white fog over the whole picture**, and a few seconds and a few more
presses later the process was gone. The WER dump says it was not the GPU:

| | |
|---|---|
| dump | `victory.exe.9244.dmp`, written in the same minute the log stops |
| exception | `0x00000675`, parameter 0 = `0x80004005` (`E_FAIL`) |
| address | `textinputframework.dll +0x8354b` |
| log | no `device removed`, no `0x887A`, no Breakpad |

The fog is the input method's composition overlay over the game; the failure is `E_FAIL`
raised inside the text services framework with no handler. So:

- install an `en-US` keyboard layout and switch to it before starting (`Win+Space`), or
- use a pad, which never touches the text path.

Menus survive it because they are not text fields. The world is where the input method
wakes up.

## The screens, in order

1. `ACCOUNT PICKER (X) / PLAYER (A)` on a flat navy background - a system screen, drawn
   crisply. `ENTER` takes the player.
2. A painted title screen (Lucia with a bag and a pistol in front of a cash-advance
   storefront) - **no menu items are drawn on it**, only artwork.
3. Loading, then the world. Nothing else was needed.
4. `ESC` in the world opens **Photo Mode**, whose panel reads:

   ```
   LB [camera] [filters] [lights] [subject] RB
   CAMERA
     Speed          100%
     Grid           off
     Roll           0
     Aspect Ratio   
     Field of View  49.5
   The movement speed of the camera.
   ```
   with `ZOOM LT RT / MOVE L / ANGLE R / HIDE UI Y / RESET CAMERA RS / RESTORE DEFAULT X /
   SAVE PHOTO A / BACK B` down the right edge.

## What this does not reach

The title's **pause menu and Settings, where the brightness slider lives** (the lever
`dengarIicdk` reports in VIctory-NVIDIA#1650: it takes clipped pixels from 25.8% to 0%).
Neither `ESC` nor `TAB` opens it in this build, and a keyboard has no Start button to
send. That needs a real (or virtual) XInput pad.

Two things that would come with the pad:

- the brightness slider, and with it the only known cure for the blown-out outdoor frames;
- the analogue sticks, and with them the camera rotation that page-faults in `DispatchMesh`
  (`mesh f0c7efd2aceb2aaa`), which cannot be reproduced at all from the keyboard.

## What the UI proves about the washout

The pause-menu overlay, the HUD prompt (`Hold Y to interact`) and the Photo Mode panel all
render with correct, crisp text over the same frames whose outdoor half is blown to white.
So the missing exposure stage is not a broken UI path: the title's own post-processing
draws text fine, and blows out only the scene.

## Numbers from the run that produced this

`VICTORY_MESH_REST=draw`, `TEXTURE_ROOM_PERCENT=60`, `VICTORY_AMBIENT=constant:0.3`,
`VICTORY_AMBIENT_AIR=0.8`, Series S, DLSS off:

| view | draws per frame | fps |
|---|---|---|
| first frames of the world | 579 | 20 |
| interior, dialogue | 7205 | 4.9 |
| the same interior, other angle | 5308 | 2.1 |

No device removal at any point. Memory climbed to 22.8 GB in the cutscene-heavy part of
this session, which then ran 28 minutes before the title's own Breakpad fired.