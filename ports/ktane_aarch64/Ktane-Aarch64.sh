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

source $controlfolder/control.txt

GAMEDIR=/$directory/ports/ktane_aarch64
cd $GAMEDIR

[ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
get_controls

> "$GAMEDIR/log.txt" && exec > >(tee "$GAMEDIR/log.txt") 2>&1

# port.json installs the runtime and its config in this nested directory.
RUNTIMEDIR="$GAMEDIR/ktane_aarch64"
if [ ! -f "$RUNTIMEDIR/ua_host64" ]; then
  pm_message "Missing ua_host64 in $RUNTIMEDIR."
  pm_finish
  exit 1
fi

# I am exposing some Unity-native graphic settings as well as custom-built camera zooming function.
# Export only recognized, validated settings; the editable config is not shell code.
load_runtime_config() {
  local config="$RUNTIMEDIR/Ktane-Aarch64.cfg" line key value
  [ -f "$config" ] || return 0

  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    [[ "$line" =~ ^[[:space:]]*(#|$) ]] && continue
    if [[ "$line" != *=* ]]; then
      echo "[port] Ignoring malformed runtime config line: $line"
      continue
    fi

    key="${line%%=*}"
    value="${line#*=}"
    key="${key//[[:space:]]/}"
    value="${value#"${value%%[![:space:]]*}"}"
    value="${value%"${value##*[![:space:]]}"}"
    [ -n "$value" ] || continue

    case "$key" in
      UA_RENDER_SCALE)
        if [[ "$value" =~ ^[0-9]+([.][0-9]+)?$ ]] && awk -v v="$value" 'BEGIN { exit !(v >= 0.25 && v <= 1) }'; then
          export "$key=$value"
        else
          echo "[port] Ignoring invalid $key value: $value (expected 0.25-1)"
        fi
        ;;
      UA_FRAME_RATE)
        if [[ "$value" == "desktop" || "$value" == "android" ]] ||
           { [[ "$value" =~ ^[0-9]+$ ]] && awk -v v="$value" 'BEGIN { exit !(v > 0) }'; }; then
          export "$key=$value"
        else
          echo "[port] Ignoring invalid $key value: $value (expected desktop, android, or a positive FPS value)"
        fi
        ;;
      UA_SWAP_INTERVAL|UA_SWAP_FLIP_DIRECTION)
        # Swap interval controls V-sync; flip direction swaps the held-object X/Y inputs.
        if [[ "$value" == "0" || "$value" == "1" ]]; then
          export "$key=$value"
        else
          echo "[port] Ignoring invalid $key value: $value (expected 0 or 1)"
        fi
        ;;
      UA_OBJECT_ZOOM_SPEED)
        if [[ "$value" =~ ^[0-9]+([.][0-9]+)?$ ]] && awk -v v="$value" 'BEGIN { exit !(v >= 0 && v <= 5) }'; then
          export "$key=$value"
        else
          echo "[port] Ignoring invalid $key value: $value (expected 0-5)"
        fi
        ;;
      UA_REPORT_ZOOM)
        if [[ "$value" =~ ^[0-9]+([.][0-9]+)?$ ]] && awk -v v="$value" 'BEGIN { exit !(v >= 0.01 && v <= 10) }'; then
          export "$key=$value"
        else
          echo "[port] Ignoring invalid $key value: $value (expected 0.01-10)"
        fi
        ;;
      UA_QUALITY)
        if [[ "$value" == "off" || "$value" =~ ^[a-z_]+=[0-9]+(,[a-z_]+=[0-9]+)*$ ]]; then
          export "$key=$value"
        else
          echo "[port] Ignoring invalid $key value: $value (expected off or comma-separated quality caps)"
        fi
        ;;
      *)
        echo "[port] Ignoring unsupported runtime config key: $key"
        ;;
    esac
  done < "$config"
}

load_runtime_config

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
  if ! mkdir -p "$GAMEDIR/lib" "$GAMEDIR/data" ||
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
  pm_message "APK version mismatch or patch failure! Check log.txt for details."
  sleep 5
  pm_finish
  exit 1
fi
# This marker skips extraction on subsequent launches; patching runs only to apply config settings.
touch "$GAMEDIR/lib/.patched"

# ua_host64 reads package metadata from its working directory, GAMEDIR.
if [ ! -f "$GAMEDIR/android_package.json" ]; then
  cp "$RUNTIMEDIR/android_package.json" "$GAMEDIR/android_package.json" || {
    pm_message "Could not copy android_package.json into $GAMEDIR."
    pm_finish
    exit 1
  }
fi

chmod +x "$RUNTIMEDIR/ua_host64"
export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"
# Present the known Xbox-style pad name to the Unity runtime while exporting right joystick input to do remappings.
export UA_PAD_NAME="Xbox Wireless Controller"
export UA_RIGHT_STICK_BUTTONS=1

# gptokeyb2 uses this port's mapping while the native runtime receives the controller.
$GPTOKEYB2 "$RUNTIMEDIR/ua_host64" -c "$RUNTIMEDIR/ktane_aarch64.gptk" &
pm_platform_helper "$RUNTIMEDIR/ua_host64"
"$RUNTIMEDIR/ua_host64"

pm_finish
