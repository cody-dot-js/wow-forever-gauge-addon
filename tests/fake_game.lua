-- A small fake of the WoW API, enough to run the add-on outside the game.
-- It is the edge of the test. A test sets what the game would do (offer a
-- quest, show the quest log, write the title again) and reads what a player
-- would see: the title in the quest window.
--
-- Strict globals are on while the add-on runs: a read or a write of a global
-- that the fake does not define is an error. A frame method that the fake
-- does not know is an error too.

local Fake = {}
Fake.realPrint = print

local methods = {}
function methods:SetScript(what, fn) self.scripts[what] = fn end
function methods:RegisterEvent(event) self.events[event] = true end
function methods:UnregisterEvent(event) self.events[event] = nil end
function methods:SetText(text)
  self.text = text
  Fake.writes = Fake.writes + 1
end
function methods:GetText() return rawget(self, "text") end
-- A frame is visible if it and each parent are shown.
function methods:IsVisible()
  return self.shown and (not self.parent or self.parent:IsVisible())
end

function Fake.New(kind, parent)
  local widget = { kind = kind, parent = parent or false, scripts = {}, events = {}, shown = true }
  Fake.widgets[#Fake.widgets + 1] = widget
  return setmetatable(widget, { __index = function(_, key)
    return methods[key] or error("unknown frame method: " .. tostring(key), 2)
  end })
end

--- Installs the fake API as globals. Options: `noWindow` (the client does not
--- have the quest window in the expected place), `noRange` (the client does
--- not tell the range of levels for full reward).
function Fake.Install(options)
  options = options or {}
  Fake.widgets, Fake.chat = {}, {}
  Fake.writes = 0      -- calls of SetText
  Fake.lookups = 0     -- calls of C_QuestLog.GetQuestDifficultyLevel
  Fake.level = 50      -- the player level
  Fake.range = 10      -- levels below the player with full reward
  Fake.questID = 0     -- the quest that an NPC shows
  Fake.levels = {}     -- quest ID -> level, as the game knows it

  local window = Fake.New("Frame")
  window.shown = false
  local info = Fake.New("Frame", window)
  info.questLog = false
  Fake.window, Fake.info = window, info
  Fake.header = Fake.New("FontString", info)

  local globals = {
    QuestFrame = not options.noWindow and window or nil,
    QuestInfoFrame = info,
    QuestInfoTitleHeader = Fake.header,
    CreateFrame = function(kind, _, parent) return Fake.New(kind, parent) end,
    UnitLevel = function(unit)
      assert(unit == "player")
      return Fake.level
    end,
    UnitQuestTrivialLevelRange = not options.noRange and function(unit)
      assert(unit == "player")
      return Fake.range
    end or nil,
    GetQuestID = function() return Fake.questID end,
    C_QuestLog = {
      GetQuestDifficultyLevel = function(id)
        Fake.lookups = Fake.lookups + 1
        return Fake.levels[id] or 0
      end,
    },
    print = function(text) Fake.chat[#Fake.chat + 1] = text end,
  }
  for key, value in pairs(globals) do
    rawset(_G, key, value)
  end
  -- Globals the add-on can read as nil.
  local optional = { QuestFrame = true, UnitQuestTrivialLevelRange = true }
  setmetatable(_G, {
    __index = function(_, key)
      if optional[key] then return nil end
      error("read of an undefined global: " .. tostring(key), 2)
    end,
    __newindex = function(_, key) error("write of an unexpected global: " .. tostring(key), 2) end,
  })
end

--- Removes the strict mode and the globals of a session, for the next test.
function Fake.Uninstall()
  setmetatable(_G, nil)
  for _, key in ipairs({ "QuestFrame", "UnitQuestTrivialLevelRange" }) do
    rawset(_G, key, nil)
  end
  print = Fake.realPrint
end

--- Sends a game event to each frame that registered it.
function Fake.Event(event)
  for _, widget in ipairs(Fake.widgets) do
    if widget.events[event] and widget.scripts.OnEvent then widget.scripts.OnEvent(widget, event) end
  end
end

--- Runs one frame: the OnUpdate script of each visible frame.
function Fake.Frame()
  for _, widget in ipairs(Fake.widgets) do
    if widget.scripts.OnUpdate and widget:IsVisible() then widget.scripts.OnUpdate(widget, 0.016) end
  end
end

--- An NPC offers the quest `id`: the game opens the quest window and writes
--- the title. A frame goes by.
function Fake.Offer(id, title)
  Fake.questID = id
  Fake.window.shown = true
  Fake.info.questLog = false
  Fake.header.text = title
  Fake.Frame()
end

--- The game writes the title again, as it does when the window updates.
function Fake.Rewrite(title)
  Fake.header.text = title
  Fake.Frame()
end

--- The title that a player sees in the quest window.
function Fake.Title() return Fake.header.text end

return Fake
