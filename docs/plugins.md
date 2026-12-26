# Plugin API

Everything a plugin can use and what it does. It's long, so use the contents. A plugin is a Luau file ending in `.nil` that returns a table. Nil Instance loads it, adds its commands, settings and page, and cleans up after it when it's removed.

The quickest start: run `newplugin my tools`. It writes `workspace/plugins/mytools.nil` with every field, every page row and the whole API in comments. For something shorter to begin from, say what it is for: `newplugin my tools as hook` (or `small`, `esp`, `screen`, `farm`, `chat`). Then `plugindev on` makes the plugin reload by itself each time you save the file. For whole examples, see the [cookbook](cookbook.md).

**In VS Code:** run `plugintypes`, install the extension [Luau Language Server](https://marketplace.visualstudio.com/items?itemName=JohnnyMorganz.luau-lsp) and open the `workspace/plugins` folder. It then lists every `NI` call and page row as you type, says what each one does, and strikes through old ones. Write your table as `local plugin: NilPlugin = { ... }` and `return plugin` at the end, like the starter does, and it knows what goes in there too. Nil keeps the file up to date.

## Contents

- [The file](#the-file)
- [A plugin in a folder](#a-plugin-in-a-folder)
- [The plugin table](#the-plugin-table)
- [Settings](#settings)
- [Commands](#commands)
- [Events](#events)
- [The NI table](#the-ni-table)
- [Handles](#handles)
- [Pages and overlays: the kit](#pages-and-overlays-the-kit)
- [When a plugin keeps failing](#when-a-plugin-keeps-failing)
- [The safety check](#the-safety-check)
- [Permissions and safe mode](#permissions-and-safe-mode)
- [The console](#the-console)
- [Old ways](#old-ways)
- [Plugin commands](#plugin-commands)

## The file

- Put it in `workspace/plugins/` (or the `workspace` folder itself). Older `.iy` plugins still load, except ones that changed Infinite Yield's own window: that window is gone.
- Its **id** is the file name in lower case with only letters, digits and `_` kept: `My Tools.nil` → `mytools`. The id names its data folder and the long form of its commands.
- It runs with full access, like any script you execute, and shares the script's globals.
- Inside the file, `NI` is the plugin's helper table. `Load` and `Page` also get it as an argument.

A small one:

```lua
return {
	PluginName = "Hello",
	PluginDescription = "Says hello",
	Version = "1.0",
	Author = "you",
	Commands = {
		-- this name is what you type
		hello = {
			ListName = "hello [name]",
			Description = "Says hello",
			Function = function(args, speaker)
				-- whatever you return pops up as a notification
				return "Hello " .. (args[1] or "you")
			end,
		},
	},
}
```

A command's return value shows as a notification.

## A plugin in a folder

A bigger plugin can be a folder: `workspace/plugins/mytools/init.nil`, with the rest of its code and its files beside it. It is added by the folder's name, `addplugin mytools`.

```lua
-- init.nil
local draw = NI.include("parts/draw") -- plugins/mytools/parts/draw.nil (or .luau, .lua)
return { PluginName = "My tools", Load = function() draw.start() end }
```

`NI.include` runs a file once and gives what it returns, the same to everyone who asks. The file sees `NI` and the same globals. Pictures and sounds in the folder are there for [`NI.asset`](#drawing-and-sound) and `NI.sound`.

[The safety check](#the-safety-check) reads every code file in the folder, and a change to any of them asks again.

## The plugin table

Every field is optional, but the file must return a table.

| Field | Type | What it does |
|---|---|---|
| `PluginName` | string | The name shown everywhere. Defaults to the id |
| `PluginDescription` | string | One line on what it does |
| `Version` | string | Like `"1.2"`. Shown on the Plugins page; `Requires` compares it |
| `Author` | string | Shown on the Plugins page |
| `Requires` | `{ string }` | Plugins to load first: `"other"`, or `"lib@1.2"` for 1.2 or newer. If one is missing, this plugin doesn't load |
| `Exports` | table | What `NI.require("<id>")` gives other plugins |
| `Games` | `{ number }` | Place IDs. The plugin loads only in these places |
| `Safe` | boolean | `true` lets it run in [safe mode](#permissions-and-safe-mode). Only for a plugin that does nothing the game could notice |
| `UpdateURL` | string | An `https://` link to the newest file. `pluginupdates` checks it; you review every update before it replaces the file |
| `PerGame` | boolean | `true` keeps every setting apart for each game |
| `PageCommand` | string | A command like `espset`: alone it opens the page, `<cmd> list` shows the settings, `<cmd> <key> <value>` changes one, `<cmd> <key> reset` puts it back |
| `Settings` | list | See [Settings](#settings) |
| `Commands` | table | See [Commands](#commands) |
| `Events` | table | See [Events](#events) |
| `Page` | `function(ui, NI)` | Builds the plugin's page in the menu, listed under Plugins in the sidebar. Leave it out and its Settings make the page |
| `Load` | `function(NI)` | Runs after the commands and events are added. An error here unloads the plugin |
| `Unload` | `function()` | Runs when the plugin is removed or reloaded |

Everything made with `NI.*` is cleaned up on unload, so `Unload` is often empty. So is what your code makes without it: connections, threads, render steps, Instances and Drawings. `print` and `warn` go to your plugin's log, because the game can read the console. `NI` itself is read-only; you can add names of your own to it.

## Settings

A list of settings, each a table. They save by themselves, and a plugin with Settings but no `Page` gets a page made from them.

```lua
Settings = {
	{ Section = "Aim", Description = "Who it picks and how" },
	{ Key = "on",    Name = "Enabled", Type = "toggle", Default = true },
	{ Key = "fov",   Name = "FOV", Type = "number", Min = 10, Max = 600, Step = 5, Default = 120, Description = "Pixels from the mouse" },
	{ Key = "mode",  Name = "Mode", Type = "choice", Options = { "Closest", "Lowest health" }, Default = "Closest" },
	{ Key = "parts", Name = "Parts", Type = "multi", Options = { "Head", "Torso", "Legs" }, Default = { "Head" } },
	{ Key = "who",   Name = "Only", Type = "player", Default = "None", VisibleWhen = { mode = "Closest" } },
	{ Section = "Keys" },
	{ Key = "key",   Name = "Key", Type = "key", Default = "E", ModeKey = "keymode" },
	{ Key = "keymode", Type = "text", Default = "Hold", Hidden = true },
	{ Key = "glow",  Name = "Glow", Type = "color", Auto = "white", Default = "accent" },
},
```

| Type | Also called | Value |
|---|---|---|
| `toggle` | `boolean`, `bool` | `true` or `false` |
| `number` | `slider` | A number. With `Min` and `Max` it's a slider (`Step` rounds it) and typed values are clamped |
| `text` | (any other type) | A string. `Placeholder` is the grey text shown while it's empty |
| `choice` | `dropdown` | One of `Options` |
| `multi` | `multiselect`, `multichoice` | A list of some of `Options`. Typed as `a, b` or `none` |
| `player` | | A player's Name, or `"None"`. Typed in part, it takes the first player it starts |
| `key` | `keybind` | What the user picked: a key (`"F"`), a mouse button (`"MouseButton1"` to `"MouseButton5"`), `"WheelUp"`, `"WheelDown"`, one of these with Ctrl, Shift or Alt (`"Ctrl+F"`), or `"None"`. Give the setting's Key to `NI.input.down`, `held` or `switch`: they read all of these |
| `color` | `colour` | A hex string like `"96ff3c"`. With `Auto` set, it can also be `"auto"` or `"accent"`, like the ESP colours. `Auto` is the text shown for auto |

Other fields on a setting:

| Field | What it does |
|---|---|
| `Description` | A tooltip on its row |
| `Search` | `true` gives a `choice` or `multi` a search box (it has one anyway past 8 options) |
| `VisibleWhen` | Shows the row only while other settings match: `{ mode = "Closest" }`, `{ mode = { "a", "b" } }` (any of them), or `function(settings) return settings.on end` |
| `ModeKey` | On a `key`: the Key of a setting that keeps `"Hold"` or `"Toggle"`; the row gets a button for it |
| `Hidden` | Saved and settable, but left off the page |
| `PerGame` | A value for each game. Its tooltip says so |
| `Check` | `function(value)`: `false` and why keeps the old value and shows why; any other value is used instead of the one given |
| `Was` | What this setting was called in an older version (or a list): the old value moves over |
| `Convert` | `function(old)`: makes a value an older version saved into one that fits. A number or switch that doesn't fit and isn't converted goes back to its Default |
| `NoPreset` | Left out of presets and share codes. For anything private |
| `OnPanic` | What it becomes when the user hits panic, like `false` for a switch that spins you. A switch with `false` shows in the arraylist while it's on |
| `Active` | With `OnPanic = false`: `function()` that gives `false` while something else, like a key, keeps it off. It's not in the arraylist then |

An entry with `Section` and no `Key` is a header on the page, with its `Description` under it.

Read one with `NI.settings.speed`. Set one with `NI.settings.speed = 20`: that saves it, updates any page showing it, and runs `NI.onSetting("speed", fn)` hooks. For a colour, `NI.colour(NI.settings.glow, fallback)` gives a Color3, with `fallback` for auto and the current accent for accent.

A right-click on a setting's row puts it back to its Default. Under the settings is **Presets, codes and reset**: the user can keep all of them under a name, share them as a code (`NILP1:...`) and put everything back. From code:

| Call | What it does |
|---|---|
| `NI.onSetting(key, fn)` | `fn(value)` each time it changes |
| `NI.reset([key])` | One back to its Default, or all of them. Gives how many changed |
| `NI.presets.save(name)`, `.load(name)`, `.delete(name)`, `.list()` | Presets by name |
| `NI.presets.code([name])` | A code of a preset, or of the settings as they are now |
| `NI.presets.import(code)` | Uses a code: `true` and what it did, or `false` and why. Values that don't fit are left out |

## Commands

```lua
Commands = {
	hello = {
		ListName = "hello [name]",       -- how it shows in the command list
		Description = "Says hello",
		Aliases = { "hi" },
		Suggest = { "player", { "loud", "quiet" } }, -- offered as people type it
		Function = function(args, speaker) ... end,
	},
},
```

- `args` are the words typed after the command; `speaker` is you.
- If another command already has the name, the plugin's command becomes `<id>.<name>` (like `mytools.hello`). The long form always works as an alias.
- An alias that's already taken is skipped.
- `Suggest` has one thing for each argument: `"player"`, `"waypoint"`, `"place"`, a list of words (or `{ word, note }`), or a `function(i, args)` that gives a list. It can also be one such function for all of them.
- An error in `Function` goes to the plugin's log (Logs > Plugins) and shows as a failed command.
- `NI.cmd` adds one while the plugin runs, see [Commands and asking](#commands-and-asking).

## Events

Events show up on Automation > Events, so people can run commands when your plugin says something happened.

```lua
Events = {
	OnHello = { { Type = "String", Name = "Name ($1)" } },
},
```

- Names must start with `On`. A name another plugin or Nil itself already uses is skipped (the plugin log says so).
- Fire one with `NI.fire("OnHello", "Bob")`. A plugin can fire only its own events.
- Any plugin can listen with `NI.on("OnHello", fn)`.

## The NI table

### Basics

| Call | What it does |
|---|---|
| `NI.id`, `NI.name`, `NI.file` | The plugin's id, its `PluginName`, and its file path |
| `NI.notify(text[, title][, opts])` | A notification. `opts = { kind, duration, buttons, icon, color }`, see below |
| `NI.run("cmd args")` | Runs a command, as if you typed it |
| `NI.log(...)` | Writes to the plugin's log (Logs > Plugins) |
| `NI.clipboard(text)` | Copies text |
| `NI.keep` | A table that is still there after the plugin reloads (`reloadplugin`, `plugindev`), so you don't lose where you were while you write. It is empty again once the plugin is taken off or Nil starts. For good: `NI.data` |
| `NI.openPage()` | Opens the plugin's page |
| `NI.require("other"[, "1.2"])` | Another plugin's `Exports`, loading it first if needed. Errors if it's missing or older |
| `NI.include("parts/draw")` | Another file of a [plugin in a folder](#a-plugin-in-a-folder) |

Notification options:

- `kind`: `"info"`, `"success"`, `"warning"` or `"error"`. It sets the colour; without it the title decides ("Failed ..." is an error).
- `duration`: seconds on screen. Hovering a toast pauses it; the line along its bottom shows the time left.
- `buttons`: `{ { "Undo", fn }, ... }` adds buttons; a button closes the toast after `fn` runs.
- `icon` (an image id) and `color` (Color3, hex or `"accent"`).

The same toast shown again stacks into one with a count (`x2`, `x3`) unless it has buttons.

### Things that clean up after themselves

Each of these gives back a [handle](#handles).

| Call | What it does |
|---|---|
| `NI.connect(signal, fn)` | `signal:Connect(fn)`, disconnected on unload |
| `NI.instance(class, props, parent)` | `Instance.new` with properties, destroyed on unload. It gets a random name unless `props.Name` is set |
| `NI.give(x)` | Hands anything over for clean-up: a connection, an instance, a thread, a function to call, or a table with `Disconnect`, `Destroy` or `Remove`. Returns `x` |
| `NI.take(x)` | Takes `x` back out of the clean-up without cleaning it up. Returns `x` |
| `NI.watermark(name, getText)` | An item in the watermark. `getText()` returns its text, or `nil` to hide it |
| `NI.tween(inst, props[, seconds][, style][, dir])` | Plays a tween and returns it (0.25 s, Quad, Out to start with). It is done at once while Motion is off in Settings |
| `NI.motion()` | Whether Motion is on in Settings: ask it before you move something in steps of your own |

### Drawing and sound

`NI.draw(kind, opts)` puts something on the screen or in the world, where the game can't see it. It follows the theme unless you give it a colour.

```lua
local mark = NI.draw("text", { text = "Shop", at = workspace.Shop, range = 200 })
mark:set{ color = "ffcc00" }  -- changes that and keeps the rest
mark:show(false)              -- hides it, mark:show() brings it back
mark.remove()
```

| Kind | Its options |
|---|---|
| `"text"` | `at`, `text` (or a function that gives it), `size`, `offset` (`Vector2`), `align` (`"left"`, `"centre"`, `"right"`), `back` (a dark plate behind it) |
| `"line"` | `from`, `to`, `thickness` |
| `"circle"` | `at`, `radius` (pixels, or studs with `studs = true`), `thickness`, `filled` |
| `"box"` | `on` (a player, model or part), or `from` and `to` (`Vector2` corners). `thickness`, `filled`, `three` (a 3D box) |
| `"path"` | `points` (a list), `thickness`, `closed` |
| `"highlight"` | `on` (a player, model or part), with the ESP's looks: `text`, `distance`, `look`, `fill`, `walllook`, `wallfill`, `wallcolor` |
| `"image"` | `at`, `image`, `size` (pixels, or a `Vector2`), `rotation`, `offset` |
| `"arrow"` | `from`, `to`, `thickness`, `head` (pixels) |
| `"ring"` | `at`, `radius` (studs), `height`, `thickness`: a circle that lies flat in the world |
| `"pointer"` | `at`, `text`, `margin` (pixels): an arrow at the edge of the screen towards what isn't on it. `always = true` shows it on the screen too |
| `"tag"` | `on`, `text`, `note`, `bar` (0 to 1), `image`, `height` (studs over it), `distance = true`: a small plate over something. `text`, `note` and `bar` can be functions |

`dash = 8` makes a line, path, ring or arrow a dashed one.

A place is a `Vector3`, a `Vector2` (pixels), a part, model or player (it is followed), or a function that gives one. All kinds take `color` (Color3, hex, or a theme colour like `"accent"`), `transparency`, `z`, `range` (studs), `seconds` (then it goes by itself) and `visible`.

| Call | What it does |
|---|---|
| `NI.tag(thing, opts)` | The same as `NI.draw("tag", ...)`: a plate over a player, a model or a part |
| `NI.alert(text[, { seconds, color }])` | Big text over the game. `hudedit` moves it |
| `NI.sound(id[, { volume, speed, loop }])` | An asset number, one of `tick`, `jump`, `land`, `splash`, `boom`, `ouch`, `oof`, or a file of the plugin's (`"song.mp3"`). Only you hear it. Gives a handle, or `nil` and why |
| `NI.asset("pic.png")` | A file beside a plugin in a folder, or in its data folder, as something an image or a sound can use. Or `nil` and why |

### Keys and the mouse

Keys go by name (`"F"`, `"space"`, `"ctrl"`, `"mouse2"`, `"mouse4"`, `"wheelup"`, `"ctrl+K"`) or Enum. `ctrl`, `shift` and `alt` mean either side's. None of it needs a character. The side buttons (`mouse4`, `mouse5`) work where the executor can read them, and can't be pressed for the user. `down`, `up`, `double`, `held` and `switch` also take the Key of one of your key settings, and follow what the user picks there. A press that picks a key on a page isn't passed on.

| Call | What it does |
|---|---|
| `NI.input.down(key, fn[, { label = "Zoom" }])` | `fn()` when it is pressed. With a label it shows on Automation > Keys and in `keylist`. It still works in games that block keys, and waits only while you type in a visible box |
| `NI.input.up(key, fn)` | When it is let go |
| `NI.input.combo("ctrl+shift+K", fn[, { label }])` | The last one pressed while the others are down. `down` takes combinations too |
| `NI.input.double(key, fn[, within])` | Pressed twice within 0.3 seconds, or `within` |
| `NI.input.held(key)` | Whether it is down now |
| `NI.input.switch(key[, { mode, start, changed }])` | A key's Hold or Toggle as one yes or no: `h.on()`. For a key setting its `ModeKey` says which of the two, and with no key picked it's always on. `start = true` has a Toggle start on, `changed(on)` runs when it changes, `mode = "Toggle"` is for a key you name yourself |
| `NI.input.wheel(fn)` | `fn(1)` for up, `fn(-1)` for down |
| `NI.input.move(fn)`, `NI.input.mouse()` | `fn(by, at)` as the mouse moves; where it is now |

These press for you, as real input. The user is asked once:

| Call | What it does |
|---|---|
| `NI.input.press(key[, seconds])` | Down and up again, and waits for that when it can |
| `NI.input.hold(key)`, `NI.input.release(key)` | Keeps it down until you let go, or the plugin unloads |
| `NI.input.click([x, y][, "right"])` | A click where the mouse is, or there (`"left"`, `"right"`, `"middle"`; a `Vector2` works too) |
| `NI.input.moveTo(x, y)`, `NI.input.scroll(n)` | Moves the mouse; turns the wheel `n` notches, up or (below 0) down |

### Each one there is, and each one that comes

These run `fn` for what is there now and for what comes later. What `fn` gives back (a handle, a connection, an Instance or a function) is undone when that one goes, and for all of them on unload.

| Call | What it does |
|---|---|
| `NI.each.player(fn[, { me = true }])` | `fn(player)`: everyone else, and you too with `me` |
| `NI.each.character(fn[, { me = true }])` | `fn(character, player)`: each body once it has a root part, again after every respawn |
| `NI.each.part(what, fn[, { class = "Model" }])` | `fn(part)`: every part or model called `what`, or that `what(instance)` says yes to |
| `NI.find(what[, { within, class, most }])` | What is there now, the nearest first. `what` can also be a path (`"Map.Doors.Red"`). The world is looked through at most every 2 seconds, once for everyone who asks |

```lua
NI.each.part("Coin", function(coin)
	-- return it so it goes away with the coin
	return NI.draw("highlight", { on = coin, color = "ffcc00" })
end)
```

### The game's remotes, modules and values

| Call | What it does |
|---|---|
| `NI.remotes([name])` | The game's remotes, all or those with that name |
| `NI.remote(which)` | One of them, by name, path or itself: `r.send(...)` fires it (a RemoteFunction gives its answer, and waits), `r.listen(fn)` runs `fn(...)` each time the server fires it, `r.instance`, `r.name`. Or `nil` and why. To change what the game itself sends or gets, see [Hooks](#hooks) |
| `NI.module(which)` | What one of the game's modules gave, and its ModuleScript. Only one the game has loaded. Or `nil` and why |
| `NI.modules()` | Every module that is loaded |
| `NI.search(what[, { most = 50 }])` | Tables in memory: `{ "Ammo", "MaxAmmo" }` has these names in it, `{ Ammo = 30 }` these values, or `fn(table)` says which. It may wait a moment |
| `NI.functions{ name, script, constants, most }` | The game's functions that fit all of it |
| `NI.upvalues(fn)`, `NI.constants(fn)` | What a function keeps: `{ [place] = value }` |
| `NI.upvalue(fn, place, value)`, `NI.constant(fn, place, value)` | Changes one, until the handle goes |
| `NI.change(thing, name, value[, { keep = true }])` | Changes a value in a table or a property, until the handle goes: then it is what it was. `h.set(value)` changes it again. With `keep`, also when the game sets it to something else |
| `NI.watch(thing, name, fn(new, old)[, opts])` | When a property (`"Health"`), an attribute (`"@Ammo"`), a Value object (no name needed) or something in a table changes. `NI.watch(get, fn)` does it for whatever `get()` gives. Options: `every` (seconds, 0.1), `now = true` (runs once at the start too). `h.value()` is what it is |

Two plugins can change the same thing: the last one counts, and it goes back to what it was once both are gone.

```lua
-- if it has both of these its probably a gun
local guns = NI.search({ "Ammo", "FireRate" })
for _, gun in ipairs(guns) do NI.change(gun, "Recoil", 0) end
```

### Using things

| Call | What it does |
|---|---|
| `NI.use(what)` | Sets off its prompt or clicks its click detector. A name: the nearest one called that. `true`, or `nil` and why |
| `NI.touch(part[, seconds])` | As if you walked into it, and left again |
| `NI.tools.list()`, `.held()`, `.has(name)` | What you carry (the one in your hand first), what you hold, whether you have it |
| `NI.tools.equip(name)`, `.unequip()`, `.use([name])` | Takes one out, puts it away, uses it once (and takes it out first when it has to) |
| `NI.region(where, opts)` | Knows who is in a place. `where` is a part or model (its box, turned and moved with it), `{ from, to }` (two corners), `{ at, size }` or `{ at, radius }`, where `at` can be something that moves or a function that gives a place. Options: `enter(who)`, `leave(who)`, `who` (`"me"`, `"players"`, `"others"`, or a function that gives a list of places), `every` (seconds, 0.1). `h.inside()` gives who is in it, `h.has(who)` whether one is |

```lua
-- "others" is everyone but you, "players" is you too
NI.region({ at = workspace.Bank, radius = 40 }, { who = "others", enter = function(player)
	NI.alert(player.DisplayName .. " is at the bank")
end })
```

### Your character, the camera and the chat

| Call | What it does |
|---|---|
| `NI.me.at()`, `.alive()`, `.health()` | Where you are, whether you live, your health and the most it can be |
| `NI.me.teleport(place[, { time, done }])` | A `Vector3` is exactly there, a `CFrame` turns you too, on a part is on top of it, at a player is behind them. `time` glides there in that many seconds and gives a handle that stops it |
| `NI.me.face(place[, { once = true }])` | Keeps facing it (a place, something that moves, or a function that gives one) until the handle goes |
| `NI.me.pose("sit")` | `"sit"`, `"lie"` or `"freeze"` until the handle goes; `"stand"` ends them |
| `NI.camera.get()` | Its CFrame now |
| `NI.camera.look(place[, { time, hold }])` | Turns it there (0.3 seconds; 0 is at once). `hold` keeps it there until the handle goes |
| `NI.camera.fov(degrees[, seconds])` | Until the handle goes |
| `NI.camera.shake([power, seconds])` | Shakes it. Which way you look stays yours |
| `NI.camera.path(places, opts)` | Flies it through places (a `CFrame` turns it too). Options: `time`, `look` (a place it looks at all the way), `loop`, `ease`, `done`. Your own camera is back when it ends or the handle goes |
| `NI.spectate(who)` | The camera on a player, an NPC's model or a name. `nil` ends it |
| `NI.chat.send(text)` | Says it |
| `NI.chat.on(fn(player, text))` | What everyone says |
| `NI.chat.command("!go", fn(player, args, text)[, { who }])` | When someone says it. `who`: `"me"` (to start with), `"friends"`, `"whitelist"`, `"all"` or `fn(player)` |

### Between plugins

`NI.shared.set(name, value)` puts a value where every plugin can read it with `NI.shared.get(name)`, `NI.shared.on(name, fn(new, old))` or `NI.shared.list()`. The first plugin to set a name has it: only that one can change it, and it goes when the plugin does. For functions, use `Exports` and `NI.require`.

### Timing and events

| Call | What it does |
|---|---|
| `NI.step(fn(dt)[, "heartbeat"])` | `fn` every frame, before the frame draws (or after physics with `"heartbeat"`). All plugins share one connection, and a paused plugin's steps are skipped |
| `NI.loop(seconds, fn)` | Runs `fn` every `seconds`. Return `false` from `fn` to stop |
| `NI.spawn(fn, ...)` | `task.spawn`, cancelled on unload |
| `NI.delay(seconds, fn, ...)` | `task.delay`, cancelled on unload |
| `NI.waitFor(what, ...[, seconds])` | Waits, then gives it: `NI.waitFor(fn)` until `fn()` gives something, `NI.waitFor(workspace, "Map.Door")` until that is in it, `NI.waitFor(signal)` until it fires (and gives what it gave). `nil` and `"timeout"` after 10 seconds, or as many as you say |
| `NI.throttle(fn, seconds)` | The function, but at most once in that long. The last call in between still runs when the time is up |
| `NI.debounce(fn, seconds)` | The function, once nobody has called it for that long |
| `NI.spread(list, fn(item, i)[, { ms = 2, done }])` | Goes through a long list without a stutter: as many as fit in that many milliseconds of each frame. `false` from `fn` ends it. `h.at()` is how far it is |
| `NI.queue{ every, most }` | Work done one after the other, with `every` seconds between: `q.add(fn, ...)` (`false` when `most` wait), `q.clear()`, `q.pause(on)`, `q.size()` |
| `NI.on(event, fn)` | `fn(...)` each time an event fires: Nil's own (`OnSpawn`, `OnDied`, `OnDamage`, `OnKilled`, `OnJoin`, `OnLeave`, `OnChatted`, `OnTeamChange`, `OnToolEquip`, `OnRespawn`, `OnExecute`), any plugin's `Events`, and `ThemeChanged`, `PageOpened` (the page), `MenuOpened`, `MenuClosed`, `Kill` (Nil is closing). About other players: see below |
| `NI.fire(event, ...)` | Fires one of the plugin's own `Events` |

What happens to players (looked at 10 times a second, and only while a plugin listens). You are one of them:

| Event | What `fn` gets |
|---|---|
| `HealthChanged` | `player, now, was, most` |
| `PlayerDied` | `player, by` (`by` is nil when it isn't known) |
| `PlayerKilled` | `by, player`. A kill is known from the tag most games leave on who died, or a kill counter on the leaderboard. Without either there is none |
| `ToolChanged` | `player, tool, was` (nil for empty hands) |
| `TeamChanged` | `player, team, was` |
| `PlayerSeen`, `PlayerLost` | `player`: they came into your sight, or left it |

**What it takes:** opened on the Plugins page, a plugin shows how many milliseconds of each second it takes and what most of that is; from 1 ms on it is on its row too. One that takes a tenth of your time for 5 seconds says so in its log. Hook handlers aren't counted.

### You and other players

| Call | What it does |
|---|---|
| `NI.player` | `Players.LocalPlayer` |
| `NI.char()`, `NI.root()`, `NI.hum()` | Your character, its root part, its Humanoid (or `nil`) |
| `NI.players(arg[, speaker])` | Players from text the way commands read it (`"others"`, `"all"`, a name) → `{ Player }` |
| `NI.targets{ players = true, npcs = false, teammates = true }` | The living, found the way the ESP finds them → `{ { model, player, kind } }` |
| `NI.body(model)` | `{ root, head, parts, humanoid, health, maxHealth }` for a body, custom rigs included |
| `NI.teammate(player[, other])` | Whether they're on your team, by the `teamcheck` setting |
| `NI.team(player)` | Their Roblox team, or the game's own team tag, or `nil` |
| `NI.friend(player)` | Whether they are your Roblox friend |
| `NI.friends.list()` | Your Roblox friends in this server: `{ { id, name, player }, ... }` |
| `NI.marks.get(player)` | `"target"`, `"whitelist"` or nil. Pickers from `NI.target.new` never pick anyone on the whitelist and take your targets first |
| `NI.marks.set(player, kind)` | Makes them a `"target"` (until you leave the server) or puts them on the `"whitelist"` (kept); nil takes them off. It is one or the other |
| `NI.marks.list(kind)` | `{ { id, name, player }, ... }`; `player` is nil while they aren't here |
| `NI.marks.color(player[, value])` | Their own ESP colour as a Color3, or nil. `value` sets it: a Color3, a hex, `"accent"`, or `"auto"` for none |
| `NI.marks.changed(fn)` | `fn(player)` after any of these change |

### Walking and macros

| Call | What it does |
|---|---|
| `NI.walk(target[, opts])` | Walks there the way `walkto` does, round walls and over gaps. `target` is a `Vector3`, a part, a model or a player. Options: `within` (studs, 3 to start with), `follow` (keeps up with it; a player who dies is waited for), `flat` (its height doesn't matter: it goes to whichever floor is there), `face` (what to look at on the way: a `Vector3`, a part, a model or a player), `avoid` (who or what to keep away from: a player, a model, a part, a place, a list of them, or a function that gives a list) and `room` (how many studs from them, 14 to start with), `done(ok, why)`. A target that moves is cut off: it goes where the target will be. Gives a handle with `stop()`, `walking()` and `state()`, or `nil` and why. A new walk ends the one before |
| `NI.path.plan(to[, from])` | The way there without walking it: `{ { pos, kind } }` (`kind` is `walk`, `jump`, `squeeze` and so on), its length in studs, and whether it gets all the way. Or `nil` and why. It may wait |
| `NI.path.route(places[, opts])` | Walks to one place after the other. Options: `loop`, `within`, `flat`, `each(i)` at each one, `done(ok, why)`. `h.at()` is the one it is on its way to |
| `NI.macro.run(name, ...)` | Runs one of the user's [macros](macros.md); the rest are its `$1`, `$2`. `true`, or `nil` and why |
| `NI.macro.stop([name])`, `.running([name])`, `.list()` | Stops one or all, whether one runs, their names |
| `NI.macro.reading(name, fn[, about])` | A word macros can read. `fn()` gives a number, text, `true`/`false`, a `Vector3` or an Instance |
| `NI.macro.step(name, fn[, about])` | A step macros can use. `fn(...)` gets what follows its name, and may wait |
| `NI.macro.event(name[, about])` | Something macros can start on: `on event boss spawned`. Gives the function that fires it: `fire(text, who, amount)`, all three optional |

```lua
-- "ammo" goes anywhere a macro reads a value, "reload" is its own line
NI.macro.reading("ammo", function() return gun.Ammo.Value end, "what's left in your gun")
NI.macro.step("reload", function() gun.Reload:FireServer() end, "reloads it")
```

Then a macro can say `if ammo < 5:` and `reload`. The words are listed on the Macros tab with your `about`, and go when the plugin unloads.

### Targets and the screen

`NI.target` is the target picker the Combat plugin uses, so every plugin picks targets the same way.

```lua
local picker = NI.target.new{ fov = 150, part = "Head", wallCheck = true }
NI.step(function()
	local t = picker.get() -- { part, model, player, point } or nil, worked out once a frame
	if t then ... end
end)
```

| Call | What it does |
|---|---|
| `NI.target.new(opts)` | A picker ([handle](#handles); it goes on unload). Options: `players`, `npcs`, `teamCheck`, `skipFriends`, `part` (`"Head"`, `"Torso"`, `"Root"`, `"Nearest"`, `"Random"`), `wallCheck`, `wallFrom` (`"Head"`, `"Camera"`, `"Gun"`), `multipoint`, `pointScale` (0.1 to 1), `priority` (`"Crosshair"`, `"Distance"`), `sticky`, `fov` (pixels), `fovFrom` (`"Mouse"`, `"Centre"`) |
| `picker.get()` | The target now, or `nil` |
| `picker.cfg` | Its options, to change later |
| `picker.share(true)` | Makes its target the one `NI.target.current()` gives every plugin |
| `picker.clear()`, `picker.reroll()` | Drops the current target; picks new random parts |
| `NI.target.current()` | The target the sharing picker (Combat's, if it runs) has this frame |
| `NI.target.barrel([char])` | Where the held tool's barrel is, or `nil` |
| `NI.visibility(who[, opts])` | How much of a player, a model or a part can be seen past walls: 0 to 1, then `{ [part] = 0 to 1 }`. Rays go to several points across each part, so someone leaning out of cover counts for exactly what shows. Options: `from` (a `Vector3`, the camera to start with), `points` (1, 5 or 9 a part; 5 to start with), `ignore` (an Instance or a list) |
| `NI.visible(who[, opts])` | Whether any of it can be seen |
| `NI.clearpath(from, to[, ignore])` | Whether nothing solid is between two points. Glass and things you can walk through don't count |
| `NI.screen.toScreen(pos)` | `Vector2`, on screen, depth |
| `NI.screen.onScreen(pos)` | Whether a point is on screen |
| `NI.screen.mouse()`, `.size()`, `.centre()` | The mouse, the screen size, its middle (`Vector2`) |
| `NI.screen.ray(from, to[, ignore])` | A raycast from one point to another; `ignore` is an Instance or a list (your character to start with). The RaycastResult or `nil` |

### Commands and asking

| Call | What it does |
|---|---|
| `NI.cmd(name, fn or def)` | Adds a command now. `def = { fn = function(args, speaker) end, aliases = {}, description = "", usage = "name [x]" }`. A second `NI.cmd` with the same name replaces the first. Gives a handle |
| `NI.uncmd(name)` | Takes it away again |
| `NI.playerAction(label, fn(player)[, opts])` | One more button on every player's card on the Players page. `text = function(player)` gives its text, `offline = true` keeps it for someone who left |
| `NI.confirm(title, text)` | A box with Yes and No. Waits, then gives `true` or `false` |
| `NI.prompt(title, text[, default])` | A box to type in. Waits, then gives the text, or `nil` if cancelled |

`confirm` and `prompt` wait for an answer, so call them from a command, `NI.spawn` or a button, not straight from `Load`.

### Safety

| Call | What it does |
|---|---|
| `NI.hooks(list[, opts])` | Handlers on Nil's hidden hooks, all under one handle: see [Hooks](#hooks). Gives the handle, or `nil` and why |
| `NI.hook(kind, key, fn[, opts])` | One of them on its own |
| `NI.safe(fn)` | `fn` as a C closure where the executor allows it, so the game sees nothing of yours on the stack |
| `NI.hide(inst)` | Gives it and everything in it random names and no attributes; a ScreenGui moves into the hidden container. Returns `inst` |

Every function in `NI` is a C closure already where the executor allows it.

### Hooks

`NI.hook` changes what the game's scripts get, send and receive, through hooks Nil already keeps, so your plugin has none of its own. `NI.hooks` takes several as one list, under one handle:

```lua
NI.hook("namecall", "FireServer", function(self, what)
	-- return nothing and it goes through like normal
	if what == "Ragdoll" then return "block" end
end, { on = "RemoteEvent" })

-- all under one handle, aim.remove() kills every one of them
local aim = NI.hooks({
	{ "index", "Hit", function(self, key)
		if self == mouse then return true, target.CFrame end
	end },
	{ "method", workspace, "Raycast", function(self, origin, direction) return "change", origin, direction * 2 end, from = "GunScript" },
}, { when = "aim", lost = function(why) NI.notify(why) end })
```

**What to hook**

| Kind | What it hooks |
|---|---|
| `"index", "Hit", fn` | Reading a property: `fn(self, key)` |
| `"newindex", "WalkSpeed", fn` | Setting one: `fn(self, key, value)` |
| `"method", workspace, "Raycast", fn` | One method however it is called: with a colon, with a dot or from a saved copy |
| `"namecall", "FireServer", fn` | Only `part:FireServer()`, written with a colon |
| `"send", fn` or `"send", remote, fn` | What the game sends the server, on every remote or one (the remote or its name): `fn(remote, ...)` |
| `"receive", remote, fn` | What the server sends the game: `fn(remote, ...)`. With a name, it waits for the remote |
| `"signal", part.Touched, fn` | What the game's own listeners of any event get: `fn(...)` |
| `"module", "Guns", "fire", fn` | A function in one of the game's modules (`"deep.er"` for one in a table of it). It waits until the game has loaded it |
| `"call", "Instance.new", fn` | One of Roblox's functions, by its name. Those Luau builds in (`math.floor`, `type`, ...) are often called without it |
| `"function", target, fn` | A function you already have |

**What the handler returns**

| It returns | What happens |
|---|---|
| nothing | The call goes through as it is |
| `true, results...` | That is the answer; the real call isn't made |
| `"block"` | The call isn't made, and gives nothing |
| `"change", args...` | The real call is made with these (without `self`; for `newindex` the value) |
| `"after", function(results...) end` | The real call is made first. That function can return `true, results...` to change what it gave |
| `"watch", function(results...) end` | As if you returned nothing: other hooks are still asked, and that function is told what the game got |

When two plugins hook the same thing, the first to return one of these settles it.

**Which calls** (looked at before your handler runs, so calls you don't care about cost next to nothing)

| Option | What it does |
|---|---|
| `on` | The object: that one or anything in it, a class, a name, `function(object)`, or a list of those |
| `from`, `notfrom` | The script that calls: its name, the script itself, or a folder it is in |
| `args` | What the call is given, by place: `{ "Shoot", nil, { 1, 2 } }` is `"Shoot"` first, anything second, 1 or 2 third |

**When it is in**

| Option | What it does |
|---|---|
| `when = "setting"` | Only while that setting is on (or all of a list) |
| `key = "setting"` | Only while a key setting allows it; its Hold / Toggle counts, and no key means always. `key = "F"` works too |
| `check = fn` | Only while `fn()` returns true. Asked 5 times a second |
| `held` | `true` starts it out; `h.hold(false)` puts it in, `h.hold(true)` takes it out again |
| `lost(why)` | Runs when Nil had to take it off: another script threw it out, it kept failing, the executor can't, or panic |
| `skip` (in `NI.hooks` that is the default, `roblox = true` switches it off) | Gives Roblox's own camera and controls the real answer |

In a list, filters, `when`, `key` and `check` go beside an entry, and `opts` has the ones for all of them. `h.state()` of a list gives `{ asked, answered, why }`. If the game never asks, it doesn't use what you hooked. `NI.hook` and `NI.hooks` give `nil` and why when nothing went in.

`NI.hookrecord("Raycast", 20)` writes the next 20 calls to your plugin's log (Logs > Plugins), then stops: on what, with what, and from which script. `"send"` records what the game sends; `{ kind = "index" }` is for a property. It takes the filters above and `done = function(list) end`.

How they behave:

- They are in only while something isn't held. A call nobody asked about leaves after one lookup.
- A handler runs in a thread of its own. A mistake in it goes to your plugin's log, never to the game's script or console, and the real call goes through. It can't wait: a handler that does is passed over.
- Nil's own calls never reach a handler, and neither do calls your handler makes itself.
- Another script's hook on top is fine as long as it still calls the one below.
- Everything is put back when the plugin goes. A plugin that calls `hookfunction` itself gets a line in its log about it: that hook stays in.

Nothing makes a hook impossible to find. A game that looks hard enough can still notice one, or what your answers change.

### ESP and World

| Call | What it does |
|---|---|
| `NI.espflag(name, fn)` | A flag beside each ESP box. `fn(player, model)` returns text and optionally a colour (Color3, hex or `"accent"`), or `nil` for none |
| `NI.esppart(name, { get, side, kind, colour })` | One more thing around every ESP box, with its own place on the ESP page's preview. `get(player, model)` gives text and optionally a colour, or `nil`. `side`: `"top"`, `"bottom"`, `"left"`, `"right"`. With `kind = "bar"` it gives 0 to 1 |
| `NI.espstyle(who, opts)` | How the ESP shows one player or NPC: `hide = true`, `parts = { "name", "box" }`, `colour`, `look`, `fill`, `walllook`, `wallfill`, `wallcolour`. `h.set(opts)` changes it |
| `NI.espobject(inst, opts)` | Puts a part or model on the ESP. `opts = { name, color, chams = false, distance = false, range = studs }` |
| `NI.shader(name, values)` | Adds a look to the World page's shaders. See below |
| `NI.world()` | What the World page has on: `{ world, fullbright, shaders, preset, sky, skypreset, potato, crosshair, weather, map }`; `weather` is its kind or false |

`NI.shader` takes any of these keys:

- **Colour and effects:** `brightness`, `contrast`, `saturation`, `tint` (hex), `bloom`, `bloomsize`, `bloomthreshold`, `blur`, `sunrays`, `sunspread`, `dof`, `focus`, `focusradius`.
- **Every frame:** `autoexposure`, `autofocus` (true/false), `motionblur`, `sunglare`.
- **The light:** `shadowsoft`, `reflections`, `skylight`, `haze`, `glare`, `air`, `water`.
- **On screen:** `vignette`, `lensflare`, `grain`.

```lua
-- shows up with the other shaders on the World page
NI.shader("sunset", { contrast = 0.15, tint = "ffd8b0", bloom = 0.4, autoexposure = 0.5, vignette = 0.3 })
```

### Theme

| Call | What it does |
|---|---|
| `NI.theme.background`, `.bars`, `.buttons`, `.text`, `.textOnButtons`, `.accent` | The current theme colours (Color3) |
| `NI.font` | The menu's font (a Font) |
| `NI.accent(obj[, prop])` | `obj` takes the accent now and every time the theme changes. `prop` defaults to TextColor3 for text, Color for a UIStroke, ImageColor3 for images, else BackgroundColor3. `NI.accent()` alone returns the accent |
| `NI.paint(obj, role)` | `obj` follows a theme colour: `background`, `bars`, `buttons` (backgrounds), `text` or `textOnButtons` (text) |
| `NI.colour(value, fallback)` | `"auto"` → fallback, `"accent"` → the accent, a hex → its Color3. Also `NI.color` |

Everything you draw should use these, so it follows the theme like the rest of Nil. `NI.on("ThemeChanged", fn)` hears when it changes.

### Saving and files

| Call | What it does |
|---|---|
| `NI.data.get(key, default)`, `NI.data.set(key, value)`, `NI.data.all()` | Values kept between sessions, in the plugin's `data.json` |
| `NI.gamedata` | The same three, kept per game (`games/<place id>.json`) |
| `NI.files.read(path)`, `.write(path, text)`, `.append(path, text)` | Text files in `workspace/nilinstance/data/<id>/` |
| `NI.files.exists(path)`, `.delete(path)`, `.list([path])` | The same folder |
| `NI.files.json(path[, value])` | With a value, writes it as JSON. Without one, reads and decodes it (or `nil`) |
| `NI.files.path(path)`, `NI.files.base` | The full path, and the folder itself |
| `NI.json.encode(v)`, `NI.json.decode(s)` | JSON |

Paths with `..`, a leading `/` or a `:` are refused, so `NI.files` stays inside the plugin's folder. Folders are made as needed. Saves are written together a moment later, not on every call.

### The web

| Call | What it does |
|---|---|
| `NI.http.get(url)` | The body, or `nil` and why |
| `NI.http.request{ Url, Method, Headers, Body }` | The executor's request function. The Url must be a plain `http(s)` link; headers are sent as text; cookies are dropped |
| `NI.http.json(url[, value[, headers]])` | Reads JSON. With a value it sends that as JSON and reads what comes back. Or `nil` and why |
| `NI.http.image(url)` | A PNG or JPG from the web, as something an Image can use. It is kept in the plugin's data folder, so it is asked for once. Or `nil` and why |
| `NI.http.socket(url, opts)` | Stays connected to a `ws://` or `wss://` address. Options: `message(text)`, `closed()`, `json = true` (tables both ways). `h.send(text)`, `h.open()`. Or `nil` and why |

All of these wait. Using them puts the plugin on the [safety check](#the-safety-check) list.

### HUD items, a wheel and the menu's search

| Call | What it does |
|---|---|
| `NI.hud(title, opts)` | Text on the screen that `hudedit` moves; it stays where it was put. Options: `text` (or a function that gives it, `nil` hides it), `at` (`"top left"`, `"top"`, `"right"`, ...), `offset`, `back`, `size` (13), `every` (seconds, 0.1), `rich` (the text has `<b>` and `<font>` in it), `show`. With `build = function(ui)` and `width` it has rows like a page's. `h.set(text)`, `h.show(on)`, `h.ui` |
| `NI.radial{ key, items, title, radius }` | A wheel of choices: hold the key, move the mouse towards one, let go. Letting go in the middle does nothing. `items` is `{ { "Wave", fn, image = "..." }, ... }` or a function that gives them. `h.open()`, `h.shut(pick)`, `h.choice()` |
| `NI.results(fn(text))` | Adds to what the menu's search shows: gives `{ { "Go to the shop", fn, note = "..." }, ... }`, up to 4. `text` is what was typed, in small letters |

```lua
NI.hud("Speed", { at = "top left", text = function()
	-- no character = shows nothing
	local root = NI.root()
	return root and string.format("%.0f studs/s", root.AssemblyLinearVelocity.Magnitude)
end })
```

### Overlays

`NI.overlay(opts)` puts a panel on the screen, in the same hidden container as the rest of Nil, removed on unload. `hudedit` lets you drag it with the rest of the HUD; where you put it is kept by its title.

```lua
local frame, ui, screen = NI.overlay{ title = "Speed", size = Vector2.new(180, 100) }
local line = ui:label("0")
NI.loop(0.1, function()
	-- its closed, stop the loop
	if not ui.alive() then return false end
	local root = NI.root()
	line:set(root and string.format("%.1f", root.AssemblyLinearVelocity.Magnitude) or "-")
end)
```

| Option | What it does |
|---|---|
| `title` | A title bar with an accent line. Leave it out for none |
| `size` | `Vector2` or `UDim2` (200×120 to start with) |
| `position` | `UDim2` |
| `drag` | Dragged by its title, or anywhere without one. `false` keeps it still |
| `blank` | `true` gives only the ScreenGui, to draw your own in |

It returns the frame, a kit for its rows (below) and the ScreenGui. With `blank`, only the ScreenGui.

### Windows

`NI.window(opts)` is a window you can drag, make bigger and close. It opens over the menu, and comes back where it was put.

```lua
-- K opens and closes it
local w = NI.window{ title = "Farm", size = Vector2.new(260, 220), key = "K", build = function(ui)
	ui:toggle("Running", false, function(on) end)
end }
```

| Option | What it does |
|---|---|
| `title`, `size` | Its title (also how its place is kept) and first size |
| `build` | `function(ui)`: fills it, with the kit below |
| `key` | A key that opens and closes it, listed on Automation > Keys |
| `mouse` | `true` frees the mouse while it's open |
| `open` | `false` starts it closed |
| `changed` | `function(open)` |

`w:show(on)`, `w:toggle()`, `w.open()`, `w:title(text)`, and `w.ui` to add rows later (`w.ui:clear()` empties it).

## Handles

Everything you add gives back one kind of handle:

```lua
-- dt = time since the last frame
local h = NI.step(function(dt) ... end)
h.alive()   -- true until it's taken away
h.remove()  -- takes it away now (h(), h:Disconnect() and h:Destroy() do the same)
```

Taking one away twice does nothing, and whatever is still there goes when the plugin unloads. `NI.connect` and `NI.instance` give the connection or instance itself, which you end the usual way.

## Pages and overlays: the kit

`Page = function(ui, NI)`, `NI.window` and `NI.overlay` give you `ui`, which adds rows top to bottom. Every row gives a handle, changed with a colon: `local l = ui:label("hi")`, then `l:set("bye")`.

Every row's handle has these, on top of its own:

| Method | What it does |
|---|---|
| `:visible(on)` | Shows or hides the row |
| `:enabled(on)` | Dims it and stops clicks and typing while `false` |
| `:tooltip(text)` | A tooltip after a moment's hover. `text` can be a function that gives it. `nil` removes it |
| `:menu(list)` | A list by the mouse for the right button: `{ { "Copy", fn }, ... }`, or a function that gives one |
| `:destroy()` | Takes the row away |
| `.row`, `.rows` | Its frame, and every frame it made |

| Row | Its own handle |
|---|---|
| `ui:header(text)` | |
| `ui:label(text)` | `set(text)` |
| `ui:note(text)` | Small, dim text: what the rows above do. `set(text)` |
| `ui:button(label, fn)` | `set(label)` |
| `ui:buttons({ { label, fn }, ... })` | Buttons side by side |
| `ui:confirm(label, fn[, again])` | A button that wants a second click within 3 seconds (it says `again` meanwhile), for what can't be undone |
| `ui:toggle(label, value, fn(on))` | A checkbox. `set(on)`, `get()` |
| `ui:textbox(label, value, fn(text)[, placeholder])` | `set(text)`, `get()` |
| `ui:entry(placeholder, label, fn(text))` | A box with a button beside it. `fn` runs on Enter or a click, then the box empties (unless `fn` gives `false`) |
| `ui:slider(label, min, max, value, fn(n)[, step])` | Drag it, or right-click to type a number. `set(n)`, `get()` |
| `ui:range(label, min, max, low, high, fn(low, high)[, step])` | One slider with two handles. `set(low, high)`, `get()` |
| `ui:dropdown(label, options, value, fn(v)[, opts])` | Its list opens over the page. `set(v)`, `get()`, `options(list)`, `open(on)`. See below |
| `ui:choice(...)` | The same as `ui:dropdown` |
| `ui:player(label, value, fn(name)[, opts])` | The players in the server; `fn` gets a Name or `"None"` (`opts.none = false` leaves None out) |
| `ui:key(label, value, fn(name)[, mode, modeFn(mode)])` | Click, then press a key or mouse button. Esc, Backspace or Delete clears it to `"None"`. With `mode` (`"Hold"` or `"Toggle"`) a button beside it switches between them. `set`, `get`, `mode()`, `setMode(m)` |
| `ui:color(label, hex, fn(hex))` | A hex box; its swatch opens a colour picker over the page. `set`, `get` |
| `ui:list(items, fn(item, i))` | `set(items)` |
| `ui:order(items, fn(list))` | A list to drag into another order. `set(items)`, `get()` |
| `ui:tree(items[, opts])` | Things with things in them, folded away until clicked: `{ "Guns", note = "3", items = { ... } }`, where `items` can be a function that is asked when it opens, and `open = true` starts it open. Options: `click(item)`, `right(item)`, `lines` (how many show at once), `empty`. `set(items)`, `refresh()` |
| `ui:grid(items[, opts])` | Squares side by side: `{ "Sword", image = "...", note = "x3", tip = "...", on = true }`. Options: `size` (pixels), `click(item)`, `right(item)`. `set(items)` |
| `ui:item{ text, note, click, right, buttons = { { label, fn }, ... }, accent, dim, key, tag, on }` | One thing in a list, with a dim note and small buttons at its right end. `right` runs on a right-click, `key` draws a key cap before it, `tag` a small word at its right end, `on` lights it up as the chosen one. `set(text, note)` |

Dropdown options: `{ multi = true }` makes the value a list (`fn` gets a copy), `search = true` adds a search box (on by itself past 8 options), `max` is how many rows show at once (8), `format = fn(option)` gives an option's text, and `refresh = fn()` gives the options again each time it opens.

These match the ESP page's controls:

| Row | Its own handle |
|---|---|
| `ui:switches({ { label, on, fn(on) }, ... })` | Checkboxes, two to a row |
| `ui:cycle(label, options, value, fn(v))` | `set(v)`, `get()`. Left and right click step through |
| `ui:numbers({ { label, n, fn(n) }, ... })` | Number boxes side by side |
| `ui:values({ { label, value, fn(text) }, ... })` | The same for values that can also be a word (`fn` gets the text) |
| `ui:colour(label, value, fn(v)[, autoText])` | Auto / Accent / Custom, like the ESP colours; the swatch opens the picker. Read it with `NI.colour` |

The plugin's own Settings (on its page only):

| Row | What it does |
|---|---|
| `ui:setting(key)` | The row for one setting, the kind its `Type` says. It stays in step both ways: a command or another page changing it shows here |
| `ui:settings()` | Every setting in order, with Sections, Descriptions as tooltips, `VisibleWhen` and `Hidden` |
| `ui:presets()` | Presets, codes and reset. On a page made from the Settings it is there by itself |

For bigger pages:

| Row | Its own handle |
|---|---|
| `ui:box(title, side, function(ui) ... end)` | A titled group. `"left"` and `"right"` stand beside each other (under each other where it's narrow), `"wide"` takes the whole width. Gives its `ui`, to add rows later |
| `ui:table(columns, rows[, opts])` | Rows of cells under headings, hundreds if need be. See below |
| `ui:tabs({ { name, function(ui) ... end }, ... }[, fn(name)])` | Tabs with a marker that glides to the open one. Each tab's rows are built the first time it opens. More tabs than fit scroll, with arrows at the ends. `select(name)`, `get()` |
| `ui:section(title, function(ui) ... end[, open])` | Rows under a header that folds them away. `open(on)`, `isOpen()` |
| `ui:separator()`, `ui:space([height])` | A line, or a gap |
| `ui:custom(height, fn(frame))` | A row of your own: `fn` gets its frame |
| `ui:textarea(label, text, fn(text)[, lines])` | Several lines of text. `set(text)`, `get()` |
| `ui:code(text, fn(text)[, opts])` | The same for code: line numbers, and a new line starts as far in as the last. `opts = { lines, read = true (can't be typed in), placeholder, typing = fn(text), paint, suggest }`: `paint(text)` gives `{ { from, to, kind } }` to colour (`step`, `join`, `command`, `text`, `number`, `note`), `suggest(text, at)` gives `{ { text, about, from } }`, and Tab takes the first. `set`, `get`, `mark(line)` (a mistake; `nil` for none), `at(line)` (the one that runs), `insert(text)` |
| `ui:progress(label, value[, right])` | A bar from 0 to 1, with `right` (or a percentage) beside it. `set(value[, right])`, `get()`, `label(text)` (the name) |
| `ui:image(image[, height])` | An image. `set(image)` |
| `ui:stat(label, value)` | A label with a value on the right. `set(value)` |
| `ui:part(build)` | A part of the page with rows of its own, that can be drawn again alone: `part:clear()`, then its rows |
| `ui:clear()` | Takes every row away, to build the page again |

A table sorts when a heading is clicked (numbers as numbers) and has a search box from 12 rows on:

```lua
local t = ui:table({ "Name", { "Studs", width = 60, right = true } }, { { "bob", 12 }, { "kai", 40 } }, {
	sort = 2,                                    -- by the second column; -2 the other way round
	click = function(row) NI.notify(row[1]) end,
	menu = { { "Copy the name", function(row) NI.clipboard(row[1]) end } },
	lines = 8, search = true, empty = "Nobody",
})
t:set(rows)  t:get()  t:sort(1)  t:refresh() -- after you changed a row
```

`ui.alive()` is `false` once the page, window or overlay is closed. A page that updates from a loop should check it and stop.

Errors inside a row's function are caught and logged, so one bad callback doesn't break the page.

## When a plugin keeps failing

An error in the log comes with the line of code it is in, what called that, and a hint for the usual mistakes:

```text
step: mytools.nil:6: attempt to index nil with 'ammo'
   line 6: local a = t.gun.ammo
   called from line 10
   maybe: what comes before .ammo is nil there: it isn't there (yet). Check it first, or wait for it with NI.waitFor
```

A file that can't be read (a missing `end`) shows its line the same way, on the plugin's page too. With `plugindev on` it loads by itself once you have saved it right.

Errors in a plugin's connections, steps, loops, keys, setting hooks, watermark text, ESP flags and hook handlers are caught and logged. A plugin with 5 of them in 10 seconds is paused: its connections, steps, loops and hooks stop running (the game's calls go through untouched), you get a toast, and the Plugins page marks it with a Resume button. If a plugin fails while Nil loads, only that plugin is skipped. `killnil` unloads every plugin, so `Unload` runs then too.

## The safety check

When a plugin is new or its file has changed, Nil reads its code before it runs. If the code can do any of these, the Plugins page asks you first:

- download from the web
- run code from text (loadstring)
- send data to a Discord webhook
- queue code to run after a teleport
- write or delete files
- hook game functions (`NI.hooks` does this without a hook of its own)
- fire other scripts' connections
- ask you to buy things
- teleport you to other places
- kick you
- set your clipboard
- be hard to read: more than 300 escaped bytes, or a line longer than 4000 characters

You see the list and choose to load it or not. Nothing found means it loads straight away. An approved plugin isn't asked about again until its file changes. With `plugindev on`, your own edits reload without asking.

The check reads comments too. `NI.files` can only touch the plugin's own folder and `NI.clipboard` only copies, so neither is on the list: use them instead of `writefile` and `setclipboard` when that's all you need. `NI.http` counts as the web, like `request` and `HttpGet`.

## Permissions and safe mode

**Permissions.** The first time a plugin uses one of these through `NI`, the user is asked: Allow (until Nil closes), Always or No. Nil reads which ones your code mentions, so the question comes when it loads.

| Permission | Calls |
|---|---|
| Use the web | `NI.http`, `.json`, `.image` and `.socket` too |
| Keep files | `NI.files` (`NI.data` and settings don't need it) |
| Move your character | `NI.walk`, `NI.path.route` |
| Press keys and click for you | `NI.input.press`, `.hold`, `.click`, `.moveTo`, `.scroll` |
| Set your clipboard | `NI.clipboard` |
| Read the other players | `NI.players`, `NI.targets`, `NI.target`, `NI.each.player`, `NI.each.character` |

Nothing else is asked about: the game's values, remotes, your character, the camera and the chat work without a question. The plugin's row on the Plugins page says which of those its code uses.

After a No the call does nothing: it gives `nil` and why (`NI.players` and `NI.targets` give an empty list). Check for that instead of assuming it worked.

**Safe mode.** While the user has it on, only plugins with `Safe = true` run; the rest wait until it's off. The mark is your promise that the game can't notice the plugin: no hooks, no moving or changing characters, no input except through `NI.input`, no camera or Lighting changes, nothing put in the game, no `print`. Drawing, sounds, finding and walking with `NI` are fine. Nil reads the code for those too, and a marked plugin that has one stays off with the reason on its row.

## The console

Under the log on **Logs > Plugins** is a box that runs a line inside the plugin you pick: `NI.settings.speed`, `#NI.players("all")`, `NI.draw("text", { text = "hi", at = NI.root() })`. `NI` is that plugin's, `plugin` is the table it returned, and what the line gives shows in the log. It's off in safe mode.

## Old ways

These still work. The plugin's log says once what to use instead.

| Old | Now |
|---|---|
| `NI.bind(Enum.KeyCode.X, fn, label)` | `NI.input.down("X", fn, { label = "Zoom" })` |
| `NI.drawing(class, props)` | `NI.draw(kind, opts)` |
| `NI.espObject`, `NI.espFlag`, `NI.isFriend` | `NI.espobject`, `NI.espflag`, `NI.friend` |

## Plugin commands

| Command | What it does |
|---|---|
| `addplugin / plugin [name]` | Adds a plugin from `workspace` or `workspace/plugins` |
| `removeplugin / deleteplugin [name]` | Removes a plugin. Its settings are kept unless you click **Wipe its settings** in the message |
| `reloadplugin [name]` | Loads it again |
| `addallplugins / loadallplugins` | Adds every plugin file you haven't added yet |
| `newplugin [name]` | Writes a starter plugin to `workspace/plugins` with the whole API in it |
| `newplugin [name] as [kind]` | A short one instead: `small`, `hook`, `esp`, `screen`, `farm` or `chat` |
| `plugintypes` | Makes VS Code know `NI`: writes `nil.d.luau` and `.vscode/settings.json` to `workspace/plugins` |
| `plugindev [on/off]` | Plugins reload by themselves when you save their file |
| `pluginupdates / checkplugins` | Looks for new versions of plugins that have an `UpdateURL` |
| `plugincmds` | Opens the Commands page on plugins' commands |

Stuck? Ask me in the [Discord](https://discord.gg/nilx).
