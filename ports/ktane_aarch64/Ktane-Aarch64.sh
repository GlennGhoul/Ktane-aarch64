#!/bin/bash

XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}

if [ -d "/opt/system/Tools/PortMaster/" ]; then
  controlfolder="/opt/system/Tools/PortMaster"
elif [ -d "/opt/tools/PortMaster/" ]; then
  controlfolder="/opt/tools/PortMaster"
elif [ -d "$XDG_DATA_HOME/PortMaster/" ]; then
  controlfolder="$XDG_DATA_HOME/PortMaster"
else
  controlfolder="/roms/ports/PortMaster"
fi

source "$controlfolder/control.txt"

GAMEDIR=/$directory/ports/ktane_aarch64
cd "$GAMEDIR" || {
  pm_message "Could not enter $GAMEDIR."
  pm_finish
  exit 1
}

[ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
get_controls

> "$GAMEDIR/log.txt" && exec > >(tee "$GAMEDIR/log.txt") 2>&1

# PortMaster installs this directory's contents directly at GAMEDIR.
RUNTIMEDIR="$GAMEDIR"
if [ ! -f "$RUNTIMEDIR/ua_host64" ]; then
  pm_message "Missing ua_host64 in $RUNTIMEDIR."
  pm_finish
  exit 1
fi

# Export the supported runtime settings without sourcing the editable config as shell code.
while IFS='=' read -r key value; do
  value="${value%$'\r'}"
  case "$key" in
    UA_RENDER_SCALE|UA_FRAME_RATE|UA_SWAP_INTERVAL|UA_SWAP_FLIP_DIRECTION|UA_OBJECT_ZOOM_SPEED|UA_REPORT_ZOOM|UA_QUALITY)
      [ -n "$value" ] && export "$key=$value"
      ;;
  esac
done < "$RUNTIMEDIR/Ktane-Aarch64.cfg"

# Extract the user's APK libraries once; the runtime keeps game data under GAMEDIR.
if [ ! -f "$GAMEDIR/lib/.patched" ]; then
  APK_FILE=$(find "$GAMEDIR" -maxdepth 1 -type f -iname "*.apk" -print -quit)
  if [ -z "$APK_FILE" ]; then
    pm_message "Missing APK! Place the arm64-v8a .apk inside ports/ktane_aarch64/ and relaunch."
    sleep 5
    pm_finish
    exit 1
  fi

  pm_message "Extracting ARM64 libraries from APK..."
  if ! mkdir -p "$GAMEDIR/lib" ||
     ! unzip -o -j "$APK_FILE" "lib/arm64-v8a/*.so" -d "$GAMEDIR/lib/"; then
    pm_message "Could not extract ARM64 libraries from the APK."
    pm_finish
    exit 1
  fi

  if [ "$(basename "$APK_FILE")" != "game.apk" ] && ! mv "$APK_FILE" "$GAMEDIR/game.apk"; then
    pm_message "Could not rename the APK to game.apk."
    pm_finish
    exit 1
  fi
fi

# Reapply config settings quietly on each launch; the patcher itself is idempotent.
if ! python3 "$RUNTIMEDIR/tools/patch_il2cpp.py" --quiet "$GAMEDIR/lib/libil2cpp.so"; then
  pm_message "Could not patch libil2cpp.so. Check log.txt for details."
  sleep 5
  pm_finish
  exit 1
fi
# This marker skips extraction on subsequent launches; patching runs only to apply config settings.
if ! touch "$GAMEDIR/lib/.patched"; then
  pm_message "Could not write the APK setup marker."
  pm_finish
  exit 1
fi

if ! chmod +x "$RUNTIMEDIR/ua_host64"; then
  pm_message "Could not make ua_host64 executable."
  pm_finish
  exit 1
fi
export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"
# The runtime's Android input profile uses this Xbox name and maps triggers to right-stick input.
export UA_PAD_NAME="Xbox Wireless Controller"
export UA_RIGHT_STICK_BUTTONS=1

# The game reads a gamepad; gptokeyb2 provides the virtual pad and PortMaster exit hotkey.
$GPTOKEYB2 "$RUNTIMEDIR/ua_host64" -x &
pm_platform_helper "$RUNTIMEDIR/ua_host64"
"$RUNTIMEDIR/ua_host64"

pm_finish
