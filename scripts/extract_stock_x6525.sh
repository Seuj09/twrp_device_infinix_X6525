#!/usr/bin/env bash
# Read-only stock asset extractor for Infinix Smart 8 (X6525 / UMS9230).
# Validates stock boot.img, extracts verbatim DT table prebuilt/dtb.img,
# unpacks EROFS/ext4 vendor_dlkm_b.img (enforcing 5.4.210-android12-9 vermagic),
# and inspects stock Android 13 /vendor dir or EROFS stock_vendor.img via readelf -d.

set -euo pipefail

TREE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EXPECTED_VERMAGIC_PREFIX="5.4.210-android12-9"

BOOT_IMG="${1:-}"
VENDOR_BOOT_IMG="${2:-}"
VENDOR_DLKM_IMG="${3:-}"
VENDOR_ROOT="${4:-}"

usage() {
    cat <<EOF
Usage:
  $0 <stock_boot.img> <vendor_boot_b.img> <vendor_dlkm_b.img> [vendor_root_dir|stock_vendor.img]

Example:
  $0 .stock_work/stock_boot.img \\
     /storage/emulated/0/x6525_slotb_backup/vendor_boot_b.img \\
     /storage/emulated/0/x6525_slotb_backup/vendor_dlkm_b.img \\
     /storage/emulated/0/stock_vendor.img
EOF
}

if [[ -z "${BOOT_IMG}" || -z "${VENDOR_BOOT_IMG}" || -z "${VENDOR_DLKM_IMG}" ]]; then
    usage
    exit 1
fi

echo "==> [1/4] Verifying stock boot.img: ${BOOT_IMG}"
python3 - "${BOOT_IMG}" "${EXPECTED_VERMAGIC_PREFIX}" <<'PY'
import re, struct, sys

boot_path, prefix = sys.argv[1], sys.argv[2]
with open(boot_path, "rb") as f:
    hdr = f.read(4096)
magic = hdr[:8]
assert magic == b"ANDROID!", f"Bad boot magic: {magic!r}"
ksize, rsize, os_ver, hsize, reserved, h_ver = struct.unpack("<IIII16sI", hdr[8:44])
os_v = os_ver >> 11
a, b, c = (os_v >> 14) & 0x7f, (os_v >> 7) & 0x7f, os_v & 0x7f
patch = os_ver & 0x7ff
py, pm = 2000 + (patch >> 4), patch & 0xf
print(f"    header_ver={h_ver} ksize={ksize} rsize={rsize} os={a}.{b}.{c} patch={py:04d}-{pm:02d}")
with open(boot_path, "rb") as f:
    f.seek(4096)
    kraw = f.read(ksize)
banners = re.findall(rb"Linux version [^\x00\n]{10,200}", kraw)
if not banners:
    print("    WARNING: No raw Linux version banner found (kernel may be compressed).")
else:
    banner = banners[0].decode(errors="replace")
    print(f"    kernel={banner}")
    if prefix not in banner:
        sys.exit(f"ERROR: Kernel banner does not contain {prefix!r}")
PY

echo "==> [2/4] Extracting & verifying verbatim DT table from: ${VENDOR_BOOT_IMG}"
mkdir -p "${TREE_DIR}/prebuilt"
python3 - "${VENDOR_BOOT_IMG}" "${TREE_DIR}/prebuilt/dtb.img" <<'PY'
import struct, sys

vb_path, out_path = sys.argv[1], sys.argv[2]
with open(vb_path, "rb") as f:
    d = f.read(4096)
    assert d[:8] == b"VNDRBOOT", f"Bad vendor_boot magic: {d[:8]!r}"
    h_ver, page_size, k_addr, r_addr, vr_size = struct.unpack("<IIIII", d[8:28])
    tags_addr, name_b, hdr_sz, dtb_sz, dtb_addr = struct.unpack("<I16sIIQ", d[2076:2076+36])
    align = lambda x, p: ((x + p - 1) // p) * p
    dtb_off = align(hdr_sz, page_size) + align(vr_size, page_size)
    f.seek(dtb_off)
    dtb = f.read(dtb_sz)

magic, total_sz, h_sz, entry_sz, entry_cnt, entries_off, ps, ver = struct.unpack(">IIIIIIII", dtb[:32])
assert magic == 0xd7b7ab1e, f"Expected DT table magic 0xd7b7ab1e, got 0x{magic:08x}"
assert entry_cnt >= 1, "DT table has 0 entries"
dt_sz, dt_off, eid, rev = struct.unpack(">IIII", dtb[entries_off:entries_off+16])
inner_magic, inner_total = struct.unpack(">II", dtb[dt_off:dt_off+8])
assert inner_magic == 0xd00dfeed, f"Expected inner FDT magic 0xd00dfeed, got 0x{inner_magic:08x}"
with open(out_path, "wb") as o:
    o.write(dtb)
print(f"    OK: {out_path} ({len(dtb)} B) outer=0x{magic:08x} inner_off={dt_off} inner=0x{inner_magic:08x} ({inner_total} B)")
PY

echo "==> [3/4] Unpacking stock modules from: ${VENDOR_DLKM_IMG}"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "${WORK_DIR}"' EXIT
DLKM_OUT="${WORK_DIR}/vendor_dlkm"
mkdir -p "${DLKM_OUT}"

FS_TYPE="$(python3 - "${VENDOR_DLKM_IMG}" <<'PY'
import sys
with open(sys.argv[1], "rb") as f:
    f.seek(1024)
    erofs = f.read(4)[::-1].hex()
    f.seek(1024 + 0x38)
    ext4 = f.read(2).hex()
if erofs == "e0f5e1e2":
    print("erofs")
elif ext4 == "53ef":
    print("ext4")
else:
    print("unknown")
PY
)"
echo "    Detected filesystem: ${FS_TYPE}"

if [[ "${FS_TYPE}" == "erofs" ]]; then
    FSCK_EROFS=""
    for cand in "${TREE_DIR}/.stock_work/erofs-utils/fsck/fsck.erofs" "$(command -v fsck.erofs || true)"; do
        if [[ -n "${cand}" && -x "${cand}" ]] && "${cand}" --help 2>&1 | grep -q -- '--extract='; then
            FSCK_EROFS="${cand}"
            break
        fi
    done
    if [[ -z "${FSCK_EROFS}" ]]; then
        echo "ERROR: No fsck.erofs supporting --extract=DIR found (erofs-utils 1.4 only supports integrity checks)."
        echo "       Build upstream erofs-utils (>=1.5) in .stock_work/erofs-utils first."
        exit 1
    fi
    echo "    Using: ${FSCK_EROFS}"
    "${FSCK_EROFS}" --extract="${DLKM_OUT}" "${VENDOR_DLKM_IMG}"
elif [[ "${FS_TYPE}" == "ext4" ]]; then
    command -v debugfs >/dev/null || { echo "ERROR: debugfs not found"; exit 1; }
    debugfs -R "rdump / ${DLKM_OUT}" "${VENDOR_DLKM_IMG}"
else
    echo "ERROR: Unsupported vendor_dlkm filesystem: ${FS_TYPE}"
    exit 1
fi

MOD_DST="${TREE_DIR}/recovery/root/vendor/lib/modules"
mkdir -p "${MOD_DST}"
REQ_MODS=(
    tran_hwinfo.ko sprd_soc_id.ko pinctrl-sprd.ko pinctrl-sprd-qogirl6.ko sprd_pmic_syscon.ko
    spi-sprd.ko virt-dma.ko sprd-dma.ko apsys-dvfs.ko unisoc-iommu.ko sprd-gsp.ko sprd-drm.ko
    adaptive-ts.ko aes-ce-ccm.ko aes-neon-blk.ko aw32257_charger.ko switch_class.ko
    extcon-usb-gpio.ko focaltech_ft8722.ko trusty-tui.ko focaltech_ft8756_spi_ts.ko
    ion_ipc_trusty.ko ion_cma_heap.ko leds-sc27xx-bltc.ko ledtrig-pattern.ko musb_hdrc.ko
    sprd_usbpinmux_qogirl6.ko sprd_tcpm.ko phy-sprd-commonphy.ko sc27xx_typec.ko musb_sprd.ko
    nvt_nt36xxx_spi_ts.ko omnivision_td4160.ko sprd-bc1p2.ko phy-sprd-qogirl6.ko pwm-sprd.ko
    sc27xx-poweroff.ko sc27xx-vibra.ko sc27xx_adc.ko sprd_battery_info.ko sprd-charger-manager.ko
    sc27xx_fuel_gauge.ko sc27xx_pd.ko sc27xx_tsensor_thermal.ko sha1-ce.ko sprd-ion.ko
    sprd_soc_thm.ko sprd_thermal.ko thermal-generic-adc.ko tran_charger.ko
)

copied=0
missing=0
for m in "${REQ_MODS[@]}"; do
    src="$(find "${DLKM_OUT}" -type f -name "${m}" -print -quit)"
    if [[ -z "${src}" ]]; then
        echo "    MISS: ${m}"
        missing=$((missing + 1))
        continue
    fi
    # Avoid SIGPIPE under `set -o pipefail` (do not pipe strings into grep -q)
    vm="$(strings "${src}" | grep -m1 '^vermagic=' || true)"
    if [[ "${vm}" != "vermagic=${EXPECTED_VERMAGIC_PREFIX}"* ]]; then
        echo "ERROR: Module vermagic mismatch for ${src} (got '${vm}', expected prefix 'vermagic=${EXPECTED_VERMAGIC_PREFIX}')"
        exit 1
    fi
    cp -f "${src}" "${MOD_DST}/${m}"
    copied=$((copied + 1))
done
echo "    Staged ${copied} verified modules into ${MOD_DST} (${missing} missing)."

DEP_SRC="$(find "${DLKM_OUT}" -type f -name "modules.dep" -print -quit || true)"
if [[ -n "${DEP_SRC}" ]]; then
    cp -f "${DEP_SRC}" "${MOD_DST}/modules.dep"
fi

echo "==> [4/4] Inspecting stock /vendor decryption blobs"
VENDOR_SCAN_DIR=""
if [[ -n "${VENDOR_ROOT}" && -f "${VENDOR_ROOT}" ]]; then
    FSCK_EROFS=""
    for cand in "${TREE_DIR}/.stock_work/erofs-utils/fsck/fsck.erofs" "$(command -v fsck.erofs || true)"; do
        if [[ -n "${cand}" && -x "${cand}" ]] && "${cand}" --help 2>&1 | grep -q -- '--extract='; then
            FSCK_EROFS="${cand}"
            break
        fi
    done
    if [[ -z "${FSCK_EROFS}" ]]; then
        echo "ERROR: No fsck.erofs supporting --extract=DIR found to inspect ${VENDOR_ROOT}."
        exit 1
    fi
    VENDOR_SCAN_DIR="${WORK_DIR}/vendor_scan"
    mkdir -p "${VENDOR_SCAN_DIR}"
    "${FSCK_EROFS}" --extract="${VENDOR_SCAN_DIR}/bin" --path=/bin "${VENDOR_ROOT}"
    "${FSCK_EROFS}" --extract="${VENDOR_SCAN_DIR}/etc/init" --path=/etc/init "${VENDOR_ROOT}"
    "${FSCK_EROFS}" --extract="${VENDOR_SCAN_DIR}/etc/vintf/manifest" --path=/etc/vintf/manifest "${VENDOR_ROOT}"
elif [[ -n "${VENDOR_ROOT}" && -d "${VENDOR_ROOT}" ]]; then
    VENDOR_SCAN_DIR="${VENDOR_ROOT}"
fi

if [[ -n "${VENDOR_SCAN_DIR}" ]]; then
    command -v readelf >/dev/null || { echo "ERROR: readelf not found"; exit 1; }
    echo "    Searching ${VENDOR_SCAN_DIR} for KeyMint / Gatekeeper / Trusty / storageproxyd / rpmb / bootctrl..."
    mapfile -t BINS < <(find "${VENDOR_SCAN_DIR}/bin" -type f \( -iname "*keymint*" -o -iname "*gatekeeper*" -o -iname "*trusty*" -o -iname "*storageproxy*" -o -iname "*rpmbserver*" -o -iname "*tee_rpc*" -o -iname "*sprd.hardware.boot@1.2*" \) 2>/dev/null | sort)
    for b in "${BINS[@]}"; do
        echo "    BIN: ${b}"
        readelf -d "${b}" | awk '/NEEDED/{print "      NEEDED: " $5}'
    done
    echo "    Matching init .rc files:"
    find "${VENDOR_SCAN_DIR}/etc/init" -type f \( -iname "*keymint*" -o -iname "*gatekeeper*" -o -iname "*trusty*" -o -iname "*storageproxy*" -o -iname "*rpmbserver*" -o -iname "*tee_rpc*" -o -iname "*sprd.hardware.boot@1.2*" \) 2>/dev/null | sort | sed 's/^/      /'
    echo "    Matching VINTF manifests:"
    find "${VENDOR_SCAN_DIR}/etc/vintf" -type f \( -iname "*keymint*" -o -iname "*gatekeeper*" -o -iname "*trusty*" -o -iname "*sprd.hardware.boot@1.2*" \) 2>/dev/null | sort | sed 's/^/      /'
else
    cat <<'EOF'
    No vendor_root_dir or stock_vendor.img provided. Pass either an extracted /vendor
    directory or stock_vendor.img (EROFS) as arg 4 to inspect DT_NEEDED libs & rc files.
EOF
fi
echo "==> Done."
