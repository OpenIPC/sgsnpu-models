#!/bin/bash
# sdk.sh <toolchain.zip> <dir>: unpacks $TARGET's IPU toolchain, hash-checked.
#
# The toolchains are SigmaStar's and confidential, and are not in this
# repository; the release runner has them, as they were handed out:
#   s1   SGS_IPU_SDK vS1.1.6 ("S1" is the infinity6c's IPU), in
#        "IPU SDK-20250308T102046Z-001.zip"
#   i6e  SGS_IPU_SDK v1.2.2 (the infinity6e's), in SGS_IPU_SDK_v1.2.2.zip
set -euo pipefail
. "$(dirname "$0")/target.sh"
case $TARGET in
s1)  sha=e8c98181df2136de4ed2d8c64cc7aaaed126606065b6d3f69524c11d34768b37 ;;
i6e) sha=9b525863cb22a4975ae1a762debe5cf58b9bbe27795529d669a8162e90417061 ;;
esac
echo "$sha  $1" | sha256sum -c --quiet
[ -f "$2/$SDK/cfg_env.sh" ] && exit 0
mkdir -p "$2"
case $TARGET in
s1)
	unzip -p "$1" 'IPU SDK/Sigmastar_SDK_vS1.1.6.zip' > "$2/inner.zip"
	unzip -p "$2/inner.zip" '*/SGS_IPU_SDK_vS1.1.6.tar.xz' | tar xJ -C "$2"
	rm "$2/inner.zip"
	;;
i6e)
	# The tarball's top level also holds ipu_firmware.bin, the IPU's
	# firmware, which the camera's firmware image carries, not this.
	unzip -p "$1" 'SGS_IPU_SDK_v1.2.2/SGS_IPU_SDK_v1.2.2.tar.xz' | tar xJ -C "$2" "$SDK"
	;;
esac
