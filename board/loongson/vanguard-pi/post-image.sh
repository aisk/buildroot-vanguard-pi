#!/bin/sh
# Post-image: list what was produced. The board is updated from a running
# system, see readme.txt.
set -eu

ls -l "$BINARIES_DIR"/uImage "$BINARIES_DIR"/rootfs.tar.gz
