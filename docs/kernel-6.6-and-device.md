# Redmi AC2100 test platform and online-terminal feature

## Device and build target

- Device: Xiaomi Redmi Router AC2100
- Target: `ramips/mt7621`
- Device profile: `xiaomi_redmi-router-ac2100`
- Package architecture: `mipsel_24kc`
- Source: `https://github.com/coolsnowwolf/lede`, master pinned to `dc66310547ae96ff36a80c6df404f6bb7a1af6a4` in the baseline workflow
- Package manager: OPKG; keep `CONFIG_USE_APK` disabled and explicitly select `CONFIG_PACKAGE_opkg=y`

The earlier JDCloud RE-SS-01 / qualcommax work is preserved on branch `jdcloud-arthur-baseline`.

## FanchmWrt online-terminal research

The FanchmWrt implementation is not just a LuCI view:

- Its `fwxd` userspace daemon maintains client state and exposes data through ubus.
- Its client structure includes `online_time` and `offline_time`.
- The daemon reads `/proc/net/af_client` for kernel-reported client information.
- That proc entry is supplied by FanchmWrt's own `fwx.ko` kernel module, so the daemon cannot simply be copied into an unmodified LEDE build and expected to work.

FanchmWrt's README also contains a personal-use-only restriction for its parental-control feature source. This project will implement only the requested generic client-presence/timestamp functionality independently, rather than copying its application/URL inspection or parental-control implementation.

## Independent LEDE implementation plan

1. Identify associated wireless clients through the supported wireless/hostapd interfaces.
2. Identify wired and LAN clients using the kernel neighbor table and bridge forwarding database, with DHCP leases used only to enrich IP/hostname data.
3. Track state transitions by MAC address and timestamp them using the router's local clock.
4. Persist a small bounded history so online/offline times survive daemon restarts.
5. Expose a read-only ubus/rpcd API.
6. Add a LuCI page showing online state, MAC, IP, hostname, connection type, first/last online time, and last offline time.

A generic implementation must account for sleep/power-save clients, stale ARP/neighbor entries, DHCP lease retention, IPv6, and wired bridge behavior. The UI should distinguish "currently associated" from "recently seen" rather than treating every cached neighbor as online.

## Binary compatibility

The AC2100 target uses `mipsel_24kc`, not ARM64. EasyTier and FileBrowser must be rebuilt for or explicitly verified against this target. Never place an ARM64 executable into this firmware.
