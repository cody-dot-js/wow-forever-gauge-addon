# Gauge

A World of Warcraft add-on for the **WoW Forever** client. It shows the level of a quest before you accept it.

```
[52] Alien Ecology
[58: 8 levels above you] The Root of It
```

## What it does

When an NPC or an item offers a quest, the quest window does not show the level of the quest. Gauge puts the level before the title.

- **Colour.** The level has the colour of its difficulty for your level: red, orange, yellow, green, or grey, with the steps of the game. The colours are dark, because the quest window is light.
- **Far above you.** A red or orange quest, 3 or more levels above you, also says how many levels: `[58: 8 levels above you]`.
- **Low level.** A grey quest, too low for full reward, says `[30: low level]`.

There are no options and no commands.

## Install

The add-on folder must have the name `Gauge`.

### With the script (macOS, Linux)

```sh
curl -fsSL https://raw.githubusercontent.com/cody-dot-js/wow-forever-gauge-addon/main/install.sh | sh
```

If the game is not in `/Applications/World of Warcraft`, clone the repository and give the path:

```sh
./install.sh "/path/to/World of Warcraft"
```

Run the script again to update.

### With git

macOS:

```sh
git clone https://github.com/cody-dot-js/wow-forever-gauge-addon.git \
  "/Applications/World of Warcraft/_forever_/Interface/AddOns/Gauge"
```

Windows (PowerShell):

```powershell
git clone https://github.com/cody-dot-js/wow-forever-gauge-addon.git `
  "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\Gauge"
```

To update, run `git pull` in that folder.

### By hand

1. On GitHub, select **Code**, then **Download ZIP**.
2. Extract the ZIP.
3. Rename the folder from `wow-forever-gauge-addon-main` to `Gauge`.
4. Move it into `World of Warcraft/_forever_/Interface/AddOns/`.

### Then

1. Start the game again. A `/reload` does not find a new add-on.
2. In the add-on list, enable **Gauge**.
3. Talk to an NPC that offers a quest.

Coding agents: see [AGENTS.md](AGENTS.md).

## How it works

The game knows the level of the quest that an NPC shows (`C_QuestLog.GetQuestDifficultyLevel`). While the quest window is open, the add-on looks at its title each frame. If the game wrote a title, the add-on writes it again with the level in front.

The range of levels for full reward comes from the game (`UnitQuestTrivialLevelRange`). If the client does not have it, the range is 8.

## Limits

- **One level, not a range.** The game gives one level for a quest. It does not give the lowest level that can accept the quest.
- **Only the quest window.** The list of quests of an NPC and the quest log are not changed.
- **English text.** The words in the tag are in English.
- **Client.** The frame names are from build 1.60.1.71139. If a patch moves them, the add-on prints one line in chat and changes no title.

## Files

| File | Purpose |
| --- | --- |
| `Gauge.toc` | The add-on manifest. |
| `Core.lua` | The pure core: the difficulty, the colours, the text of the tag. It does not touch the game API. |
| `Gauge.lua` | The edges: reads the quest and its level, and writes the title. |
| `tools/package.sh` | Builds and validates the release zip. |
| `tests/` | The tests. Not part of the release zip. |

## Tests

```sh
luajit tests/run.lua
```

This needs [LuaJIT](https://luajit.org/) or Lua 5.1.

| File | What it proves |
| --- | --- |
| `tests/core_test.lua` | The pure functions give correct results, with each step of the difficulty. |
| `tests/addon_test.lua` | The full add-on runs on a fake game API (`tests/fake_game.lua`). It checks the title that a player sees. |

The fake game API uses strict globals: a read or a write of an undefined global is an error. An unknown frame method is an error too.

The tests cannot prove that the real game has the title in the expected place, or that the game knows the level of each quest before you accept it. A check in the game is still necessary.

CI runs the tests and builds the release zip for each push.

## Release

```sh
tools/package.sh
```

This writes `dist/Gauge-<version>.zip` from the last commit. To publish a release, set `## Version:` in `Gauge.toc`, commit, and push a tag `v<version>`.

## Design rules

- **Pure core, effects at the edges.** The text is in `Core.lua` as functions of their arguments. `Gauge.lua` calls them.
- **Reuse before you build.** The title is the game's own text. The level and the range come from the game. The add-on has no quest data.
- **Keep the hot path lean.** The `OnUpdate` script is on a child of the quest window, so it runs only while the window is open. A frame with the same title does one text comparison.
- **Validate at the boundary.** A level or a frame with a wrong shape gives no tag and no error.
- **Write less code.** No libraries, no options, no saved variables, no slash command.
- **Prove it works.** Tests check what a player sees, and each test can fail.

## Legal

The code has the MIT license. World of Warcraft and its data are the property of Blizzard Entertainment. This add-on is not affiliated with Blizzard Entertainment.
