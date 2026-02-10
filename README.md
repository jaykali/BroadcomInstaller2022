# BroadcomInstaller2022 (Modernized for 2026)

Automated shell script to install Broadcom STA Wi‑Fi drivers on modern Kali/Debian-based systems.

> Originally created for Kali Linux 2022.x and updated to improve reliability and safety for current 2026 environments.

## What this script does

1. Detects Broadcom hardware (PCI/USB)
2. Installs required package(s): `broadcom-sta-dkms`
3. Attempts to install matching kernel headers: `linux-headers-$(uname -r)`
4. Unloads conflicting Broadcom-related modules (`b43`, `ssb`, `bcma`, etc.)
5. Loads the `wl` module
6. Shows status checks (`dkms status`, `lsmod`, `modinfo`)
7. Offers optional reboot

## Requirements

- Kali Linux or Debian-based distro
- Root privileges (`sudo`)
- Internet access for apt package installation

## Installation

```bash
# Clone the repository
git clone https://github.com/jaykali/BroadcomInstaller2022

# Enter into the directory
cd BroadcomInstaller2022

# Make the script executable
chmod +x Broadcom.sh
```

## Usage

### Interactive menu

```bash
sudo ./Broadcom.sh
```

### Direct commands

```bash
# Run installation flow directly
sudo ./Broadcom.sh --install

# Show command reference
./Broadcom.sh --commands

# Detect hardware only
./Broadcom.sh --detect

# Help
./Broadcom.sh --help
```

## Notes

- If `wl` fails to load, check:
  - `dkms status`
  - Secure Boot state (can block unsigned kernel modules)
  - Correct kernel headers for your running kernel
- Reboot after installation is recommended.

## Legacy guide (historical)

Original 2020 article reference:
https://www.kalilinux.in/2020/03/how-to-install-wi-fi-driver-in-kali-linux.html
