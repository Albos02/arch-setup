#!/bin/bash

# Bluetooth GUI using bluetoothctl + zenity
# Requires: bluez, bluez-utils, zenity

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
TERMINAL="foot"

ensure_bluetooth_service() {
  if ! systemctl is-active --quiet bluetooth 2>/dev/null; then
    zenity --question --title="Bluetooth" --text="Bluetooth service is not running.\nStart it now?" --width=300
    if [ $? -eq 0 ]; then
      pkexec systemctl start bluetooth
      sleep 1
    else
      exit 1
    fi
  fi
}

unblock_rfkill() {
  rfkill unblock bluetooth 2>/dev/null
}

get_adapter_status() {
  local info
  info=$(bluetoothctl show 2>/dev/null)
  if echo "$info" | grep -q "Powered: yes"; then
    echo "on"
  elif echo "$info" | grep -q "Powered: no"; then
    echo "off"
  else
    echo "no-controller"
  fi
}

toggle_power() {
  local status
  status=$(get_adapter_status)
  if [ "$status" = "on" ]; then
    bluetoothctl power off >/dev/null 2>&1
  elif [ "$status" = "off" ]; then
    bluetoothctl power on >/dev/null 2>&1
    sleep 1
  fi
}

scan_devices() {
  zenity --info --title="Bluetooth Scan" --text="Scanning for devices...\nThis will run for 10 seconds." --width=300 &
  bluetoothctl scan on >/dev/null 2>&1 &
  local scan_pid=$!
  sleep 10
  kill "$scan_pid" 2>/dev/null
  bluetoothctl scan off >/dev/null 2>&1
}

get_paired_devices() {
  bluetoothctl devices Paired 2>/dev/null | while read -r _ mac name; do
    [ -n "$mac" ] && echo "$mac|$name|paired"
  done
}

get_available_devices() {
  bluetoothctl devices 2>/dev/null | while read -r _ mac name; do
    [ -n "$mac" ] && echo "$mac|$name"
  done
}

get_connected_devices() {
  bluetoothctl devices Connected 2>/dev/null | while read -r _ mac name; do
    [ -n "$mac" ] && echo "$mac|$name|connected"
  done
}

get_device_info() {
  bluetoothctl info "$1" 2>/dev/null
}

remove_device() {
  bluetoothctl remove "$1" >/dev/null 2>&1
}

connect_device() {
  bluetoothctl connect "$1" >/dev/null 2>&1 &
  local pid=$!
  (
    sleep 5
    kill $pid 2>/dev/null
  ) &
  local timeout_pid=$!
  wait $pid 2>/dev/null
  kill $timeout_pid 2>/dev/null
}

disconnect_device() {
  bluetoothctl disconnect "$1" >/dev/null 2>&1
}

pair_device() {
  bluetoothctl pair "$1" >/dev/null 2>&1 &
  local pid=$!
  (
    sleep 15
    kill $pid 2>/dev/null
  ) &
  local timeout_pid=$!
  wait $pid 2>/dev/null
  kill $timeout_pid 2>/dev/null
  sleep 1
  bluetoothctl trust "$1" >/dev/null 2>&1
}

trust_device() {
  bluetoothctl trust "$1" >/dev/null 2>&1
}

build_device_list() {
  local paired connected list=""
  paired=$(bluetoothctl devices Paired 2>/dev/null | awk '{$1=""; print substr($0,2)}')
  connected=$(bluetoothctl devices Connected 2>/dev/null | awk '{$1=""; print substr($0,2)}')

  printf "%-36s %-20s %s\n" "MAC ADDRESS" "NAME" "STATUS"
  printf "%-36s %-20s %s\n" "────────────────────────────────────" "────────────────────" "────────"

  while IFS='|' read -r mac name; do
    [ -z "$mac" ] && continue
    local status=""
    if echo "$connected" | grep -qi "$mac"; then
      status="● Connected"
    elif echo "$paired" | grep -qi "$mac"; then
      status="○ Paired"
    else
      status="○ Available"
    fi
    printf "%-36s %-20s %s\n" "$mac" "$name" "$status"
  done < <(get_available_devices)
}

main_menu() {
  local status
  status=$(get_adapter_status)

  while true; do
    local devices_list
    devices_list=$(build_device_list)

    local adapter_status_text=""
    local toggle_label=""
    if [ "$status" = "on" ]; then
      adapter_status_text="Adapter: ON"
      toggle_label="Turn Bluetooth OFF"
    elif [ "$status" = "off" ]; then
      adapter_status_text="Adapter: OFF"
      toggle_label="Turn Bluetooth ON"
    else
      adapter_status_text="No Bluetooth adapter found"
      toggle_label="Retry"
    fi

    local choice
    choice=$(zenity --list --title="Bluetooth Manager" \
      --text="$adapter_status_text\n\n<b>Devices:</b>\n$devices_list" \
      --column="Action" --column="Description" \
      --width=600 --height=500 \
      --ok-label="Select" --cancel-label="Close" \
      "$toggle_label" "Power the Bluetooth adapter on/off" \
      "Scan" "Scan for new devices (10s)" \
      "Connect" "Connect to a device" \
      "Disconnect" "Disconnect a device" \
      "Pair" "Pair with a new device" \
      "Remove" "Remove/unpair a device" \
      "Info" "Show device information" \
      "Trust" "Trust a device for auto-connect")

    [ $? -ne 0 ] && break

    case "$choice" in
      *"Bluetooth"*)
        toggle_power
        status=$(get_adapter_status)
        ;;
      "Scan")
        scan_devices
        zenity --info --title="Bluetooth" --text="Scan complete." --width=200
        ;;
      "Connect")
        local dev mac name
        dev=$(bluetoothctl devices 2>/dev/null | zenity --list --title="Connect" \
          --text="Select a device to connect:" \
          --column="MAC" --column="Name" \
          --width=500 --height=300 --print-column=1)
        [ -z "$dev" ] && continue
        mac=$(echo "$dev" | awk '{print $1}')
        name=$(bluetoothctl devices 2>/dev/null | grep "$mac" | awk '{$1=""; print substr($0,2)}')
        connect_device "$mac"
        sleep 1
        if bluetoothctl devices Connected 2>/dev/null | grep -q "$mac"; then
          zenity --info --title="Connected" --text="Connected to $name" --width=250
        else
          zenity --warning --title="Failed" --text="Failed to connect to $name.\nTry pairing first or check the device." --width=300
        fi
        ;;
      "Disconnect")
        local dev
        dev=$(bluetoothctl devices Connected 2>/dev/null | zenity --list --title="Disconnect" \
          --text="Select a device to disconnect:" \
          --column="MAC" --column="Name" \
          --width=500 --height=300 --print-column=1)
        [ -z "$dev" ] && continue
        local mac=$(echo "$dev" | awk '{print $1}')
        disconnect_device "$mac"
        zenity --info --title="Disconnected" --text="Device disconnected." --width=200
        ;;
      "Pair")
        local dev mac name
        dev=$(bluetoothctl devices 2>/dev/null | grep -v "Paired" | zenity --list --title="Pair" \
          --text="Select a device to pair with:" \
          --column="MAC" --column="Name" \
          --width=500 --height=300 --print-column=1)
        [ -z "$dev" ] && continue
        mac=$(echo "$dev" | awk '{print $1}')
        name=$(bluetoothctl devices 2>/dev/null | grep "$mac" | awk '{$1=""; print substr($0,2)}')
        zenity --info --title="Pairing" --text="Pairing with $name...\nCheck the device for a confirmation." --width=300
        pair_device "$mac"
        sleep 1
        if bluetoothctl devices Paired 2>/dev/null | grep -q "$mac"; then
          zenity --info --title="Paired" --text="Successfully paired with $name" --width=250
          trust_device "$mac"
        else
          zenity --warning --title="Pairing" --text="Pairing may have failed. Try again or use the terminal:" --width=300
        fi
        ;;
      "Remove")
        local dev
        dev=$(bluetoothctl devices 2>/dev/null | zenity --list --title="Remove Device" \
          --text="Select a device to remove/unpair:" \
          --column="MAC" --column="Name" \
          --width=500 --height=300 --print-column=1)
        [ -z "$dev" ] && continue
        local mac=$(echo "$dev" | awk '{print $1}')
        local name=$(bluetoothctl devices 2>/dev/null | grep "$mac" | awk '{$1=""; print substr($0,2)}')
        zenity --question --title="Remove" --text="Remove $name ($mac)?" --width=300
        [ $? -eq 0 ] || continue
        remove_device "$mac"
        zenity --info --title="Removed" --text="$name removed." --width=200
        ;;
      "Info")
        local dev
        dev=$(bluetoothctl devices 2>/dev/null | zenity --list --title="Device Info" \
          --text="Select a device:" \
          --column="MAC" --column="Name" \
          --width=500 --height=300 --print-column=1)
        [ -z "$dev" ] && continue
        local mac=$(echo "$dev" | awk '{print $1}')
        local info
        info=$(get_device_info "$mac")
        zenity --text-info --title="Device Info: $mac" \
          --width=500 --height=400 --filename=<(echo "$info")
        ;;
      "Trust")
        local dev
        dev=$(bluetoothctl devices 2>/dev/null | zenity --list --title="Trust Device" \
          --text="Select a device to trust:" \
          --column="MAC" --column="Name" \
          --width=500 --height=300 --print-column=1)
        [ -z "$dev" ] && continue
        local mac=$(echo "$dev" | awk '{print $1}')
        local name=$(bluetoothctl devices 2>/dev/null | grep "$mac" | awk '{$1=""; print substr($0,2)}')
        trust_device "$mac"
        zenity --info --title="Trusted" --text="$name is now trusted." --width=250
        ;;
    esac
  done
}

if ! command -v bluetoothctl &>/dev/null; then
  zenity --error --title="Bluetooth" --text="bluetoothctl not found.\nInstall bluez-utils:\n  sudo pacman -S bluez bluez-utils"
  exit 1
fi

if ! command -v zenity &>/dev/null; then
  echo "Error: zenity is required. Install it with: sudo pacman -S zenity"
  exit 1
fi

ensure_bluetooth_service
unblock_rfkill
main_menu
