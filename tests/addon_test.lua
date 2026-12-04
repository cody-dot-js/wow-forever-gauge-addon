-- Runs the full add-on on a fake game API and checks what a player sees:
-- the badge on the quest window.

local H = dofile("tests/helpers.lua")
local Fake = dofile("tests/fake_game.lua")
local eq = H.eq

--- Runs one case in a fresh game: installs the fake, loads the add-on, and
--- logs in at level 50.
local function Case(name, options, body)
  Fake.Install(options)
  local ok, message = xpcall(function()
    H.Load(H.TocFiles())
    Fake.Event("PLAYER_LOGIN")
    body()
  end, debug.traceback)
  Fake.Uninstall()
  if not ok then error(name .. ": " .. message, 0) end
end

Case("the badge shows the level of an offered quest, with the colour of its difficulty", nil, function()
  Fake.levels = { [1] = 52, [2] = 58, [3] = 30 }
  Fake.Offer(1)
  eq(Fake.Badge(), "|cffffff00Level 52 (+2)|r", "a quest near your level")
  Fake.Offer(2)
  eq(Fake.Badge(), "|cffff2020Level 58 (+8)|r", "a quest far above you")
  Fake.Offer(3)
  eq(Fake.Badge(), "|cffa0a0a0Level 30 (-20)|r", "a quest too low for full reward")
end)

Case("the badge is at the top of the quest window, and as wide as its text", nil, function()
  Fake.levels = { [1] = 52, [2] = 5 }
  Fake.Offer(1)
  local badge = Fake.BadgeFrame()
  eq(badge.parent, Fake.window, "parent of the badge")
  eq(badge.point[1] .. " " .. badge.point[3], "TOP TOP", "anchor")
  eq(badge.point[2], Fake.window, "the badge is attached to")
  eq(badge.width, 7 * #"Level 52 (+2)" + 16, "width for 13 characters")
  Fake.Offer(2)
  eq(badge.width, 7 * #"Level 5 (-45)" + 16, "width after the text changed")
end)

Case("the colour follows the level of the player and the range of the game", nil, function()
  Fake.levels = { [1] = 44 }
  Fake.Offer(1)
  eq(Fake.Badge(), "|cff40c040Level 44 (-6)|r", "at level 50 with a range of 10")
  Fake.range = 5
  Fake.Frame()
  eq(Fake.Badge(), "|cffa0a0a0Level 44 (-6)|r", "with a range of 5")
  Fake.level = 40
  Fake.Frame()
  eq(Fake.Badge(), "|cffff8040Level 44 (+4)|r", "at level 40")
end)

Case("a client that does not tell the range uses 8", { noRange = true }, function()
  Fake.levels = { [1] = 42, [2] = 41 }
  Fake.Offer(1)
  eq(Fake.Badge(), "|cff40c040Level 42 (-8)|r", "8 levels below you")
  Fake.Offer(2)
  eq(Fake.Badge(), "|cffa0a0a0Level 41 (-9)|r", "9 levels below you")
end)

Case("there is no badge with no level or no quest, and it comes when the level comes", nil, function()
  Fake.Offer(1)
  eq(Fake.Badge(), "", "badge while the game does not know the level")
  Fake.levels[1] = 52
  Fake.Frame()
  eq(Fake.Badge(), "|cffffff00Level 52 (+2)|r", "badge after the level came")
  Fake.Offer(0)
  eq(Fake.Badge(), "", "badge on the list of quests of an NPC")
  Fake.Offer(1)
  eq(Fake.Badge(), "|cffffff00Level 52 (+2)|r", "badge on the quest again")
end)

Case("the add-on does no work that it does not need", nil, function()
  Fake.levels = { [1] = 52 }
  Fake.questID = 1
  for _ = 1, 5 do Fake.Frame() end
  eq(Fake.writes, 0, "text writes with the quest window closed")
  Fake.Offer(1)
  local writes = Fake.writes
  for _ = 1, 10 do Fake.Frame() end
  eq(Fake.writes, writes, "text writes while the quest stays the same")
  Fake.window.shown = false
  eq(Fake.Badge(), "", "badge with the quest window closed")
end)

Case("a client with no quest window in the expected place gives one chat line and no error", { noWindow = true }, function()
  eq(#Fake.chat, 1, "chat lines")
  assert(Fake.chat[1]:find("cannot find the quest window", 1, true), "the chat line, got: " .. Fake.chat[1])
  Fake.Frame()
  eq(Fake.BadgeFrame(), nil, "badge")
end)

Case("a quest link from chat gets the level in its tooltip", nil, function()
  eq(Fake.Click("quest:7:52"), "|cffffff00Level 52 (+2)|r", "a quest near your level")
  eq(Fake.tooltip.shows, 1, "the tooltip gets its new size")
  eq(Fake.Click("quest:8:58:0:0"), "|cffff2020Level 58 (+8)|r", "a quest far above you")
  Fake.level = 60
  eq(Fake.Click("quest:7:52"), "|cff40c040Level 52 (-8)|r", "the same quest at level 60")
end)

Case("a quest link with no level uses the level that the game knows", nil, function()
  Fake.levels = { [7] = 45 }
  eq(Fake.Click("quest:7:-1"), "|cff40c040Level 45 (-5)|r", "a link with level -1")
  eq(Fake.Click("quest:7"), "|cff40c040Level 45 (-5)|r", "a link with no level")
  eq(Fake.Click("quest:9:-1"), "", "a quest that the game does not know")
end)

Case("other links keep their tooltip", nil, function()
  eq(Fake.Click("item:4421:52"), "", "an item link")
  eq(Fake.tooltip.shows, 0, "the add-on does not show the tooltip again")
end)

Case("the link tooltip works on a client with no quest window in the expected place", { noWindow = true }, function()
  eq(Fake.Click("quest:7:52"), "|cffffff00Level 52 (+2)|r", "a quest link")
end)

--- The text, the title width, and the height of a row, as one text.
local function Row(button)
  local text, width, height = Fake.Row(button)
  return text .. " | " .. width .. " | " .. height
end

Case("a quest row of the gossip window shows the level and the type of the quest", nil, function()
  Fake.level = 56
  Fake.levels = { [1] = 60, [2] = 50 }
  Fake.tags = { [1] = "Dungeon" }
  local dungeon = Fake.GossipRow("Available", { questID = 1, questLevel = 60, title = "Houses of the Holy" })
  -- "60 (+4) Dungeon" is 15 characters: the badge is 115 wide, and the gap is 6.
  eq(Row(dungeon), "|cffff804060 (+4)|r Dungeon | 154 | 16", "a dungeon quest above you")
  local plain = Fake.GossipRow("Active", { questID = 2, questLevel = 50, title = "A Plague Upon Thee" })
  eq(Row(plain), "|cff40c04050 (-6)|r | 210 | 16", "a quest in your log with no type")
end)

Case("a long title wraps beside the badge, and the row grows", nil, function()
  Fake.levels = { [1] = 60 }
  Fake.tags = { [1] = "Dungeon" }
  local info = { questID = 1, questLevel = 60, title = "The Battle of Darrowshire Ends" }
  local row = Fake.GossipRow("Available", info)
  eq(Row(row), "|cffff202060 (+10)|r Dungeon | 147 | 26", "30 characters: 1 line in 275, 2 lines in 147")
  -- The game measures each row with one more button and the same function.
  local measure = Fake.GossipRow("Available", info)
  eq(measure.height, row.height, "the height that the game measures for the row")
end)

Case("a gossip row uses the level of the list if the game knows no other", nil, function()
  local row = Fake.GossipRow("Available", { questID = 1, questLevel = 52, title = "A Quest" })
  eq(Row(row), "|cffffff0052 (+2)|r | 210 | 16", "the level from the list")
end)

Case("a row with no level has no badge, and a row that loses its level gets its title back", nil, function()
  local row = Fake.GossipRow("Available", { questID = 1, questLevel = 0, title = "A Quest" })
  eq(Row(row), " | 275 | 16", "a quest with no level")
  local long = "The Great Fras Siabi and the Stolen Cigars"
  row:Setup({ questID = 2, questLevel = 52, title = long })
  eq(Row(row), "|cffffff0052 (+2)|r | 210 | 26", "the game uses the row again for a quest with a level")
  row:Setup({ questID = 1, questLevel = 0, title = long })
  eq(Row(row), " | 275 | 26", "the game uses the row again for a quest with no level")
  row:Setup({ questID = 0, questLevel = 52, title = "A Quest" })
  eq(Row(row), " | 275 | 16", "a row with no quest ID")
end)

Case("the quest list of the quest window shows the level and the type of each quest", nil, function()
  Fake.levels = { [1] = 60, [2] = 44, [3] = 52 }
  Fake.tags = { [1] = "Raid" }
  local rows = Fake.Greet(
    { { id = 2, title = "A Quest in the Log" } },
    { { id = 1, title = "A Raid Quest" }, { id = 3, title = "A Quest" }, { id = 4, title = "No Level" } }
  )
  eq(Row(rows[1]), "|cff40c04044 (-6)|r | 210 | 16", "an active quest")
  eq(Row(rows[2]), "|cffff202060 (+10)|r Raid | 168 | 16", "an available raid quest")
  eq(Row(rows[3]), "|cffffff0052 (+2)|r | 210 | 16", "an available quest")
  eq(Row(rows[4]), " | 275 | 16", "a quest with no level")
  -- The quest log changes: the game fills the list again by name.
  Fake.levels[4] = 50
  QuestFrameGreetingPanel_OnShow()
  eq(Row(rows[4]), "|cffffff0050|r | 245 | 16", "after the game fills the list again")
end)

Case("a client with no quest lists in the expected place gives no error", { noWindow = true }, function()
  Fake.levels = { [1] = 52 }
  QuestFrameGreetingPanel_OnShow()
  eq(#Fake.chat, 1, "chat lines")
end)

Case("a client with no link tooltip gives no error", { noTooltip = true }, function()
  Fake.levels = { [1] = 52 }
  Fake.Offer(1)
  eq(Fake.Badge(), "|cffffff00Level 52 (+2)|r", "the badge on the quest window")
end)
