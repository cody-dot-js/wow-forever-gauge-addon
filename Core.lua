-- Gauge: the pure core.
--
-- Each function here gives the same result for the same arguments. No function
-- reads the game API, a frame, or saved state, so tests/core_test.lua can call
-- them without the game. Gauge.lua holds all effects.

local _, ns = ...

local Core = {}
ns.Core = Core

-- The difficulty colours of the game. The badge has a dark background.
local RED, ORANGE, YELLOW, GREEN, GREY = "ff2020", "ff8040", "ffff00", "40c040", "a0a0a0"

--- The levels below the player at which a quest still gives full reward,
--- if the game does not tell.
Core.DEFAULT_RANGE = 8

--- The difficulty of a quest of `questLevel` for a player of `playerLevel`:
--- "red", "orange", "yellow", "green", or "grey", with the steps of the game.
--- A quest more than `range` levels below the player is grey.
function Core.Difficulty(playerLevel, questLevel, range)
  local above = questLevel - playerLevel
  if above >= 5 then return "red" end
  if above >= 3 then return "orange" end
  if above >= -2 then return "yellow" end
  if above >= -range then return "green" end
  return "grey"
end

local COLOURS = { red = RED, orange = ORANGE, yellow = YELLOW, green = GREEN, grey = GREY }

--- The level of a quest, and how far that is from the level of the player,
--- with the colour of its difficulty, after `word`. The number is there so
--- that the colour is not the only sign. Returns nil for a level that is not
--- a whole number above 0: the game does not know the level.
local function Text(playerLevel, questLevel, range, word)
  if type(questLevel) ~= "number" or questLevel < 1 or questLevel % 1 ~= 0 then return nil end
  if type(playerLevel) ~= "number" then return nil end
  if type(range) ~= "number" or range < 0 then range = Core.DEFAULT_RANGE end
  local above = questLevel - playerLevel
  local note = above > 0 and " (+" .. above .. ")" or above < 0 and " (" .. above .. ")" or ""
  return "|cff" .. COLOURS[Core.Difficulty(playerLevel, questLevel, range)] .. word .. questLevel .. note .. "|r"
end

--- The text of the badge for a quest, such as "Level 53 (+3)", or nil if
--- the game does not know the level.
function Core.Badge(playerLevel, questLevel, range)
  return Text(playerLevel, questLevel, range, "Level ")
end

--- The text of the badge for a quest in a list. A list row is narrow, so
--- the text is short: "53 (+3)", then the type of the quest if `tag` gives
--- one, such as "60 (+4) Dungeon". Returns nil if the game does not know the
--- level.
function Core.RowBadge(playerLevel, questLevel, range, tag)
  local text = Text(playerLevel, questLevel, range, "")
  if not text then return nil end
  if type(tag) == "string" and tag ~= "" then text = text .. " " .. tag end
  return text
end

--- The quest ID and the level in a quest link, such as "quest:4421:52", or
--- nil for a link that is not a quest link. The level is nil if the link has
--- none, and can be -1 for a quest with no fixed level.
function Core.QuestLink(link)
  if type(link) ~= "string" then return nil end
  local id, level = link:match("^quest:(%d+):?(-?%d*)")
  if not id then return nil end
  return tonumber(id), tonumber(level)
end
