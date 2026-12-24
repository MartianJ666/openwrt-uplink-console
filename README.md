# OpenWrt Uplink Console

A small, device-neutral web console for an OpenWrt router's optional Wi-Fi
station uplink. It is designed to sit beside an existing access point and to
work with a separately installed uplink manager.

This repository contains the browser interface, its LuCI integration, and an
HTTP API contract for development. It does not configure radios or routes
itself. The LuCI controller exposes only fixed operations to the authenticated
administrator and invokes the installed `wisp-uplink` CLI without placing
credentials in a command line. The uplink manager remains responsible for
station lifecycle, DHCP, health checks and routing. A portal relay remains
responsible for rendering a captured captive-portal flow.

## Scope

The console provides a compact place to inspect the uplink, scan for networks,
connect, disconnect, forget saved credentials, and open a portal page when the
backend reports one. The interface is intentionally generic: it has no router
model, campus, SSID, account, interface, IP address or vendor branding baked in.

The LuCI page is mounted at **Network → Wi-Fi Uplink**. Its API is restricted
to the LuCI admin route and protected by LuCI's authenticated POST/CSRF checks.
See [`docs/API.md`](docs/API.md) for request and response shapes.

## Development

Open `web/index.html` in a browser to review the frontend. Without an API
adapter, the page shows a clear connection error. No build tools or
third-party JavaScript are required.

Run the host-side checks with:

```sh
python -m unittest discover -s tests -v
```

For an OpenWrt SDK build, run [`tools/build-sdk.sh`](tools/build-sdk.sh). It
uses the adjacent `openwrt-wisp-uplink` checkout unless
`WISP_UPLINK_SOURCE_DIR` is set. The package depends on `luci-base` and the
separately published `wisp-uplink` package at v1.0.0. Full steps are in
[`docs/BUILD.md`](docs/BUILD.md).

## Project boundaries

- Depends on an uplink manager such as [`openwrt-wisp-uplink`](https://github.com/MartianJ666/openwrt-wisp-uplink).
- May link to a portal renderer such as [`openwrt-portal-relay`](https://github.com/MartianJ666/openwrt-portal-relay).
- Does not bundle either project's routing or portal-proxy implementation.
- Does not submit or save portal passwords.
- Does not include device snapshots, live configuration, credentials, logs,
  subscription profiles, or vendor-specific root CGI code.

## License

MIT. See [`LICENSE`](LICENSE).
