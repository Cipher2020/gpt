# Device and kernel baseline

## Device identity

- Board: `jdcloud,re-ss-01`
- Model: JDCloud RE-SS-01 / AX1800 Pro
- SoC family reported by the upstream device profile: `ipq6000`
- OpenWrt target: `qualcommax/ipq60xx`
- Device profile: `jdcloud_re-ss-01`

## Upstream source inspection

At the pinned LEDE master revision `dc66310547ae96ff36a80c6df404f6bb7a1af6a4`:

- `target/linux/qualcommax/Makefile` defaults to Linux 6.18.
- `target/linux/qualcommax/config-6.6` exists.
- `target/linux/qualcommax/patches-6.6` exists.
- Generic `backport-6.6`, `hack-6.6`, and `pending-6.6` patch directories exist.
- `target/linux/qualcommax/image/ipq60xx.mk` defines the `jdcloud_re-ss-01` profile using the eMMC image recipe.

The baseline workflow changes only the qualcommax kernel patch version selector from 6.18 to 6.6 in its temporary LEDE checkout. It does not modify the upstream repository or this project's source history.

## Image safety

The upstream profile defines eMMC image outputs. This project must not create raw GPT-writing instructions or substitute images from another device. A generated image is not considered safe to flash until its image type, metadata, upgrade compatibility, and boot-slot behavior have been checked against the running router and its recovery method.

## Build stages

1. Build an uncustomized device baseline with Linux 6.6.
2. Confirm the build completes and inspect generated image names and metadata.
3. Add requested packages and custom ARM64 binaries in separate, testable stages.
4. Only then prepare the final flash instructions.
