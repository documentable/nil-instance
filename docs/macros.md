# Macro scripting

Everything a macro can do, with examples you can paste. A macro is a few lines of text that run commands, walk, press keys and wait, and can decide what to do as they go. Write them on **Automation > Macros**, record them on **Automation > Recorder**, or edit the files: each one is `workspace/nilinstance/macros/<name>.txt`.

```
# F starts it, F again stops it
on tap F
every 0.2:
  if health < 30:
    # ; makes it a normal command
    ;goto spawn
    wait until health > 90
  elif distance nearest enemy < 15:
    jump
    hold D 0.3
```

Tap F and this runs; tap F again and it stops.

## How it's written

- One step per line. A line starting with `;` is a command, the same as in the command bar.
- What belongs to an `if` or a loop goes under it, further in. Two spaces is enough, and there is no `end`.
- `#` starts a comment.
- `{ }` puts a value inside a command or a text: `;notify {health} left`.
- A mistake is shown with its line number while you type, and nothing with a mistake in it runs.

The editor colours steps, numbers, texts, commands and comments. As you type it lists what could come next, with your own steps and variables and what a command takes: **Tab** takes the first, or click one. Tab with nothing listed goes further in.

A macro can only do what is on this page. It can't run Luau, open files or use the web.

## Starting one

These go at the top. Without any, a macro runs from its **Run** button, as a command (its name), or from another macro.

| Line | When it runs |
|---|---|
| `on tap F` | You press F. Pressing it again stops it |
| `on hold F` | While F is down |
| `when health < 30` | Each time that becomes true |
| `on event hurt` | Something happens: `died`, `spawned`, `hurt`, `healed`, `jumped`, `landed`, `player died`, `joined`, `left`, `chat`, `team changed`, `tool` |
| `on event chat "gg"` | Someone says something with that in it |
| `only in 123456` | Limits it to one game, by its ID |

Leave a start's line on its own and it runs the macro. Put steps under it and it runs those, so one macro can have several, side by side:

```
# one macro, 3 ways to start it
on tap G:
  mode += 1
  show "mode {mode}"
on event hurt:
  if health < 40: ;goto spawn
when mode > 3: mode = 1
```

They share the macro's variables, which then stay as they are until Nil closes. An event that comes while its steps are still running is skipped.

In an event, `who` is the player, `text` is what was said (or a name) and `amount` is how much health.

As a command, words after the name are `$1`, `$2` and so on, and `$*` is all of them. `macro go fly $1` makes a one-line macro straight from the command bar.

## Deciding and repeating

| Step | What it does |
|---|---|
| `if health < 30:` | Then `elif ...:` and `else:` if you want them |
| `loop:` | Until something stops it. `loop 10:` is ten times |
| `while moving:` | As long as it's true |
| `every 0.2:` | Again and again, that many seconds apart |
| `for coin in parts "Coin":` | Each in turn, nearest first. Also `players`, `enemies`, `npcs` (add `within 50`), a list and `1 to 10` |
| `break`, `continue` | Out of the loop, or on to its next round |
| `stop` | Ends this macro. `stop all`, or `stop "farm"` for another |
| `wait 0.5` | Seconds. `wait 0.5 to 1.5` is a random time between |
| `wait until health > 90 for 10` | Or until 10 seconds have gone by. `wait while ...` is the other way round |
| `do heal`, `start heal` | Runs another macro: `do` waits for it, `start` doesn't |
| `coins = 0`, `coins += 1` | A variable of your own |

Compare with `<`, `>`, `<=`, `>=`, `is` (or `==`), `is not` (or `!=`) and `contains`, and join with `and`, `or`, `not`. Two places count as the same within 3 studs, so this works:

```
if (cmd.position) == Vector3.new(120, 5, -40) then
  jump
```

## Your own steps

```
# heal 3 makes amount 3
step heal amount:
  equip "Medkit"
  loop amount: use
  # good enough, get out early
  if health > 90: return

on tap H: heal 3
```

What is after the name is what it's given: `heal 3` runs it with `amount` as 3. Values are separated by spaces, or by commas when one is a sum: `go x + 1, 5`. `return` leaves the step early. They go at the left edge, anywhere in the macro.

`alongside:` runs the steps inside it at the same time as the lines after it, until those are done:

```
# bunny hops until both walks are done
alongside:
  every 1: jump
walk 0 ~ 0
walk 50 ~ 20
```

## Lists

| Line | What it does |
|---|---|
| `route = [0 ~ 0, 10 ~ 0]` | A list. Places go in as they are; `[]` is an empty one |
| `route 2`, `route[-1]` | The second, the last |
| `count route`, `route contains 5` | How many there are, whether it has that |
| `for spot in route:` | Each in turn |
| `add ~ ~ ~ to route` | One more at the end |
| `remove 5 from route`, `remove route 2`, `clear route` | Takes out that value, the second one, or all |

## Keeping values

`save best = coins` keeps `best` for the next time, in this game. `save everywhere best = coins` keeps it for every game. Every change to that name is kept from then on, so `best += 1` and `add 5 to best` need no second `save`. Until it's set it's `nothing`, and counts as 0 in sums and comparisons:

```
# best is empty the first time, counts as 0
coins = stat "Coins"
if coins > best:
  save best = coins
  alert "New best: {best}"
```

`shared farming = yes` makes `farming` one value for every macro that has a `shared farming` line. It's gone when Nil closes.

The macro's row in the list has a **Keeps** button that shows all of these, to change or clear.

## Moving

| Step | What it does |
|---|---|
| `walk 120 5 -40` | Finds a way there and waits until you arrive. Also a player, a part or a waypoint; add `within 5` or `for 10` |
| `follow nearest player for 5` | Keeps walking after them |
| `move forward 0.5` | Without finding a way: `forward`, `back`, `left`, `right`, `forward left`, `toward <place>`, `stop` |
| `jump` | Once |
| `hold W 0.3` | A key for that long. `hold W` keeps it down until `release W`; `hold W:` keeps it down while the steps inside run |
| `facing 90` | Which way W, A, S and D go from here on, in degrees. `facing camera` is as usual |

**`~` is where you are.** In a place it stands for your own x, y or z at that moment, and `~5` or `~-3` is that much more or less. It works in `Vector3.new(0, ~, 0)` too.

| Step | Where that goes |
|---|---|
| `walk 0 ~ 0` | x 0, z 0, at any height |
| `walk ~ ~ ~-20` | 20 studs along z from you |
| `look at ~ ~5 ~` | 5 studs over you |

With a plain `~` for the height, `walk` and `follow` only look at x and z: they take you to whichever floor is there, up or down. So this goes to one spot, then another, then jumps:

```
# worked is no if it didnt make it
walk 0 ~ 0 within 1
if worked:
  walk 10 ~ 0 within 1
  if worked:
    jump
```

W, A, S, D and Space move your character directly, so they work while Roblox is in the background. Add `real` to send the key itself.

## Keys, mouse and tools

| Step | What it does |
|---|---|
| `press E` | Down and up again. `press E 0.5` for longer, `press ctrl+1` for two at once |
| `release W`, `release all` | Lets go |
| `click` | Where the mouse is. Also `click right`, `click "Play"` (a button on the screen), `click part "Door"`, `click 400 300` |
| `scroll up 3` | The mouse wheel |
| `mouse to 400 300` | Moves the mouse there. Also `mouse to "Play"` and `mouse to part "Door"`; `over 0.5` takes that long |
| `drag 100 200 to 300 200` | Holds the button from one spot to the other. `drag "Slider" to "End"`, `drag right ...`, `over 0.5` |
| `use prompt "Open"` | Walks to the nearest prompt ("Press E") with that on it and holds its key. `use prompt` is the nearest of all. Add `instantly` to set it off from where you are |
| `equip "Sword"`, `unequip`, `use` | Takes a tool, puts it away, uses it |
| `look at nearest enemy` | Turns your camera there. `over 0.5` does it slowly |
| `turn right 90` | Your camera by that many degrees |

Keys, clicks and the wheel are real input, so they may need Roblox in front. In safe mode (`safemode`), `equip`, `unequip`, `use`, `look`, `turn` and `use prompt ... instantly` don't run.

## Telling you things

Only you see and hear these.

| Step | What it does |
|---|---|
| `show "coins: {stat "Coins"}"` | A toast |
| `alert "Boss!"` | Big text over the game, for 3 seconds or `for 5` |
| `panel "coins: {coins}"` | A small panel that stays up to date while the macro runs. `\n` starts a new line, `panel off` takes it away, `hudedit` moves it |
| `mark nearest enemy` | A highlight on someone or something, a dot on a place. `mark part "Door" "Exit"`, `mark parts "Coin"`, `mark route`, `for 5`. `unmark` takes them off; so does the macro's end |
| `sound "boom"` | Also `tick`, `jump`, `land`, `splash`, `ouch`, `oof`, or a sound's ID. `volume 1`, `speed 1.2`, `loop` |
| `log "at the door"` | A line in the macro's log |

## What it can read

**You:** `health`, `max health`, `position`, `speed`, `walkspeed`, `on ground`, `in air`, `falling`, `rising`, `moving`, `sitting`, `swimming`, `climbing`, `alive`, `dead`, `tool`, `holding "Sword"`, `has "Sword"`, `team`, `stat "Coins"` (your row of the leaderboard), `key F` (it's down), `typing`, `ping`, `target` (who Combat is aiming at), `safe mode`.

**Players:** `nearest player`, `nearest enemy`, `nearest npc`, `player "bob"`, each with `.health`, `.maxhealth`, `.name`, `.team`, `.tool`, `.alive`, `.distance`, `.position`, `.x`, `.y`, `.z`. Also `players within 30`, `enemies within 30`, `npcs within 30`, `distance <who or where>` and `can see <who>`.

**The world:** `part "Coin"` (the nearest one, or a path like `"Map.Door"`), `exists "Coin"`, `at 120 5 -40`, `near part "Door" 10`, `prompt "Open"` (where the nearest one is), `waypoint "base"`, `ground`, `mouse`, `mouse part`, `time of day`, `gravity`.

**The screen:** `screen has "Round over"`, `screen text "Status"`, `screen number "Coins"`.

**The macro itself:** `time` (seconds since it started), `worked` (the last walk, click, equip or wait did what it was asked), `timed out`, `chance 30` (true 30 times out of 100).

**Sums:** `+ - * / %`, `random(1, 10)`, `round`, `floor`, `abs`, `min`, `max`, `between(a, b)` (how far apart two places are), `Vector3.new(x, y, z)`.

The Macros tab lists all of these too, with whatever your plugins add. Click one to put it in the text.

## When it doesn't do what you want

Open the macro on the Macros tab:

- **Its log** has when it started and why, the commands it ran, what it showed, the lines that didn't work and how it ended.
- **Watch it run** puts a panel on your screen with the line it's on and its variables. **Pause** holds it there (and lets go of its keys), **Step** goes one line on.

## Recording

`record` starts and stops it, and opening the menu stops it too.

- **Route** writes where you walked and jumped as `walk` steps. It finds its way again each time, so it still works when you start somewhere else.
- **Exact inputs** writes every key and click with its timing. Best for a trick that depends on timing, started from the same spot.

It's saved as a macro when you stop (`recorded1`, `recorded2` ...) and shown on the Recorder tab, where you can play, rename or edit it.

## Sharing

**Copy this macro's code** gives a code starting with `NILM1:`. When you paste someone else's, you see the whole macro, the commands and keys it uses and what would start it, before anything is saved.

## Commands

| Command | What it does |
|---|---|
| `<name> [words]` | Runs that macro |
| `macro [name] [commands]` | Writes a one-line macro. `\` goes between commands |
| `unmacro [name]` | Deletes it |
| `macros` | Opens the page. `macros list` shows them as text, `macros reload` reads the files again |
| `stopmacro [name]` | Stops one, or all of them. So does `panic` |
| `record [route/exact]` | Records one |

Plugins can start macros and add their own words to them: see [NI.macro](plugins.md#walking-and-macros).

## Examples

A coin route that skips what isn't there:

```
on tap G
loop:
  # closest first, gives up on one after 15 seconds
  for coin in parts "Coin":
    walk coin for 15
  # give new ones a sec to spawn
  wait 1
```

Heal when hurt, but not more than once every 5 seconds:

```
on event hurt
if health < 40 and has "Medkit":
  equip "Medkit"
  use
  # cant start again while its waiting, so this is the cooldown
  wait 5
```

A long jump:

```
on tap Q
if on ground:
  # holds W for everything in here
  hold W:
    # little run up first
    wait 0.15
    jump
    wait until on ground for 3
```
