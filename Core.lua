-- Gauge: the pure core.
--
-- Each function here gives the same result for the same arguments. No function
-- reads the game API, a frame, or saved state, so tests/core_test.lua can call
-- them without the game. Gauge.lua holds all effects.

local _, ns = ...

local Core = {}
ns.Core = Core

-- The difficulty colours of the game, made darker: the quest window has a
-- light background, and the usual yellow is not readable there.
local RED, ORANGE, GOLD, GREEN, GREY = "b01010", "c05000", "7a5c00", "1a6e1a", "5a5a5a"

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

local COLOURS = { red = RED, orange = ORANGE, yellow = GOLD, green = GREEN, grey = GREY }

--- The tag for a quest: its level in brackets, with the colour of its
--- difficulty. A quest that is far above the player, or too low for full
--- reward, gets words too, so the colour is not the only sign. Returns nil
--- for a level that is not a whole number above 0: the game does not know
--- the level.
function Core.Tag(playerLevel, questLevel, range)
  if type(questLevel) ~= "number" or questLevel < 1 or questLevel % 1 ~= 0 then return nil end
  if type(playerLevel) ~= "number" then return nil end
  if type(range) ~= "number" or range < 0 then range = Core.DEFAULT_RANGE end
  local difficulty = Core.Difficulty(playerLevel, questLevel, range)
  local note = ""
  if difficulty == "red" or difficulty == "orange" then
    note = ": " .. (questLevel - playerLevel) .. " levels above you"
  elseif difficulty == "grey" then
    note = ": low level"
  end
  return "|cff" .. COLOURS[difficulty] .. "[" .. questLevel .. note .. "]|r"
end

--- The title of a quest with its tag in front.
function Core.Title(tag, title)
  return tag .. " " .. title
end
