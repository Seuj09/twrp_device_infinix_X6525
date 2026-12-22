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
- [ ] Run `scripts/extract_stock_x6525.sh` with `stock_boot.img`, `vendor_boot_b.img`, `vendor_dlkm_b.img`, and pulled stock `/vendor` to stage verified `5.4.210-android12-9` `.ko` modules and finalize Unisoc KeyMint 2.0 / Gatekeeper 1.0 / Trusty / `storageproxyd` binaries, VINTF manifests, and init `.rc` definitions.
- [ ] Confirm exact `BOARD_SUPER_PARTITION_GROUPS` name via `lpdump` on device.
- [ ] Confirm exact `TW_BRIGHTNESS_PATH` and `TW_MAX_BRIGHTNESS` via `/sys/class/backlight/*` on device (DTS `oled-backlight` default is `2650`).
- [ ] Confirm exact UDC controller path under `/sys/class/udc/*` for USB configfs.
- [ ] Verify clean build in GitHub Actions (`.github/workflows/build-twrp.yml`, zero out-of-tree patches to `bootable/recovery`).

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
