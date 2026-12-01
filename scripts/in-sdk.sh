#!/bin/bash
# in-sdk.sh <out> <command...>: a command in $TARGET's toolchain container,
# with the SDK at /sdk, this repository at /src and <out> at /out. $IMAGES,
# when set, is mounted at /images. Standard input is passed through.
src=$(cd "$(dirname "$0")/.." && pwd)
. "$src/scripts/target.sh"
out=$1; shift
exec docker run --rm -i -u "$(id -u):$(id -g)" -e HOME=/tmp -e TARGET \
	-v "$src:/src:ro" -v "$(readlink -f "$src/.cache/sdk/$SDK"):/sdk:ro" -v "$out:/out" \
	${IMAGES:+-v "$IMAGES:/images:ro"} "$IMAGE" \
	bash -c 'cd /sdk && . ./cfg_env.sh && cd /tmp && exec "$@"' _ "$@"
