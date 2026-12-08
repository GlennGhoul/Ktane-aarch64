# Keep Talking and Nobody Explodes

## Notes

*Keep Talking and Nobody Explodes* runs natively on Aarch64 Linux handhelds via a lightweight ua_host64 runtime. Because the Android release is made for Android smartphones by default, this port automatically patches libil2cpp.so on first launch to restore integrated Unity gamepad support and map its input logic to standard handheld gamepad controls. However, if your device has a touchscreen, just start touching and the game will play in touch mode!

### Installation

1. Install **Ktane-Aarch64** via PortMaster (or extract ktane_aarch64.zip into your ports/ directory).
2. Obtain your own v1.10.15 Android .apk of *Keep Talking and Nobody Explodes* (Unity 2022.3.62f3, unmodified libil2cpp.so SHA-256: `85362092c44ff55837abec06cc4004b888bd40a6f032dc3caac6eebe3c6d8070`).
3. Copy the .apk file into ports/ktane_aarch64/.
4. Launch **Ktane-Aarch64** from your device. On first run, the script unpacks lib/arm64-v8a/*.so and applies tools/patch_il2cpp.py. Config settings will be applied at launch time.

## Controls

| Button | Action |
|--|--| 
|Dpad / Left Stick|Change selection|
|Right Stick|Rotate held object|
|A|Select|
|B|Deselect|
|X|Flip object up|
|Y|Flip object down|
|Left Trigger (L2)|Rotate object clockwise|
|Right Trigger (R2)|Rotate object counter-clockwise|
|Left Bumper (L1)|Zoom object out|
|Right Bumper (R1)|Zoom object in|


### Bomb rotation without using the joystick

Camera-look mode is sacrificed to provide support for devices with no joystick. You can use the L2/R2 trigger to rotate the bomb while X/Y button flip up/down so you can see other components on the sides of the bomb.

### Zooming feature with L1/R1 bumper

Screen is too small, details are difficult to make out? No worry, use the L1/R1 bumper to see the object better. You can adjust the zoom range in the config.

## Config settings

Edit `ktane-aarch4/Ktane-Aarch64.cfg` file to override settings.
Comment/uncomment any setting that you need, save the file, and relaunch. Invalid settings are ignored by the launcher, so you are not likely to crash the game from changing these settings, unless maybe you set a crazy render scale/MSAA level and your device can't handle it.

### Graphics

The graphic settings are pretty effective to save power/improve performance for your handheld.

- `UA_RENDER_SCALE=1` renders at a percentage of resolution and scales the picture back to fullscreen;
  use a lower decimal than 1 (for example 0.75) to lower resolution and improve framerate.
- `UA_FRAME_RATE=android` framerate cap for the game; possible values includes `desktop`, `android` and a  positive number such as `30` to request a fixed frame rate. Tested and the cap works OK.
- `UA_SWAP_INTERVAL=1` enables V-sync; `0` disables it, may cause tearing and waste CPU power.
- `UA_QUALITY=msaa=0` caps anti-aliasing; possible range is 0-8; untested due to the Android version originally shipped with MSAA turned off.

### Utility

- `UA_OBJECT_ZOOM_SPEED=0.5` sets object-camera zoom amount (valid range `0`-`5`).
- `UA_REPORT_ZOOM=0.15` sets a static zoom amount (valid range `0.01`-`10`) for the bomb report screen (for improved readability).

### Input

`UA_SWAP_FLIP_DIRECTION=1` swaps the X/Y flip directions; by default this setting favors Nintendo-layout gamepad (X up, Y left); if your gamepad has Xbox layout, recommended setting this to `0`

## Thanks

Thanks to **Steel Crate Games** for creating the amazing *Keep Talking and Nobody Explodes* and **wild1walker** for the open-source portmaster-unity (ua_host64) runtime, same thing that powered the recently ported Cuphead game!
