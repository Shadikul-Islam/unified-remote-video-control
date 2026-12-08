local kb = libs.keyboard;
local mouse = libs.mouse;

-- Touchpad speed multiplier (raise for faster, lower for slower)
local SPEED = 8;

local dragging = false;

-- Touchpad (same behavior as the bundled Basic Input remote)
actions.delta = function (id, x, y)
	mouse.moveraw(x * SPEED, y * SPEED);
end

actions.tap = function ()
	if (dragging) then
		dragging = false;
		mouse.dragend();
		mouse.up();
	else
		mouse.click("left");
	end
end

actions.double = function ()
	mouse.double("left");
end

actions.hold = function ()
	mouse.down();
	mouse.dragbegin();
	dragging = true;
end

-- Mouse buttons beside the touchpad
actions.lclick = function () mouse.click("left"); end
actions.rclick = function () mouse.click("right"); end

-- Universal keys (VLC, YouTube, Netflix)
actions.up = function () kb.press("UP"); end
actions.down = function () kb.press("DOWN"); end
actions.left = function () kb.press("LEFT"); end
actions.right = function () kb.press("RIGHT"); end
actions.space = function () kb.press("SPACE"); end
actions.esc = function () kb.press("ESCAPE"); end
actions.fullscreen = function () kb.stroke("f"); end
actions.mute = function () kb.stroke("m"); end

-- Fullscreen via double click at current cursor position
actions.dblclick = function ()
	mouse.double("left");
end

-- YouTube
actions.cc = function () kb.stroke("c"); end
actions.next = function () kb.stroke("shift", "n"); end
actions.prev = function () kb.stroke("shift", "p"); end

-- VLC
actions.subtitle = function () kb.stroke("v"); end
actions.subminus = function () kb.stroke("g"); end
actions.subplus = function () kb.stroke("h"); end
actions.audio = function () kb.stroke("b"); end

-- System (PC) volume
actions.pcvolup = function () kb.press("volumeup"); end
actions.pcvoldown = function () kb.press("volumedown"); end

-- Now playing info (title, elapsed, remaining) via playerctl / MPRIS
local script = libs.script;
local server = libs.server;
local timer = libs.timer;
local tid = nil;

local INFO_CMD = "playerctl -a metadata --format '{{playerName}}@@{{status}}@@{{xesam:title}}@@{{xesam:url}}@@{{position}}@@{{mpris:length}}' 2>/dev/null";

local function fmt(seconds)
	local s = math.floor(tonumber(seconds) or 0);
	if (s < 0) then s = 0; end
	return string.format("%d:%02d:%02d", math.floor(s / 3600), math.floor((s % 3600) / 60), s % 60);
end

local function url_to_title(url)
	if (url == nil or url == "") then return ""; end
	local name = string.gsub(url, "^file://", "");
	name = string.gsub(name, "%%(%x%x)", function (h) return string.char(tonumber(h, 16)); end);
	name = string.match(name, "([^/]+)$") or name;
	name = string.gsub(name, "%.%w+$", "");
	name = string.gsub(name, "[%._]+", " ");
	local r = string.find(name, "[%s%-]%d%d%d%d?[pP]");
	if (r ~= nil and r > 1) then name = string.sub(name, 1, r - 1); end
	local a, b = string.find(name, "%s[12][09]%d%d");
	if (a ~= nil and a > 1) then
		local nxt = string.sub(name, b + 1, b + 1);
		if (nxt == "" or nxt == " " or nxt == ")") then name = string.sub(name, 1, b); end
	end
	name = string.gsub(name, "[%s%-]+$", "");
	return name;
end

local function refresh()
	local out = script.shell(INFO_CMD);
	local best = nil;
	local fallback = nil;
	for line in string.gmatch(out or "", "[^\r\n]+") do
		local pn, st, ti, url, pos, len = string.match(line, "^(.-)@@(.-)@@(.-)@@(.-)@@(.-)@@(.-)$");
		if (pn ~= nil) then
			local item = { name = pn, status = st, title = ti, url = url, pos = pos, len = len };
			if (st == "Playing" and best == nil) then best = item; end
			if (st == "Paused" and fallback == nil) then fallback = item; end
		end
	end
	local p = best or fallback;
	if (p == nil) then
		server.update({ id = "title", text = "Nothing playing" });
		server.update({ id = "time", text = "" });
		return;
	end
	local title = p.title;
	local looks_like_site = (title ~= "" and string.match(title, "%.%a%a%a?%a?$") ~= nil);
	if (string.sub(p.name, 1, 3) == "vlc" and (title == "" or looks_like_site)) then
		local from_file = url_to_title(p.url);
		if (from_file ~= "") then title = from_file; end
	end
	if (title == "") then title = "Unknown"; end
	local pos = (tonumber(p.pos) or 0) / 1000000;
	local len = (tonumber(p.len) or 0) / 1000000;
	server.update({ id = "title", text = title });
	if (len > 0) then
		server.update({ id = "time", text = fmt(pos) .. " / " .. fmt(len) .. "   (-" .. fmt(len - pos) .. ")" });
	else
		server.update({ id = "time", text = fmt(pos) });
	end
end

events.focus = function ()
	refresh();
	tid = timer.interval(refresh, 1000);
end

events.blur = function ()
	if (tid ~= nil) then
		timer.cancel(tid);
		tid = nil;
	end
end

-- Scroll mode: touchpad swipe becomes mouse wheel. Toggle via the Scroll button.
local scroll_on = false;
local scroll_acc = 0;
local idle_ticks = 0;
local idle_tid = nil;

local DIR = 1;            -- set to -1 if scroll direction feels reversed
local SCROLL_DIV = 6;     -- bigger = slower scroll (touch units per wheel tick)
local SCROLL_AMOUNT = 1;  -- wheel amount sent per tick
local IDLE_LIMIT = 15;    -- seconds without touch before returning to cursor mode

local function scroll_off()
	scroll_on = false;
	scroll_acc = 0;
	idle_ticks = 0;
	if (idle_tid ~= nil) then
		timer.cancel(idle_tid);
		idle_tid = nil;
	end
	server.update({ id = "scrollbtn", text = "Scroll" });
end

local function scroll_start()
	scroll_on = true;
	scroll_acc = 0;
	idle_ticks = 0;
	server.update({ id = "scrollbtn", text = "Cursor" });
	idle_tid = timer.interval(function ()
		idle_ticks = idle_ticks + 1;
		if (idle_ticks >= IDLE_LIMIT) then scroll_off(); end
	end, 1000);
end

actions.scrollmode = function ()
	if (scroll_on) then scroll_off(); else scroll_start(); end
end

local cursor_delta = actions.delta;
actions.delta = function (id, x, y)
	if (scroll_on) then
		idle_ticks = 0;
		scroll_acc = scroll_acc + (y * DIR);
		while (scroll_acc >= SCROLL_DIV) do
			mouse.vscroll(SCROLL_AMOUNT);
			scroll_acc = scroll_acc - SCROLL_DIV;
		end
		while (scroll_acc <= -SCROLL_DIV) do
			mouse.vscroll(-SCROLL_AMOUNT);
			scroll_acc = scroll_acc + SCROLL_DIV;
		end
	else
		cursor_delta(id, x, y);
	end
end

local prev_focus = events.focus;
events.focus = function ()
	scroll_off();
	prev_focus();
end

local prev_blur = events.blur;
events.blur = function ()
	scroll_off();
	prev_blur();
end
