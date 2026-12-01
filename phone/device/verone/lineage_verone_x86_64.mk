# Verone Phone for x86-64 PCs: redroid's container device (device/redroid, Apache-2.0)
# with LineageOS's full phone configuration, following LineageOS's own pattern for
# generic devices (lineage_cf_phone_x86_64.mk). See docs/phases/m2.md.

# 64-bit only (owner, 2026-11-30): the 32-bit side broke WebView and dex2oat32 on x86.
$(call inherit-product, device/redroid/redroid_x86_64_only.mk)
include vendor/lineage/build/target/product/lineage_generic_target.mk

# A container has no kernel of its own: Android runs on the host's kernel.
TARGET_NO_KERNEL_OVERRIDE := true
TARGET_DISABLE_EPPE := true

# Honest identity (D-005): a Verone phone, never a copied retail device.
PRODUCT_NAME := lineage_verone_x86_64
PRODUCT_DEVICE := redroid_x86_64_only
PRODUCT_BRAND := Verone
PRODUCT_MANUFACTURER := Verone
PRODUCT_MODEL := Verone Phone

# A phone, not a tablet (A-24).
PRODUCT_CHARACTERISTICS := default

# Android 16 sets up its process groups in one pass and stops at the first failure. On
# hosts that use only cgroup v2, the old v1 controllers cannot be mounted, and Docker has
# already mounted cgroup v2 for the container, so mark both steps optional (this file
# replaces the system file's entries of the same name). A-26, M2-04.
PRODUCT_COPY_FILES += \
    device/verone/cgroups.json:$(TARGET_COPY_OUT_VENDOR)/etc/cgroups.json

# SurfaceFlinger aborted while priming its shader cache with software graphics (no GPU,
# androidboot.redroid_gpu_mode=guest): "output buffer not gpu writeable". Skipping the
# priming only makes the first frames slightly slower. Revisit with the display work (M4).
PRODUCT_VENDOR_PROPERTIES += \
    service.sf.prime_shader_cache=0

# A container has no USB: adbd listens on the container's network (port 5555), which
# only the computer itself can reach.
PRODUCT_VENDOR_PROPERTIES += \
    service.adb.tcp.port=5555

# Container network settings (init.verone.rc).
PRODUCT_COPY_FILES += \
    device/verone/init.verone.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/init.verone.rc

# Verone's window mirrors the phone over adb as shell; let that mirror show secure screens
# (passwords), since it is the phone's only screen (frameworks/native 0001).
PRODUCT_VENDOR_PROPERTIES += \
    ro.verone.secure_mirror=true

# The window (remote submix) starts at Android's default media volume of 5/15, which is
# -33 dB there: sound seemed missing on the laptop. Start louder (owner, 2026-11-30).
PRODUCT_VENDOR_PROPERTIES += \
    ro.config.media_vol_default=12

# Release builds: no trade-in mode, so adb (Verone's window) works during first setup
# (frameworks/base 0002, M3-05).
PRODUCT_VENDOR_PROPERTIES += \
    ro.verone.no_trade_in_mode=true

# Release builds switch adb off by default; Verone's window needs it. It stays protected:
# ro.adb.secure=1 (only computers whose key Verone registers) and reachable only from the
# user's computer over the container network. AdbService turns adb_enabled on from this.
PRODUCT_VENDOR_PROPERTIES += \
    persist.sys.usb.config=adb
