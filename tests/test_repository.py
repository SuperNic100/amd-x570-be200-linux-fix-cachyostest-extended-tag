"""Lightweight, offline integrity and menu regression checks.

No root access, hardware, kernel compilation or network required.
These checks do not validate the physical BE200 or full ISO build.
"""
import hashlib
import importlib.util
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
KIT = ROOT / "cachyos-261123"
PATCH = KIT / "kernel/BE200-AMD1483-57A3-ExtendedTags.patch"

spec = importlib.util.spec_from_file_location("menus", KIT / "edit-menus.py")
menus = importlib.util.module_from_spec(spec)
spec.loader.exec_module(menus)


class IntegrityTests(unittest.TestCase):
    def test_inputs_match_pinned_checksums(self):
        expected = {
            "iso.config": "571489c3c1446a9e37790ddee2f711ddb2a2f5058058acaa14295ae489e02e675b2c3266e163e226bcb21a7f9427e28e68cd56aa35c995a23b482c5ab995d307",
            PATCH.name: "eb68572086bd8ba07ad091c47b086de2436eb6963905dcd87297882faaee5c4db6693d073ec6ad6739f147963fcc7339a77fec1ef752eea3f2bb2598f9708fa7",
        }
        recipe = (KIT / "kernel/PKGBUILD").read_text()
        for name, digest in expected.items():
            with self.subTest(name=name):
                data = (KIT / "kernel" / name).read_bytes()
                self.assertEqual(hashlib.blake2b(data).hexdigest(), digest)
                self.assertIn(digest, recipe)

    def test_patch_scope(self):
        patch = PATCH.read_text()
        self.assertIn("+DECLARE_PCI_FIXUP_EARLY(PCI_VENDOR_ID_AMD, 0x1483", patch)
        self.assertIn("+DECLARE_PCI_FIXUP_EARLY(PCI_VENDOR_ID_AMD, 0x57a3", patch)
        self.assertNotIn("+DECLARE_PCI_FIXUP_EARLY(PCI_VENDOR_ID_AMD, 0x57ad", patch)
        self.assertIn("+\tif (!(dev->devcap & PCI_EXP_DEVCAP_EXT_TAG))", patch)

    def test_bash_syntax(self):
        for path in (KIT / "build.sh", KIT / "remaster.sh", KIT / "kernel/PKGBUILD",
                     ROOT / "tests/check_patch.sh"):
            with self.subTest(path=path.name):
                subprocess.run(["bash", "-n", str(path)], check=True)

    def test_chroot_file_handoff(self):
        """Execute the actual staging section with simulated chroot calls.

        The mock rejects files under /tmp (as though mounted over) and
        confirms the same persistent file can be read in subsequent calls.
        """
        script = (KIT / "remaster.sh").read_text()
        first = script.index('mkdir -p "$ROOT/var/tmp"')
        last = script.index('rmdir -- "$CHROOT_WORK"', first)
        block = script[first: last + len('rmdir -- "$CHROOT_WORK"')]
        mock = r'''set -Eeuo pipefail
arch-chroot() {
    local root="$1" cmd="$2"
    shift 2
    case "$cmd" in
        pacman)
            [[ "$3" == /var/tmp/be200-remaster.*/be200.pkg.tar.zst ]]
            cmp "$PKG" "$root$3"
            mkdir -p "$root/usr/lib/modules/$rel"
            printf 'mock kernel' > "$root/usr/lib/modules/$rel/vmlinuz"
            ;;
        depmod) [[ "$2" == "$rel" ]] ;;
        mkinitcpio)
            [[ "$2" == "$rel" && "$4" == /var/tmp/be200-remaster.*/initramfs-linux-cachyos-be200.img ]]
            printf 'mock initramfs' > "$root$4"
            ;;
        lsinitcpio)
            [[ "$1" == /var/tmp/be200-remaster.*/initramfs-linux-cachyos-be200.img ]]
            [[ "$(cat "$root$1")" == "mock initramfs" ]]
            printf 'usr/lib/modules/%s/kernel/test.ko\nhooks/archiso\n' "$rel"
            ;;
        *) return 1 ;;
    esac
}
'''
        with tempfile.TemporaryDirectory() as d:
            work = Path(d)
            root = work / "root"
            tree = work / "tree"
            boot = tree / "arch/boot/x86_64"
            boot.mkdir(parents=True)
            root.mkdir()
            pkg = work / "package"
            pkg.write_text("mock package")
            env = dict(os.environ, ROOT=str(root), TREE=str(tree),
                       PKG=str(pkg), WORK=str(work), rel="7.3.5-cachyos-be200")
            subprocess.run(["bash", "-c", mock + "\n" + block],
                           env=env, check=True)
            self.assertEqual((boot / "vmlinuz-linux-cachyos-be200").read_text(),
                             "mock kernel")
            self.assertEqual((boot / "initramfs-linux-cachyos-be200.img").read_text(),
                             "mock initramfs")
            self.assertEqual(list((root / "var/tmp").iterdir()), [])


class MenuTests(unittest.TestCase):
    @staticmethod
    def grub_fixture(stock):
        return (
            "default=cachyos\n"
            "timeout=10\n"
            'menuentry "CachyOS" --class arch --id \'cachyos\' {\n'
            f"    linux /arch/boot/x86_64/vmlinuz-{stock} archisobasedir=arch\n"
            f"    initrd /arch/boot/x86_64/initramfs-{stock}.img\n"
            "}\n"
            'menuentry "CachyOS LTS Kernel" --id \'cachyos-lts\' {\n'
            "    linux /arch/boot/x86_64/vmlinuz-linux-cachyos-lts\n"
            "    initrd /arch/boot/x86_64/initramfs-linux-cachyos-lts.img\n"
            "}\n"
        )

    def test_grub_and_loopback_preserve_stock_entries(self):
        for stock in ("linux-cachyos", "linux-cachyos-lts"):
            with self.subTest(stock=stock), tempfile.TemporaryDirectory() as d:
                path = Path(d) / "menu.cfg"
                original = self.grub_fixture(stock)
                path.write_text(original)
                menus.grub(path, stock)
                result = path.read_text()
                self.assertIn("default=cachyos-be200\n", result)
                self.assertEqual(result.count("--id 'cachyos-be200'"), 1)
                self.assertIn("vmlinuz-linux-cachyos-be200 archisobasedir=arch", result)
                self.assertIn("initramfs-linux-cachyos-be200.img", result)
                self.assertIn(original[original.index('menuentry "CachyOS"'):], result)
                # Reject accidentally remastering an already rewritten config.
                with self.assertRaises(RuntimeError):
                    menus.grub(path, stock)

    def test_syslinux_preserve_stock_entries(self):
        with tempfile.TemporaryDirectory() as d:
            menu = Path(d) / "sys-linux.cfg"
            syscfg = Path(d) / "sys.cfg"
            original = (
                "LABEL cos64\n"
                "MENU LABEL CachyOS default (x86_64, BIOS)\n"
                "LINUX /arch/boot/x86_64/vmlinuz-linux-cachyos-lts\n"
                "INITRD /arch/boot/x86_64/initramfs-linux-cachyos-lts.img\n"
                "APPEND archisobasedir=arch\n\n"
                "# Fallback\nLABEL cos64fallback\n"
            )
            menu.write_text(original)
            syscfg.write_text("DEFAULT arch64\nTIMEOUT 100\n")
            menus.syslinux(menu, syscfg)
            result = menu.read_text()
            self.assertIn(original, result)
            self.assertIn("LABEL cos64be200\n", result)
            self.assertIn("LINUX /arch/boot/x86_64/vmlinuz-linux-cachyos-be200", result)
            self.assertIn("INITRD /arch/boot/x86_64/initramfs-linux-cachyos-be200.img", result)
            self.assertIn("DEFAULT cos64be200\n", syscfg.read_text())


if __name__ == "__main__":
    unittest.main()
