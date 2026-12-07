# Bomb & Yapping 

## Notes

*Keep Talking and Nobody Explodes* ($PortTitle) runs natively on Aarch64 Linux handhelds via ua_host64. Because the Android release targets VR/headset subtypes by default, this port automatically patches libil2cpp.so on first launch to enable standard handheld gamepad controls.

### Installation

1. Install **Ktane-Aarch64** via PortMaster (or extract $PortSlug.zip into your ports/ directory).
2. Obtain your own Arm64-v8a Android .apk of *Keep Talking and Nobody Explodes* (Unity 2022.3.62f3, unmodified libil2cpp.so SHA-256: `85362092c44ff55837abec06cc4004b888bd40a6f032dc3caac6eebe3c6d8070`).
3. Copy the .apk file into ports/ktane_aarch64/.
4. Launch **Ktane-Aarch64** from EmulationStationâ€”on first run, the script unpacks lib/arm64-v8a/*.so and applies tools/patch_il2cpp.py. Zoom settings are reapplied from the config on every launch.

## Controls

| Button | Action |
| :--- | :--- |
| D-Pad / Left Stick | Navigate modules / Move cursor |
| A | Select / Interact with module |
| B | Back / Zoom out from bomb |
| L1 / R1 | Rotate bomb |
| Select + Start | Exit to EmulationStation |

## Graphics configuration

Edit `Ktane-Aarch64.cfg` beside `Ktane-Aarch64.sh` in the ports folder to test graphics overrides.
Uncomment one setting at a time, save the file, and relaunch. The launcher logs each accepted
override and ignores invalid or unsupported entries.

- `UA_RENDER_SCALE=0.85` renders at a lower resolution and scales the picture back to fullscreen;
  this can soften text and graphics.
- `UA_FRAME_RATE=desktop` keeps desktop-style pacing; `android` uses Unity's Android pacing, and a
  positive number such as `30` requests a fixed frame rate.
- `UA_SWAP_INTERVAL=1` enables V-sync; `0` disables it and may cause tearing.
- `UA_OBJECT_ZOOM_SPEED=0.5` sets object-camera zoom speed (valid range `0`-`5`).
- `UA_REPORT_ZOOM=0.12` sets the static bomb-report zoom value (valid range `0.01`-`10`).
- `UA_QUALITY=msaa=0` caps anti-aliasing; other supported quality caps are handled by ua_host64.

All settings are commented out by default, so the existing runtime defaults are unchanged. Zoom
changes are applied to the patched game library at launch, so edit the config and restart to test
different values. Lower resolution or quality can improve performance only when the game is limited
by graphics work.

## Thanks

Thanks to **Steel Crate Games** for creating *Keep Talking and Nobody Explodes*, **wild1walker** for the open-source portmaster-unity (ua_host64) runtime, and **GlennGhoul** for packaging and porting to PortMaster.
