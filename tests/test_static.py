import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]


class StaticConsoleTests(unittest.TestCase):
    def test_frontend_files_exist_and_reference_local_assets(self):
        html = (ROOT / "web" / "index.html").read_text(encoding="utf-8")
        self.assertIn('href="app.css"', html)
        self.assertIn('src="app.js"', html)
        self.assertTrue((ROOT / "web" / "app.css").is_file())
        self.assertTrue((ROOT / "web" / "app.js").is_file())

    def test_frontend_has_no_vendor_dashboard_or_device_literals(self):
        source = "\n".join(p.read_text(encoding="utf-8") for p in (ROOT / "web").iterdir() if p.is_file())
        for value in ("DeepSleep", "glut_Web", "172.16.2.2", "192.168.9.1", "deepsleep-api"):
            self.assertNotIn(value, source)

    def test_requests_are_same_origin_and_no_persistent_browser_storage(self):
        js = (ROOT / "web" / "app.js").read_text(encoding="utf-8")
        self.assertIn("window.UPLINK_CONSOLE_API || '/api/v1/uplink'", js)
        self.assertIn("form.set('token'", js)
        self.assertIn("credentials: 'same-origin'", js)
        self.assertNotIn("localStorage", js)
        self.assertNotIn("sessionStorage", js)

    def test_manual_network_entry_is_not_marked_hidden(self):
        js = (ROOT / "web" / "app.js").read_text(encoding="utf-8")
        self.assertIn("hidden: selected?.hidden ?? false", js)

    def test_luci_adapter_uses_post_route_and_fixed_cli_actions(self):
        controller = (ROOT / "root" / "usr" / "lib" / "lua" / "luci" / "controller" / "uplink_console.lua").read_text(encoding="utf-8")
        self.assertIn('post("api")', controller)
        for command in ("status", "scan", "connect", "disconnect", "forget", "restore"):
            self.assertIn(f"/usr/bin/wisp-uplink {command}", controller)
        self.assertNotIn("os.execute", controller)
        self.assertNotIn("payload.command", controller)
        self.assertIn('post("api")', controller)
        self.assertIn('pipe:write(jsonc.stringify(payload))', controller)
        self.assertIn('command .. " >/dev/null 2>&1"', controller)

    def test_unknown_scan_security_is_never_silently_assumed_open(self):
        js = (ROOT / "web" / "app.js").read_text(encoding="utf-8")
        self.assertIn("network.auth || ''", js)
        self.assertIn('value="" disabled selected>Choose security', (ROOT / "web" / "index.html").read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
