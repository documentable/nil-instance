-- What VS Code (with the Luau Language Server extension) knows about Nil Instance plugins: NI, the page
-- kit, and the table a plugin returns. The plugintypes command puts this file beside your plugins and
-- sets VS Code up. For a page, write the kit's type: Page = function(ui: NilUi, NI: Nil)
-- The guide is docs/plugins.md.

--- What everything you add gives back. It goes by itself when the plugin unloads
export type NilHandle = {
	--- Takes it away now
	remove: () -> (),
	--- True until it is taken away
	alive: () -> boolean,
	Disconnect: (self: any) -> (),
	Destroy: (self: any) -> (),
}
--- A place: a point in the world, or something with one that is followed
export type NilPlace = Vector3 | CFrame | Instance
--- A colour: a Color3, a hex like "ff8800", or a name from the theme ("accent", "text")
export type NilColour = Color3 | string
--- One target from NI.target or NI.targets
export type NilTarget = { model: Model, player: Player?, part: BasePart, point: Vector3, kind: string }
export type NilPicker = NilHandle & {
	--- The target now, or nil. Worked out once a frame
	get: () -> NilTarget?,
	--- Its options, to change later
	cfg: { [string]: any },
	--- Makes its target the one NI.target.current() gives every plugin
	share: (on: boolean) -> (),
	clear: () -> (),
	reroll: () -> (),
}
export type NilHookKind = "namecall" | "index" | "newindex" | "method" | "function" | "call" | "module" | "send" | "receive" | "signal"
export type NilHook = NilHandle & {
	--- hold(true): out while there is nothing to change; hold(false): in again
	hold: (out: boolean) -> (),
}
export type NilHookOptions = {
	--- The object: that one or what is in it, a class, a name, function(object), or a list of those
	on: any,
	--- The script that calls: its name, itself, or what it is in
	from: any,
	notfrom: any,
	--- What the call is given, by place
	args: { any }?,
	--- In only while this setting (or all of a list) is on
	when: (string | { string })?,
	--- In only while this key setting (or key) allows it
	key: string?,
	--- In only while it returns true
	check: (() -> boolean)?,
	held: boolean?,
	lost: ((why: string) -> ())?,
	skip: boolean?,
	roblox: boolean?,
}
export type NilBody = { root: BasePart?, head: BasePart?, parts: { BasePart }, humanoid: Humanoid?, health: number, maxHealth: number }

-- ===== the page kit =====
--- What every row of a page gives, on top of its own set and get
export type NilRow = {
	--- Shows or hides the row
	visible: (self: any, on: boolean?) -> NilRow,
	--- Dims it and stops clicks and typing while false
	enabled: (self: any, on: boolean?) -> NilRow,
	--- A tooltip: text, or a function that gives it. nil removes it
	tooltip: (self: any, text: (string | () -> string)?) -> NilRow,
	--- A list by the mouse for the right button: { { "Copy", fn }, ... }, or a function that gives one
	menu: (self: any, list: any) -> NilRow,
	destroy: (self: any) -> (),
	row: GuiObject,
	rows: { GuiObject },
}
export type NilText = NilRow & { set: (self: any, text: any) -> () }
export type NilToggle = NilRow & { set: (self: any, on: boolean) -> (), get: (self: any) -> boolean }
export type NilNumber = NilRow & { set: (self: any, n: number) -> (), get: (self: any) -> number }
export type NilBox = NilRow & { set: (self: any, text: string) -> (), get: (self: any) -> string }
export type NilPick = NilRow & { set: (self: any, value: any) -> (), get: (self: any) -> any, options: (self: any, list: { any }) -> (), open: (self: any, on: boolean?) -> () }
export type NilKeyRow = NilRow & { set: (self: any, key: string) -> (), get: (self: any) -> string, mode: (self: any) -> string, setMode: (self: any, mode: string) -> () }
export type NilCode = NilBox & {
	--- Puts text in at the cursor
	insert: (self: any, text: string) -> (),
	--- Marks a line as wrong, nil for none
	mark: (self: any, line: number?) -> (),
	--- Lights up the line that is running, nil for none
	at: (self: any, line: number?) -> (),
}
export type NilTable = NilRow & {
	set: (self: any, rows: { { any } }) -> (),
	--- The rows that show now, in their order
	get: (self: any) -> { { any } },
	--- 2 sorts by the second column, -2 the other way round
	sort: (self: any, column: number) -> (),
	--- Draws it again after you changed a row
	refresh: (self: any) -> (),
}
export type NilItem = { text: string, note: string?, click: (() -> ())?, right: (() -> ())?, buttons: { { any } }?, accent: boolean?, dim: boolean?, key: string?, tag: string?, on: boolean? }

--- Rows for a page, a window, an overlay or a box, added top to bottom
export type NilUi = {
	--- False once the page or window is closed. A page that updates from a loop stops then
	alive: () -> boolean,
	header: (self: NilUi, text: string) -> NilText,
	label: (self: NilUi, text: any) -> NilText,
	--- Small, dim text: what the rows above do
	note: (self: NilUi, text: string) -> NilText,
	button: (self: NilUi, label: string, fn: () -> ()) -> NilText,
	--- Buttons side by side: { { label, fn }, ... }
	buttons: (self: NilUi, list: { { any } }) -> NilRow,
	--- A button that wants a second click within 3 seconds
	confirm: (self: NilUi, label: string, fn: () -> (), again: string?) -> NilRow,
	toggle: (self: NilUi, label: string, value: boolean, fn: (on: boolean) -> ()) -> NilToggle,
	textbox: (self: NilUi, label: string, value: string, fn: (text: string) -> (), placeholder: string?) -> NilBox,
	--- A box with a button beside it. It empties afterwards unless fn gives false
	entry: (self: NilUi, placeholder: string, label: string, fn: (text: string) -> any) -> NilRow,
	slider: (self: NilUi, label: string, min: number, max: number, value: number, fn: (n: number) -> (), step: number?) -> NilNumber,
	--- One slider with two handles
	range: (self: NilUi, label: string, min: number, max: number, low: number, high: number, fn: (low: number, high: number) -> (), step: number?) -> NilRow & { set: (self: any, low: number, high: number) -> (), get: (self: any) -> (number, number) },
	--- A list to drag into another order
	order: (self: NilUi, items: { any }, fn: (list: { any }) -> ()) -> NilRow & { set: (self: any, items: { any }) -> (), get: (self: any) -> { any } },
	--- Things with things in them: { "Guns", note = "3", items = { ... } or fn, open = true }
	tree: (self: NilUi, items: { any }, opts: { click: ((item: any) -> ())?, right: ((item: any) -> ())?, lines: number?, empty: string? }?) -> NilRow & { set: (self: any, items: { any }) -> (), refresh: (self: any) -> () },
	--- Squares side by side: { "Sword", image = "...", note = "x3", tip = "...", on = true }
	grid: (self: NilUi, items: { any }, opts: { size: number?, click: ((item: any) -> ())?, right: ((item: any) -> ())? }?) -> NilRow & { set: (self: any, items: { any }) -> () },
	--- opts = { multi, search, max, format = fn(option), refresh = fn() }
	dropdown: (self: NilUi, label: string, options: { any }, value: any, fn: (value: any) -> (), opts: { multi: boolean?, search: boolean?, max: number?, format: ((option: any) -> string)?, refresh: (() -> { any })? }?) -> NilPick,
	choice: (self: NilUi, label: string, options: { any }, value: any, fn: (value: any) -> (), opts: { [string]: any }?) -> NilPick,
	player: (self: NilUi, label: string, value: string, fn: (name: string) -> (), opts: { none: boolean? }?) -> NilPick,
	--- Click, then press a key. With mode ("Hold" or "Toggle") a button beside it switches
	key: (self: NilUi, label: string, value: string, fn: (key: string) -> (), mode: string?, modeFn: ((mode: string) -> ())?) -> NilKeyRow,
	color: (self: NilUi, label: string, hex: string, fn: (hex: string) -> ()) -> NilBox,
	--- Auto / Accent / Custom, like the ESP colours. Read it with NI.colour
	colour: (self: NilUi, label: string, value: string, fn: (value: string) -> (), autoText: string?) -> NilPick,
	list: (self: NilUi, items: { any }, fn: (item: any, i: number) -> ()) -> NilRow & { set: (self: any, items: { any }) -> () },
	item: (self: NilUi, opts: NilItem) -> NilRow & { set: (self: any, text: string, note: string?) -> () },
	--- Checkboxes, two to a row: { { label, on, fn(on) }, ... }
	switches: (self: NilUi, list: { { any } }) -> NilRow,
	cycle: (self: NilUi, label: string, options: { any }, value: any, fn: (value: any) -> ()) -> NilPick,
	--- Number boxes side by side: { { label, n, fn(n) }, ... }
	numbers: (self: NilUi, list: { { any } }) -> NilRow,
	--- The same for values that can also be a word
	values: (self: NilUi, list: { { any } }) -> NilRow,
	--- The row for one of the plugin's Settings
	setting: (self: NilUi, key: string) -> NilRow,
	--- Every setting in order
	settings: (self: NilUi) -> (),
	--- The settings kept under names, shared as codes, or all put back
	presets: (self: NilUi) -> NilRow,
	--- { { name, function(ui) end }, ... }
	tabs: (self: NilUi, list: { { any } }, fn: ((name: string) -> ())?) -> NilRow & { select: (self: any, name: string) -> (), get: (self: any) -> string },
	section: (self: NilUi, title: string, build: (ui: NilUi) -> (), open: boolean?) -> NilRow & { open: (self: any, on: boolean?) -> (), isOpen: (self: any) -> boolean },
	--- A titled group. "left" and "right" stand beside each other, "wide" takes the whole width
	box: (self: NilUi, title: string, side: "left" | "right" | "wide", build: (ui: NilUi) -> ()) -> NilUi,
	--- Rows of cells under headings, hundreds if need be. columns = { "Name", { "Studs", width = 60, right = true } }
	table: (self: NilUi, columns: { any }, rows: { { any } }, opts: { lines: number?, search: boolean?, sort: number?, click: ((row: { any }) -> ())?, menu: any, empty: string? }?) -> NilTable,
	--- A part of the page that can be drawn again alone: part:clear(), then its rows
	part: (self: NilUi, build: ((ui: NilUi) -> ())?) -> NilUi,
	clear: (self: NilUi) -> (),
	separator: (self: NilUi) -> NilRow,
	space: (self: NilUi, height: number?) -> NilRow,
	--- A row of your own: fn gets its frame
	custom: (self: NilUi, height: number, fn: (frame: Frame) -> ()) -> NilRow,
	textarea: (self: NilUi, label: string, text: string, fn: (text: string) -> (), lines: number?) -> NilBox,
	--- An editor with line numbers. paint = fn(text) colours it, suggest = fn(text, at) gives what Tab puts in
	code: (self: NilUi, text: string, fn: (text: string) -> (), opts: { lines: number?, read: boolean?, placeholder: string?, typing: ((text: string) -> ())?, paint: ((text: string) -> { { any } })?, suggest: ((text: string, at: number) -> { { [string]: any } })? }?) -> NilCode,
	--- A bar from 0 to 1
	progress: (self: NilUi, label: string, value: number, right: string?) -> NilRow & { set: (self: any, value: number, right: string?) -> (), get: (self: any) -> number, label: (self: any, text: string) -> () },
	image: (self: NilUi, image: string, height: number?) -> NilText,
	--- A label with a value on the right. set it as often as you like
	stat: (self: NilUi, label: string, value: any) -> NilText,
}

-- ===== the table a plugin returns =====
export type NilSetting = {
	--- Its name in NI.settings. Leave it out for a line with only a Section
	Key: string?,
	Name: string?,
	--- toggle, number, text, choice, multi, player, key or color
	Type: string?,
	Default: any,
	Section: string?,
	Description: string?,
	Min: number?,
	Max: number?,
	Step: number?,
	Options: { any }?,
	Placeholder: string?,
	Search: boolean?,
	--- { mode = "a" }, or function(settings): shown only then
	VisibleWhen: any,
	--- On a key: the Key of the setting that keeps "Hold" or "Toggle"
	ModeKey: string?,
	--- On a color: it can be auto or accent too. The text shown for auto
	Auto: string?,
	Hidden: boolean?,
	--- A value for each game
	PerGame: boolean?,
	--- false and why keeps the old value, another value is used instead
	Check: ((value: any) -> (any, string?))?,
	--- What it was called before: its old value moves over
	Was: (string | { string })?,
	--- Makes a value from an older version fit
	Convert: ((old: any) -> any)?,
	--- Left out of presets and share codes
	NoPreset: boolean?,
	--- What a switch becomes on panic. With false, the switch is in the arraylist while it's on
	OnPanic: any,
	--- With OnPanic = false: gives false while something else, like a key, keeps it off
	Active: (() -> boolean)?,
}
export type NilCommand = {
	--- How it shows in the list: "zap [player]"
	ListName: string?,
	Description: string?,
	Aliases: { string }?,
	Function: (args: { string }, speaker: Player) -> any,
	--- One thing for each argument: a list, "player", "waypoint" or "place". Or a function(i, args) that gives a list
	Suggest: any,
}
export type NilPlugin = {
	PluginName: string?,
	PluginDescription: string?,
	Version: string?,
	Author: string?,
	--- Loaded first: "other", or "lib@1.2" for 1.2 or newer
	Requires: { string }?,
	Exports: { [string]: any }?,
	--- Place IDs. It loads only there
	Games: { number }?,
	--- Runs in safe mode: only if the game can't notice what it does
	Safe: boolean?,
	--- Not needed any more: every hook is let through
	Hooks: { string }?,
	UpdateURL: string?,
	PageCommand: string?,
	--- Every setting has a value for each game
	PerGame: boolean?,
	Settings: { NilSetting }?,
	Commands: { [string]: NilCommand }?,
	Events: { [string]: { any } }?,
	Page: ((ui: NilUi, NI: Nil) -> ())?,
	Load: ((NI: Nil) -> ())?,
	Unload: (() -> ())?,
}

-- ===== NI =====
export type NilDrawing = NilHandle & {
	--- Changes what is named and keeps the rest
	set: (self: any, opts: { [string]: any }) -> NilDrawing,
	show: (self: any, on: boolean?) -> NilDrawing,
}
export type NilWindow = NilHandle & {
	ui: NilUi,
	frame: Frame,
	open: () -> boolean,
	show: (self: any, on: boolean?) -> NilWindow,
	toggle: (self: any) -> NilWindow,
	title: (self: any, text: string) -> NilWindow,
}
export type NilRemote = {
	instance: Instance,
	name: string,
	--- Fires it. A RemoteFunction gives its answer, and waits for it
	send: (...any) -> ...any,
	--- fn(...) each time the server fires it
	listen: (fn: (...any) -> ()) -> NilHandle,
}
export type NilHud = NilHandle & { frame: Frame, set: (text: any) -> NilHud, show: (on: boolean?) -> NilHud, ui: NilUi? }
export type NilStep = { pos: Vector3, kind: string }
type Fail = string?

export type Nil = {
	id: string,
	name: string,
	file: string,

	-- basics
	--- A notification. opts = { kind = "info" / "success" / "warning" / "error", duration, buttons = { { "Undo", fn } }, icon, color }
	notify: (text: string, title: any?, opts: { [string]: any }?) -> (),
	--- Runs a command, as if you typed it
	run: (line: string) -> (),
	--- Writes to the plugin's log (Logs > Plugins)
	log: (...any) -> (),
	clipboard: (text: string) -> (boolean?, Fail),
	openPage: () -> (),
	--- Another plugin's Exports, loading it first if needed
	require: (name: string, version: string?) -> any,
	--- For a plugin that is a folder: runs another file of it once, and gives what it returns
	include: (path: string) -> any,
	--- Still there after a reload, empty once the plugin is taken off
	keep: { [any]: any },

	-- drawing, sound
	--- On the screen or in the world, where the game can't see it
	draw: (kind: "text" | "line" | "circle" | "box" | "path" | "highlight" | "image" | "arrow" | "ring" | "pointer" | "tag", opts: { [string]: any }) -> NilDrawing,
	--- A small plate over a player, a model or a part. text, note and bar (0 to 1) may be functions
	tag: (on: any, opts: { text: any, note: any, bar: any, image: string?, colour: NilColour?, distance: boolean?, range: number?, height: number? }) -> NilDrawing,
	--- A number, a name (tick, jump, land, splash, boom, ouch, oof) or a file of the plugin's. Only you hear it
	sound: (id: string | number, opts: { volume: number?, speed: number?, loop: boolean? }?) -> (NilHandle?, Fail),
	--- Big text over the game
	alert: (text: string, opts: { seconds: number?, colour: NilColour? }?) -> (),
	--- A file beside a folder plugin or in its data folder, as something an image or a sound can use
	asset: (path: string) -> (string?, Fail),

	-- keys and the mouse
	input: {
		--- With { label = "Zoom" } it shows on Automation > Keys
		down: (key: string | EnumItem, fn: () -> (), opts: { label: string? }?) -> NilHandle,
		up: (key: string | EnumItem, fn: () -> ()) -> NilHandle,
		--- "ctrl+shift+K": the last one pressed while the others are down
		combo: (keys: string | { any }, fn: () -> (), opts: { label: string? }?) -> NilHandle,
		--- Twice within 0.3 seconds
		double: (key: string | EnumItem, fn: () -> (), within: number?) -> NilHandle,
		held: (key: string | EnumItem) -> boolean,
		--- A key's Hold or Toggle as one yes or no. For a key setting its ModeKey says which; no key picked: on
		switch: (key: string | EnumItem, opts: { mode: ("Hold" | "Toggle")?, start: boolean?, changed: ((on: boolean) -> ())? }?) -> NilHandle & { on: () -> boolean },
		--- 1 for up, -1 for down
		wheel: (fn: (up: number) -> ()) -> NilHandle,
		move: (fn: (by: Vector2, at: Vector2) -> ()) -> NilHandle,
		mouse: () -> Vector2,
		--- Presses a real key for you, for 0.05 seconds or as long as you say
		press: (key: string | EnumItem, seconds: number?) -> (boolean?, Fail),
		--- Holds one down until release, or h.remove()
		hold: (key: string | EnumItem) -> (NilHandle?, Fail),
		release: (key: string | EnumItem) -> boolean,
		--- Where the mouse is, or at x, y. The button is "left", "right" or "middle"
		click: (...any) -> (boolean?, Fail),
		moveTo: (x: number | Vector2, y: number?) -> (boolean?, Fail),
		--- 3 is three notches up, -1 is one down
		scroll: (notches: number) -> (boolean?, Fail),
	},

	-- each one there is, and each one that comes
	each: {
		--- The other players, now and as they join. What fn gives (a function, a handle) undoes it when they leave
		player: (fn: (player: Player) -> any, opts: { me: boolean? }?) -> (NilHandle?, Fail),
		--- Each body, again after every respawn
		character: (fn: (character: Model, player: Player) -> any, opts: { me: boolean? }?) -> (NilHandle?, Fail),
		--- Each part or model with that name, or that your test says yes to
		part: (what: string | ((it: Instance) -> boolean), fn: (it: any) -> any, opts: { class: string? }?) -> NilHandle,
	},
	--- What there is by that name (or that a test says yes to), the nearest first
	find: (what: string | ((it: Instance) -> boolean), opts: { within: number?, class: string?, most: number? }?) -> { any },

	-- walking and macros
	--- Walks there round walls and over gaps
	walk: (to: NilPlace, opts: { within: number?, follow: boolean?, flat: boolean?, face: (Vector3 | Instance)?, avoid: (Player | Vector3 | Instance | { any } | (() -> { any }))?, room: number?, done: ((ok: boolean, why: string?) -> ())? }?) -> (NilHandle & { stop: () -> (), walking: () -> boolean, state: () -> string }, Fail),
	path: {
		--- The way there without walking it: its steps, its length in studs, whether it gets all the way
		plan: (to: NilPlace, from: NilPlace?) -> ({ NilStep }?, number | string, boolean?),
		--- Walks to one place after the other. h.at() is the one it is on its way to
		route: (places: { NilPlace }, opts: { loop: boolean?, within: number?, flat: boolean?, each: ((i: number) -> ())?, done: ((ok: boolean, why: string?) -> ())? }?) -> (NilHandle & { at: () -> number }, Fail),
	},
	macro: {
		run: (name: string, ...any) -> (boolean?, Fail),
		stop: (name: string?) -> any,
		running: (name: string?) -> any,
		list: () -> { string },
		--- A word macros can read: "if ammo < 5:"
		reading: (name: string, fn: () -> any, about: string?) -> (),
		--- A step macros can use. fn may wait
		step: (name: string, fn: (...any) -> any, about: string?) -> (),
		--- Something macros can start on ("on event boss spawned"). Gives what fires it
		event: (name: string, about: string?) -> (text: any?, who: Player?, amount: number?) -> (),
	},

	-- the game's remotes, modules and values
	remotes: (name: string?) -> { Instance },
	remote: (which: string | Instance) -> (NilRemote?, Fail),
	--- What one of the game's loaded modules gave, and its ModuleScript
	module: (which: string | Instance) -> (any, any),
	modules: () -> { ModuleScript },
	--- Tables in memory with these names, these values, or that fn says yes to
	search: (what: { [any]: any } | ((t: { [any]: any }) -> boolean), opts: { most: number? }?) -> { { [any]: any } },
	--- The game's functions that fit all of it
	functions: (opts: { name: string?, script: any, constants: { any }?, most: number? }) -> { (...any) -> ...any },
	upvalues: (fn: any) -> { [number]: any },
	constants: (fn: any) -> { [number]: any },
	--- Changes one until the handle goes
	upvalue: (fn: any, place: number, value: any) -> (NilHandle?, Fail),
	constant: (fn: any, place: number, value: any) -> (NilHandle?, Fail),
	--- A value in a table or a property, until the handle goes. keep: also when the game sets it
	change: (thing: any, name: any, value: any, opts: { keep: boolean? }?) -> ((NilHandle & { set: (value: any) -> () })?, Fail),
	--- watch(thing, "Health", fn), watch(thing, "@Attribute", fn), watch(valueObject, fn) or watch(get, fn)
	watch: (thing: any, ...any) -> NilHandle & { value: () -> any },
	--- Sets off its prompt or clicks it
	use: (what: string | Instance) -> (boolean?, Fail),
	--- As if you walked into it
	touch: (what: any, seconds: number?) -> (boolean?, Fail),
	tools: {
		list: () -> { Tool },
		held: () -> Tool?,
		has: (name: string) -> any,
		equip: (which: string | Tool) -> (any, Fail),
		unequip: () -> any,
		use: (name: string?) -> (any, Fail),
	},
	--- Who is in a place: a part, a model, { from, to }, { at, size } or { at, radius }
	region: (where: any, opts: { enter: ((who: any) -> ())?, leave: ((who: any) -> ())?, who: any, every: number? }?) -> NilHandle & { inside: () -> { any }, has: (who: any) -> boolean },

	-- your character, the camera, the chat
	me: {
		at: () -> Vector3?,
		alive: () -> boolean,
		health: () -> (number?, number?),
		--- time glides there in that many seconds
		teleport: (place: any, opts: { time: number?, done: (() -> ())? }?) -> (any, Fail),
		face: (place: any, opts: { once: boolean? }?) -> (any, Fail),
		pose: (kind: "sit" | "lie" | "freeze" | "stand") -> (any, Fail),
	},
	camera: {
		get: () -> CFrame,
		look: (place: any, opts: { time: number?, hold: boolean? }?) -> NilHandle,
		fov: (degrees: number, seconds: number?) -> NilHandle,
		shake: (power: number?, seconds: number?) -> NilHandle,
		path: (places: { any }, opts: { time: number?, look: any, loop: boolean?, ease: any, done: (() -> ())? }?) -> NilHandle,
	},
	--- The camera on a player, an NPC or a name. nil ends it
	spectate: (who: any) -> (any, Fail),
	chat: {
		send: (text: string) -> (any, Fail),
		on: (fn: (player: Player, text: string) -> ()) -> NilHandle,
		--- who: "me", "friends", "whitelist", "all" or fn(player)
		command: (word: string, fn: (player: Player, args: { string }, text: string) -> (), opts: { who: any }?) -> NilHandle,
	},
	--- Values every plugin can read. A name is its first plugin's
	shared: {
		set: (name: string, value: any) -> any,
		get: (name: string) -> any,
		on: (name: string, fn: (new: any, old: any) -> ()) -> NilHandle,
		list: () -> { [string]: any },
	},

	-- windows and Nil's own pages
	--- Text on the screen that hudedit moves. at = "top left"; build = fn(ui) and width for rows
	hud: (title: string, opts: { text: any, build: ((ui: NilUi) -> ())?, at: string?, offset: Vector2?, back: boolean?, size: number?, every: number?, width: number?, rich: boolean?, show: boolean?, accent: boolean? }) -> NilHud,
	--- A wheel: hold the key, move the mouse towards one, let go
	radial: (opts: { key: string?, items: any, title: string?, radius: number? }) -> NilHandle & { open: () -> (), shut: (pick: boolean?) -> (), choice: () -> any },
	--- Adds to the menu's search: { { "Go to the shop", fn, note = ".." }, ... }
	results: (fn: (text: string) -> { { any } }?) -> NilHandle,
	--- A window that can be dragged, made bigger and closed, and stays where it was put
	window: (opts: { title: string?, size: Vector2?, build: ((ui: NilUi) -> ())?, mouse: boolean?, open: boolean?, key: string?, changed: ((open: boolean) -> ())? }) -> NilWindow,
	--- A panel on the screen that hudedit can move. Gives its frame, its kit and its screen
	overlay: (opts: { title: string?, size: any, position: UDim2?, drag: boolean?, blank: boolean? }) -> (any, NilUi, ScreenGui),
	--- One more thing to do with a player on the Players page
	playerAction: (label: string, fn: (player: Player) -> (), opts: { offline: boolean?, text: ((player: Player) -> string)? }?) -> NilHandle,
	--- An item in the watermark. nil hides it
	watermark: (name: string, getText: () -> string?) -> NilHandle,
	--- A box with Yes and No. Waits for the answer
	confirm: (title: string, text: string) -> boolean,
	--- A box to type in. Waits, and gives nil if cancelled
	prompt: (title: string, text: string, default: string?) -> string?,
	cmd: (name: string, def: any) -> NilHandle,
	uncmd: (name: string) -> (),

	-- things that clean up after themselves
	connect: (signal: any, fn: (...any) -> ()) -> RBXScriptConnection,
	instance: (class: string, props: { [string]: any }?, parent: Instance?) -> any,
	give: <T>(x: T) -> T,
	take: <T>(x: T) -> T,
	--- Whether Motion is on in Settings
	motion: () -> boolean,
	tween: (inst: Instance, props: { [string]: any }, seconds: number?, style: Enum.EasingStyle?, dir: Enum.EasingDirection?) -> Tween,

	-- timing and events
	--- Every frame, before it is drawn (or after physics with "heartbeat")
	step: (fn: (dt: number) -> (), phase: string?) -> NilHandle,
	--- Every few seconds. false from fn stops it
	loop: (seconds: number, fn: () -> any) -> NilHandle,
	spawn: (fn: (...any) -> (), ...any) -> NilHandle,
	delay: (seconds: number, fn: (...any) -> (), ...any) -> NilHandle,
	--- Until fn() gives something, workspace has "Map.Door" in it, or a signal fires. nil, "timeout" after 10 s
	waitFor: (what: any, ...any) -> ...any,
	--- At most once in that long
	throttle: <A...>(fn: (A...) -> ...any, seconds: number) -> (A...) -> (),
	--- Once nobody has called it for that long
	debounce: <A...>(fn: (A...) -> ...any, seconds: number) -> (A...) -> (),
	--- A long list, a few milliseconds of it each frame
	spread: <T>(list: { T }, fn: (item: T, i: number) -> any, opts: { ms: number?, done: (() -> ())? }?) -> NilHandle & { at: () -> (number, number) },
	--- Work done one after the other
	queue: (opts: { every: number?, most: number? }?) -> NilHandle & { add: (fn: (...any) -> (), ...any) -> boolean, clear: () -> (), pause: (on: boolean?) -> (), size: () -> number },
	--- Also PlayerDied, PlayerKilled, HealthChanged, ToolChanged, TeamChanged, PlayerSeen, PlayerLost
	on: (event: string, fn: (...any) -> ()) -> NilHandle,
	fire: (event: string, ...any) -> (),

	-- you and other players
	player: Player,
	char: () -> Model?,
	root: () -> BasePart?,
	hum: () -> Humanoid?,
	--- Players from text the way commands read it: "others", "all", a name
	players: (who: string, speaker: Player?) -> { Player },
	targets: (opts: { players: boolean?, npcs: boolean?, teammates: boolean? }?) -> { { model: Model, player: Player?, kind: string } },
	target: {
		new: (opts: { [string]: any }?) -> NilPicker,
		current: () -> NilTarget?,
		barrel: (char: Model?) -> Vector3?,
	},
	body: (model: Model) -> NilBody?,
	teammate: (player: Player, other: Player?) -> boolean,
	team: (player: Player) -> any,
	friend: (player: Player) -> boolean,
	--- Your Roblox friends in this server
	friends: { list: () -> { { id: number, name: string, player: Player } }, has: (player: Player) -> boolean },
	--- Your targets (this server only) and whitelist (kept), and one player's own ESP colour
	marks: {
		get: (player: Player) -> ("target" | "whitelist")?,
		set: (player: Player, kind: ("target" | "whitelist")?) -> boolean,
		list: (kind: "target" | "whitelist") -> { { id: number, name: string, player: Player? } },
		color: (player: Player, value: (Color3 | string)?) -> Color3?,
		changed: (fn: (player: Player?) -> ()) -> any,
	},
	--- How much of them can be seen past walls, 0 to 1, and the same for each part
	visibility: (who: any, opts: { from: Vector3?, points: number?, ignore: any }?) -> (number, { [BasePart]: number }),
	visible: (who: any, opts: { from: Vector3?, points: number?, ignore: any }?) -> boolean,
	--- Whether nothing solid is between two points
	clearpath: (from: Vector3, to: Vector3, ignore: any) -> boolean,
	screen: {
		toScreen: (pos: Vector3) -> (Vector2, boolean, number),
		onScreen: (pos: Vector3) -> boolean,
		mouse: () -> Vector2,
		size: () -> Vector2,
		centre: () -> Vector2,
		ray: (from: Vector3, to: Vector3, ignore: any) -> RaycastResult?,
	},

	-- settings and saving
	--- The plugin's Settings by Key. Setting one saves it and shows it on its page
	settings: { [string]: any },
	onSetting: (key: string, fn: (value: any) -> ()) -> NilHandle,
	--- One setting back to its Default, or all of them. Gives how many changed
	reset: (key: string?) -> number,
	presets: {
		list: () -> { string },
		save: (name: string) -> (boolean, Fail),
		load: (name: string) -> (boolean, Fail),
		delete: (name: string) -> boolean,
		--- A code to share: of a preset, or of the settings as they are now
		code: (name: string?) -> (string?, Fail),
		--- Uses a code. Gives whether, what it did or why not, and the preset's name
		import: (code: string) -> (boolean, string, string?),
	},
	--- Values kept between sessions
	data: { get: (key: string, default: any?) -> any, set: (key: string, value: any) -> (), all: () -> { [string]: any } },
	--- The same, for each game
	gamedata: { get: (key: string, default: any?) -> any, set: (key: string, value: any) -> (), all: () -> { [string]: any } },
	--- Files in the plugin's own folder
	files: {
		base: string,
		path: (path: string) -> string,
		read: (path: string) -> (string?, Fail),
		write: (path: string, text: string) -> any,
		append: (path: string, text: string) -> any,
		exists: (path: string) -> boolean,
		delete: (path: string) -> any,
		list: (path: string?) -> { string },
		--- With a value it writes JSON, without one it reads it
		json: (path: string, value: any?) -> any,
	},
	json: { encode: (value: any) -> string, decode: (text: string) -> any },
	http: {
		get: (url: string) -> (string?, Fail),
		--- Reads JSON; with a value it sends that as JSON
		json: (url: string, value: any?, headers: { [string]: string }?) -> (any, Fail),
		--- A PNG or JPG as something an Image can use
		image: (url: string) -> (string?, Fail),
		socket: (url: string, opts: { message: ((text: any) -> ())?, closed: (() -> ())?, json: boolean? }?) -> ((NilHandle & { send: (what: any) -> any, open: () -> boolean })?, Fail),
		request: (opts: { Url: string, Method: string?, Headers: { [string]: string }?, Body: string? }) -> (any, Fail),
	},

	-- looks
	theme: { background: Color3, bars: Color3, buttons: Color3, text: Color3, textOnButtons: Color3, accent: Color3 },
	font: Font,
	--- The object takes the accent now and each time the theme changes. Without one, gives the accent
	accent: (obj: Instance?, prop: string?) -> Color3,
	--- The object follows a theme colour: background, bars, buttons, text or textOnButtons
	paint: (obj: Instance, role: string) -> (),
	--- "auto" gives the fallback, "accent" the accent, a hex its Color3
	colour: (value: any, fallback: Color3?) -> Color3,
	color: (value: any, fallback: Color3?) -> Color3,
	--- One more thing around every ESP box. kind "bar": get gives 0 to 1
	esppart: (name: string, opts: { get: (player: Player?, model: Model) -> (any, NilColour?), side: ("top" | "bottom" | "left" | "right")?, kind: ("text" | "bar")?, colour: NilColour? }) -> NilHandle,
	--- How the ESP shows one of them: { hide, parts, colour, look, fill, walllook, wallfill, wallcolour }
	espstyle: (who: any, opts: { [string]: any }) -> NilHandle & { set: (opts: { [string]: any }) -> () },
	espflag: (name: string, fn: (player: Player?, model: Model) -> (string?, NilColour?)) -> NilHandle,
	--- Puts a part or model on the ESP. opts = { name, color, chams, distance, range }
	espobject: (inst: Instance, opts: { [string]: any }?) -> NilHandle,
	--- Adds a look to the World page's shaders
	shader: (name: string, values: { [string]: any }) -> NilHandle,
	world: () -> { [string]: any },

	-- safety
	--- Changes what the game's scripts get, send or receive. hook("index", "Hit", fn), hook("method", workspace,
	--- "Raycast", fn), hook("send", remote, fn), hook("receive", remote, fn), hook("signal", part.Touched, fn),
	--- hook("module", "Guns", "fire", fn), hook("call", "Instance.new", fn); options last. The handler returns
	--- nothing, or true, results... / "block" / "change", args... / "after", fn / "watch", fn
	hook: (kind: NilHookKind, ...any) -> (NilHook?, Fail),
	--- Several under one handle: { { "index", "Hit", fn, from = "Gun" }, ... }. The second result: why some
	--- aren't in
	hooks: (list: { { [any]: any } }, opts: NilHookOptions?) -> ((NilHook & { state: () -> { asked: number, answered: number, why: string? } })?, Fail),
	--- The next calls into the plugin's log: hookrecord("Raycast", 20), hookrecord("send")
	hookrecord: (what: string, count: number?, opts: { [string]: any }?) -> ((NilHandle & { list: { { self: any, args: { any }, from: Instance? } } })?, Fail),
	--- fn as a C closure where the executor allows it
	safe: <T>(fn: T) -> T,
	--- Random names, no attributes; a ScreenGui moves into the hidden container
	hide: <T>(inst: T) -> T,

	-- old ways: they go on working
	--- @deprecated 0.12 NI.input.down(key, fn, { label = "Zoom" }) is the way now
	bind: (key: Enum.KeyCode | string, fn: () -> (), label: string?) -> NilHandle,
	--- @deprecated 0.12 NI.draw("line", { from = a, to = b }) is the way now
	drawing: (class: string, props: { [string]: any }?) -> any,
	--- @deprecated 0.12 NI.espobject is the way now
	espObject: (inst: Instance, opts: { [string]: any }?) -> NilHandle,
	--- @deprecated 0.12 NI.espflag is the way now
	espFlag: (name: string, fn: (player: Player?, model: Model) -> (string?, NilColour?)) -> NilHandle,
	--- @deprecated 0.12 NI.friend is the way now
	isFriend: (player: Player) -> boolean,
}

--- The plugin's helper table (docs/plugins.md)
declare NI: Nil

-- what plugins share with Nil Instance and the executor, so that they aren't marked as unknown
declare Players: Players
declare UserInputService: UserInputService
declare RunService: RunService
declare TweenService: TweenService
declare HttpService: HttpService
declare Lighting: Lighting
declare execCmd: (line: string, speaker: Player?) -> ()
declare getRoot: (char: Model) -> BasePart?
declare gethui: () -> Instance
declare cloneref: <T>(inst: T) -> T
declare newcclosure: <T>(fn: T) -> T
declare getgenv: () -> { [string]: any }
declare setclipboard: (text: string) -> ()
declare getcustomasset: (path: string) -> string
declare isfile: (path: string) -> boolean
declare isfolder: (path: string) -> boolean
declare readfile: (path: string) -> string
declare writefile: (path: string, text: string) -> ()
declare listfiles: (path: string) -> { string }
declare request: (opts: { [string]: any }) -> any
declare fireclickdetector: (...any) -> ()
declare fireproximityprompt: (...any) -> ()
declare firetouchinterest: (...any) -> ()
declare sethiddenproperty: (...any) -> ()
declare gethiddenproperty: (...any) -> any
declare getcallingscript: () -> any
declare checkcaller: () -> boolean
declare mousemoverel: (x: number, y: number) -> ()
declare mousemoveabs: (x: number, y: number) -> ()
declare mouse1press: () -> ()
declare mouse1release: () -> ()
declare mouse1click: () -> ()
declare getconnections: (signal: any) -> { any }
declare Drawing: any
