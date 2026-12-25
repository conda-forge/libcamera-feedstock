#!/bin/bash
set -xeo pipefail

rm -f subprojects/gtest.wrap
source "${RECIPE_DIR}/meson-args.sh"
EXTRA_MESON_ARGS+=(
  "-Dgstreamer=enabled"
  "-Dcam=enabled"
  # built separately, see build-qcam.sh
  "-Dqcam=disabled"
  "-Dpycamera=enabled"
  "-Dv4l2=true"
)

# The build env also ships a python (meson depends on it), and it comes first on
# PATH, so meson would build the bindings against it instead of the python from
# the host env matrix. Point meson at the host python explicitly.
# (When cross compiling, the cross file already targets the host python.)
if [[ "${CONDA_BUILD_CROSS_COMPILATION:-0}" != "1" ]]; then
  cat > "${SRC_DIR}/native-python.ini" <<EOF2
[binaries]
python = '${PREFIX}/bin/python'
python3 = '${PREFIX}/bin/python'
EOF2
  MESON_ARGS="${MESON_ARGS} --native-file ${SRC_DIR}/native-python.ini"
fi

meson setup build ${MESON_ARGS} \
     "${EXTRA_MESON_ARGS[@]}"

ninja -C build install

# IPA modules are signed at install time, and libcamera only loads modules
# whose signature verifies in-process; the others run isolated in a proxy
# worker process (conda-forge/libcamera-feedstock#19). rattler-build's RPATH
# relocation would modify the modules after signing, so they are excluded from
# it (see build.dynamic_linking.binary_relocation in recipe.yaml). Set the RPATH
# ourselves (the env's lib/ dir) and then re-sign with the build's private key.
# --force-rpath writes DT_RPATH: rattler-build rewrites DT_RUNPATH to DT_RPATH
# even in files excluded from relocation, which would break the signature again.
for module in "${PREFIX}"/lib/libcamera/ipa/*.so; do
  patchelf --force-rpath --set-rpath '$ORIGIN/../..' "${module}"
  openssl dgst -sha256 -sign build/src/ipa-priv-key.pem -out "${module}.sign" "${module}"
done

# Fail the build if the bindings were not built for the host python
PY_TAG=$("${PREFIX}/bin/python" -c "import sysconfig; print(sysconfig.get_config_var('SOABI'))")
ls "${PREFIX}"/lib/python*/site-packages/libcamera/_libcamera.${PY_TAG}.so

mkdir -p $PREFIX/etc/conda/env_vars.d
cp $RECIPE_DIR/env_vars.json $PREFIX/etc/conda/env_vars.d/libcamera.json