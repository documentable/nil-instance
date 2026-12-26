# Plugin cookbook

Whole plugins that already work. Steal whatever you want: drop one in `workspace/plugins/`, run `addplugin <its name>` and change what you need. Every call in here is explained in the [plugin API](plugins.md).

- [ESP on everything in a folder](#esp-on-everything-in-a-folder)
- [A switch with a key (Hold or Toggle)](#a-switch-with-a-key-hold-or-toggle)
- [Coins: marked, counted and collected](#coins-marked-counted-and-collected)
- [A window with a table](#a-window-with-a-table)
- [A HUD overlay](#a-hud-overlay)
- [A library other plugins use](#a-library-other-plugins-use)
- [A safe hook](#a-safe-hook)
- [A value of the game's, changed for a while](#a-value-of-the-games-changed-for-a-while)
- [Doors that open by themselves](#doors-that-open-by-themselves)
- [Someone comes near](#someone-comes-near)
- [A wheel of emotes](#a-wheel-of-emotes)
- [A camera flight for a recording](#a-camera-flight-for-a-recording)
- [Words for macros](#words-for-macros)
- [A page with tabs that updates live](#a-page-with-tabs-that-updates-live)
- [Using the target picker](#using-the-target-picker)
- [Asking before doing something](#asking-before-doing-something)
- [Settings with no page code](#settings-with-no-page-code)

## ESP on everything in a folder

Marks every chest in `workspace.Chests` on the ESP, including ones added later, with a switch to hide them.

```lua
return {
	PluginName = "Chest ESP",
	PageCommand = "chestesp",
	Settings = {
		{ Key = "on", Name = "Show chests", Type = "toggle", Default = true },
		{ Key = "color", Name = "Colour", Type = "color", Default = "ffcc00" },
	},
	Load = function(NI)
		local marks = {} -- model -> handle
		-- change this to wherever your game keeps its shit
		local folder = workspace:FindFirstChild("Chests")
		local function add(m)
			-- already marked, or switched off
			if marks[m] or not NI.settings.on then return end
			marks[m] = NI.espobject(m, { name = "Chest", color = NI.settings.color, range = 800 })
		end
		local function drop(m)
			if marks[m] then
				marks[m].remove()
				marks[m] = nil
			end
		end
		local function all()
			-- start over so the old ones get the new colour too
			for m in pairs(marks) do drop(m) end
			for _, m in ipairs(folder and folder:GetChildren() or {}) do add(m) end
		end
		if folder then
			-- chests that show up later
			NI.connect(folder.ChildAdded, add)
			NI.connect(folder.ChildRemoved, drop)
		end
		NI.onSetting("on", all)
		NI.onSetting("color", all)
		all()
	end,
}
```

`chestesp on false` hides them by command; with no `Page`, `chestesp` alone opens a page made from the two settings.

## A switch with a key (Hold or Toggle)

The key setting gets a Hold / Toggle button beside it through `ModeKey`, and `NI.input.switch` makes one yes or no of the two.

```lua
local on, normal = false, 70
local function set(v)
	-- nothing changed, dont bother
	if v == on then return end
	on = v
	local cam = workspace.CurrentCamera
	-- save the games fov first, some of them mess with it
	if on then normal = cam.FieldOfView end
	NI.tween(cam, { FieldOfView = on and NI.settings.fov or normal }, 0.15)
end

return {
	PluginName = "Zoom",
	Settings = {
		{ Key = "key", Name = "Key", Type = "key", Default = "V", ModeKey = "keymode" },
		{ Key = "keymode", Type = "text", Default = "Hold", Hidden = true },
		{ Key = "fov", Name = "Zoomed FOV", Type = "number", Min = 10, Max = 70, Default = 25 },
	},
	Load = function(NI)
		-- reads keymode on its own so hold and toggle both work
		NI.input.switch("key", { changed = set })
	end,
	Unload = function()
		-- removed while zoomed: put the camera back
		if on then workspace.CurrentCamera.FieldOfView = normal end
	end,
}
```

When you don't need Hold and Toggle, `NI.input.down("V", fn, { label = "Zoom" })` is simpler, and shows on Automation > Keys.

## Coins: marked, counted and collected

Marks every part called Coin, now and as they appear, and `coinrun` walks to the nearest ones in turn. `NI.each.part` takes a mark away when its coin goes.

```lua
local route

return {
	PluginName = "Coins",
	PageCommand = "coinset",
	Settings = {
		{ Key = "name", Name = "Called", Type = "text", Default = "Coin", PerGame = true },
		{ Key = "most", Name = "Coins a run", Type = "number", Min = 1, Max = 50, Default = 10 },
	},
	Commands = {
		coinrun = { Description = "Walks to the nearest coins", Function = function()
			-- nearest first
			local coins = NI.find(NI.settings.name, { within = 500, most = NI.settings.most })
			if #coins == 0 then return "No coins near you" end
			-- running it twice just restarts it, no double routes
			if route then route.remove() end
			local why
			route, why = NI.path.route(coins, {
				-- little tick for every coin because why not
				each = function() NI.sound("tick") end,
				done = function(ok, reason) NI.notify(ok and "Got them all" or "Stopped: " .. tostring(reason)) end,
			})
			return route and "Off to " .. #coins .. " coins" or why
		end },
		uncoinrun = { Description = "Stops", Function = function()
			if route then route.remove() end
		end },
	},
	Load = function(NI)
		local marks
		local function mark()
			if marks then marks.remove() end
			-- does the coins that are there and every new one after
			marks = NI.each.part(NI.settings.name, function(coin)
				return NI.draw("highlight", { on = coin, color = "ffcc00", range = 300 })
			end)
		end
		-- new name = different parts, so mark again
		NI.onSetting("name", mark)
		mark()
	end,
}
```

## A window with a table

The players and how far they are, in a window that `L` opens. A click on a heading sorts by it, a right-click on a row copies the name.

```lua
return {
	PluginName = "Who is near",
	Load = function(NI)
		local list
		local w = NI.window{ title = "Who is near", size = Vector2.new(240, 260), key = "L", open = false, build = function(ui)
			list = ui:table({ "Name", { "Studs", width = 60, right = true } }, {}, {
				-- 2 is the studs column, closest guy on top
				sort = 2, search = true, empty = "Nobody else is here",
				menu = { { "Copy the name", function(row) NI.clipboard(row[1]) end } },
			})
		end }
		NI.loop(0.5, function()
			-- no point doing math while nobodys looking
			if not w.open() then return end
			local me, rows = NI.root(), {}
			for _, t in ipairs(NI.targets{ players = true, teammates = true }) do
				local body = NI.body(t.model)
				if me and body and body.root then
					table.insert(rows, { t.player.Name, math.floor((body.root.Position - me.Position).Magnitude) })
				end
			end
			list:set(rows)
		end)
	end,
}
```

## A HUD overlay

A small panel with your speed and height. `hudedit` can drag it with the rest of the HUD, and it comes back where you left it.

```lua
return {
	PluginName = "Speedometer",
	Load = function(NI)
		local frame, ui = NI.overlay{ title = "Speed", size = Vector2.new(150, 64) }
		local speed = ui:stat("Speed", "-")
		local height = ui:stat("Height", "-")
		NI.loop(0.1, function()
			-- panels gone, false kills the loop
			if not ui.alive() then return false end
			local root = NI.root()
			speed:set(root and string.format("%.1f", root.AssemblyLinearVelocity.Magnitude) or "-")
			height:set(root and string.format("%.0f", root.Position.Y) or "-")
		end)
		-- the same number in the watermark
		NI.watermark("speed", function()
			local root = NI.root()
			return root and string.format("%.0f sp", root.AssemblyLinearVelocity.Magnitude) or nil
		end)
	end,
}
```

## A library other plugins use

`Exports` is what other plugins get from `NI.require`. `Requires` makes sure the library loads first and is new enough.

`mathlib.nil`:

```lua
return {
	PluginName = "MathLib",
	Version = "1.2",
	Exports = {
		-- everything in here is what other plugins can use
		lerp = function(a, b, t) return a + (b - a) * t end,
		round = function(n, step) step = step or 1 return math.floor(n / step + 0.5) * step end,
	},
}
```

`smooth.nil`:

```lua
return {
	PluginName = "Smooth",
	-- loads mathlib first, too old and this one wont load
	Requires = { "mathlib@1.2" },
	Load = function(NI)
		local lib = NI.require("mathlib", "1.2")
		NI.log("half way:", lib.lerp(0, 10, 0.5))
	end,
}
```

## A safe hook

`NI.hook` changes what the game sends, gets or reads, through Nil's own hidden hooks: no second hook for the game to find, Nil's own calls never reach it, a mistake stays in your plugin's log, and it comes off on unload. Here a remote called `Ragdoll` is stopped, both ways, while a setting is on.

```lua
return {
	PluginName = "No ragdoll",
	Settings = { { Key = "on", Name = "Block ragdoll", Type = "toggle", Default = true } },
	Load = function(NI)
		local function block()
			return "block"
		end
		local function lost(why) -- another script threw it out, or panic
			NI.notify("Off: " .. why, "No ragdoll", { kind = "warning" })
		end
		-- what the game's scripts would send, and what the server sends them. In only while the setting is on
		local out, why = NI.hook("send", "Ragdoll", block, { when = "on", lost = lost })
		-- some games ragdoll you from the server too, rude
		NI.hook("receive", "Ragdoll", block, { when = "on" })
		if not out then
			NI.notify("Couldn't hook: " .. tostring(why), "No ragdoll", { kind = "error" })
		end
	end,
}
```

What a handler gives back: nothing (as it was), `"block"`, `"change", ...` (other arguments), `true, ...` (your answer instead), or `"after", fn` (`fn` gets the game's results and gives others). To find out what a game sends first, `NI.hookrecord("send", 20)` writes the next 20 into the plugin's log. [All of it](plugins.md#hooks).

## A value of the game's, changed for a while

Guns without recoil in a game that keeps its guns in tables. What was there comes back when the switch goes off or the plugin does.

```lua
return {
	PluginName = "Steady guns",
	Settings = { { Key = "on", Name = "No recoil", Type = "toggle", Default = false, OnPanic = false } },
	Load = function(NI)
		local changed = {}
		local function apply(on)
			-- put the old stuff back first
			for _, h in ipairs(changed) do
				h.remove()
			end
			table.clear(changed)
			if on then
				-- every table in memory with both of these names in it (this can wait a moment)
				for _, gun in ipairs(NI.search({ "Recoil", "FireRate" })) do
					table.insert(changed, NI.change(gun, "Recoil", 0))
				end
				NI.log(#changed .. " guns")
			end
		end
		NI.onSetting("on", apply)
		-- own thread because the search can take a sec
		NI.spawn(apply, NI.settings.on)
	end,
}
```

## Doors that open by themselves

Uses the prompt of whatever is called `Door` once you are near it, and not again until you have been away.

```lua
return {
	PluginName = "Auto doors",
	Settings = { { Key = "range", Name = "How near", Type = "number", Min = 4, Max = 30, Default = 10 } },
	Load = function(NI)
		NI.each.part("Door", function(door)
			-- return the region so it dies with the door
			return NI.region({ at = door, radius = NI.settings.range }, { who = "me", enter = function()
				local ok, why = NI.use(door)
				if not ok then
					-- goes in the plugins log. dont print, the game can read the console
					NI.log("no luck with " .. door:GetFullName() .. ": " .. why)
				end
			end })
		end)
	end,
}
```

## Someone comes near

A warning when a player who isn't your friend comes within reach, with an arrow to them while they are off the screen.

```lua
return {
	PluginName = "Lookout",
	Settings = { { Key = "range", Name = "Studs", Type = "number", Min = 10, Max = 500, Default = 80 } },
	Load = function(NI)
		local arrows = {}
		local function away(player)
			-- friends dont get an arrow
			if arrows[player] then
				arrows[player].remove()
				arrows[player] = nil
			end
		end
		-- a function here so it follows you, even after you die
		NI.region({ at = NI.root, radius = NI.settings.range }, {
			who = "others", every = 0.25,
			enter = function(player)
				if not NI.friend(player) then
					NI.alert(player.DisplayName .. " is near")
					arrows[player] = NI.draw("pointer", { at = player, text = player.DisplayName, color = "ff5555" })
				end
			end,
			leave = away,
		})
	end,
}
```

## A wheel of emotes

Hold the key, move the mouse towards one, let go.

```lua
return {
	PluginName = "Emote wheel",
	Settings = { { Key = "key", Name = "Key", Type = "key", Default = "B" } },
	Load = function(NI)
		local items = {}
		for _, name in ipairs({ "wave", "point", "dance", "laugh", "cheer" }) do
			table.insert(items, { name, function()
				-- same as typing it in chat
				NI.chat.send("/e " .. name)
			end })
		end
		local wheel
		local function make(key)
			if wheel then
				wheel.remove()
			end
			-- no key picked = nothing opens it
			wheel = NI.radial({ key = key ~= "None" and key or nil, title = "Emotes", items = items })
		end
		NI.onSetting("key", make)
		make(NI.settings.key)
	end,
}
```

## A camera flight for a recording

`flight` flies the camera round where you stand, looking at you; `flight` again ends it.

```lua
local flight

return {
	PluginName = "Flight",
	Commands = {
		flight = {
			Description = "Flies the camera round you",
			Function = function()
				-- run it again to get off the ride
				if flight and flight.alive() then
					flight.remove()
					return nil
				end
				local at = NI.me.at()
				if not at then
					return "You have no character"
				end
				local places = {}
				-- 9 points in a circle, last one closes it
				for i = 0, 8 do
					local a = i / 8 * math.pi * 2
					table.insert(places, at + Vector3.new(math.cos(a) * 25, 12, math.sin(a) * 25))
				end
				flight = NI.camera.path(places, { time = 10, look = NI.root() })
				return nil
			end,
		},
	},
}
```

## Words for macros

Adds two things [macros](macros.md) can use while the plugin is on: `ore left` is how many are still there, `mine` walks to the nearest one and holds E.

```lua
return {
	PluginName = "Ore words",
	Load = function(NI)
		-- keep the 5 or this waits forever in a game with no ores
		local folder = workspace:WaitForChild("Ores", 5)
		local function nearest()
			local root, best, far = NI.root(), nil, math.huge
			-- dead or no folder = loops over nothing
			for _, ore in ipairs(root and folder and folder:GetChildren() or {}) do
				local d = (ore:GetPivot().Position - root.Position).Magnitude
				if d < far then best, far = ore, d end
			end
			return best
		end
		-- a word macros can read
		NI.macro.reading("ore left", function()
			return folder and #folder:GetChildren() or 0
		end, "ores that are still there")
		-- a step macros can run
		NI.macro.step("mine", function()
			local ore = nearest()
			if not ore then return end
			local there
			local walk = NI.walk(ore, { within = 5, done = function(ok) there = ok end })
			while walk and there == nil do task.wait(0.1) end -- a step may wait
			if there then NI.run("notify mining") end
		end, "walks to the nearest ore")
	end,
}
```

Then a macro can be this short:

```
on tap G
# the two words the plugin added
while ore left > 0:
  mine
  hold E 2
```

## A page with tabs that updates live

Each tab is built the first time it opens. A loop started from a page checks `ui.alive()` and stops once the page is closed.

```lua
return {
	PluginName = "Status",
	Settings = { { Key = "rate", Name = "Updates a second", Type = "number", Min = 1, Max = 20, Default = 5 } },
	Page = function(ui, NI)
		ui:tabs({
			-- only gets built once you open the tab
			{ "Live", function(ui)
				local hp = ui:stat("Health", "-")
				local bar = ui:progress("Speed", 0, "0")
				local players = ui:stat("Players", "-")
				NI.loop(1 / NI.settings.rate, function()
					if not ui.alive() then return false end
					local hum, root = NI.hum(), NI.root()
					hp:set(hum and math.floor(hum.Health) .. " / " .. math.floor(hum.MaxHealth) or "-")
					local v = root and root.AssemblyLinearVelocity.Magnitude or 0
					bar:set(math.clamp(v / 100, 0, 1), string.format("%.0f", v))
					players:set(#NI.players("all"))
				end)
			end },
			{ "Settings", function(ui)
				-- every setting in one line, lazy but it works
				ui:settings()
			end },
		})
	end,
}
```

## Using the target picker

`NI.target.new` gives a picker that works like Combat's: FOV, wall check, multipoints, friends. This one draws a ring on whoever it picks; `NI.target.current()` would instead read the target Combat already picked.

```lua
return {
	PluginName = "Target ring",
	Settings = {
		{ Key = "fov", Name = "FOV", Type = "number", Min = 20, Max = 600, Step = 10, Default = 150 },
		{ Key = "walls", Name = "Wall check", Type = "toggle", Default = true },
	},
	Load = function(NI)
		-- your own picker, doesnt touch combats
		local picker = NI.target.new{ fov = NI.settings.fov, part = "Head", wallCheck = NI.settings.walls }
		-- the picker doesnt read your settings on its own, so tell it
		NI.onSetting("fov", function(v) picker.cfg.fov = v end)
		NI.onSetting("walls", function(v) picker.cfg.wallCheck = v end)
		-- a place can be a function: the ring is where it says, and not drawn when it says nothing
		NI.draw("circle", { radius = 8, thickness = 2, at = function()
			local t = picker.get()
			return t and t.point
		end })
	end,
}
```

## Asking before doing something

`NI.confirm` and `NI.prompt` wait for an answer. Commands run in their own thread, so they can ask; from `Load`, wrap the question in `NI.spawn`.

```lua
return {
	PluginName = "Notes lite",
	Commands = {
		wipenotes = { Function = function()
			-- waits for them to answer, fine in a command
			if not NI.confirm("Wipe notes", "Delete every note?") then return "Kept them" end
			NI.data.set("notes", {})
			return "Wiped"
		end },
		note = { Function = function(args)
			-- use what they typed, or ask
			local text = #args > 0 and table.concat(args, " ") or NI.prompt("New note", "What should it say?")
			if not text or text == "" then return "No note" end
			local notes = NI.data.get("notes", {})
			table.insert(notes, text)
			NI.data.set("notes", notes)
			-- undo button for when they regret it
			NI.notify("Saved", "Notes", { kind = "success", buttons = { { "Undo", function()
				table.remove(notes)
				NI.data.set("notes", notes)
			end } } })
		end },
	},
}
```

## Settings with no page code

Leave `Page` out and the Settings make the page by themselves: Section entries become headers, a Description becomes a tooltip, and `VisibleWhen` hides rows that don't apply. Only the settings are shown here; the plugin's `Load` would read them with `NI.settings.cps` and so on.

```lua
return {
	PluginName = "Auto clicker",
	PageCommand = "autoclick",
	Settings = {
		-- just a header
		{ Section = "Clicking", Description = "Clicks for you while the key is held" },
		{ Key = "cps", Name = "Clicks a second", Type = "number", Min = 1, Max = 30, Default = 10 },
		{ Key = "mode", Name = "Mode", Type = "choice", Options = { "Steady", "Random" }, Default = "Steady" },
		-- only shows up when the mode is random
		{ Key = "spread", Name = "Random spread", Type = "number", Min = 0, Max = 50, Default = 20,
			Description = "How far each gap can move, in percent", VisibleWhen = { mode = "Random" } },
		{ Section = "Key" },
		{ Key = "key", Name = "Key", Type = "key", Default = "MouseButton1" },
	},
}
```
