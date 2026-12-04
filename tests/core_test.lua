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

-- Badge.
eq(Core.Badge(50, 50, 10), "|cffffff00Level 50|r", "a quest at your level")
eq(Core.Badge(50, 52, 10), "|cffffff00Level 52 (+2)|r", "a quest near your level")
eq(Core.Badge(50, 45, 10), "|cff40c040Level 45 (-5)|r", "a quest below your level")
eq(Core.Badge(50, 53, 10), "|cffff8040Level 53 (+3)|r", "a quest 3 levels above you")
eq(Core.Badge(50, 58, 10), "|cffff2020Level 58 (+8)|r", "a quest far above you")
eq(Core.Badge(50, 30, 10), "|cffa0a0a0Level 30 (-20)|r", "a quest too low for full reward")
eq(Core.Badge(50, 41, nil), "|cffa0a0a0Level 41 (-9)|r", "with no range from the game, the range is 8")
eq(Core.Badge(50, 42, -1), "|cff40c040Level 42 (-8)|r", "a range with a wrong value is 8")
-- A level that the game does not know.
eq(Core.Badge(50, nil, 10), nil, "no level")
eq(Core.Badge(50, false, 10), nil, "a level with a wrong shape")
eq(Core.Badge(50, 0, 10), nil, "level 0")
eq(Core.Badge(50, -1, 10), nil, "level -1: the quest has no fixed level")
eq(Core.Badge(50, 52.5, 10), nil, "a level that is not a whole number")
eq(Core.Badge(nil, 52, 10), nil, "no player level")

-- RowBadge: the short text for a row of a quest list.
eq(Core.RowBadge(56, 60, 10), "|cffff804060 (+4)|r", "a quest with no type")
eq(Core.RowBadge(56, 60, 10, "Dungeon"), "|cffff804060 (+4)|r Dungeon", "a dungeon quest")
eq(Core.RowBadge(60, 60, 10, "Raid"), "|cffffff0060|r Raid", "a raid quest at your level")
eq(Core.RowBadge(56, 60, 10, ""), "|cffff804060 (+4)|r", "an empty type")
eq(Core.RowBadge(56, 60, 10, 81), "|cffff804060 (+4)|r", "a type with a wrong shape")
eq(Core.RowBadge(56, 0, 10, "Dungeon"), nil, "a dungeon quest with no level")

-- QuestLink.
local function Link(link)
  local id, level = Core.QuestLink(link)
  return tostring(id) .. " " .. tostring(level)
end
eq(Link("quest:4421:52"), "4421 52", "a quest link")
eq(Link("quest:4421:52:0:0"), "4421 52", "a quest link with more fields")
eq(Link("quest:4421:-1"), "4421 -1", "a quest with no fixed level")
eq(Link("quest:4421"), "4421 nil", "a quest link with no level")
eq(Link("item:4421:52"), "nil nil", "an item link")
eq(Link("questline:4421:52"), "nil nil", "a link with a longer type")
eq(Link(nil), "nil nil", "no link")
