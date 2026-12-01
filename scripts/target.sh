# Sourced: what $TARGET (the IPU the models are for) takes.
#   s1   infinity6c (SSC377x, SSC378x): SGS_IPU_SDK vS1.1.6, the default
#   i6e  infinity6e (SSC338Q, SSC30KQ): SGS_IPU_SDK v1.2.2, whose compiler
#        and offline simulator are 32-bit, so the simulator has an image of
#        its own (docker/i6e-sim)
# SDK is the toolchain's directory under .cache/sdk, IMAGE the container that
# converts, SIM_IMAGE the one that simulates, and SIM_PATH what goes before the
# simulator's PYTHONPATH: the cv2 stand-in, only where there is no OpenCV.
TARGET=${TARGET:-s1}
case $TARGET in
s1)  SDK=SGS_IPU_SDK_vS1.1.6 IMAGE=sgsnpu-s1 SIM_IMAGE=sgsnpu-s1 SIM_PATH= ;;
i6e) SDK=SGS_IPU_SDK_v1.2.2 IMAGE=sgsnpu-i6e SIM_IMAGE=sgsnpu-i6e-sim
     SIM_PATH=/src/scripts/sim32 ;;
*) echo "TARGET=$TARGET: s1 or i6e" >&2; exit 2 ;;
esac
export TARGET
