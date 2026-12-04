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
--
-- An NPC with more than one thing to say shows a list first. Each quest row
-- of the list gets a small badge at its right end: "60 (+4) Dungeon". The
-- title of the row becomes narrower by the width of the badge, and the row
-- gets its height again, so the title wraps and does not go below the badge.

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

-- A list row of the game is 300 wide, and its title starts at 20.
local ROW_PAD_X, ROW_HEIGHT, ROW_GAP = 5, 14, 6
-- Row button -> the parts of its badge, and the width of its title as the
-- game made it.
local rows = {}

--- The type of a quest as the game names it, such as "Dungeon", or nil.
local function Tag(id)
  local info = C_QuestLog.GetQuestTagInfo and C_QuestLog.GetQuestTagInfo(id)
  local name = type(info) == "table" and info.tagName
  return type(name) == "string" and name ~= "" and name or nil
end

--- Puts the badge of the quest `id` on a row of a quest list, or removes it
--- if the game does not know the level. `listLevel` is the level that the
--- list gives, for a quest that the quest log API does not know.
local function Row(button, id, listLevel)
  local known = type(id) == "number" and id > 0
  local level = known and C_QuestLog.GetQuestDifficultyLevel(id) or nil
  if type(level) ~= "number" or level < 1 then level = listLevel end
  local text = known and Core.RowBadge(UnitLevel("player"), level, Range(), Tag(id)) or nil
  local row = rows[button]
  if not text and not row then return end
  local title = button:GetFontString()
  if not row then
    row = { width = title:GetWidth() }
    row.badge = CreateFrame("Frame", nil, button)
    row.badge:SetPoint("TOPRIGHT", button, "TOPRIGHT", -2, -1)
    local back = row.badge:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints(row.badge)
    back:SetColorTexture(0, 0, 0, 0.75)
    row.label = row.badge:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.label:SetPoint("CENTER", row.badge, "CENTER", 0, 0)
    rows[button] = row
  end
  row.label:SetText(text or "")
  row.badge:SetShown(text ~= nil)
  local width = text and row.label:GetStringWidth() + 2 * ROW_PAD_X or 0
  if text then row.badge:SetSize(width, ROW_HEIGHT) end
  title:SetWidth(row.width - (text and width + ROW_GAP or 0))
  -- The height of a row, as the game sets it.
  button:SetHeight(math.max(button:GetTextHeight() + 2, button.Icon:GetHeight()))
end

--- Runs after the game fills a quest row of the gossip window. The game
--- measures the height of a row with the same function, so a title that
--- wraps gets its space in the list.
local function OnGossipRow(button, info)
  if type(info) == "table" then Row(button, info.questID, info.questLevel) end
end

--- Runs after the game fills the quest list of the quest window.
local function OnGreeting()
  for button in QuestFrameGreetingPanel.titleButtonPool:EnumerateActive() do
    local index = button:GetID()
    if button.isActive == 1 then
      Row(button, GetActiveQuestID(index))
    else
      Row(button, (select(5, GetAvailableQuestInfo(index))))
    end
  end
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
  if levels then
    -- Each row button gets a copy of these functions when the game makes it,
    -- and the game makes the rows when an NPC first shows a list.
    for _, name in ipairs({ "GossipAvailableQuestButtonMixin", "GossipActiveQuestButtonMixin" }) do
      local mixin = _G[name]
      if type(mixin) == "table" and mixin.Setup then hooksecurefunc(mixin, "Setup", OnGossipRow) end
    end
    local panel = QuestFrameGreetingPanel
    if type(panel) == "table" and panel.titleButtonPool and GetActiveQuestID and GetAvailableQuestInfo then
      panel:HookScript("OnShow", OnGreeting)
      -- The game also calls the function by name when the quest log changes.
      if QuestFrameGreetingPanel_OnShow then hooksecurefunc("QuestFrameGreetingPanel_OnShow", OnGreeting) end
    end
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
