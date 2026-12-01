# JDCloud RE-SS-01 (AX1800 Pro) OpenWrt Firmware

This repository contains the build configuration and automation for a customized firmware targeting:

- Device: JDCloud RE-SS-01 (AX1800 Pro)
- OpenWrt source: https://github.com/coolsnowwolf/lede
- Source branch: master
- Target: qualcommax/ipq60xx
- Device profile: jdcloud,re-ss-01
- Intended kernel baseline: Linux 6.6 (subject to source/patch compatibility verification)

## Build status

The repository is being initialized. No firmware image is considered flash-ready until the source revision, device image recipe, package selection, and generated image have all been checked.

## Planned customizations

- Full LuCI menu and LuCI Commands
- DDNS
- EasyTier (bundled ARM64 binary and procd service)
- FileBrowser v2.23.0 (bundled ARM64 binary)
- qBittorrent
- Samba4
- AutoReboot
- PushBot, wrtbwmon and LuCI traffic-monitor interface
- LAN: 192.168.5.1
- Separate 2.4 GHz and 5 GHz SSIDs

## Security

Do not commit DDNS credentials, network secrets, Samba passwords, private keys, or other credentials. Runtime secrets should be entered locally after flashing or injected through a protected mechanism.

## Safety

Do not write raw GPT/eMMC partitions manually. Use only the verified upgrade image and upgrade path for this exact device. Keep a known-good recovery method available.
