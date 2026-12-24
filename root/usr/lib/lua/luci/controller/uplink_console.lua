module("luci.controller.uplink_console", package.seeall)

function index()
	local page = entry({"admin", "network", "uplink-console"}, template("uplink-console/index"), _("Wi-Fi Uplink"), 65)
	page.dependent = true
	entry({"admin", "network", "uplink-console", "api"}, post("api")).leaf = true
end

local function json_response(value)
	local http = require "luci.http"
	local jsonc = require "luci.jsonc"
	http.prepare_content("application/json; charset=utf-8")
	http.write(jsonc.stringify(value))
end

local function run_read(command)
	local pipe = io.popen(command .. " 2>/dev/null", "r")
	if not pipe then return nil, "Unable to start uplink manager" end
	local output = pipe:read("*a") or ""
	local ok, _, code = pipe:close()
	if ok ~= true and code ~= 0 then return nil, "Uplink manager request failed" end
	local jsonc = require "luci.jsonc"
	local value = jsonc.parse(output)
	if type(value) ~= "table" or value.ok ~= true then return nil, "Uplink manager returned an invalid response" end
	return value
end

local function run_write(command, payload)
	local pipe = io.popen(command .. " >/dev/null 2>&1", "w")
	if not pipe then return false end
	local jsonc = require "luci.jsonc"
	local wrote = pipe:write(jsonc.stringify(payload))
	local ok, _, code = pipe:close()
	return wrote ~= nil and (ok == true or code == 0)
end

local function status()
	local value, err = run_read("/usr/bin/wisp-uplink status")
	if not value then return { ok = false, message = err } end
	local fs = require "nixio.fs"
	local jsonc = require "luci.jsonc"
	local profile_path = "/etc/wisp-uplink/credentials.json"
	local profile = jsonc.parse(fs.readfile(profile_path) or "{}") or {}
	local uplink = value.uplink or {}
	local uci = require("luci.model.uci").cursor()
	local portal_url = uci:get("uplink_console", "main", "portal_url") or ""
	return {
		ok = true,
		enabled = profile.desired == true,
		configured = fs.access(profile_path) == true,
		connected = uplink.connected == true,
		verified = uplink.verified == true,
		ssid = uplink.ssid or profile.ssid or "",
		ip = uplink.ip or "",
		signal_dbm = uplink.signal_dbm,
		frequency_mhz = uplink.frequency_mhz,
		auth = uplink.auth or profile.auth or "",
		last_error = uplink.last_error or "",
		portal = { required = false, url = portal_url, hint = "" },
		capabilities = { enterprise = false }
	}
end

function api()
	local http = require "luci.http"
	local op = http.formvalue("op")
	local method = http.getenv("REQUEST_METHOD") or "GET"
	if method == "POST" and op == "status" then return json_response(status()) end
	if method == "POST" and op == "scan" then
		local value, err = run_read("/usr/bin/wisp-uplink scan")
		if not value then return json_response({ ok = false, message = err }) end
		for _, network in ipairs(value.networks or {}) do
			network.signal_dbm = network.signal
			network.frequency_mhz = network.frequency
			network.hidden = type(network.ssid) ~= "string" or network.ssid == ""
			network.signal = nil
			network.frequency = nil
		end
		return json_response(value)
	end
	if method ~= "POST" then
		http.status(405, "Method not allowed")
		return json_response({ ok = false, message = "Method not allowed" })
	end
	local jsonc = require "luci.jsonc"
	local payload = jsonc.parse(http.formvalue("payload") or "{}")
	if type(payload) ~= "table" then return json_response({ ok = false, message = "Invalid request body" }) end
	local success, message
	if op == "connect" then
		if type(payload.ssid) ~= "string" or #payload.ssid < 1 or #payload.ssid > 32 then
			return json_response({ ok = false, message = "SSID must contain 1 to 32 bytes" })
		end
		payload.auth = type(payload.auth) == "string" and payload.auth or "open"
		payload.password = type(payload.password) == "string" and payload.password or ""
		payload.remember = payload.remember == true
		payload.hidden = payload.hidden == true
		success = run_write("/usr/bin/wisp-uplink connect", payload)
		message = success and "Connection request completed." or "Connection failed; check the uplink status for details."
	elseif op == "disconnect" then
		local value, err = run_read("/usr/bin/wisp-uplink disconnect")
		success, message = value ~= nil, err or "Disconnected."
	elseif op == "forget" then
		local value, err = run_read("/usr/bin/wisp-uplink forget")
		success, message = value ~= nil, err or "Saved network forgotten."
	elseif op == "enable" and payload.enabled == true then
		local value, err = run_read("/usr/bin/wisp-uplink restore")
		success, message = value ~= nil, err or "Uplink restored."
	elseif op == "enable" and payload.enabled == false then
		local value, err = run_read("/usr/bin/wisp-uplink disconnect")
		success, message = value ~= nil, err or "Uplink disabled."
	else
		return json_response({ ok = false, message = "Unknown operation" })
	end
	return json_response({ ok = success == true, message = message })
end
