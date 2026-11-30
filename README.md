# br2-pioneer

Buildroot external tree for the Loongson 2K0300 Vanguard Pi (先锋派).

Buildroot itself is an unmodified submodule; everything board specific
lives in this tree and follows Buildroot's own layout, so it can be
contributed upstream by copying `configs/` and `board/`.

## Build

```sh
git clone --recurse-submodules <this repository>
cd br2-pioneer
make loongson_vanguard_pi_defconfig
make
```

The top level `Makefile` runs Buildroot from `buildroot/` with
`BR2_EXTERNAL` set to this tree, output in `output/` and downloads in `dl/`.
Host requirements are Buildroot's usual ones.

See [board/loongson/vanguard-pi/readme.txt](board/loongson/vanguard-pi/readme.txt)
for the board, the kernel and installation.

## Private data

`private/board-etc.tgz` (not in the repository) holds the per-board data:
`etc/wpa_supplicant/wpa_supplicant.conf`, `etc/ssh/ssh_host_*` and
`root/.ssh/authorized_keys`. `post-build.sh` extracts it into the root
filesystem when it exists.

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
