#!/bin/bash
set -xeo pipefail

rm -f subprojects/gtest.wrap
source "${RECIPE_DIR}/meson-args.sh"

meson setup build ${MESON_ARGS} \
     "${EXTRA_MESON_ARGS[@]}" \
     -Dgstreamer=disabled \
     -Dcam=disabled \
     -Dqcam=enabled \
     -Dpycamera=disabled \
     -Dv4l2=false

# Only build qcam and the libcamera it links to. Everything else, including the
# libcamera library used at runtime, comes from the libcamera package.
ninja -C build src/apps/qcam/qcam

install -Dm755 build/src/apps/qcam/qcam "${PREFIX}/bin/qcam"
# replace the build tree rpath, which "meson install" would have removed
patchelf --set-rpath '$ORIGIN/../lib' "${PREFIX}/bin/qcam"
