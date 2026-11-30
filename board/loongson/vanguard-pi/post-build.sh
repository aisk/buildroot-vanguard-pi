#!/bin/sh
# Post-build: wrap the kernel into a uImage under /boot, configure sshd and
# add the private board configuration if present.
set -eu

BOARD_DIR=$(dirname "$0")
PRIVATE=${BR2_EXTERNAL_VANGUARD_PI_PATH}/private/board-etc.tgz

# The vendor U-Boot loads /boot/uImage from the root filesystem: a legacy
# uImage of the gzip compressed raw kernel (vmlinux.efi). The entry point
# comes from the ELF header of vmlinux.
linux_dir=$(ls -d "$BUILD_DIR"/linux-[0-9]* | tail -n 1)
readelf=$(ls "$HOST_DIR"/bin/*-readelf | head -n 1)
entry=$(LC_ALL=C "$readelf" -h "$linux_dir/vmlinux" | awk '/Entry point/ {print $4}')
release=$(cat "$linux_dir/include/config/kernel.release")
gzip -9 -n -c "$BINARIES_DIR/vmlinux.efi" > "$BINARIES_DIR/vmlinux.efi.gz"
python3 "$BOARD_DIR/mkuimage.py" -a 0x9000000000200000 -e "$entry" \
	-n "Linux-$release" "$BINARIES_DIR/vmlinux.efi.gz" "$BINARIES_DIR/uImage"
install -D -m 0644 "$BINARIES_DIR/uImage" "$TARGET_DIR/boot/uImage"
install -D -m 0644 "$linux_dir/.config" "$TARGET_DIR/boot/config"

# Image identification, checked by scripts/update-board.sh
version=$(git -C "$BR2_EXTERNAL_VANGUARD_PI_PATH" describe --always --dirty 2>/dev/null || echo unknown)
sed -i '/^IMAGE_\(ID\|VERSION\)=/d' "$TARGET_DIR/usr/lib/os-release"
printf 'IMAGE_ID=vanguard-pi\nIMAGE_VERSION=%s\n' "$version" >> "$TARGET_DIR/usr/lib/os-release"

# sshd: key-only root login
sed -i -e 's/^#\?PermitRootLogin.*/PermitRootLogin prohibit-password/' \
	-e 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' \
	"$TARGET_DIR/etc/ssh/sshd_config"

# Private board data (WiFi credentials, SSH host keys, authorized_keys) is
# kept out of the repository. Without it the board boots without WiFi and
# sshd generates new host keys.
if [ -f "$PRIVATE" ]; then
	tar -xzf "$PRIVATE" -C "$TARGET_DIR" --no-same-owner \
		root/.ssh etc/ssh etc/wpa_supplicant/wpa_supplicant.conf
	chmod 700 "$TARGET_DIR/root/.ssh"
	chmod 600 "$TARGET_DIR/root/.ssh/authorized_keys" \
		"$TARGET_DIR"/etc/ssh/ssh_host_*_key \
		"$TARGET_DIR/etc/wpa_supplicant/wpa_supplicant.conf"
else
	echo "post-build: $PRIVATE not found, building without private data" >&2
fi

"$BOARD_DIR/check-simd.sh" "$TARGET_DIR"
