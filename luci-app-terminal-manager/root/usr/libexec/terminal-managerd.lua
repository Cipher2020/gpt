#!/usr/bin/lua
-- Lightweight terminal monitor. Sources: DHCP leases, hostapd associations,
-- and the kernel neighbour table. A lease alone never means "online".
local ubus = require "ubus"
local uloop = require "uloop"
local json = require "luci.jsonc"
local nixio = require "nixio"
local fs = require "nixio.fs"

local CONFIG = "/etc/config/terminal-manager"
local DATA_DIR = "/etc/terminal-manager"
fs.mkdirr(DATA_DIR)
local HISTORY = DATA_DIR .. "/history.jsonl"
local STATE = "/tmp/terminal-manager-state.json"

local function read_config()
	local c = { poll = 5, grace = 45, max_history = 2000, mode = "full" }
	local f = io.open(CONFIG, "r")
	if not f then return c end
	for line in f:lines() do
		local k, v = line:match("^%s*option%s+([%w_]+)%s+'?([%w_%-]+)'?")
		if k == "poll_interval" then c.poll = tonumber(v) or c.poll end
		if k == "offline_grace" then c.grace = tonumber(v) or c.grace end
		if k == "max_history" then c.max_history = tonumber(v) or c.max_history end
		if k == "mode" and (v == "off" or v == "basic" or v == "full") then c.mode = v end
	end
	f:close()
	c.poll = c.mode == "basic" and 20 or 5
	c.grace = math.max(15, math.min(c.grace, 300))
	c.max_history = math.max(200, math.min(c.max_history, 10000))
	return c
end
local cfg = read_config()

local function now() return os.time() end
local function lower(s) return (s or ""):lower() end
local function valid_mac(s)
	return type(s) == "string" and s:match("^%x%x:%x%x:%x%x:%x%x:%x%x:%x%x$") ~= nil
end
local function decode(s)
	if not s then return nil end
	local ok, v = pcall(json.parse, s)
	if ok and type(v) == "table" then return v end
	return nil
end
local function read_json(path)
	local f = io.open(path, "r")
	if not f then return nil end
	local s = f:read("*a"); f:close()
	return decode(s)
end
local function write_json(path, value)
	local tmp = path .. ".tmp"
	local f = io.open(tmp, "w")
	if not f then return false end
	f:write(json.stringify(value)); f:close()
	return os.rename(tmp, path)
end
local function run_lines(cmd, cb)
	local p = io.popen(cmd .. " 2>/dev/null")
	if not p then return end
	for line in p:lines() do cb(line) end
	p:close()
end

local devices, history = {}, {}
local saved = read_json(STATE)
if type(saved) == "table" then devices = saved end

local function ensure(mac)
	mac = lower(mac)
	if not valid_mac(mac) then return nil end
	if not devices[mac] then
		devices[mac] = { mac = mac, hostname = "", ip = "", online = false,
			first_seen = now(), last_seen = 0, last_online = 0, last_offline = 0,
			session_start = 0, source = "" }
	end
	return devices[mac]
end

local function load_history()
	local f = io.open(HISTORY, "r")
	if not f then return end
	for line in f:lines() do
		local e = decode(line)
		if e and e.mac then history[#history + 1] = e end
	end
	f:close()
	while #history > cfg.max_history do table.remove(history, 1) end
end
load_history()

local function append_event(e)
	history[#history + 1] = e
	local f = io.open(HISTORY, "a")
	if f then f:write(json.stringify(e), "\n"); f:close() end
	if #history > cfg.max_history then
		while #history > cfg.max_history do table.remove(history, 1) end
		local tmp = HISTORY .. ".tmp"
		local out = io.open(tmp, "w")
		if out then
			for _, item in ipairs(history) do out:write(json.stringify(item), "\n") end
			out:close(); os.rename(tmp, HISTORY)
		end
	end
end

local function collect_leases(found)
	run_lines("cat /tmp/dhcp.leases", function(line)
		local expiry, mac, ip, host = line:match("^(%S+)%s+(%S+)%s+(%S+)%s+(%S+)")
		if valid_mac(lower(mac or "")) then
			local d = ensure(mac)
			if d then
				if ip and ip ~= "*" then d.ip = ip end
				if host and host ~= "*" then d.hostname = host end
				d.lease_expiry = tonumber(expiry) or 0
				d.source = "dhcp"
			end
		end
	end)
end

local function collect_neigh(found, observed)
	run_lines("ip neigh show", function(line)
		local ip = line:match("^(%S+)")
		local devmac = line:match("lladdr%s+(%x%x:%x%x:%x%x:%x%x:%x%x:%x%x)")
		local mac = lower(devmac or "")
		if valid_mac(mac) then
			local d = ensure(mac)
			if d then
				d.ip = ip or d.ip
				local st = (line:match("%s+(%u+)%s*$") or ""):upper()
				if st == "REACHABLE" or st == "DELAY" or st == "PROBE" or st == "PERMANENT" or st == "NOARP" then
					observed[mac] = true
					d.source = "neighbor"
				end
			end
		end
	end)
end

local function collect_wifi(conn, observed)
	local names = {}
	run_lines("ubus list 'hostapd.*'", function(line)
		if line:match("^hostapd%.") then names[#names + 1] = line end
	end)
	for _, obj in ipairs(names) do
		local ok, result = pcall(function() return conn:call(obj, "get_clients", {}) end)
		if ok and type(result) == "table" then
			local clients = result.clients or result
			for mac, info in pairs(clients) do
				if valid_mac(lower(mac)) then
					local d = ensure(mac)
					if d then
						observed[lower(mac)] = true
						d.source = "wifi"
						if type(info) == "table" then
                            if info.hostname then d.hostname = info.hostname end
                            d.wifi_signal = tonumber(info.signal or info.signal_strength or info.rssi) or d.wifi_signal
                            d.wifi_frequency = tonumber(info.frequency or info.freq) or d.wifi_frequency
                            d.wifi_channel = tonumber(info.channel) or d.wifi_channel
                            if d.wifi_frequency then
                                d.wifi_band = (d.wifi_frequency >= 5925 and "6 GHz") or (d.wifi_frequency >= 4900 and "5 GHz") or "2.4 GHz"
                            end
                        end
					end
				end
			end
		end
	end
end

-- Read nlbwmon's machine-readable output and aggregate protocol rows by MAC.
-- nlbwmon JSON columns:
-- family, proto, port, mac, ip, conns, rx_bytes, rx_pkts, tx_bytes, tx_pkts, layer7
-- In nlbwmon, rx_bytes is download (router -> client) and tx_bytes is upload.
local function collect_traffic()
	for _, d in pairs(devices) do
		d.traffic_available = false
		d.download_bytes = nil
		d.upload_bytes = nil
		d.total_bytes = nil
		d.connections = nil
	end

	local p = io.popen("nlbw -c json 2>/dev/null")
	if not p then return end
	local raw = p:read("*a") or ""
	p:close()

	local report = decode(raw)
	if type(report) ~= "table" or type(report.columns) ~= "table"
		or type(report.data) ~= "table" then
		return
	end

	local col = {}
	for i, name in ipairs(report.columns) do col[name] = i end
	local mac_i, ip_i = col.mac, col.ip
	local rx_i, tx_i, conns_i = col.rx_bytes, col.tx_bytes, col.conns
	if not mac_i or not rx_i or not tx_i then return end

	local totals = {}
	for _, row in ipairs(report.data) do
		if type(row) == "table" then
			local mac = lower(row[mac_i] or "")
			if valid_mac(mac) then
				local item = totals[mac] or { download = 0, upload = 0, connections = 0, ip = "" }
				item.download = item.download + (tonumber(row[rx_i]) or 0)
				item.upload = item.upload + (tonumber(row[tx_i]) or 0)
				if conns_i then item.connections = item.connections + (tonumber(row[conns_i]) or 0) end
				if ip_i and row[ip_i] and row[ip_i] ~= "" then item.ip = row[ip_i] end
				totals[mac] = item
			end
		end
	end

	local updated = now()
	for mac, item in pairs(totals) do
		local d = ensure(mac)
		if d then
			d.traffic_available = true
			d.download_bytes = item.download
			d.upload_bytes = item.upload
			d.total_bytes = item.download + item.upload
			d.connections = item.connections
			d.traffic_updated = updated
			-- Keep the device-discovery IP authoritative; use nlbwmon's IP only if absent.
			if (not d.ip or d.ip == "") and item.ip ~= "" then d.ip = item.ip end
		end
	end
	-- A valid empty report means collection succeeded, but no traffic was recorded.
	if next(totals) == nil then
		for _, d in pairs(devices) do
			d.traffic_available = true
			d.download_bytes = 0
			d.upload_bytes = 0
			d.total_bytes = 0
			d.connections = 0
			d.traffic_updated = updated
		end
	end
end

local function refresh(conn)
    local before, before_time = {}, now()
    for mac, d in pairs(devices) do
        before[mac] = { up = tonumber(d.upload_bytes), down = tonumber(d.download_bytes), at = tonumber(d.traffic_updated) or before_time }
    end
	local observed = {}
	collect_leases(observed)
	collect_neigh(observed, observed)
    if cfg.mode == "full" then collect_wifi(conn, observed) end
    if cfg.mode == "full" then collect_traffic() end
	local t = now()
    for mac, d in pairs(devices) do
        local old = before[mac]
        if cfg.mode == "full" and old and old.up and old.down and d.upload_bytes and d.download_bytes then
            local elapsed = math.max(1, t - old.at)
            d.upload_rate = math.max(0, d.upload_bytes - old.up) / elapsed
            d.download_rate = math.max(0, d.download_bytes - old.down) / elapsed
        else
            d.upload_rate, d.download_rate = nil, nil
        end
    end
	for mac, d in pairs(devices) do
		local online_now = observed[mac] == true
		if online_now then
			d.last_seen = t
			if not d.online then
				d.online = true
				d.last_online = t
				d.session_start = t
				append_event({ mac = mac, ip = d.ip, hostname = d.hostname,
					type = "online", timestamp = t, time_str = os.date("%Y-%m-%d %H:%M:%S", t) })
			end
		elseif d.online then
			-- Neighbour observations can be intermittent. Keep a short grace window.
			if d.last_seen > 0 and t - d.last_seen >= cfg.grace then
				d.online = false
				d.last_offline = t
				local duration = d.session_start > 0 and (t - d.session_start) or 0
				append_event({ mac = mac, ip = d.ip, hostname = d.hostname,
					type = "offline", timestamp = t, duration = duration,
					time_str = os.date("%Y-%m-%d %H:%M:%S", t) })
				d.session_start = 0
			end
		end
	end
	write_json(STATE, devices)
end

-- Scan work runs in a detached worker so ubus RPC callbacks stay responsive.
if arg and arg[1] == "--scan" then
    local lock = "/tmp/terminal-manager-scan.lock"
    local ok = fs.mkdir(lock)
    if not ok then os.exit(0) end
    local wconn = ubus.connect()
    if wconn then
        local good, err = pcall(refresh, wconn)
        if not good then io.stderr:write("terminal-manager scan: " .. tostring(err) .. "\n") end
        wconn:close()
    end
    os.execute("rmdir " .. lock .. " 2>/dev/null")
    os.exit(0)
end

local function start_scan()
    if cfg.mode == "off" then return end
    os.execute("/usr/bin/lua /usr/libexec/terminal-managerd.lua --scan >/dev/null 2>&1 &")
end

local function save_mode(mode)
    if mode ~= "off" and mode ~= "basic" and mode ~= "full" then return false end
    local f = io.open(CONFIG, "r")
    local lines = {}
    if f then for line in f:lines() do lines[#lines + 1] = line end; f:close() end
    local found = false
    for i, line in ipairs(lines) do
        if line:match("^%s*option%s+mode%s+") then lines[i] = "\toption mode '" .. mode .. "'"; found = true end
    end
    if not found then lines[#lines + 1] = "\toption mode '" .. mode .. "'" end
    local tmp = CONFIG .. ".tmp"
    local f2 = io.open(tmp, "w"); if not f2 then return false end
    f2:write(table.concat(lines, "\n"), "\n"); f2:close()
    return os.rename(tmp, CONFIG)
end

local function sorted_devices()
	local out = {}
	for _, d in pairs(devices) do
		out[#out + 1] = d
	end
	table.sort(out, function(a,b)
		if a.online ~= b.online then return a.online end
		return (a.hostname ~= "" and a.hostname or a.mac) < (b.hostname ~= "" and b.hostname or b.mac)
	end)
	return out
end

local conn = ubus.connect()
if not conn then
	io.stderr:write("terminal-manager: unable to connect to ubus\n")
	os.exit(1)
end
uloop.init()

conn:add({
	["luci.terminal-manager"] = {
		devices = {
			function(req, msg)
                local latest = read_json(STATE)
                if type(latest) == "table" then devices = latest end
				conn:reply(req, { devices = sorted_devices() })
			end, {}
		},
        get_mode = {
            function(req, msg)
                cfg = read_config()
                conn:reply(req, { mode = cfg.mode, poll_interval = cfg.poll })
            end, {}
        },
        set_mode = {
            function(req, msg)
                local mode = msg and msg.mode
                local ok = save_mode(mode)
                if ok then
                    cfg = read_config()
                    if cfg.mode ~= "off" then start_scan() end
                    conn:reply(req, { ok = true, mode = cfg.mode, poll_interval = cfg.poll })
                else
                    conn:reply(req, { ok = false, error = "invalid mode or config write failed" })
                end
            end, { mode = ubus.STRING }
        },
		summary = {
			function(req, msg)
                local latest = read_json(STATE)
                if type(latest) == "table" then devices = latest end
				local total, online = 0, 0
				for _, d in pairs(devices) do total = total + 1; if d.online then online = online + 1 end end
				conn:reply(req, { total = total, online = online, offline = total - online })
			end, {}
		},
		history = {
			function(req, msg)
                history = {}
                local hf = io.open(HISTORY, "r")
                if hf then
                    for line in hf:lines() do
                        local event = decode(line)
                        if event and event.mac then history[#history + 1] = event end
                    end
                    hf:close()
                end
				local mac = lower(msg and msg.mac or "")
				local limit = tonumber(msg and msg.limit) or 100
				limit = math.max(1, math.min(limit, 500))
				local out = {}
				for i = #history, 1, -1 do
					local e = history[i]
					if mac == "" or e.mac == mac then
						out[#out + 1] = e
						if #out >= limit then break end
					end
				end
				conn:reply(req, { events = out })
			end, { mac = ubus.STRING, limit = ubus.INT32 }
		}
	}
})

local timer
local function tick()
    cfg = read_config()
    if cfg.mode ~= "off" then
        start_scan()
        timer:set(cfg.poll * 1000)
    else
        timer:set(60000)
    end
end
timer = uloop.timer(tick, 1000)
timer:set(1000)
uloop.run()
conn:close()
