# Convenience wrapper: run Buildroot from the submodule with this external
# tree, output in ./output and downloads in ./dl.
#
#   make loongson_vanguard_pi_defconfig
#   make

O ?= $(CURDIR)/output
export BR2_DL_DIR ?= $(CURDIR)/dl

BR := $(MAKE) -C $(CURDIR)/buildroot BR2_EXTERNAL=$(CURDIR) O=$(O)

all:
	$(BR)

Makefile: ;

%:
	$(BR) $@

.PHONY: all
