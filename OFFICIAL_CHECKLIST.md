# Official TWRP Maintainer Checklist — Infinix Smart 8 (`X6525`)

Reference: https://twrp.me/faq/OfficialMaintainer.html

## Verified Stock Baseline
- **Device:** Infinix Smart 8 (`ro.product.device=X6525`, `ro.board.platform=ums9230`)
- **Partition Layout:** A/B dynamic partitions (`super` = `5242880000` B), **no `recovery` partition**; recovery is ramdisk entry 1 inside `vendor_boot_a/b` (`104857600` B, Header v4, page size `4096`).
- **Stock Kernel (`X6525 V1964/boot.img`):** `ANDROID!` v4, `os=13.0.0`, `patch=2025-10`, `AVBf` footer, `Linux version 5.4.210-android12-9-667269-g856cdf2f247e-ab665` (`CONFIG_MODULE_SIG_FORCE=y`, `CONFIG_MODVERSIONS=y`).
- **Stock Modules:** 89 verified `SIG_OK` `5.4.210-android12-9` modules (55 local `ab665` from `vendor_dlkm_b.img` + 34 stock `ab631` `vendor_boot` core boot modules attributed to `Kyros70/android_device_infinix_x6525_recovery`, signed with the exact same X.509 key embedded in `stock_boot.img`, zero CRC mismatches, zero `5.15.*` modules).
- **Stock DTB (`prebuilt/dtb.img`):** Verbatim `122,690`-byte Android DT Table (`0xd7b7ab1e`, `entry_cnt=1`) wrapping inner FDT (`0xd00dfeed`, `122,626` B, `Spreadtrum UMS9230 1H10 SoC`).
- **Panels:** 3 stock variants (`lcd_td4160_hx`, `lcd_td4160_txd`, `lcd_ft8057s_dpt`), `720x1612` HD+, `RGBX_8888`.

## Before Testing / Submitting (Open Items)
- [x] Stage 89 verified `SIG_OK` `5.4.210-android12-9` `.ko` modules into `recovery/root/lib/modules/` (with clean `modules.dep` and 84-module `modules.load.recovery`; 5 touch drivers load in `init.recovery.X6525.rc` after `/vendor/firmware` setup) — 55 local `ab665` from `vendor_dlkm_b.img` + 34 stock `vendor_boot` core boot modules attributed to `Kyros70/android_device_infinix_x6525_recovery`.
- [x] Stage normal-boot `entry[0]` (`prebuilt/vendor_ramdisk/`): `first_stage_ramdisk/fstab.X6525`, `{q,r,s}-gsi.avbpubkey`, 42 core first-stage `.ko` modules + `modules.load` + `modules.dep`, plus `virtual_ab_ota/launch_with_vendor_ramdisk.mk` for `e2fsck`/`linker64`.
- [x] Stage 4 stock touch Host-Download firmware files (`hdl_firmware_00.img`, `hdl_firmware_01.img`, `focaltech_ts_fw.bin`, `novatek_ts_fw.bin`) into `recovery/root/vendor/firmware/` and configure `/sys/module/firmware_class/parameters/path` + `/lib/firmware` symlink before touch `insmod`.
- [x] Dual eMMC (`201d0000.sdio`) + UFS (`20200000.ufs`) support via `${ro.boot.boot_devices}` in `init.recovery.X6525.rc`, both `sdhci-sprd.ko` and `ufs-sprd_qogirl6.ko` staged, and hardcoded UFS `sysfs_path` removed from `recovery.fstab`.
- [x] Stage 5 stock Android 13 decryption binaries in `recovery/root/system/bin/` (`0755`), 2 VINTF manifests in `recovery/root/vendor/etc/vintf/manifest/`, and stock vendor `.so` libs + 3 verified Android 13 KeyMint NDK `.so` libs (`keymint-V2-ndk`, `secureclock-V1-ndk`, `sharedsecret-V1-ndk`, attributed to `Kyros70/android_device_infinix_x6525_recovery`) in `recovery/root/vendor/lib64/` with `setenv LD_LIBRARY_PATH /vendor/lib64:/system/lib64` on all decryption services, `/mnt/vendor` (`prodnv`) mount + `setprop crypto.ready 1` in `on fs`, and minimal `recovery/root/vendor/etc/ueventd.rc`.
- [x] Drop unused `vendor.sprd.hardware.trusty-service` and broken `vendor.sprd.hardware.boot@1.2-service` / `bootctrl.default`; build and start AOSP `boot-hal-1-2` (`android.hardware.boot@1.2-impl.recovery`) and `health-hal-2-1` (`android.hardware.health@2.1-impl.recovery`).
- [x] Fix `init.recovery.usb.rc` (`mount configfs none /config` in `on init`, `musb_hdrc` `kernel_init_done 1`, `no_disconnect=1` on MTP, `MSFT100` `os_desc`, and proper `fastbootd` start/stop + `ffs.ready` trigger).
- [x] Deduplicate `recovery.fstab` and `twrp.flags` and remove `wipeingui` from `/metadata`; update `BoardConfig.mk` (`RGBX_8888`, `TARGET_NO_RECOVERY`, `BOARD_USES_GENERIC_KERNEL_IMAGE`, `RECOVERY_SDCARD_ON_DATA`, `TARGET_USES_MKE2FS`, `TW_INCLUDE_LPTOOLS`, `BOARD_SUPPRESS_SECURE_ERASE`, EROFS logical FS types, `vendor_dlkm`, `mnt/vendor`).
- [x] Confirm exact `BOARD_SUPER_PARTITION_GROUPS` name via `lpdump` (`group_unisoc`, `5240782848` B, Virtual A/B `virtual_ab_device`), `TW_BRIGHTNESS_PATH` (`sprd_backlight`, `max=4095`), UDC (`musb-hdrc.1.auto`), and thermal zone (`thermal_zone15`).
- [ ] Verify clean build in GitHub Actions (`.github/workflows/build-twrp.yml`, zero out-of-tree patches to `bootable/recovery`, `entry[0]` + `entry[1]` sizes and all 6 KeyMint/Gatekeeper/Trusty `.so` libs verified).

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
