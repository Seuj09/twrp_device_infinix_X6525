# Prebuilts & Extracted Stock Assets (`X6525`)

## Already extracted
- `prebuilt/dtb.img` (`122,690` bytes) — extracted verbatim from clean stock `vendor_boot_b.img` DTB section (offset `50573312`).
  - Outer format: Android DT Table (`dt_table_header`, magic `0xd7b7ab1e`, `entry_cnt=1`, `entries_off=32`, `entry_sz=32`, `total_sz=122690`).
  - Inner FDT at offset `64`: magic `0xd00dfeed`, `totalsize=122626` (`Spreadtrum UMS9230 1H10 SoC`).
  - Kept verbatim as a DT table because Unisoc LK/U-Boot parses `0xd7b7ab1e` directly and `mkbootimg --dtb` copies it byte-for-byte.

## Still to extract via `scripts/extract_stock_x6525.sh`
1. **Kernel modules (`recovery/root/vendor/lib/modules/`)**:
   - Unpack genuine stock `vendor_dlkm_b.img` (EROFS, magic `0xe0f5e1e2`).
   - All `.ko` files MUST match stock `X6525 V1964/boot.img` vermagic:
     `5.4.210-android12-9-667269-g856cdf2f247e-ab665`
   - Never copy modules from unofficial OrangeFox `vendor_boot_b.img` `entry[1]` (it contains mismatched `5.15.123` modules).
2. **Stock Android 13 Unisoc decryption blobs (`recovery/root/vendor/`)**:
   - Extract from a live or mounted stock Android 13 `/vendor` (`ro.vendor.build.security_patch=2024-05-05`):
     - `vendor.sprd.hardware.trusty-service`
     - `vendor.keymint-unisoc-2.0`
     - `vendor.gatekeeper-1-0`
     - `storageproxyd` (if present on stock `/vendor`)
     - Corresponding init `.rc` files, VINTF manifests, and recursive `DT_NEEDED` `.so` dependencies reported by `readelf -d`.
