-- Gauge: the edges. Core.lua holds the text.
--
-- When an NPC or an item offers a quest, the quest window does not show the
-- level of the quest. This add-on shows it in a badge at the top of the quest
-- window, in the dark band below the name of the NPC: "Level 53 (+3)".
--
-- While the quest window is open, the add-on looks at the quest each frame,
-- and makes the text again only when the quest or a level changes. The badge
-- is a child of the quest window, so nothing runs while it is closed.
--
-- A quest link in chat opens a tooltip. The add-on adds the same text to it
-- as a line. The link has the level of the quest.

local _, ns = ...
local Core = ns.Core

local TAG = "|cff66ccffGauge|r: "
-- The place of the badge: from the top of the quest window, to the right of
-- the portrait.
local X, Y = 25, -38
local PAD_X, HEIGHT = 8, 20

local badge, back, label
-- What the badge shows: the quest, its level, the level of the player, and
-- the range. A frame with the same values does no more work.
local shownID, shownLevel, shownPlayer, shownRange

--- The levels below the player at which a quest still gives full reward.
local function Range()
  local range = UnitQuestTrivialLevelRange and UnitQuestTrivialLevelRange("player")
  return type(range) == "number" and range or Core.DEFAULT_RANGE
end

local function OnUpdate()
  local id = GetQuestID()
  local level = type(id) == "number" and id > 0 and C_QuestLog.GetQuestDifficultyLevel(id) or nil
  local player, range = UnitLevel("player"), Range()
  if id == shownID and level == shownLevel and player == shownPlayer and range == shownRange then return end
  shownID, shownLevel, shownPlayer, shownRange = id, level, player, range
  local text = Core.Badge(player, level, range)
  label:SetText(text or "")
  back:SetShown(text ~= nil)
  if text then badge:SetSize(label:GetStringWidth() + 2 * PAD_X, HEIGHT) end
end

--- Runs after the game shows a link in the link tooltip.
local function OnLink(tooltip, link)
  local id, level = Core.QuestLink(link)
  if not id then return end
  if not level or level < 1 then level = C_QuestLog.GetQuestDifficultyLevel(id) end
  local text = Core.Badge(UnitLevel("player"), level, Range())
  if not text then return end
  tooltip:AddLine(text)
  tooltip:Show() -- the tooltip gets its new size
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event)
  self:UnregisterEvent(event)
  local levels = type(C_QuestLog) == "table" and C_QuestLog.GetQuestDifficultyLevel
  if levels and type(ItemRefTooltip) == "table" and ItemRefTooltip.SetHyperlink then
    hooksecurefunc(ItemRefTooltip, "SetHyperlink", OnLink)
  end
  if not (levels and type(QuestFrame) == "table" and GetQuestID) then
    print(TAG .. "cannot find the quest window of the game. It shows no level.")
    return
  end
  badge = CreateFrame("Frame", nil, QuestFrame)
  badge:SetPoint("TOP", QuestFrame, "TOP", X, Y)
  badge:SetSize(1, HEIGHT)
  badge:SetFrameLevel(QuestFrame:GetFrameLevel() + 10) -- above the art of the window
  back = badge:CreateTexture(nil, "BACKGROUND")
  back:SetAllPoints(badge)
  back:SetColorTexture(0, 0, 0, 0.75)
  back:Hide()
  label = badge:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  label:SetPoint("CENTER", badge, "CENTER", 0, 0)
  badge:SetScript("OnUpdate", OnUpdate)
end)
