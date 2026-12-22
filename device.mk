#
# Copyright (C) 2026 The Team Win Recovery Project
#
# SPDX-License-Identifier: Apache-2.0
#

LOCAL_PATH := device/infinix/X6525

# Dynamic partitions
PRODUCT_USE_DYNAMIC_PARTITIONS := true

# A/B support
AB_OTA_UPDATER := true
AB_OTA_PARTITIONS += \
    boot \
    dtbo \
    odm \
    product \
    system \
    system_ext \
    vendor \
    vendor_boot \
    vendor_dlkm

# Boot control & update engine
PRODUCT_PACKAGES += \
    android.hardware.boot@1.2-impl \
    android.hardware.boot@1.2-impl.recovery \
    android.hardware.boot@1.2-service \
    bootctrl.default \
    update_engine \
    update_engine_sideload \
    update_verifier

# Fastbootd
PRODUCT_PACKAGES += \
    fastbootd

# Crypto / FBE helpers
# NOTE: Stock X6525 uses Unisoc AIDL KeyMint 2.0 (vendor.keymint-unisoc-2.0),
# HIDL Gatekeeper 1.0 (vendor.gatekeeper-1-0), and Trusty
# (vendor.sprd.hardware.trusty-service). Extract the genuine stock Android 13
# /vendor binaries, libraries, VINTF manifests, and init .rc files with
# scripts/extract_stock_x6525.sh into recovery/root/vendor/.
PRODUCT_PACKAGES += \
    libkeymaster4 \
    libkeymaster41 \
    libpuresoftkeymasterdevice

# Shipping API level (set to 32 for twrp-12.1 BOARD_SYSTEMSDK_VERSIONS compatibility;
# stock X6525 launched on Android 13 / API 33)
PRODUCT_SHIPPING_API_LEVEL := 32

# Prebuilt verbatim DT table for vendor_boot v4
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/prebuilt/dtb.img:dtb.img

# Platform vendor_ramdisk (entry[0]) GSI AVB pubkeys
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/prebuilt/vendor_ramdisk/first_stage_ramdisk/avb/q-gsi.avbpubkey:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/first_stage_ramdisk/avb/q-gsi.avbpubkey \
    $(LOCAL_PATH)/prebuilt/vendor_ramdisk/first_stage_ramdisk/avb/r-gsi.avbpubkey:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/first_stage_ramdisk/avb/r-gsi.avbpubkey \
    $(LOCAL_PATH)/prebuilt/vendor_ramdisk/first_stage_ramdisk/avb/s-gsi.avbpubkey:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/first_stage_ramdisk/avb/s-gsi.avbpubkey

# Inherit any extracted vendor blobs when present
$(call inherit-product-if-exists, $(LOCAL_PATH)/vendor_blobs.mk)
