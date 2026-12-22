# Official TWRP Maintainer Checklist — Infinix Smart 8 (`X6525`)

Reference: https://twrp.me/faq/OfficialMaintainer.html

## Verified Stock Baseline
- **Device:** Infinix Smart 8 (`ro.product.device=X6525`, `ro.board.platform=ums9230`)
- **Partition Layout:** A/B dynamic partitions (`super` = `5242880000` B), **no `recovery` partition**; recovery is ramdisk entry 1 inside `vendor_boot_a/b` (`104857600` B, Header v4, page size `4096`).
- **Stock Kernel (`X6525 V1964/boot.img`):** `ANDROID!` v4, `os=13.0.0`, `patch=2025-10`, `AVBf` footer, `Linux version 5.4.210-android12-9-667269-g856cdf2f247e-ab665`.
- **Stock Modules (`vendor_dlkm_b.img`, EROFS):** `vermagic=5.4.210-android12-9-667269-g856cdf2f247e-ab665 SMP preempt mod_unload modversions aarch64` — **exact ABI match**.
- **Stock DTB (`prebuilt/dtb.img`):** Verbatim `122,690`-byte Android DT Table (`0xd7b7ab1e`, `entry_cnt=1`) wrapping inner FDT (`0xd00dfeed`, `122,626` B, `Spreadtrum UMS9230 1H10 SoC`).
- **Panels:** 3 stock variants (`lcd_td4160_hx`, `lcd_td4160_txd`, `lcd_ft8057s_dpt`), `720x1612` HD+.

## Before Testing / Submitting (Open Items)
- [x] Stage verified `5.4.210-android12-9` `.ko` modules from `vendor_dlkm_b.img` (50 modules, including `spi-sprd.ko` for SPI3 touch, crypto `aes-ce-ccm`/`aes-neon-blk`/`sha1-ce`, `sprd_soc_thm`, `pwm-sprd`, `leds-sc27xx-bltc`/`ledtrig-pattern`; `gpio-sprd`/`gpio-eic-sprd`/`gpio-pmic-eic-sprd` are built into stock 5.4 `boot.img`).
- [x] Stage 4 stock touch Host-Download firmware files (`hdl_firmware_00.img`, `hdl_firmware_01.img`, `focaltech_ts_fw.bin`, `novatek_ts_fw.bin`) into `recovery/root/vendor/firmware/` and configure `/sys/module/firmware_class/parameters/path` + `/lib/firmware` symlink before `insmod`.
- [x] Dual eMMC (`201d0000.sdio`) + UFS (`20200000.ufs`) support via bootloader-supplied `${ro.boot.boot_devices}` in `init.recovery.X6525.rc` (keeping stock `recovery.fstab` `sysfs_path` untouched).
- [x] Stage stock Android 13 `/vendor` decryption & bootctrl binaries, VINTF manifests, and 17 resolved vendor `.so` dependencies (`1.79 MiB`) from `stock_vendor.img` (`vendor.sprd.boot-hal-1-2`, `vendor.rpmbsvr`, `sprdstorageproxyd`, `tee_rpc`, `vendor.sprd.hardware.trusty-service`, `vendor.keymint-unisoc-2.0`, `vendor.gatekeeper-1-0`).
- [x] Confirm exact `BOARD_SUPER_PARTITION_GROUPS` name via `lpdump` (`group_unisoc`, `5240782848` B, Virtual A/B `virtual_ab_device`).
- [x] Confirm exact `TW_BRIGHTNESS_PATH` and `TW_MAX_BRIGHTNESS` via `/sys/class/backlight/*` on device (`sprd_backlight`, `max=4095`).
- [x] Confirm exact UDC controller path under `/sys/class/udc/*` for USB configfs (`musb-hdrc.1.auto`), plus `sideload`, `mtp`, `mass_storage`, and `mass_storage,adb` configfs triggers.
- [x] Confirm live thermal/battery sysfs nodes (`thermal_zone15` = `soc-thmzone`, `/sys/class/power_supply/battery` + `sc27xx-fgu`) and enable `TW_INCLUDE_NTFS_3G`, `TW_HAS_MTP`, `TARGET_USE_CUSTOM_LUN_FILE_PATH`, and `TARGET_SCREEN_WIDTH`/`HEIGHT`.
- [x] Convert `init.recovery.X6525.rc` from multiline `exec` loop to native Android `init` `insmod` statements (50 modules, `spi-sprd.ko` before touch drivers) and add `OTG_CTL` chmod.
- [x] Fix `twrp-12.1` build blocker: `PRODUCT_SHIPPING_API_LEVEL := 32` (`BOARD_SYSTEMSDK_VERSIONS=32`) and strict `set -e` around `lunch`.
- [ ] Verify clean build in GitHub Actions (`.github/workflows/build-twrp.yml`, zero out-of-tree patches to `bootable/recovery`).
- [ ] Verify on `twrp-12.1` build/boot whether these 6 non-`/vendor` system/VNDK v33 `.so` dependencies are present in the recovery ramdisk (otherwise pull from stock `/system` or target `twrp-14.1`):
  - `android.hardware.common-V2-ndk.so`
  - `android.hardware.security.keymint-V2-ndk.so` (Android 13 KeyMint v2)
  - `android.hardware.security.secureclock-V1-ndk.so`
  - `android.hardware.security.sharedsecret-V1-ndk.so`
  - `libclang_rt.ubsan_standalone-aarch64-android.so`
  - `libgatekeeper.so`
- [ ] Note on `bootctrl`: `device.mk` builds AOSP `bootctrl.default` + `android.hardware.boot@1.2-impl.recovery`; stock `stock_vendor.img` also ships `lib64/hw/unisoc.bootctrl.so` if vendor bootctrl is needed during slot-switching tests.

## Official Functional Checklist (`twrp.me/faq/OfficialMaintainer.html`)

### Blocking Checks (MUST PASS)
- [ ] Correct screen/recovery size (`720x1612`)
- [ ] Working touch, screen (test `td4160_hx`; seek community confirmation for `td4160_txd` & `ft8057s_dpt`)
- [ ] Backup to internal/microSD
- [ ] Restore from internal/microSD
- [ ] Reboot to system
- [ ] ADB

### Medium Checks
- [ ] `update.zip` sideload
- [ ] UI colors (no red/blue inversion)
- [ ] Screen goes off and on
- [ ] F2FS/EXT4 support, exFAT/NTFS where supported
- [ ] All important partitions listed in mount/backup lists
- [ ] Backup/restore to/from external (USB-OTG) storage
- [ ] Backup/restore to/from ADB (`adb backup` / `adb restore`)
- [ ] Decrypt `/data` (stock Android 13 FBEv2 + metadata encryption)
- [ ] Correct date/time

### Minor Checks
- [ ] MTP export
- [ ] Reboot to bootloader
- [ ] Reboot to recovery
- [ ] Poweroff
- [ ] Battery level
- [ ] Temperature
- [ ] Encrypted backups
- [ ] Input devices via USB (USB-OTG) — keyboard, mouse, disks
- [ ] USB mass storage export
- [ ] Set brightness
- [ ] Vibrate
- [ ] Screenshot
- [ ] Partition SD card

## Honest Decryption Verification Plan (No Stock A13 Rollback on Maintainer Unit)
Because the maintainer's daily `slot_b` runs an Android 16 GSI (while `slot_a` holds EDK2):
1. Verify all Blocking and hardware Medium/Minor checks on `slot_b` using stock `X6525 V1964/boot.img` (`5.4.210-android12-9`) + CI-built `vendor_boot.img` (keep `slot_a` untouched).
2. Recruit 1–2 stock Android 13 `X6525` community testers to flash the CI-built `vendor_boot.img`, confirm clean `reboot to system` and PIN/pattern `/data` decryption on stock A13, and send back `/tmp/recovery.log`.
3. Never mark `/data` decryption (or untested panel variants) as verified until backed by real test logs.

## Official Submission Steps
1. Push clean `twrp-12.1` branch (no `.stock_work/`, no OrangeFox leftovers, proper commit attribution) to GitHub as `android_device_infinix_X6525`.
2. Create an account and add SSH key at `gerrit.twrp.me`.
3. Join `twrp.zulipchat.com` and post in `#support` with:
   - GitHub device tree URL (`twrp-12.1`)
   - Completed checklist above (honestly noting community test logs)
   - Attached `/tmp/recovery.log` from a verified boot
   - Request to fork into `TeamWin/android_device_infinix_X6525`, enable Jenkins (`jenkins.twrp.me`), and grant `+2` maintainer access.
4. Once forked/building on Jenkins, submit a PR to `TeamWin/twrpme` adding the `X6525` device page with accurate Unisoc flashing instructions:
   - Disabling AVB verification on `vbmeta` if required on stock (`fastboot --disable-verity --disable-verification flash vbmeta vbmeta.img` — manual user step, never automated)
   - Flashing `vendor_boot` (`fastboot flash vendor_boot twrp-*.img`) and booting into recovery.
