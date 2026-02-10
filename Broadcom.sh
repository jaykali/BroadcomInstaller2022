#!/usr/bin/env bash

set -euo pipefail

readonly SCRIPT_VERSION="2026.1"
readonly CONFLICTING_MODULES=(b44 b43 b43legacy ssb brcmsmac bcma)
readonly REQUIRED_PACKAGES=(broadcom-sta-dkms)

print_header() {
  clear
  cat <<'BANNER'
#####################################################################################
 __________                          .___
 \______   \_______  _________     __| _/____  ____   _____
  |    |  _/\_  __ \/  _ \__  \   / __ |/ ___\/  _ \ /     \
  |    |   \ |  | \(  <_> ) __ \_/ /_/ \  \__(  <_> )  Y Y  \
  |______  / |__|   \____(____  /\____ |\___  >____/|__|_|  /
         \/                   \/      \/    \/            \/
#####################################################################################
BANNER
  echo "Broadcom STA Installer version ${SCRIPT_VERSION}"
  echo "Originally created by SSTec Tutorials; modernized for 2026 systems"
  echo
}

log() {
  printf '[*] %s\n' "$*"
}

warn() {
  printf '[!] %s\n' "$*" >&2
}

die() {
  printf '[x] %s\n' "$*" >&2
  exit 1
}

require_root() {
  if [[ ${EUID} -ne 0 ]]; then
    die "Run this script as root (sudo ./Broadcom.sh)."
  fi
}

require_cmd() {
  local cmd=$1
  command -v "$cmd" >/dev/null 2>&1 || die "Missing required command: ${cmd}"
}

validate_platform() {
  [[ -r /etc/os-release ]] || die "Cannot read /etc/os-release."
  # shellcheck source=/dev/null
  source /etc/os-release
  local id_like=${ID_LIKE:-}
  if [[ "${ID:-}" != "kali" && "${id_like}" != *"debian"* ]]; then
    warn "This installer is tested for Kali/Debian-based systems; detected: ${PRETTY_NAME:-unknown}."
  else
    log "Detected OS: ${PRETTY_NAME:-unknown}"
  fi
}

is_broadcom_present() {
  if lspci -nnk 2>/dev/null | grep -qiE 'broadcom.*(network|wireless|802\.11)'; then
    return 0
  fi
  if lsusb 2>/dev/null | grep -qi 'broadcom'; then
    return 0
  fi
  return 1
}

show_detected_hardware() {
  log "Detected network adapters (lspci):"
  lspci -nnk | grep -Ei 'network|wireless|broadcom' || true
  echo
  log "Detected USB adapters (lsusb Broadcom matches):"
  lsusb | grep -i 'broadcom' || true
}

update_and_install() {
  log "Updating package lists..."
  apt-get update

  log "Installing required packages: ${REQUIRED_PACKAGES[*]}"
  apt-get install -y "${REQUIRED_PACKAGES[@]}"

  local kernel_release
  kernel_release=$(uname -r)

  log "Installing matching kernel headers for ${kernel_release}"
  apt-get install -y "linux-headers-${kernel_release}" || \
    warn "Could not install linux-headers-${kernel_release}; DKMS build may fail if headers are unavailable."
}

unload_conflicting_modules() {
  local module
  for module in "${CONFLICTING_MODULES[@]}"; do
    if lsmod | awk '{print $1}' | grep -qx "$module"; then
      log "Unloading conflicting module: ${module}"
      modprobe -r "$module" || warn "Failed to unload ${module}; continuing."
    fi
  done
}

load_wl_module() {
  log "Loading wl module..."
  if modprobe wl; then
    log "wl module loaded successfully."
  else
    die "Failed to load wl module. Check DKMS build logs and secure-boot settings."
  fi
}

show_status() {
  echo
  log "Driver status checks"
  echo "------------------------------------------------------------"
  dkms status || true
  lsmod | grep -E '^wl\b' || warn "wl module not currently loaded."
  modinfo wl | head -n 8 || warn "Unable to read wl module info."
  echo "------------------------------------------------------------"
}

install_driver() {
  require_root
  require_cmd apt-get
  require_cmd modprobe
  require_cmd lspci
  require_cmd dkms

  validate_platform
  show_detected_hardware
  if ! is_broadcom_present; then
    warn "No Broadcom network adapter detected. Continue only if detection is wrong."
  fi

  update_and_install
  unload_conflicting_modules
  load_wl_module
  show_status

  echo
  read -r -p "Reboot now to finalize changes? [y/N]: " reboot_answer
  if [[ "${reboot_answer,,}" == "y" || "${reboot_answer,,}" == "yes" ]]; then
    log "Rebooting system..."
    reboot
  else
    log "Reboot skipped. Please reboot manually before troubleshooting Wi-Fi."
  fi
}

show_commands() {
  cat <<'CMDS'
Commands executed by this installer:
  apt-get update
  apt-get install -y broadcom-sta-dkms linux-headers-$(uname -r)
  modprobe -r b44 b43 b43legacy ssb brcmsmac bcma
  modprobe wl
  dkms status
  lsmod | grep '^wl'
CMDS
}

print_help() {
  cat <<'HELP'
Usage: ./Broadcom.sh [option]

Options:
  --install      Run installation flow directly (non-menu mode)
  --commands     Show underlying commands
  --detect       Show hardware detection output and exit
  --help         Show this help message

No option opens the interactive menu.
HELP
}

interactive_menu() {
  PS3='Please enter your choice: '
  local options=("Install WiFi Driver" "Show Commands" "Detect Hardware" "Quit")
  select opt in "${options[@]}"; do
    case "$opt" in
      "Install WiFi Driver")
        install_driver
        ;;
      "Show Commands")
        show_commands
        ;;
      "Detect Hardware")
        show_detected_hardware
        ;;
      "Quit")
        break
        ;;
      *)
        warn "Invalid option"
        ;;
    esac
  done
}

main() {
  print_header
  case "${1:-}" in
    --install)
      install_driver
      ;;
    --commands)
      show_commands
      ;;
    --detect)
      require_cmd lspci
      show_detected_hardware
      ;;
    --help|-h)
      print_help
      ;;
    "")
      interactive_menu
      ;;
    *)
      die "Unknown option: $1 (use --help)"
      ;;
  esac
}

main "$@"
