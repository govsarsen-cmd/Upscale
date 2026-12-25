UPSCALE — Windows gaming toolkit
================================

What's inside
-------------
- Upscale.exe: small launcher and safe Windows gaming tweaks.
- FlowScale.exe: the actual scaling / frame-generation engine.
- shaders/: runtime Direct3D shader files required by FlowScale.
- LICENSE and THIRD_PARTY_NOTICES.md: upstream open-source notices.

This bundle uses FlowScale (MIT License) as its graphics engine. It is an
independent open-source project, not the proprietary Lossless Scaling app.

Requirements
------------
- 64-bit Windows 10 20H1 (build 19041) or newer, or Windows 11.
- A graphics driver exposing Direct3D 11 feature level 11.0 or newer.
- Game in Windowed or Borderless Windowed mode. Exclusive fullscreen capture
  is not supported by the standard single-monitor path.

How to use
----------
1. Extract the ENTIRE ZIP into one folder. Do not move FlowScale.exe away from
   the shaders folder.
2. Run Upscale.exe, then press OPEN SCALING ENGINE.
3. In FlowScale, choose the game window, select a scaling algorithm and press
   Ctrl+Alt+S to start/stop. The target game must remain windowed or borderless.
4. Ctrl+Alt+G cycles frame-generation mode; Ctrl+Alt+H toggles the HUD.
5. Save a per-game profile inside FlowScale if desired.

Suggested first test for this laptop
------------------------------------
Hardware: NVIDIA GeForce GT 740M, Intel Core i7-4702MQ, 8 GB RAM.

- Start with a spatial scaler only (Frame Generation = Off).
- Use Performance quality if the engine offers that choice.
- Check GPU utilization and frametime. If native FPS drops, stop scaling.
- Only test x2 frame generation if the GPU has enough spare capacity.
  Frame generation adds GPU work and does not increase the game's simulation
  rate or input responsiveness like native FPS.

Important Fortnite / anti-cheat warning
---------------------------------------
FlowScale does not inject code into the game, but it captures the game window
and presents a topmost output window. Its upstream documentation warns that
some online anti-cheat systems may flag capture overlays. Compatibility with
Fortnite/Easy Anti-Cheat is NOT guaranteed. Do not use it in competitive
matches if the anti-cheat warns, the game behaves abnormally, or you are not
comfortable with that risk. This is not an anti-cheat bypass.

GPU compatibility note
----------------------
The GT 740M is a DirectX 11-era GPU, but the exact laptop driver and D3D feature
level still need checking on the machine. Run dxdiag, open the Display tab,
and confirm that Feature Levels includes 11_0. If not, FlowScale will not run.

The optimization button only attempts the built-in Windows High performance
power plan (when present) and raises the Fortnite process priority to
AboveNormal. It does not disable Defender, Windows Update, or critical services.
The previous power plan can be restored from the launcher during that session.

Credits / licensing
-------------------
Graphics engine: FlowScale by HELLSLAYER777 and contributors.
Source: https://github.com/HELLSLAYER777/FlowScale
MIT License. Keep LICENSE and THIRD_PARTY_NOTICES.md with the program.
