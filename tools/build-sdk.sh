#!/bin/sh
set -eu

if [ "$#" -ne 1 ]; then
	printf 'usage: %s /path/to/openwrt-sdk\n' "$0" >&2
	exit 2
fi

source_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
sdk_dir=$(CDPATH= cd -- "$1" && pwd)
wisp_source_dir=${WISP_UPLINK_SOURCE_DIR:-"$source_dir/../openwrt-wisp-uplink"}
if [ ! -f "$wisp_source_dir/Makefile" ] || [ ! -d "$wisp_source_dir/files" ]; then
	printf 'wisp-uplink source not found at %s\n' "$wisp_source_dir" >&2
	exit 1
fi
mkdir -p "$sdk_dir/package/luci-app-uplink-console" "$sdk_dir/package/wisp-uplink"
cp "$source_dir/openwrt/Makefile" "$sdk_dir/package/luci-app-uplink-console/Makefile"
cp "$wisp_source_dir/Makefile" "$sdk_dir/package/wisp-uplink/Makefile"
cp "$wisp_source_dir/LICENSE" "$sdk_dir/package/wisp-uplink/LICENSE"
mkdir -p "$sdk_dir/package/wisp-uplink/files"
cp -R "$wisp_source_dir/files/." "$sdk_dir/package/wisp-uplink/files/"

cd "$sdk_dir"
./scripts/feeds update luci
./scripts/feeds install -p luci luci-base
make package/wisp-uplink/compile package/luci-app-uplink-console/compile V=s \
	UPLINK_CONSOLE_SOURCE_DIR="$source_dir"
find bin/packages -type f -name 'luci-app-uplink-console_*.ipk' -print
