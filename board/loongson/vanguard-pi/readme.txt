Loongson Vanguard Pi (2K0300)
=============================

The Vanguard Pi (先锋派) is a single board computer built around the
Loongson 2K0300 SoC: one LA264 core at 1 GHz, 512 MB DDR4, 8 GB eMMC,
microSD, USB WiFi (RTL8188FTV), two GMACs and a vendor U-Boot in SPI flash.

The LA264 core has no LSX/LASX SIMD unit and no hardware unaligned access,
so the toolchain is built with SIMD disabled and userspace with
-mstrict-align. post-build.sh refuses a root filesystem that contains SIMD
instructions.

Kernel
------

Mainline Linux (Buildroot's latest version) with mainline drivers only, plus
the patches in patches/linux:

- clk-loongson2: fix the 2K0300 clock table and make scale clocks
  settable, which cpufreq-dt needs to scale the CPU clock
- dwc2: Loongson-2K0300 compatible for the OTG controller
- device trees for the 2K0300 SoC and the Vanguard Pi

The vendor U-Boot passes neither a DTB nor an EFI memory map, so the kernel
uses its built-in DTB and the board DTS describes memory with a memory node.

Not supported yet (no mainline driver): display, PWM, ADC, CAN FD, thermal
sensor, SPI, audio. The wired Ethernet port fails to reset its DMA engine.

Building
--------

  $ make loongson_vanguard_pi_defconfig
  $ make

Result in output/images:

- uImage: the kernel for the vendor U-Boot, also installed as /boot/uImage
- rootfs.tar.gz: the root filesystem

Installing
----------

The vendor U-Boot boots /boot/uImage from the ext4 file system on the first
eMMC partition (mmc 0:1); the kernel is part of the root filesystem.

A board running Linux with SSH access is updated with:

  $ scripts/update-board.sh <board address> [output/images/rootfs.tar.gz]

The script unpacks the new root filesystem next to the running one, swaps
them, keeps the SSH host keys, the WiFi configuration and /root, and
reboots. The previous system stays in /old until the new one answers over
SSH with the expected IMAGE_VERSION from /etc/os-release.

Recovery and kernel tests use the serial console (115200 8N1): press "c"
during reset to stop the U-Boot autoboot, then boot another kernel, for
example the previous one or a test kernel copied to the board:

  => setenv bootargs ${bootargs} root=/dev/mmcblk0p1
  => ext4load mmc 0:1 ${loadaddr} /old/boot/uImage; bootm

A power cycle boots /boot/uImage again.
