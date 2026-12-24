from __future__ import annotations

import hashlib
import io
import json
from pathlib import Path
import sys
import tarfile


def member_name(name: str) -> str:
    return name.removeprefix("./").rstrip("/")


def main() -> int:
    if len(sys.argv) != 3:
        raise SystemExit("usage: verify-ipk.py SOURCE_ROOT PACKAGE.ipk")
    root, package = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve()
    expected = {
        "etc/config/uplink_console": root / "root/etc/config/uplink_console",
        "usr/lib/lua/luci/controller/uplink_console.lua": root / "root/usr/lib/lua/luci/controller/uplink_console.lua",
        "usr/lib/lua/luci/view/uplink-console/index.htm": root / "root/usr/lib/lua/luci/view/uplink-console/index.htm",
        "usr/share/licenses/luci-app-uplink-console/LICENSE": root / "LICENSE",
        "www/luci-static/resources/uplink-console/app.css": root / "web/app.css",
        "www/luci-static/resources/uplink-console/app.js": root / "web/app.js",
    }
    with tarfile.open(package, "r:*") as outer:
        outer_members = {member_name(item.name): item for item in outer.getmembers()}
        control_member = outer_members["control.tar.gz"]
        data_member = outer_members["data.tar.gz"]
        with tarfile.open(fileobj=io.BytesIO(outer.extractfile(control_member).read()), mode="r:*") as archive:
            controls = {member_name(item.name): archive.extractfile(item).read().decode("utf-8")
                        for item in archive.getmembers() if item.isfile()}
        with tarfile.open(fileobj=io.BytesIO(outer.extractfile(data_member).read()), mode="r:*") as archive:
            members = {member_name(item.name): item for item in archive.getmembers() if not item.isdir()}
            if set(members) != set(expected):
                raise AssertionError(("package payload mismatch", sorted(set(members) - set(expected)),
                                      sorted(set(expected) - set(members))))
            files = []
            for name, source in expected.items():
                item = members[name]
                if not item.isfile() or item.mode != 0o644 or item.uid != 0 or item.gid != 0:
                    raise AssertionError(("invalid package metadata", name, item.type, oct(item.mode), item.uid, item.gid))
                payload = archive.extractfile(item).read()
                if payload != source.read_bytes():
                    raise AssertionError(f"package payload differs from source: {name}")
                files.append({"path": "/" + name, "bytes": len(payload),
                              "sha256": hashlib.sha256(payload).hexdigest()})
    control = controls.get("control", "")
    if "Package: luci-app-uplink-console\n" not in control or "Architecture: all\n" not in control:
        raise AssertionError("unexpected package name or architecture")
    if "wisp-uplink" not in control or "luci-base" not in control:
        raise AssertionError("missing package dependencies")
    if "/etc/config/uplink_console" not in controls.get("conffiles", ""):
        raise AssertionError("configuration is not marked as a conffile")
    manifest = {"package": package.name, "bytes": package.stat().st_size,
                "sha256": hashlib.sha256(package.read_bytes()).hexdigest(),
                "control": control, "files": files, "validation": "PASS"}
    package.with_suffix(".manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(json.dumps({key: value for key, value in manifest.items() if key != "files"}, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
