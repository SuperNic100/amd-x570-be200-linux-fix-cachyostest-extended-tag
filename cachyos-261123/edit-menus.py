#!/usr/bin/env python3
"""Add a separate BE200 boot option to exact CachyOS 261123 boot configs."""
import re
import sys
from pathlib import Path

def grub(path: Path, stock: str):
    original = path.read_text()
    m = re.search(r'^menuentry "CachyOS"[^\n]*\{\n.*?^\}', original, re.M | re.S)
    if not m or original.count("default=cachyos\n") != 1:
        raise RuntimeError(f"{path}: unexpected menu layout")
    entry = m.group()
    if entry.count(f"vmlinuz-{stock}") != 1 or entry.count(f"initramfs-{stock}.img") != 1:
        raise RuntimeError(f"{path}: unexpected kernel path")
    new = entry.replace('"CachyOS"', '"CachyOS BE200 V2 (experimental)"', 1)
    new = new.replace("--id 'cachyos'", "--id 'cachyos-be200'")
    new = new.replace(f"vmlinuz-{stock}", "vmlinuz-linux-cachyos-be200")
    new = new.replace(f"initramfs-{stock}.img", "initramfs-linux-cachyos-be200.img")
    result = original[:m.start()] + new + "\n\n" + original[m.start():]
    result = result.replace("default=cachyos\n", "default=cachyos-be200\n", 1)
    path.write_text(result)

def syslinux(path: Path, syscfg: Path):
    old = path.read_text()
    m = re.search(r'^LABEL cos64\n.*?(?=^# Fallback)', old, re.M | re.S)
    if not m or "vmlinuz-linux-cachyos-lts" not in m.group():
        raise RuntimeError("Unexpected 261123 BIOS menu")
    new = m.group().replace("LABEL cos64\n", "LABEL cos64be200\n", 1)
    new = new.replace("MENU LABEL CachyOS default (x86_64, BIOS)", "MENU LABEL CachyOS BE200 V2 (experimental, BIOS)")
    new = new.replace("vmlinuz-linux-cachyos-lts", "vmlinuz-linux-cachyos-be200")
    new = new.replace("initramfs-linux-cachyos-lts.img", "initramfs-linux-cachyos-be200.img")
    path.write_text(old[:m.start()] + new + old[m.start():])
    old = syscfg.read_text()
    if old.count("DEFAULT arch64\n") != 1:
        raise RuntimeError("Unexpected BIOS default")
    syscfg.write_text(old.replace("DEFAULT arch64\n", "DEFAULT cos64be200\n", 1))

if __name__ == "__main__":
    root = Path(sys.argv[1])
    grub(root / "boot/grub/grub.cfg", "linux-cachyos")
    grub(root / "boot/grub/loopback.cfg", "linux-cachyos-lts")
    syslinux(root / "boot/syslinux/archiso_sys-linux.cfg", root / "boot/syslinux/archiso_sys.cfg")
