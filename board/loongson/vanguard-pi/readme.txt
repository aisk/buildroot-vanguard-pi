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
sensor, SPI, audio. The wired Ethernet port probes but is untested.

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
eMMC partition (mmc 0:1). The root filesystem can be replaced from a system
running on the board, or from another system with the eMMC partition
mounted, by extracting rootfs.tar.gz over the emptied partition.

To try a new kernel without replacing the default one, copy it to
/boot/uImage-test, press "c" on the serial console (115200 8N1) during reset
and run:

  => setenv bootargs ${bootargs} root=/dev/mmcblk0p1
  => ext4load mmc 0:1 ${loadaddr} /boot/uImage-test; bootm

A power cycle boots /boot/uImage again.
