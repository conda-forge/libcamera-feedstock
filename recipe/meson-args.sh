# Meson options shared by build.sh (libcamera) and build-qcam.sh (libcamera-qcam),
# so that both outputs are built from the same libcamera configuration.
EXTRA_MESON_ARGS=(
  "-Dtest=false"
  "-Ddocumentation=disabled"
  "-Dwerror=false"
  # New in 0.7.x: GPU SoftISP is an `auto` feature. Pin it off so an
  # incidentally-discoverable egl/glesv2 in host can't silently enable it and
  # link runtime deps we don't declare. (Flip to =enabled + add egl/glesv2 to
  # host & run if you ever want it.)
  "-Dsoftisp-gpu=disabled"
)
if [[ ${variant} == "rpi_fork" ]]; then
  # Make sure we build the standard pipeline and ipas contained in the upstream build
  # in ADDITION to the rpi/pisp ones
  EXTRA_MESON_ARGS+=(
    "-Dpipelines=imx8-isi,mali-c55,rkisp1,rpi/vc4,simple,uvcvideo,rpi/pisp"
    # The soft ISP IPA is called 'softisp' (formerly 'simple'; renamed in the
    # fork in 0.7.2+rpt and upstream in 0.8.0).
    "-Dipas=mali-c55,rkisp1,rpi/vc4,softisp,rpi/pisp"
    # New in 0.7.x rpi fork: the NN AWB algorithm needs tensorflow-lite, which
    # we don't package here. Pin it off (also an `auto` feature otherwise).
    "-Drpi-awb-nn=disabled"
  )
else
  # Upstream's default ('auto') picks every pipeline supported on the target
  # arch. Since 0.7.2 that includes 'virtual', which needs libyuv: not on
  # conda-forge, so meson would git-clone and vendor it during the build. Pin
  # the pre-0.7.2 auto set instead.
  if [[ ${target_platform} == "linux-aarch64" ]]; then
    EXTRA_MESON_ARGS+=("-Dpipelines=imx8-isi,mali-c55,rkisp1,rpi/pisp,rpi/vc4,simple,uvcvideo")
  else
    EXTRA_MESON_ARGS+=("-Dpipelines=ipu3,simple,uvcvideo")
  fi
fi
