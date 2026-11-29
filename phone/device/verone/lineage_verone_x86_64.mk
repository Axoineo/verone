# Verone Phone for x86-64 PCs: redroid's container device (device/redroid, Apache-2.0)
# with LineageOS's full phone configuration, following LineageOS's own pattern for
# generic devices (lineage_cf_phone_x86_64.mk). See docs/phases/m2.md.

$(call inherit-product, device/redroid/redroid_x86_64.mk)
include vendor/lineage/build/target/product/lineage_generic_target.mk

# A container has no kernel of its own: Android runs on the host's kernel.
TARGET_NO_KERNEL_OVERRIDE := true
TARGET_DISABLE_EPPE := true

# Honest identity (D-005): a Verone phone, never a copied retail device.
PRODUCT_NAME := lineage_verone_x86_64
PRODUCT_DEVICE := redroid_x86_64
PRODUCT_BRAND := Verone
PRODUCT_MANUFACTURER := Verone
PRODUCT_MODEL := Verone Phone

# A phone, not a tablet (A-24).
PRODUCT_CHARACTERISTICS := default
