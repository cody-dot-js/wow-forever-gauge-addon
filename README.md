# Gauge

A World of Warcraft add-on for the **WoW Forever** client. It shows the level of a quest before you accept it.

```
Level 53 (+3)
```

## What it does

When an NPC or an item offers a quest, the quest window does not show the level of the quest. Gauge shows it in a badge at the top of the quest window, below the name of the NPC.

- **Quest list.** When an NPC shows a list first, each quest row has a small badge at its right end: the level, and the type of the quest if it has one, such as `60 (+4) Dungeon`. The title of the row wraps beside the badge.
- **Quest link.** Click a quest link in chat. The tooltip of the link gets the same text as its last line.
- **Level.** The level of the quest, then how far it is from your level: `(+3)` is 3 levels above you, `(-6)` is 6 below.
- **Colour.** The text has the colour of its difficulty for your level: red, orange, yellow, green, or grey, with the steps of the game. The badge is dark, so each colour is easy to read.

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

The game knows the level of the quest that an NPC shows (`C_QuestLog.GetQuestDifficultyLevel`). While the quest window is open, the add-on reads the quest and the levels each frame. It makes the text of the badge again only when one of them changes.

A quest link has the level of its quest. The add-on reads it when the game shows the link in the link tooltip (`ItemRefTooltip`).

A quest list is in the gossip window or in the quest window. The game fills each row with a function (`Setup` of the gossip row mixins, `QuestFrameGreetingPanel_OnShow`). The add-on runs after it: it adds the badge, makes the title narrower by the width of the badge, and sets the height of the row again. The gossip window measures each row with the same function, so a title that wraps gets its space. The type of a quest comes from the game (`C_QuestLog.GetQuestTagInfo`).

The range of levels for full reward comes from the game (`UnitQuestTrivialLevelRange`). If the client does not have it, the range is 8.

## Limits

- **One level, not a range.** The game gives one level for a quest. It does not give the lowest level that can accept the quest.
- **Not the quest log.** The quest log shows no badge.
- **English text.** The word "Level" is in English. The type of a quest is in the language of the game.
- **Client.** The frame names are from build 1.60.1.71139. If a patch moves them, the add-on prints one line in chat and shows no badge.

## Files

| File | Purpose |
| --- | --- |
| `Gauge.toc` | The add-on manifest. |
| `Core.lua` | The pure core: the difficulty, the colours, the text of each badge. It does not touch the game API. |
| `Gauge.lua` | The edges: reads the quest and its level, owns the badges, and adds the line to the link tooltip. |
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
| `tests/addon_test.lua` | The full add-on runs on a fake game API (`tests/fake_game.lua`). It checks the badge, the list rows, and the tooltip line that a player sees. A badge on a list row must not share space with the title or go out of the row. |

The fake game API uses strict globals: a read or a write of an undefined global is an error. An unknown frame method is an error too.

The tests cannot prove that the badge is in a good place on the real quest window, that a list row looks correct with the real font, or that the game knows the level of each quest before you accept it. A check in the game is still necessary.

CI runs the tests and builds the release zip for each push.

## Release

```sh
tools/package.sh
```

This writes `dist/Gauge-<version>.zip` from the last commit. To publish a release, set `## Version:` in `Gauge.toc`, commit, and push a tag `v<version>`.

## Design rules

- **Pure core, effects at the edges.** The text is in `Core.lua` as functions of their arguments. `Gauge.lua` calls them.
- **Reuse before you build.** The level and the range come from the game. The add-on has no quest data.
- **Keep the hot path lean.** The `OnUpdate` script is on a child of the quest window, so it runs only while the window is open. A frame with the same quest and levels makes no text and no garbage.
- **Validate at the boundary.** A level or a frame with a wrong shape gives no tag and no error.
- **Write less code.** No libraries, no options, no saved variables, no slash command.
- **Prove it works.** Tests check what a player sees, and each test can fail.

## Legal

The code has the MIT license. World of Warcraft and its data are the property of Blizzard Entertainment. This add-on is not affiliated with Blizzard Entertainment.
