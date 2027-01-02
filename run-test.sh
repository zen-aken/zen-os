#!/bin/bash
set -e

ROOTFS="rootfs"

# RootFS structure
mkdir -p "$ROOTFS"/{sbin,bin,proc,sys,dev,run,etc/zen,tmp,home,root,usr,var,mnt}

# BusyBox
BUSYBOX=$(which busybox)
cp "$BUSYBOX" "$ROOTFS/bin/busybox"

for c in $(busybox --list); do
    [ "$c" = "busybox" ] && continue
    ln -sf busybox "$ROOTFS/bin/$c"
done

# RC script
cp rc "$ROOTFS/etc/zen/rc"
chmod +x "$ROOTFS/etc/zen/rc"

# Init
cargo build --release --target x86_64-unknown-linux-musl --manifest-path init/Cargo.toml
cp init/target/x86_64-unknown-linux-musl/release/init "$ROOTFS/sbin/init"
chmod +x "$ROOTFS/sbin/init"

# Create initramfs
cd "$ROOTFS"
find . -print0 | cpio --null -o --format=newc | gzip -9 > ../initramfs.gz
cd ..

# Emulate
sudo qemu-system-x86_64 -m 512 -nographic \
  -kernel /boot/vmlinuz-linux-surface \
  -initrd initramfs.gz \
  -append "console=ttyS0 rdinit=/sbin/init"
