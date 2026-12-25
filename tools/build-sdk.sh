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
cat > feeds.conf <<'EOF'
src-git packages https://git.openwrt.org/feed/packages.git;openwrt-24.10
src-git luci https://git.openwrt.org/project/luci.git;openwrt-24.10
EOF
./scripts/feeds update packages luci
./scripts/feeds install -p packages ucode
./scripts/feeds install -p luci luci-base

# SDKs commonly omit core package sources. Restore ucode's matching 24.10
# package recipe so its target headers are staged before lucihttp is built.
openwrt_src=$(mktemp -d)
git clone --depth 1 --filter=blob:none --sparse --branch openwrt-24.10 \
	https://git.openwrt.org/openwrt/openwrt.git "$openwrt_src"
git -C "$openwrt_src" sparse-checkout set package/utils/ucode package/libs/libjson-c \
	package/utils/lua package/libs/libubox package/libs/libnl-tiny \
	package/network/utils/iwinfo \
	package/system/rpcd package/system/ubus package/system/uci
copy_core_package() {
	package_path=$1
	package_source="$openwrt_src/$package_path"
	package_target="$sdk_dir/$package_path"
	mkdir -p "$package_target"
	cp -R "$package_source/." "$package_target/"
}
copy_core_package package/utils/ucode
copy_core_package package/utils/lua
copy_core_package package/libs/libjson-c
copy_core_package package/libs/libubox
copy_core_package package/libs/libnl-tiny
copy_core_package package/network/utils/iwinfo
copy_core_package package/system/rpcd
copy_core_package package/system/ubus
copy_core_package package/system/uci
rm -rf -- "$openwrt_src"

if [ ! -f .config ]; then
	cat > .config <<'EOF'
CONFIG_TARGET_x86=y
CONFIG_TARGET_x86_64=y
CONFIG_TARGET_x86_64_DEVICE_generic=y
CONFIG_PACKAGE_libjson-c=m
CONFIG_PACKAGE_liblua=m
CONFIG_PACKAGE_libnl-tiny=m
CONFIG_PACKAGE_libiwinfo=m
CONFIG_PACKAGE_libubox=m
CONFIG_PACKAGE_rpcd=m
CONFIG_PACKAGE_ubus=m
CONFIG_PACKAGE_libuci=m
CONFIG_PACKAGE_ucode=m
CONFIG_PACKAGE_wisp-uplink=m
CONFIG_PACKAGE_luci-app-uplink-console=m
# CONFIG_ALL is not set
# CONFIG_ALL_NONSHARED is not set
EOF
fi
make defconfig
make -j2 package/libs/libjson-c/compile package/utils/lua/compile package/libs/libnl-tiny/compile \
	package/libs/libubox/compile package/network/utils/iwinfo/compile \
	package/system/rpcd/compile \
	package/system/ubus/compile package/system/uci/compile package/utils/ucode/compile \
	package/luci-app-uplink-console/compile V=s \
	UPLINK_CONSOLE_SOURCE_DIR="$source_dir"
find bin/packages -type f -name 'luci-app-uplink-console_*.ipk' -print
