-- The pure functions of Core.lua.

local H = dofile("tests/helpers.lua")
local eq = H.eq
local Core = H.Load({ "Core.lua" }).Core

-- Difficulty: a level 50 player, with full reward down to 10 levels below.
for level, difficulty in pairs({
  [60] = "red", [55] = "red", [54] = "orange", [53] = "orange", [52] = "yellow", [50] = "yellow",
  [48] = "yellow", [47] = "green", [40] = "green", [39] = "grey", [1] = "grey",
}) do
  eq(Core.Difficulty(50, level, 10), difficulty, "difficulty of a level " .. level .. " quest at level 50")
end
eq(Core.Difficulty(50, 44, 5), "grey", "a smaller range makes a quest grey sooner")

-- Tag.
eq(Core.Tag(50, 52, 10), "|cff7a5c00[52]|r", "a quest near your level")
eq(Core.Tag(50, 45, 10), "|cff1a6e1a[45]|r", "a quest below your level")
eq(Core.Tag(50, 53, 10), "|cffc05000[53: 3 levels above you]|r", "a quest 3 levels above you")
eq(Core.Tag(50, 58, 10), "|cffb01010[58: 8 levels above you]|r", "a quest far above you")
eq(Core.Tag(50, 30, 10), "|cff5a5a5a[30: low level]|r", "a quest too low for full reward")
eq(Core.Tag(50, 41, nil), "|cff5a5a5a[41: low level]|r", "with no range from the game, the range is 8")
eq(Core.Tag(50, 42, -1), "|cff1a6e1a[42]|r", "a range with a wrong value is 8")
-- A level that the game does not know.
eq(Core.Tag(50, nil, 10), nil, "no level")
eq(Core.Tag(50, false, 10), nil, "a level with a wrong shape")
eq(Core.Tag(50, 0, 10), nil, "level 0")
eq(Core.Tag(50, -1, 10), nil, "level -1: the quest has no fixed level")
eq(Core.Tag(50, 52.5, 10), nil, "a level that is not a whole number")
eq(Core.Tag(nil, 52, 10), nil, "no player level")

-- Title.
eq(Core.Title("|cff7a5c00[52]|r", "Alien Ecology"), "|cff7a5c00[52]|r Alien Ecology", "the tag is before the title")
