# Xiaomi Redmi Router AC2100 OpenWrt Firmware

This repository contains the build configuration and automation for the first test device in this project.

## Current test device

- Device: Xiaomi Redmi Router AC2100
- OpenWrt source: https://github.com/coolsnowwolf/lede
- Source branch: master (pinned commit in the workflow for reproducibility)
- Target: `ramips/mt7621`
- Device profile: `xiaomi_redmi-router-ac2100`
- Package architecture: `mipsel_24kc`
- Package manager: **OPKG** (`CONFIG_USE_APK` must remain disabled; `opkg` is selected explicitly)

The JDCloud RE-SS-01 (Arthur) work is preserved on the `jdcloud-arthur-baseline` branch. It is not the current test target.

## Build status

The current workflow builds an uncustomized Redmi AC2100 baseline first. No generated image is considered flash-ready until its exact image type, metadata, device compatibility, and recovery/installation path have been checked.

## Planned customizations

- Full LuCI menu and LuCI Commands
- DDNS
- EasyTier (must be rebuilt or verified for MIPS little-endian; ARM64 binaries cannot run on this device)
- FileBrowser v2.23.0 (must be built or verified for MIPS little-endian; ARM64 binaries cannot run on this device)
- qBittorrent
- Samba4
- AutoReboot
- PushBot, wrtbwmon and LuCI traffic-monitor interface
- Online terminal/client list with online/offline timestamps (independent lightweight implementation for LEDE)
- LAN: 192.168.5.1
- Separate 2.4 GHz and 5 GHz SSIDs

## Resource and compatibility notes

The Redmi AC2100 is a MIPS-based device with substantially different userspace ABI from the ARM64 JDCloud Arthur. All third-party executables must match the target architecture and musl ABI. The router's available RAM/flash must also be considered before enabling large services such as qBittorrent.

## Security

Do not commit DDNS credentials, network secrets, Samba passwords, private keys, or other credentials. Runtime secrets should be entered locally after flashing or injected through a protected mechanism.

## Safety

Do not write raw NAND/eMMC partitions manually. Use only the verified image type and upgrade path for this exact device. Keep a known-good recovery method available.
