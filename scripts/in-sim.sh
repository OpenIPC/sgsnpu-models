#!/bin/bash
# in-sim.sh <out> <command...>: as in-sdk.sh, in the container that runs
# $TARGET's offline simulator. For i6e that is a 32-bit Python with no
# OpenCV (scripts/sim32 stands in for the one import the SDK makes of it), so
# what is simulated comes in on standard input, decoded by render.py in the
# toolchain container.
src=$(cd "$(dirname "$0")/.." && pwd)
. "$src/scripts/target.sh"
out=$1; shift
exec docker run --rm -i -u "$(id -u):$(id -g)" -e HOME=/tmp -e TARGET \
	-e SIM_PATH="$SIM_PATH" \
	-v "$src:/src:ro" -v "$(readlink -f "$src/.cache/sdk/$SDK"):/sdk:ro" -v "$out:/out" \
	"$SIM_IMAGE" bash -c 'cd /sdk && . ./cfg_env.sh &&
		export PYTHONPATH=${SIM_PATH:+$SIM_PATH:}$PYTHONPATH && cd /tmp &&
		exec "$@"' _ "$@"
