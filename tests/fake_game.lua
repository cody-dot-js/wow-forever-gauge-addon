-- A small fake of the WoW API, enough to run the add-on outside the game.
-- It is the edge of the test. A test sets what the game would do (offer a
-- quest, close the window, change a level) and reads what a player would
-- see: the badge on the quest window.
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
-- A character is 7 wide. Colour codes have no width.
function methods:GetStringWidth()
  return 7 * #(self.text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end
function methods:SetShown(shown) self.shown = shown end
function methods:Hide() self.shown = false end
-- A frame is visible if it and each parent are shown.
function methods:IsVisible()
  return self.shown and (not self.parent or self.parent:IsVisible())
end
function methods:SetPoint(point, relativeTo, relativePoint, x, y)
  self.point = { point, relativeTo, relativePoint, x, y }
end
function methods:SetSize(width, height) self.width, self.height = width, height end
function methods:GetFrameLevel() return 1 end
function methods:CreateTexture() return Fake.New("Texture", self) end
function methods:CreateFontString() return Fake.New("FontString", self) end
-- Style calls have no result that a test reads.
for _, name in ipairs({ "SetAllPoints", "SetColorTexture", "SetFrameLevel" }) do
  methods[name] = function() end
end

function Fake.New(kind, parent)
  local widget = { kind = kind, parent = parent or false, scripts = {}, events = {}, shown = true, text = "" }
  Fake.widgets[#Fake.widgets + 1] = widget
  return setmetatable(widget, { __index = function(_, key)
    return methods[key] or error("unknown frame method: " .. tostring(key), 2)
  end })
end

--- Installs the fake API as globals. Options: `noWindow` (the client does not
--- have the quest window in the expected place), `noRange` (the client does
--- not tell the range of levels for full reward), `noTooltip` (the client
--- has no link tooltip).
function Fake.Install(options)
  options = options or {}
  Fake.widgets, Fake.chat = {}, {}
  Fake.writes = 0      -- calls of SetText
  Fake.level = 50      -- the player level
  Fake.range = 10      -- levels below the player with full reward
  Fake.questID = 0     -- the quest that an NPC shows
  Fake.levels = {}     -- quest ID -> level, as the game knows it

  local window = Fake.New("Frame")
  window.shown = false
  Fake.window = window

  -- The tooltip of a link from chat. The game writes the lines of the link.
  local tooltip = Fake.New("GameTooltip")
  tooltip.lines, tooltip.shows = {}, 0
  rawset(tooltip, "SetHyperlink", function(self) self.lines = { "the lines of the game" } end)
  rawset(tooltip, "AddLine", function(self, text) self.lines[#self.lines + 1] = text end)
  rawset(tooltip, "Show", function(self) self.shows = self.shows + 1 end)
  Fake.tooltip = tooltip

  local globals = {
    QuestFrame = not options.noWindow and window or nil,
    ItemRefTooltip = not options.noTooltip and tooltip or nil,
    hooksecurefunc = function(object, method, hook)
      local original = assert(rawget(object, method), "no method to hook: " .. method)
      rawset(object, method, function(...)
        original(...)
        hook(...)
      end)
    end,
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
        assert(id > 0, "a level lookup with no quest ID")
        return Fake.levels[id] or 0
      end,
    },
    print = function(text) Fake.chat[#Fake.chat + 1] = text end,
  }
  for key, value in pairs(globals) do
    rawset(_G, key, value)
  end
  -- Globals the add-on can read as nil.
  local optional = { QuestFrame = true, ItemRefTooltip = true, UnitQuestTrivialLevelRange = true }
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
  for _, key in ipairs({ "QuestFrame", "ItemRefTooltip", "UnitQuestTrivialLevelRange" }) do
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

--- An NPC shows the quest `id` in the quest window, or its list of quests
--- with ID 0. A frame goes by.
function Fake.Offer(id)
  Fake.questID = id
  Fake.window.shown = true
  Fake.Frame()
end

--- The player clicks a link in chat. Returns the lines that the add-on
--- added to the tooltip, as one text.
function Fake.Click(link)
  Fake.tooltip:SetHyperlink(link)
  return table.concat(Fake.tooltip.lines, " / ", 2)
end

local function Part(kind)
  for _, widget in ipairs(Fake.widgets) do
    if widget.kind == kind and widget.parent and widget.parent.parent == Fake.window then return widget end
  end
end

--- The frame of the badge, or nil if the add-on made none.
function Fake.BadgeFrame()
  local label = Part("FontString")
  return label and label.parent
end

--- The text of the badge that a player sees, or "" for no badge. The text
--- and its background must agree.
function Fake.Badge()
  local label, back = Part("FontString"), Part("Texture")
  if not label then return "" end
  local visible = Fake.window.shown and label.text ~= ""
  assert(back.shown == (label.text ~= ""), "the background and the text of the badge do not agree")
  return visible and label.text or ""
end

return Fake
