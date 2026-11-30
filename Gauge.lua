-- Gauge: the edges. Core.lua holds the text.
--
-- When an NPC or an item offers a quest, the quest window does not show the
-- level of the quest. This add-on puts the level before the title, as the
-- quest log does: "[52] Alien Ecology".
--
-- While the quest window is open, the add-on looks at the title each frame.
-- If the game wrote a title, the add-on writes it again with the tag. The
-- frame is a child of the quest window, so nothing runs while it is closed.

local _, ns = ...
local Core = ns.Core

local TAG = "|cff66ccffGauge|r: "

-- The title that this add-on wrote. The game's next title is different.
local written

--- The levels below the player at which a quest still gives full reward.
local function Range()
  local range = UnitQuestTrivialLevelRange and UnitQuestTrivialLevelRange("player")
  return type(range) == "number" and range or Core.DEFAULT_RANGE
end

local function OnUpdate()
  local header = QuestInfoTitleHeader
  -- The quest log uses the same title, for a quest that you have.
  if QuestInfoFrame.questLog or not header:IsVisible() then return end
  local title = header:GetText()
  if type(title) ~= "string" or title == "" or title == written then return end
  local id = GetQuestID()
  local level = type(id) == "number" and id > 0 and C_QuestLog.GetQuestDifficultyLevel(id)
  local tag = Core.Tag(UnitLevel("player"), level, Range())
  -- With no level yet, the add-on looks again in the next frame.
  if not tag then return end
  written = Core.Title(tag, title)
  header:SetText(written)
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event)
  self:UnregisterEvent(event)
  local found = type(QuestFrame) == "table" and type(QuestInfoFrame) == "table"
    and type(QuestInfoTitleHeader) == "table" and QuestInfoTitleHeader.GetText
    and type(C_QuestLog) == "table" and C_QuestLog.GetQuestDifficultyLevel and GetQuestID
  if not found then
    print(TAG .. "cannot find the quest window of the game. No title is changed.")
    return
  end
  CreateFrame("Frame", nil, QuestFrame):SetScript("OnUpdate", OnUpdate)
end)
