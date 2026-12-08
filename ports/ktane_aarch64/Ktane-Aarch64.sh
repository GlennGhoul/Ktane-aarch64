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
[ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
get_controls

GAMEDIR="/$directory/ports/ktane_aarch64"
cd "$GAMEDIR" || exit 1

> "$GAMEDIR/log.txt" && exec > >(tee "$GAMEDIR/log.txt") 2>&1

if [ -f "$GAMEDIR/ua_host64" ]; then
  RUNTIMEDIR="$GAMEDIR"
elif [ -f "$GAMEDIR/ktane_aarch64/ua_host64" ]; then
  RUNTIMEDIR="$GAMEDIR/ktane_aarch64"
else
  pm_message "Missing ua_host64 in $GAMEDIR or $GAMEDIR/ktane_aarch64."
  exit 1
fi

load_runtime_config() {
  local config line key value
  config="$RUNTIMEDIR/Ktane-Aarch64.cfg"
  if [ ! -f "$config" ] && [ -f "$GAMEDIR/Ktane-Aarch64.cfg" ]; then
    config="$GAMEDIR/Ktane-Aarch64.cfg"
  fi
  if [ ! -f "$config" ]; then
    echo "[port] Runtime config not found at $config; using wrapper defaults."
    return
  fi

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
        if [[ "$value" =~ ^[0-9]+([.][0-9]+)?$ ]] && awk -v scale="$value" 'BEGIN { exit !(scale >= 0.25 && scale <= 1) }'; then
          export "$key=$value"
        else
          echo "[port] Ignoring invalid $key value: $value (expected 0.25-1)"
          continue
        fi
        ;;
      UA_FRAME_RATE)
        if [[ "$value" == "desktop" || "$value" == "android" ]] ||
           { [[ "$value" =~ ^[0-9]+$ ]] && awk -v rate="$value" 'BEGIN { exit !(rate > 0) }'; }; then
          export "$key=$value"
        else
          echo "[port] Ignoring invalid $key value: $value (expected desktop, android, or a positive FPS value)"
          continue
        fi
        ;;
      UA_SWAP_INTERVAL)
        if [[ "$value" == "0" || "$value" == "1" ]]; then
          export "$key=$value"
        else
          echo "[port] Ignoring invalid $key value: $value (expected 0 or 1)"
          continue
        fi
        ;;
      UA_SWAP_FLIP_DIRECTION)
        if [[ "$value" == "0" || "$value" == "1" ]]; then
          export "$key=$value"
        else
          echo "[port] Ignoring invalid $key value: $value (expected 0 or 1)"
          continue
        fi
        ;;
      UA_OBJECT_ZOOM_SPEED)
        if [[ "$value" =~ ^[0-9]+([.][0-9]+)?$ ]] && awk -v speed="$value" 'BEGIN { exit !(speed >= 0 && speed <= 5) }'; then
          export "$key=$value"
        else
          echo "[port] Ignoring invalid $key value: $value (expected 0-5)"
          continue
        fi
        ;;
      UA_REPORT_ZOOM)
        if [[ "$value" =~ ^[0-9]+([.][0-9]+)?$ ]] && awk -v zoom="$value" 'BEGIN { exit !(zoom >= 0.01 && zoom <= 10) }'; then
          export "$key=$value"
        else
          echo "[port] Ignoring invalid $key value: $value (expected 0.01-10)"
          continue
        fi
        ;;
      UA_QUALITY)
        if [[ "$value" == "off" || "$value" =~ ^[a-z_]+=[0-9]+(,[a-z_]+=[0-9]+)*$ ]]; then
          export "$key=$value"
        else
          echo "[port] Ignoring invalid $key value: $value (expected off or comma-separated quality caps)"
          continue
        fi
        ;;
      *)
        echo "[port] Ignoring unsupported runtime config key: $key"
        continue
        ;;
    esac
    echo "[port] Runtime override: $key=$value"
  done < "$config"
}

load_runtime_config

# First-run extraction from user-provided APK
if [ ! -f "$GAMEDIR/lib/.patched" ]; then
  APK_FILE=$(find "$GAMEDIR" -maxdepth 1 -iname "*.apk" | head -n 1)
  if [ -z "$APK_FILE" ]; then
    pm_message "Missing APK! Place the arm64-v8a .apk inside ports/ktane_aarch64/ and relaunch."
    sleep 5
    exit 1
  fi

  pm_message "Extracting ARM64 libraries from APK..."
  mkdir -p "$GAMEDIR/lib" "$GAMEDIR/data"
  unzip -o -j "$APK_FILE" "lib/arm64-v8a/*.so" -d "$GAMEDIR/lib/" || exit 1

  if [ "$(basename "$APK_FILE")" != "game.apk" ]; then
    mv "$APK_FILE" "$GAMEDIR/game.apk"
  fi

fi

pm_message "Applying game, controller, and zoom patches..."
if python3 "$RUNTIMEDIR/tools/patch_il2cpp.py" "$GAMEDIR/lib/libil2cpp.so"; then
  touch "$GAMEDIR/lib/.patched"
else
  pm_message "APK version mismatch or patch failure! Check log.txt for details."
  sleep 5
  exit 1
fi

if [ ! -f "$GAMEDIR/android_package.json" ] && [ -f "$RUNTIMEDIR/android_package.json" ]; then
  cp "$RUNTIMEDIR/android_package.json" "$GAMEDIR/android_package.json" || {
    pm_message "Could not copy android_package.json into $GAMEDIR."
    exit 1
  }
fi

chmod +x "$RUNTIMEDIR/ua_host64"

export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"
export UA_PAD_NAME="Xbox Wireless Controller"
export UA_RIGHT_STICK_BUTTONS=1

$GPTOKEYB "ua_host64" -c "$RUNTIMEDIR/ktane_aarch64.gptk" &
pm_platform_helper "$RUNTIMEDIR/ua_host64"
"$RUNTIMEDIR/ua_host64"

pm_finish
