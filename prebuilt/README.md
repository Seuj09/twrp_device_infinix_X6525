# Prebuilts & Extracted Stock Assets (`X6525`)

## Already extracted
- `prebuilt/dtb.img` (`122,690` bytes) — extracted verbatim from clean stock `vendor_boot_b.img` DTB section (offset `50573312`).
  - Outer format: Android DT Table (`dt_table_header`, magic `0xd7b7ab1e`, `entry_cnt=1`, `entries_off=32`, `entry_sz=32`, `total_sz=122690`).
  - Inner FDT at offset `64`: magic `0xd00dfeed`, `totalsize=122626` (`Spreadtrum UMS9230 1H10 SoC`).
  - Kept verbatim as a DT table because Unisoc LK/U-Boot parses `0xd7b7ab1e` directly and `mkbootimg --dtb` copies it byte-for-byte.
- **Kernel modules (`recovery/root/vendor/lib/modules/`, 50 modules):**
  - Unpacked from genuine stock `vendor_dlkm_b.img` (EROFS, magic `0xe0f5e1e2`).
  - Includes `spi-sprd.ko` (SPI3 bus required before touch drivers), crypto acceleration (`aes-ce-ccm.ko`, `aes-neon-blk.ko`, `sha1-ce.ko`), `sprd_soc_thm.ko`, `pwm-sprd.ko`, and `leds-sc27xx-bltc.ko`/`ledtrig-pattern.ko`.
  - All `.ko` files match stock `X6525 V1964/boot.img` vermagic:
    `5.4.210-android12-9-667269-g856cdf2f247e-ab665`
  - `gpio-sprd.ko`, `gpio-eic-sprd.ko`, `gpio-pmic-eic-sprd.ko` do not exist in `vendor_dlkm_b.img` or `stock_vendor.img` (where `/lib/modules` is a symlink to `/vendor_dlkm/lib/modules`) — they are built into stock 5.4 `boot.img`.
  - Never copy modules from unofficial OrangeFox `vendor_boot_b.img` `entry[1]` (it contains mismatched `5.15.123` modules).
- **Touch Host-Download firmware (`recovery/root/vendor/firmware/`):**
  - Extracted from `stock_vendor.img` `/firmware/`: `hdl_firmware_00.img`, `hdl_firmware_01.img` (TD4160), `focaltech_ts_fw.bin`, `novatek_ts_fw.bin`.
  - Loaded early via `write /sys/module/firmware_class/parameters/path /vendor/firmware` and `/lib/firmware` symlink in `init.recovery.X6525.rc`.
- **Stock Android 13 Unisoc bootctrl & decryption blobs (`recovery/root/vendor/`, `1.79 MiB`):**
  - Extracted from `stock_vendor.img` (EROFS, `ro.vendor.build.security_patch=2024-05-05`):
    - `bin/`: `rpmbserver`, `sprdstorageproxyd`, `tee_rpc`
    - `bin/hw/`: `android.hardware.gatekeeper@1.0-service.trusty`, `android.hardware.security.keymint@2.0-unisoc.service.trusty`, `vendor.sprd.hardware.trusty-service`, `vendor.sprd.hardware.boot@1.2-service`
    - `etc/vintf/manifest/`: matching 4 VINTF manifest XMLs
    - `lib64/` + `lib64/hw/vendor.sprd.hardware.trusty-impl.so`: 17 resolved vendor `DT_NEEDED` `.so` libraries
  - Note: 6 non-`/vendor` `DT_NEEDED` libraries live in `/system` or VNDK v33 (`android.hardware.common-V2-ndk.so`, `android.hardware.security.keymint-V2-ndk.so`, `android.hardware.security.secureclock-V1-ndk.so`, `android.hardware.security.sharedsecret-V1-ndk.so`, `libclang_rt.ubsan_standalone-aarch64-android.so`, `libgatekeeper.so`) — verify availability in `twrp-12.1` recovery output on build/boot.
