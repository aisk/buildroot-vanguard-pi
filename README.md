# buildroot-vanguard-pi

Buildroot external tree for the Loongson 2K0300 Vanguard Pi (先锋派).

Buildroot itself is an unmodified submodule; everything board specific
lives in this tree and follows Buildroot's own layout, so it can be
contributed upstream by copying `configs/` and `board/`.

## Build

```sh
git clone --recurse-submodules <this repository>
cd buildroot-vanguard-pi
make loongson_vanguard_pi_defconfig
make
```

The top level `Makefile` runs Buildroot from `buildroot/` with
`BR2_EXTERNAL` set to this tree, output in `output/` and downloads in `dl/`.
Host requirements are Buildroot's usual ones.

See [board/loongson/vanguard-pi/readme.txt](board/loongson/vanguard-pi/readme.txt)
for the board, the kernel and installation.

## Updating a board

```sh
scripts/update-board.sh <board address>
```

replaces the root filesystem (kernel included) of a running board over SSH
and reboots it. Board specific state (SSH host keys, WiFi configuration,
`/root`) is carried over, so generic images, such as the ones built by CI,
can be installed directly.

## Images from CI

The GitHub Actions workflow builds the images on every push and attaches
`uImage` and `rootfs.tar.gz` to the run; tags `v*` publish them as a
release. CI images contain no private data.

## Private data

`private/board-etc.tgz` (not in the repository) holds the per-board data:
`etc/wpa_supplicant/wpa_supplicant.conf`, `etc/ssh/ssh_host_*` and
`root/.ssh/authorized_keys`. `post-build.sh` extracts it into the root
filesystem when it exists. It is only needed for an image that must work
on a board without carrying state over, such as a first installation.

## Kernel development

The kernel patches are a `git format-patch` series on top of the kernel
version Buildroot builds. They are maintained as a branch in a mainline
kernel repository and exported with:

```sh
git -C ~/linux format-patch --no-signature -o \
	$PWD/board/loongson/vanguard-pi/patches/linux v7.3.6..vanguard-pi
```

To build a work-in-progress kernel tree instead of the release tarball, add
`LINUX_OVERRIDE_SRCDIR = /path/to/linux` to `output/local.mk`.

## Updating Buildroot

```sh
git -C buildroot fetch --depth 1 origin tag <version>
git -C buildroot checkout <version>
git add buildroot
```
