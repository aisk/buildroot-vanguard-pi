#!/bin/bash
# Update a running Vanguard Pi over SSH with a new root filesystem (which
# includes the kernel in /boot), then reboot into it.
#
#   scripts/update-board.sh [-y] HOST [ROOTFS]
#
# ROOTFS defaults to output/images/rootfs.tar.gz. The board keeps its SSH host
# keys, WiFi configuration and /root. The previous system is kept in /old
# until the new one has booted and answers over SSH.
set -euo pipefail

usage() {
	echo "usage: $0 [-y] HOST [ROOTFS]" >&2
	exit 1
}

yes=
[ "${1-}" = -y ] && { yes=1; shift; }
[ $# -ge 1 ] && [ $# -le 2 ] || usage
HOST=$1
ROOTFS=${2:-$(dirname "$0")/../output/images/rootfs.tar.gz}
TIMEOUT=240
SSH=(ssh -o ConnectTimeout=5 -o ServerAliveInterval=5 -o ServerAliveCountMax=6 "root@$HOST")
# Run a command on the board without passing our stdin to it
rsh() { "${SSH[@]}" "$@" </dev/null; }

[ -f "$ROOTFS" ] || { echo "$ROOTFS not found" >&2; exit 1; }
want=$(tar -xzOf "$ROOTFS" ./usr/lib/os-release | sed -n 's/^IMAGE_VERSION=//p')
have=$(rsh 'sed -n "s/^IMAGE_VERSION=//p" /etc/os-release 2>/dev/null; uname -r' | paste -sd ' ')
echo "board:  $HOST ($have)"
echo "update: $ROOTFS (${want:-unknown version})"
if [ -z "$yes" ]; then
	read -r -p "Replace the root filesystem and reboot? [y/N] " a
	[ "$a" = y ] || exit 1
fi

BOOT_ID=/proc/sys/kernel/random/boot_id
boot=$(rsh cat $BOOT_ID)

echo "uploading..."
rsh 'rm -rf /old /newroot /.update && mkdir -p /newroot /.update'
"${SSH[@]}" 'gunzip -c | tar -xf - -C /newroot' < "$ROOTFS"

# The swap runs on the board, detached from this SSH session. Every command
# goes through a private copy of busybox and the musl dynamic loader, so it
# keeps working while /lib is replaced. Mount points stay in place.
"${SSH[@]}" 'cat > /.update/swap.sh && chmod 755 /.update/swap.sh' <<'EOF'
#!/bin/sh
exec >/.update/log 2>&1
cp /bin/busybox /.update/busybox
cp -L /lib/ld-musl-loongarch64.so.1 /.update/ld.so
bb() { /.update/ld.so /.update/busybox "$@"; }
KEEP="etc/ssh/ssh_host_* etc/wpa_supplicant/wpa_supplicant.conf"

bb mkdir /old
for d in /* /.[!.]*; do
	case $d in /old|/newroot|/.update|/lost+found|"/.[!.]*") continue ;; esac
	bb mountpoint -q "$d" && continue
	bb mv "$d" /old/
done
for d in /newroot/* /newroot/.[!.]*; do
	case $d in "/newroot/.[!.]*") continue ;; esac
	[ -e "/${d#/newroot/}" ] && continue
	bb mv "$d" /
done
bb rm -rf /newroot

for p in $KEEP; do
	for f in /old/$p; do
		[ -e "$f" ] || continue
		bb mkdir -p "$(bb dirname "/${f#/old/}")"
		bb cp -a "$f" "/${f#/old/}"
	done
done
[ -d /old/root ] && bb rm -rf /root && bb mv /old/root /root

bb sync
bb echo "swap done"
bb reboot -f
EOF
rsh 'setsid /.update/swap.sh </dev/null >/dev/null 2>&1 &'

# Wait for a new boot. SSH may keep answering for a moment while the old
# system is being swapped, so only a changed boot ID counts as rebooted.
echo "rebooting..."
end=$((SECONDS + TIMEOUT))
until now=$(rsh "[ \"\$(cat $BOOT_ID)\" != $boot ] &&
		sed -n 's/^IMAGE_VERSION=//p' /etc/os-release && uname -r" 2>/dev/null | paste -sd ' ') &&
		[ -n "$now" ]; do
	[ $SECONDS -lt $end ] || {
		echo "board did not come back; the previous system is in /old," >&2
		echo "see board/loongson/vanguard-pi/readme.txt for recovery" >&2
		exit 1
	}
	sleep 3
done
echo "board:  $HOST ($now)"
if [ -n "$want" ] && [ "${now%% *}" != "$want" ]; then
	echo "unexpected image version, keeping /old" >&2
	exit 1
fi
# The network may still be settling right after boot, so retry the cleanup
for i in 1 2 3 4 5; do
	rsh 'rm -rf /old /.update' && { echo "done"; exit 0; }
	sleep 5
done
echo "could not remove /old and /.update" >&2
exit 1
