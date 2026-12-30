#
# Copyright (C) 2026 The Team Win Recovery Project
#
# SPDX-License-Identifier: Apache-2.0
#

LOCAL_PATH := device/infinix/X6525

# Virtual A/B with vendor_ramdisk (entry[0] first-stage e2fsck/linker64)
$(call inherit-product, $(SRC_TARGET_DIR)/product/virtual_ab_ota/launch_with_vendor_ramdisk.mk)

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

# Boot control & update engine (AOSP boot@1.2 HAL + recovery impl)
PRODUCT_PACKAGES += \
    android.hardware.boot@1.2-impl \
    android.hardware.boot@1.2-impl.recovery \
    android.hardware.boot@1.2-service \
    update_engine \
    update_engine_sideload \
    update_verifier

# Health HAL (battery level in TWRP 12.1)
PRODUCT_PACKAGES += \
    android.hardware.health@2.1-impl \
    android.hardware.health@2.1-impl.recovery \
    android.hardware.health@2.1-service

# Fastbootd
PRODUCT_PACKAGES += \
    fastbootd

# Shipping API level (set to 32 for twrp-12.1 BOARD_SYSTEMSDK_VERSIONS compatibility;
# stock X6525 launched on Android 13 / API 33)
PRODUCT_SHIPPING_API_LEVEL := 32

# Prebuilt verbatim DT table for vendor_boot v4
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/prebuilt/dtb.img:dtb.img

# Platform vendor_ramdisk (entry[0]) first-stage fstab and GSI AVB pubkeys
# (kept as manual PRODUCT_COPY_FILES; do not inherit gsi_keys.mk to avoid duplicate rules)
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/prebuilt/vendor_ramdisk/first_stage_ramdisk/fstab.X6525:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/first_stage_ramdisk/fstab.X6525 \
    $(LOCAL_PATH)/prebuilt/vendor_ramdisk/first_stage_ramdisk/avb/q-gsi.avbpubkey:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/first_stage_ramdisk/avb/q-gsi.avbpubkey \
    $(LOCAL_PATH)/prebuilt/vendor_ramdisk/first_stage_ramdisk/avb/r-gsi.avbpubkey:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/first_stage_ramdisk/avb/r-gsi.avbpubkey \
    $(LOCAL_PATH)/prebuilt/vendor_ramdisk/first_stage_ramdisk/avb/s-gsi.avbpubkey:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/first_stage_ramdisk/avb/s-gsi.avbpubkey

# Platform vendor_ramdisk (entry[0]) core first-stage GKI 5.4.210 modules
# Required by stock_boot.img /init for normal boot (clocks, PMIC, pinctrl/GPIO, I2C/SPI/DMA, Trusty/RPMB, eMMC/UFS)
VENDOR_RAMDISK_MODULES := \
    sprd_wdt_fiq.ko \
    sprd_sip_svc.ko \
    sprd_systimer.ko \
    sprd_time_sync.ko \
    clk-sprd.ko \
    ums9230-clk.ko \
    sprd_hwspinlock.ko \
    sprd_soc_id.ko \
    spi-sprd-adi.ko \
    sprd-sc27xx-spi.ko \
    sprd_pmic_syscon.ko \
    sc2730-regulator.ko \
    rtc-sc27xx.ko \
    sprd_7sreset.ko \
    nvmem-sc27xx-efuse.ko \
    nvmem_sprd_cache_efuse.ko \
    nvmem_sprd_efuse.ko \
    pinctrl-sprd.ko \
    pinctrl-sprd-qogirl6.ko \
    gpio-sprd.ko \
    gpio-eic-sprd.ko \
    gpio-pmic-eic-sprd.ko \
    i2c-sprd.ko \
    i2c-sprd-hw-v2.ko \
    spi-sprd.ko \
    virt-dma.ko \
    sprd-dma.ko \
    sprd-cpufreq-v2.ko \
    sprd-cpufreq-public.ko \
    trusty.ko \
    trusty-pm.ko \
    trusty-log.ko \
    trusty-irq.ko \
    trusty-virtio.ko \
    trusty-ipc.ko \
    sprd_shm.ko \
    trusty-tui.ko \
    rpmb.ko \
    mmc_hsq.ko \
    mmc_swcq.ko \
    sdhci-sprd.ko \
    ufs-sprd_qogirl6.ko \
    modules.dep \
    modules.load

PRODUCT_COPY_FILES += \
    $(foreach mod,$(VENDOR_RAMDISK_MODULES), \
        $(LOCAL_PATH)/prebuilt/vendor_ramdisk/lib/modules/$(mod):$(TARGET_COPY_OUT_VENDOR_RAMDISK)/lib/modules/$(mod))

# Inherit any extracted vendor blobs when present
$(call inherit-product-if-exists, $(LOCAL_PATH)/vendor_blobs.mk)
