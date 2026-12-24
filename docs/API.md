# HTTP API contract

All paths are same-origin. The hosting OpenWrt management layer must
authenticate and authorize every request. Mutating requests must be protected
against CSRF by that layer. JSON responses use UTF-8 and include `ok: true` or
`ok: false`; errors may include a short user-safe `message`.

## `GET /api/v1/uplink/status`

```json
{
  "ok": true,
  "enabled": true,
  "connected": true,
  "verified": true,
  "configured": true,
  "ssid": "Example Wi-Fi",
  "ip": "192.0.2.10/24",
  "signal_dbm": -54,
  "frequency_mhz": 5180,
  "auth": "wpa2-psk",
  "last_error": "",
  "portal": {
    "required": false,
    "url": "",
    "hint": ""
  },
  "capabilities": { "enterprise": false }
}
```

`portal.url` is optional and untrusted. The UI only renders `http:` and
`https:` links. A backend should return a local portal-relay URL when a relay
is configured, rather than exposing an arbitrary control endpoint.

## `GET /api/v1/uplink/scan`

Returns `{ "ok": true, "networks": [...] }`. Each network has `ssid`,
`auth`, optional `bssid`, `frequency_mhz`, `signal_dbm`, and `hidden` fields.

## `POST /api/v1/uplink/connect`

```json
{
  "ssid": "Example Wi-Fi",
  "auth": "wpa2-psk",
  "password": "entered by the user",
  "remember": true,
  "hidden": false,
  "bssid": "optional scan result",
  "frequency_mhz": 5180
}
```

The backend validates all fields and writes credentials only to a protected
local file if `remember` is true. The browser clears the password field after
submitting and never stores credentials in local storage, cookies, or logs.

## Mutations

- `POST /api/v1/uplink/disconnect` — disconnect while retaining saved settings.
- `POST /api/v1/uplink/forget` — remove saved settings and disconnect.
- `POST /api/v1/uplink/enable` with `{ "enabled": true|false }` — turn
  automatic reconnection on or off for saved credentials.

All mutation endpoints return a JSON result. The backend should serialize
operations and return an error if a concurrent operation is already running.
