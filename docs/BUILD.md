# Build and install

## Requirements

- OpenWrt 24.10 or a compatible release with LuCI and Lua 5.1.
- The separately installed `wisp-uplink` service package.
- An OpenWrt SDK matching the router's release and target.

## Build an IPK

Run the included helper from a Linux shell after unpacking the SDK. It uses
the sibling `openwrt-wisp-uplink` checkout by default; set
`WISP_UPLINK_SOURCE_DIR` to override it. It pins the packages and LuCI feeds
to the SDK's `openwrt-24.10` branch:

```sh
./tools/build-sdk.sh /path/to/openwrt-sdk
```

The resulting architecture-independent package is named
`luci-app-uplink-console_*_all.ipk` under the SDK's `bin/packages` tree. The
helper uses the dependency source to register its package metadata in the
SDK, restores matching OpenWrt ucode, json-c, Lua, libubox, ubus and uci
package sources when absent from the SDK, and builds the console IPK with
`wisp-uplink` recorded as an install-time dependency.

Install `wisp-uplink` first, then install the console IPK and reload LuCI:

```sh
opkg install wisp-uplink_*.ipk
opkg install luci-app-uplink-console_*.ipk
/etc/init.d/uhttpd reload
```

Open **Network → Wi-Fi Uplink** in LuCI. The optional portal link can be set
with `uci set uplink_console.main.portal_url='http://portal-relay.lan:801/portal-relay/'`
and `uci commit uplink_console`.

## Validation boundary

The host tests and SDK package build validate source shape and package
metadata. They do not replace installing the IPK on a disposable OpenWrt
system and exercising a real LuCI session, CSRF rejection, Wi-Fi scan,
connection, teardown and portal page. Those runtime checks are required before
calling the package hardware-validated.
