-- Runs the full add-on on a fake game API and checks what a player sees:
-- the title of a quest in the quest window.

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

Case("the title of an offered quest gets the level, with the colour of its difficulty", nil, function()
  Fake.levels = { [1] = 52, [2] = 58, [3] = 30 }
  Fake.Offer(1, "Alien Ecology")
  eq(Fake.Title(), "|cff7a5c00[52]|r Alien Ecology", "a quest near your level")
  Fake.Offer(2, "The Root of It")
  eq(Fake.Title(), "|cffb01010[58: 8 levels above you]|r The Root of It", "a quest far above you")
  Fake.Offer(3, "Old News")
  eq(Fake.Title(), "|cff5a5a5a[30: low level]|r Old News", "a quest too low for full reward")
end)

Case("the tag stays when the game writes the title again", nil, function()
  Fake.levels = { [1] = 52 }
  Fake.Offer(1, "Alien Ecology")
  Fake.Rewrite("Alien Ecology")
  eq(Fake.Title(), "|cff7a5c00[52]|r Alien Ecology", "title after the game wrote it again")
  -- The same title for a different quest gets the level of that quest.
  Fake.levels[2] = 45
  Fake.Offer(2, "Alien Ecology")
  eq(Fake.Title(), "|cff1a6e1a[45]|r Alien Ecology", "title of a second quest with the same name")
end)

Case("the colour follows the level of the player and the range of the game", nil, function()
  Fake.levels = { [1] = 44 }
  Fake.Offer(1, "Larion and Muigin")
  eq(Fake.Title(), "|cff1a6e1a[44]|r Larion and Muigin", "at level 50 with a range of 10")
  Fake.range = 5
  Fake.Rewrite("Larion and Muigin")
  eq(Fake.Title(), "|cff5a5a5a[44: low level]|r Larion and Muigin", "with a range of 5")
  Fake.level = 40
  Fake.Rewrite("Larion and Muigin")
  eq(Fake.Title(), "|cffc05000[44: 4 levels above you]|r Larion and Muigin", "at level 40")
end)

Case("a client that does not tell the range uses 8", { noRange = true }, function()
  Fake.levels = { [1] = 42, [2] = 41 }
  Fake.Offer(1, "A")
  eq(Fake.Title(), "|cff1a6e1a[42]|r A", "8 levels below you")
  Fake.Offer(2, "B")
  eq(Fake.Title(), "|cff5a5a5a[41: low level]|r B", "9 levels below you")
end)

Case("a quest with no level keeps its title, and gets the tag when the level comes", nil, function()
  Fake.Offer(1, "Alien Ecology")
  eq(Fake.Title(), "Alien Ecology", "title while the game does not know the level")
  Fake.levels[1] = 52
  Fake.Frame()
  eq(Fake.Title(), "|cff7a5c00[52]|r Alien Ecology", "title after the level came")
  local lookups = Fake.lookups
  Fake.Offer(0, "No Quest")
  eq(Fake.Title(), "No Quest", "title with no quest ID")
  eq(Fake.lookups, lookups, "level lookups with no quest ID")
end)

Case("the quest log keeps its titles", nil, function()
  Fake.levels = { [1] = 52 }
  Fake.questID = 1
  Fake.window.shown = true
  Fake.info.questLog = true
  Fake.header.text = "A Quest You Have"
  Fake.Frame()
  eq(Fake.Title(), "A Quest You Have", "title in the quest log")
end)

Case("the add-on does no work that it does not need", nil, function()
  Fake.levels = { [1] = 52 }
  Fake.header.text = "Alien Ecology"
  Fake.questID = 1
  for _ = 1, 5 do Fake.Frame() end
  eq(Fake.lookups, 0, "level lookups with the quest window closed")
  eq(Fake.Title(), "Alien Ecology", "title with the quest window closed")
  Fake.Offer(1, "Alien Ecology")
  local writes, lookups = Fake.writes, Fake.lookups
  for _ = 1, 10 do Fake.Frame() end
  eq(Fake.writes, writes, "title writes while the title stays the same")
  eq(Fake.lookups, lookups, "level lookups while the title stays the same")
  -- The frame is a child of the quest window, so the game stops it with the window.
  for _, widget in ipairs(Fake.widgets) do
    if widget.scripts.OnUpdate then eq(widget.parent, Fake.window, "parent of the frame") end
  end
end)

Case("a client with no quest window in the expected place gives one chat line and no error", { noWindow = true }, function()
  eq(#Fake.chat, 1, "chat lines")
  assert(Fake.chat[1]:find("cannot find the quest window", 1, true), "the chat line, got: " .. Fake.chat[1])
  Fake.Frame()
end)
