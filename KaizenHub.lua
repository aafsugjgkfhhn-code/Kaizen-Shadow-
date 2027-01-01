--[[
  ██╗  ██╗ █████╗ ██╗███████╗███████╗███╗   ██╗
  ██║ ██╔╝██╔══██╗██║╚══███╔╝██╔════╝████╗  ██║
  █████╔╝ ███████║██║  ███╔╝ █████╗  ██╔██╗ ██║
  ██╔═██╗ ██╔══██║██║ ███╔╝  ██╔══╝  ██║╚██╗██║
  ██║  ██╗██║  ██║██║███████╗███████╗██║ ╚████║
  ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝╚══════╝╚══════╝╚═╝  ╚═══╝
                H U B   •   Blox Fruits
   Auto Farm • Auto Quest • Auto Skill • Collect • Teleport • ESP

   HOW TO USE:
     1. Paste this whole script into your executor and press Execute.
     2. The menu opens automatically. RightShift = show / hide.
     3. Press "START FROM ZERO" to run everything at once.

   NOTES:
     - Menu tabs: Main / Farm / Collect / Teleport / Visuals / Misc
     - Farm DB: 110 quests across Sea 1-3 (real NPC + mob coordinates)
     - Needs an executor that supports: firetouchinterest, VirtualUser,
       VirtualInputManager, game:HttpGet
]]

repeat task.wait() until game:IsLoaded()

--=====================================================================
--  SERVICES
--=====================================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local VirtualInputManager = game:GetService("VirtualInputManager")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")

local LP = Players.LocalPlayer
local Remotes = ReplicatedStorage:FindFirstChild("Remotes")
local CommF = Remotes and Remotes:FindFirstChild("CommF_")

--=====================================================================
--  CONFIG  (كل التوجلات بتتحفظ هنا)
--=====================================================================
local Cfg = {
    -- master
    AutoFarm = false,
    AutoQuest = true,
    AutoAttack = false,
    BringMobs = true,
    AutoSkill = false,
    AutoHaki = false,
    AutoStats = false,
    AntiAFK = true,

    -- collect
    CollectFruits = false,
    CollectCandy = false,
    CollectChests = false,
    CollectDrops = false,

    -- combat
    AttackDelay = 0.12,
    AttackRange = 60,
    SkillDelay = 0.8,
    Aimbot = false,
    AimbotRange = 300,
    KillSeconds = 20,
    FarmSea = "Auto",
    StatPick = "Melee",

    -- visuals
    ESPPlayers = false,
    ESPMobs = false,
    ESPFruits = false,
    ESPChests = false,
    Fullbright = false,
    FpsBoost = false,

    -- movement / misc
    SpeedOn = false,
    SpeedVal = 120,
    JumpOn = false,
    JumpVal = 150,
    Noclip = false,
    Fly = false,
    FlySpeed = 60,
    TweenTp = false,
}

--=====================================================================
--  CORE HELPERS
--=====================================================================
local function hrp()
    local c = LP.Character
    if not c then return nil end
    return c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("UpperTorso") or c:FindFirstChild("Torso")
end

local function hum()
    local c = LP.Character
    if not c then return nil end
    return c:FindFirstChildOfClass("Humanoid")
end

local SEA = 1
do
    local id = game.PlaceId
    if id == 4442272183 then SEA = 2
    elseif id == 7449423635 then SEA = 3 end
end

local function getLevel()
    local v
    pcall(function()
        local d = LP:FindFirstChild("Data")
        if d then
            local l = d:FindFirstChild("Level")
            if l then v = l.Value end
        end
    end)
    if not v then
        pcall(function()
            local ls = LP:FindFirstChild("leaderstats")
            if ls then
                local l = ls:FindFirstChild("Level")
                if l then v = l.Value end
            end
        end)
    end
    if not v then
        pcall(function() v = LP:GetAttribute("Level") end)
    end
    if not v then
        pcall(function()
            local pg = LP:FindFirstChild("PlayerGui")
            local m = pg and pg:FindFirstChild("Main")
            local l = m and m:FindFirstChild("Level")
            if l and l:IsA("TextLabel") then
                v = tonumber(string.match(l.Text, "%d+"))
            end
        end)
    end
    return tonumber(v) or 1
end

local function getBelly()
    local v
    pcall(function()
        local d = LP:FindFirstChild("Data")
        if d then
            local b = d:FindFirstChild("Beli") or d:FindFirstChild("Belly") or d:FindFirstChild("Money")
            if b then v = b.Value end
        end
    end)
    if not v then
        pcall(function()
            local ls = LP:FindFirstChild("leaderstats")
            if ls then
                local b = ls:FindFirstChild("Beli") or ls:FindFirstChild("Belly") or ls:FindFirstChild("Money")
                if b then v = b.Value end
            end
        end)
    end
    if not v then
        pcall(function() v = LP:GetAttribute("Beli") or LP:GetAttribute("Money") end)
    end
    return tonumber(v) or 0
end

local function fmt(n)
    n = tonumber(n) or 0
    local s = tostring(math.floor(n))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    if out:sub(1, 1) == "," then out = out:sub(2) end
    return out
end

local function tweenTp(pos, dur)
    local h = hrp()
    if not h then return end
    local dist = (h.Position - pos).Magnitude
    local t = TweenService:Create(h, TweenInfo.new(math.clamp(dist / 300, 0.12, 1.1), Enum.EasingStyle.Linear), {CFrame = CFrame.new(pos)})
    t:Play()
    pcall(function() t.Completed:Wait() end)
end

local function doTp(pos)
    if typeof(pos) == "table" then pos = Vector3.new(pos[1], pos[2], pos[3]) end
    if Cfg.TweenTp then
        tweenTp(pos)
    else
        local h = hrp()
        if h then h.CFrame = CFrame.new(pos) end
    end
end

local function findInWorkspace(name)
    local d = workspace:FindFirstChild(name)
    if d then return d end
    for _, v in ipairs(workspace:GetChildren()) do
        local f = v:FindFirstChild(name)
        if f then return f end
        if v:IsA("Folder") or v:IsA("Model") then
            for _, c in ipairs(v:GetChildren()) do
                local g = c:FindFirstChild(name)
                if g then return g end
            end
        end
    end
    return nil
end

local function touchObject(obj)
    if not obj then return end
    local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
    local h = hrp()
    if not part or not h then return end
    if typeof(firetouchinterest) == "function" then
        pcall(function()
            firetouchinterest(h, part, 0)
            task.wait(0.08)
            firetouchinterest(h, part, 1)
        end)
    else
        pcall(function() h.CFrame = part.CFrame end)
    end
end

local function startQuest(name, idx)
    if not CommF then return end
    pcall(function() CommF:InvokeServer("StartQuest", name, idx) end)
end

local function questTitle()
    local t
    pcall(function()
        local pg = LP:FindFirstChild("PlayerGui")
        local m = pg and pg:FindFirstChild("Main")
        local q = m and m:FindFirstChild("Quest")
        if q and q.Visible then
            local lbl = q:FindFirstChild("QuestTitle")
            if lbl and lbl:IsA("TextLabel") and #lbl.Text > 0 then t = lbl.Text end
        end
    end)
    return t
end

--=====================================================================
--  QUEST DATABASE  (110 مهمة من البحر 1 لـ 3)
--  lv = المستوى اللي تبدأ عنده • mob = الوحش • npc = مكان الـ NPC
--  mcf = مكان الوحوش • q = اسم المهمة • idx = رقم المهمة
--=====================================================================
local QUESTS = {
	{lv=1, sea=1, q="BanditQuest1", idx=1, mob="Bandit", npc={1059.4, 15.4, 1550.4}, mcf={1046.0, 27.0, 1560.8}},
	{lv=10, sea=1, q="JungleQuest", idx=1, mob="Monkey", npc={-1598.1, 35.6, 153.4}, mcf={-1448.5, 67.9, 11.5}},
	{lv=20, sea=1, q="JungleQuest", idx=2, mob="Gorilla", npc={-1598.1, 35.6, 153.4}, mcf={-1129.9, 40.5, -525.4}},
	{lv=25, sea=1, q="JungleQuest", idx=3, mob="The Gorilla King", npc={-1598.1, 35.6, 153.4}, mcf={-1091.2, 6.7, -534.3}},
	{lv=30, sea=1, q="BuggyQuest1", idx=1, mob="Pirate", npc={-1141.1, 4.1, 3831.5}, mcf={-1103.5, 13.8, 3896.1}},
	{lv=40, sea=1, q="BuggyQuest1", idx=2, mob="Brute", npc={-1141.1, 4.1, 3831.5}, mcf={-1140.1, 14.8, 4322.9}},
	{lv=55, sea=1, q="BuggyQuest1", idx=3, mob="Chef", npc={-1141.1, 4.1, 3831.5}, mcf={-1129.8, 31.9, 4103.3}},
	{lv=60, sea=1, q="DesertQuest", idx=1, mob="Desert Bandit", npc={894.5, 5.1, 4392.4}, mcf={924.8, 6.4, 4481.6}},
	{lv=75, sea=1, q="DesertQuest", idx=2, mob="Desert Officer", npc={894.5, 5.1, 4392.4}, mcf={1608.3, 8.6, 4371.0}},
	{lv=90, sea=1, q="SnowQuest", idx=1, mob="Snow Bandit", npc={1389.7, 88.2, -1298.9}, mcf={1354.3, 87.3, -1393.9}},
	{lv=100, sea=1, q="SnowQuest", idx=2, mob="Snowman", npc={1389.7, 88.2, -1298.9}, mcf={1201.6, 144.6, -1550.1}},
	{lv=105, sea=1, q="SnowQuest", idx=3, mob="Yeti", npc={1389.7, 88.2, -1298.9}, mcf={1150.2, 106.6, -1511.3}},
	{lv=120, sea=1, q="MarineQuest2", idx=1, mob="Chief Petty Officer", npc={-5039.6, 27.4, 4324.7}, mcf={-4881.2, 22.7, 4273.8}},
	{lv=130, sea=1, q="MarineQuest2", idx=2, mob="Vice Admiral", npc={-5039.6, 27.4, 4324.7}, mcf={-5086.5, 99.7, 4406.7}},
	{lv=150, sea=1, q="SkyQuest", idx=1, mob="Sky Bandit", npc={-4839.5, 716.4, -2619.4}, mcf={-4953.2, 295.7, -2899.2}},
	{lv=175, sea=1, q="SkyQuest", idx=2, mob="Dark Master", npc={-4839.5, 716.4, -2619.4}, mcf={-5259.8, 391.4, -2229.0}},
	{lv=190, sea=1, q="PrisonerQuest", idx=1, mob="Prisoner", npc={5308.9, 1.7, 475.1}, mcf={5099.0, -0.3, 474.2}},
	{lv=210, sea=1, q="PrisonerQuest", idx=2, mob="Dangerous Prisoner", npc={5308.9, 1.7, 475.1}, mcf={5654.6, 15.6, 866.3}},
	{lv=220, sea=1, q="ImpelQuest", idx=1, mob="Warden", npc=nil, mcf=nil},
	{lv=230, sea=1, q="ImpelQuest", idx=2, mob="Chief Warden", npc=nil, mcf=nil},
	{lv=240, sea=1, q="ImpelQuest", idx=3, mob="Swan", npc=nil, mcf=nil},
	{lv=250, sea=1, q="ColosseumQuest", idx=1, mob="Toga Warrior", npc={-1580.0, 6.4, -2986.5}, mcf={-1820.2, 51.7, -2740.7}},
	{lv=275, sea=1, q="ColosseumQuest", idx=2, mob="Gladiator", npc={-1580.0, 6.4, -2986.5}, mcf={-1292.8, 56.4, -3339.0}},
	{lv=300, sea=1, q="MagmaQuest", idx=1, mob="Military Soldier", npc={-5313.4, 11.0, 8515.3}, mcf={-5411.2, 11.1, 8454.3}},
	{lv=325, sea=1, q="MagmaQuest", idx=2, mob="Military Spy", npc={-5313.4, 11.0, 8515.3}, mcf={-5802.9, 86.3, 8828.9}},
	{lv=350, sea=1, q="MagmaQuest", idx=3, mob="Magma Admiral", npc={-5313.4, 11.0, 8515.3}, mcf={-5693.8, 17.7, 8744.9}},
	{lv=375, sea=1, q="FishmanQuest", idx=1, mob="Fishman Warrior", npc={61122.7, 18.5, 1569.4}, mcf={60878.3, 18.5, 1543.8}},
	{lv=400, sea=1, q="FishmanQuest", idx=2, mob="Fishman Commando", npc={61122.7, 18.5, 1569.4}, mcf={61922.6, 18.5, 1493.9}},
	{lv=425, sea=1, q="FishmanQuest", idx=3, mob="Fishman Lord", npc={61122.7, 18.5, 1569.4}, mcf={61352.9, 32.4, 1029.1}},
	{lv=450, sea=1, q="SkyExp1Quest", idx=1, mob="God's Guard", npc={-4721.9, 843.9, -1950.0}, mcf={-4710.0, 845.3, -1927.3}},
	{lv=475, sea=1, q="SkyExp1Quest", idx=2, mob="Shanda", npc={-7859.1, 5544.2, -381.5}, mcf={-7678.5, 5566.4, -497.2}},
	{lv=500, sea=1, q="SkyExp1Quest", idx=3, mob="Wysper", npc={-4721.9, 843.9, -1950.0}, mcf={-7995.3, 5544.8, -709.3}},
	{lv=525, sea=1, q="SkyExp2Quest", idx=1, mob="Royal Squad", npc={-7906.8, 5634.7, -1412.0}, mcf={-7624.3, 5658.1, -1467.4}},
	{lv=550, sea=1, q="SkyExp2Quest", idx=2, mob="Royal Soldier", npc={-7906.8, 5634.7, -1412.0}, mcf={-7836.8, 5645.7, -1790.6}},
	{lv=575, sea=1, q="SkyExp2Quest", idx=3, mob="Thunder God", npc={-7906.8, 5634.7, -1412.0}, mcf={-7779.3, 5606.9, -2421.9}},
	{lv=625, sea=1, q="FountainQuest", idx=1, mob="Galley Pirate", npc={5259.8, 37.4, 4050.0}, mcf={5551.0, 78.9, 3930.4}},
	{lv=650, sea=1, q="FountainQuest", idx=2, mob="Galley Captain", npc={5259.8, 37.4, 4050.0}, mcf={5442.0, 42.5, 4950.1}},
	{lv=675, sea=1, q="FountainQuest", idx=3, mob="Cyborg", npc={5259.8, 37.4, 4050.0}, mcf={6216.6, 8.3, 3990.0}},
	{lv=700, sea=2, q="Area1Quest", idx=1, mob="Raider", npc={-429.5, 71.8, 1836.2}, mcf={-728.3, 52.8, 2345.8}},
	{lv=725, sea=2, q="Area1Quest", idx=2, mob="Mercenary", npc={-429.5, 71.8, 1836.2}, mcf={-1004.3, 80.2, 1424.6}},
	{lv=750, sea=2, q="Area1Quest", idx=3, mob="Diamond", npc={-429.5, 71.8, 1836.2}, mcf={-1711.4, 199.2, -97.1}},
	{lv=775, sea=2, q="Area2Quest", idx=1, mob="Swan Pirate", npc={638.4, 71.8, 918.3}, mcf={1068.7, 137.6, 1322.1}},
	{lv=800, sea=2, q="Area2Quest", idx=2, mob="Factory Staff", npc={632.7, 73.1, 918.7}, mcf={73.1, 81.9, -27.5}},
	{lv=850, sea=2, q="Area2Quest", idx=3, mob="Jeremy", npc={638.4, 71.8, 918.3}, mcf={2352.6, 449.2, 645.6}},
	{lv=875, sea=2, q="MarineQuest3", idx=1, mob="Marine Lieutenant", npc={-2440.8, 71.7, -3216.1}, mcf={-2821.4, 75.9, -3070.1}},
	{lv=900, sea=2, q="MarineQuest3", idx=2, mob="Marine Captain", npc={-2440.8, 71.7, -3216.1}, mcf={-1861.2, 80.2, -3254.7}},
	{lv=925, sea=2, q="MarineQuest3", idx=3, mob="Orbitus", npc={-2440.8, 71.7, -3216.1}, mcf={-2087.0, 73.3, -4171.0}},
	{lv=950, sea=2, q="ZombieQuest", idx=1, mob="Zombie", npc={-5497.1, 47.6, -795.2}, mcf={-5657.8, 79.0, -928.7}},
	{lv=975, sea=2, q="ZombieQuest", idx=2, mob="Vampire", npc={-5497.1, 47.6, -795.2}, mcf={-6037.7, 32.2, -1340.7}},
	{lv=1000, sea=2, q="SnowMountainQuest", idx=1, mob="Snow Trooper", npc={609.9, 400.1, -5372.3}, mcf={549.1, 427.4, -5563.7}},
	{lv=1050, sea=2, q="SnowMountainQuest", idx=2, mob="Winter Warrior", npc={609.9, 400.1, -5372.3}, mcf={1142.7, 475.6, -5199.4}},
	{lv=1100, sea=2, q="IceSideQuest", idx=1, mob="Lab Subordinate", npc={-6064.1, 15.2, -4903.0}, mcf={-5707.5, 16.0, -4513.4}},
	{lv=1125, sea=2, q="IceSideQuest", idx=2, mob="Horned Warrior", npc={-6064.1, 15.2, -4903.0}, mcf={-6341.4, 16.0, -5723.2}},
	{lv=1150, sea=2, q="IceSideQuest", idx=3, mob="Smoke Admiral", npc={-6064.1, 15.2, -4903.0}, mcf={-5019.8, 23.0, -5370.6}},
	{lv=1175, sea=2, q="FireSideQuest", idx=1, mob="Magma Ninja", npc={-5428.0, 15.1, -5299.4}, mcf={-5449.7, 76.7, -5808.2}},
	{lv=1200, sea=2, q="FireSideQuest", idx=2, mob="Lava Pirate", npc={-5428.0, 15.1, -5299.4}, mcf={-5213.3, 49.7, -4701.5}},
	{lv=1250, sea=2, q="ShipQuest1", idx=1, mob="Ship Deckhand", npc={1037.8, 125.1, 32911.6}, mcf={1212.0, 150.8, 33059.2}},
	{lv=1275, sea=2, q="ShipQuest1", idx=2, mob="Ship Engineer", npc={1037.8, 125.1, 32911.6}, mcf={919.5, 43.5, 32780.0}},
	{lv=1300, sea=2, q="ShipQuest2", idx=1, mob="Ship Steward", npc={968.8, 125.1, 33244.1}, mcf={919.4, 129.6, 33436.0}},
	{lv=1325, sea=2, q="ShipQuest2", idx=2, mob="Ship Officer", npc={968.8, 125.1, 33244.1}, mcf={1036.0, 181.4, 33315.7}},
	{lv=1350, sea=2, q="FrostQuest", idx=1, mob="Arctic Warrior", npc={5667.7, 26.8, -6486.1}, mcf={5966.2, 63.0, -6179.4}},
	{lv=1375, sea=2, q="FrostQuest", idx=2, mob="Snow Lurker", npc={5667.7, 26.8, -6486.1}, mcf={5407.1, 69.2, -6880.9}},
	{lv=1400, sea=2, q="FrostQuest", idx=3, mob="Awakened Ice Admiral", npc={5667.7, 26.8, -6486.1}, mcf={6551.8, 320.8, -6989.9}},
	{lv=1425, sea=2, q="ForgottenQuest", idx=1, mob="Sea Soldier", npc={-3054.4, 235.5, -10142.8}, mcf={-3028.2, 64.7, -9775.4}},
	{lv=1450, sea=2, q="ForgottenQuest", idx=2, mob="Water Fighter", npc={-3054.4, 235.5, -10142.8}, mcf={-3352.9, 285.0, -10534.8}},
	{lv=1475, sea=2, q="ForgottenQuest", idx=3, mob="Tide Keeper", npc={-3054.4, 235.5, -10142.8}, mcf={-3795.9, 76.5, -11581.8}},
	{lv=1500, sea=3, q="PiratePortQuest", idx=1, mob="Pirate Millionaire", npc={-290.1, 42.9, 5581.6}, mcf={-246.0, 47.3, 5584.1}},
	{lv=1525, sea=3, q="PiratePortQuest", idx=2, mob="Pistol Billionaire", npc={-290.1, 42.9, 5581.6}, mcf={-187.3, 86.2, 6013.5}},
	{lv=1550, sea=3, q="PiratePortQuest", idx=3, mob="Stone", npc={-290.1, 42.9, 5581.6}, mcf=nil},
	{lv=1575, sea=3, q="DragonCrewQuest", idx=1, mob="Dragon Crew Warrior", npc={5832.8, 51.7, -1101.5}, mcf={6141.1, 51.4, -1340.7}},
	{lv=1600, sea=3, q="DragonCrewQuest", idx=2, mob="Dragon Crew Archer", npc={5833.1, 51.6, -1103.1}, mcf={6616.4, 441.8, 446.0}},
	{lv=1625, sea=3, q="VenomCrewQuest", idx=1, mob="Hydra Enforcer", npc=nil, mcf=nil},
	{lv=1650, sea=3, q="VenomCrewQuest", idx=2, mob="Venomous Assailant", npc=nil, mcf=nil},
	{lv=1675, sea=3, q="VenomCrewQuest", idx=3, mob="Hydra Leader", npc=nil, mcf=nil},
	{lv=1700, sea=3, q="MarineTreeIsland", idx=1, mob="Marine Commodore", npc={2180.5, 27.8, -6741.5}, mcf={2286.0, 73.1, -7159.8}},
	{lv=1725, sea=3, q="MarineTreeIsland", idx=2, mob="Marine Rear Admiral", npc={2180.0, 28.7, -6740.1}, mcf={3656.8, 160.5, -7001.6}},
	{lv=1750, sea=3, q="MarineTreeIsland", idx=3, mob="Kilo Admiral", npc={2180.5, 27.8, -6741.5}, mcf=nil},
	{lv=1775, sea=3, q="DeepForestIsland3", idx=1, mob="Fishman Raider", npc={-10581.7, 330.9, -8761.2}, mcf={-10407.5, 331.8, -8368.5}},
	{lv=1800, sea=3, q="DeepForestIsland3", idx=2, mob="Fishman Captain", npc={-10581.7, 330.9, -8761.2}, mcf={-10994.7, 352.4, -9002.1}},
	{lv=1825, sea=3, q="DeepForestIsland", idx=1, mob="Forest Pirate", npc={-13234.0, 331.5, -7625.4}, mcf={-13274.5, 332.4, -7769.6}},
	{lv=1850, sea=3, q="DeepForestIsland", idx=2, mob="Mythological Pirate", npc={-13234.0, 331.5, -7625.4}, mcf={-13680.6, 501.1, -6991.2}},
	{lv=1875, sea=3, q="DeepForestIsland", idx=3, mob="Captain Elephant", npc={-13234.0, 331.5, -7625.4}, mcf=nil},
	{lv=1900, sea=3, q="DeepForestIsland2", idx=1, mob="Jungle Pirate", npc={-12680.4, 390.0, -9902.0}, mcf={-12256.2, 331.7, -10485.8}},
	{lv=1925, sea=3, q="DeepForestIsland2", idx=2, mob="Musketeer Pirate", npc={-12680.4, 390.0, -9902.0}, mcf={-13457.9, 391.5, -9859.2}},
	{lv=1950, sea=3, q="DeepForestIsland2", idx=3, mob="Beautiful Pirate", npc={-12680.4, 390.0, -9902.0}, mcf=nil},
	{lv=1975, sea=3, q="HauntedQuest1", idx=1, mob="Reborn Skeleton", npc={-9479.2, 141.2, 5566.1}, mcf={-8763.7, 165.7, 6159.9}},
	{lv=2000, sea=3, q="HauntedQuest1", idx=2, mob="Living Zombie", npc={-9479.2, 141.2, 5566.1}, mcf={-10144.1, 138.6, 5838.1}},
	{lv=2025, sea=3, q="HauntedQuest2", idx=1, mob="Demonic Soul", npc={-9517.0, 172.0, 6078.5}, mcf={-9505.9, 172.1, 6159.0}},
	{lv=2050, sea=3, q="HauntedQuest2", idx=2, mob="Posessed Mummy", npc={-9517.0, 172.0, 6078.5}, mcf={-9582.0, 6.3, 6205.5}},
	{lv=2075, sea=3, q="NutsIslandQuest", idx=1, mob="Peanut Scout", npc={-2104.4, 38.1, -10194.2}, mcf={-2143.2, 47.7, -10030.0}},
	{lv=2100, sea=3, q="NutsIslandQuest", idx=2, mob="Peanut President", npc={-2104.4, 38.1, -10194.2}, mcf={-1859.4, 38.1, -10422.4}},
	{lv=2125, sea=3, q="IceCreamIslandQuest", idx=1, mob="Ice Cream Chef", npc={-820.6, 65.8, -10965.8}, mcf={-872.2, 65.8, -10920.0}},
	{lv=2150, sea=3, q="IceCreamIslandQuest", idx=2, mob="Ice Cream Commander", npc={-820.6, 65.8, -10965.8}, mcf={-558.1, 112.0, -11290.8}},
	{lv=2175, sea=3, q="IceCreamIslandQuest", idx=3, mob="Cake Queen", npc={-820.6, 65.8, -10965.8}, mcf=nil},
	{lv=2200, sea=3, q="CakeQuest1", idx=1, mob="Cookie Crafter", npc={-2021.3, 37.8, -12028.7}, mcf={-2374.1, 37.8, -12125.3}},
	{lv=2225, sea=3, q="CakeQuest1", idx=2, mob="Cake Guard", npc={-2021.3, 37.8, -12028.7}, mcf={-1598.3, 43.8, -12244.6}},
	{lv=2250, sea=3, q="CakeQuest2", idx=1, mob="Baking Staff", npc={-1927.9, 37.8, -12842.5}, mcf={-1887.8, 77.6, -12998.4}},
	{lv=2275, sea=3, q="CakeQuest2", idx=2, mob="Head Baker", npc={-1927.9, 37.8, -12842.5}, mcf={-2216.2, 82.9, -12869.3}},
	{lv=2300, sea=3, q="ChocQuest1", idx=1, mob="Cocoa Warrior", npc={233.2, 29.9, -12201.2}, mcf={-21.6, 80.6, -12352.4}},
	{lv=2325, sea=3, q="ChocQuest1", idx=2, mob="Chocolate Bar Battler", npc={233.2, 29.9, -12201.2}, mcf={582.6, 77.2, -12463.2}},
	{lv=2350, sea=3, q="ChocQuest2", idx=1, mob="Sweet Thief", npc={150.5, 30.7, -12774.5}, mcf={165.2, 76.1, -12600.8}},
	{lv=2375, sea=3, q="ChocQuest2", idx=2, mob="Candy Rebel", npc={150.5, 30.7, -12774.5}, mcf={134.9, 77.2, -12876.5}},
	{lv=2400, sea=3, q="CandyQuest1", idx=1, mob="Candy Pirate", npc={-1150.0, 20.4, -14446.3}, mcf={-1310.5, 26.0, -14562.4}},
	{lv=2425, sea=3, q="CandyQuest1", idx=2, mob="Snow Demon", npc={-1150.0, 20.4, -14446.3}, mcf={-880.2, 71.2, -14538.6}},
	{lv=2450, sea=3, q="TikiQuest1", idx=1, mob="Isle Outlaw", npc={-16545.9, 55.7, -173.2}, mcf={-16120.6, 116.5, -103.0}},
	{lv=2475, sea=3, q="TikiQuest1", idx=2, mob="Isle Boy", npc={-16545.9, 55.7, -173.2}, mcf=nil},
	{lv=2500, sea=3, q="TikiQuest2", idx=1, mob="Sun-Kissed Warrior", npc={-16539.1, 55.7, 1051.6}, mcf=nil},
	{lv=2525, sea=3, q="TikiQuest2", idx=2, mob="Isle Champion", npc={-16539.1, 55.7, 1051.6}, mcf={-16933.2, 93.4, 999.5}},
	{lv=2550, sea=3, q="TikiQuest3", idx=1, mob="Serpent Hunter", npc=nil, mcf=nil},
	{lv=2575, sea=3, q="TikiQuest3", idx=2, mob="Skull Slayer", npc=nil, mcf=nil},
}

--=====================================================================
--  ISLANDS (نقط التنقل السريع)
--=====================================================================
local ISLANDS = {
    {name="Bandit Village",   pos={1059, 20, 1550},     sea=1},
    {name="Jungle",           pos={-1598, 40, 153},     sea=1},
    {name="Buggy Island",     pos={-1141, 9, 3831},     sea=1},
    {name="Desert",           pos={894, 10, 4392},      sea=1},
    {name="Snow Island",      pos={1389, 93, -1298},    sea=1},
    {name="Marine Fortress",  pos={-5039, 32, 4324},    sea=1},
    {name="Sky Island",       pos={-4839, 721, -2619},  sea=1},
    {name="Prison",           pos={5308, 6, 475},       sea=1},
    {name="Colosseum",        pos={-1580, 11, -2986},   sea=1},
    {name="Magma Village",    pos={-5313, 16, 8515},    sea=1},
    {name="Fishman Island",   pos={61122, 23, 1569},    sea=1},
    {name="Sky Island 2",     pos={-7906, 5639, -1412}, sea=1},
    {name="Fountain City",    pos={5259, 42, 4050},     sea=1},
    {name="Kingdom of Rose",  pos={-429, 76, 1836},     sea=2},
    {name="Green Zone",       pos={638, 76, 918},       sea=2},
    {name="Graveyard",        pos={-5497, 52, -795},    sea=2},
    {name="Snow Mountain",    pos={609, 405, -5372},    sea=2},
    {name="Hot and Cold",     pos={-6064, 20, -4903},   sea=2},
    {name="Cursed Ship",      pos={1037, 130, 32911},   sea=2},
    {name="Ice Castle",       pos={5667, 31, -6486},    sea=2},
    {name="Forgotten Island", pos={-3054, 240, -10142}, sea=2},
    {name="Port Town",        pos={-290, 47, 5581},     sea=3},
    {name="Hydra Island",     pos={5832, 56, -1101},    sea=3},
    {name="Great Tree",       pos={2180, 32, -6741},    sea=3},
    {name="Floating Turtle",  pos={-10581, 335, -8761}, sea=3},
    {name="Haunted Castle",   pos={-9479, 146, 5566},   sea=3},
    {name="Sea of Treats",    pos={-2100, 43, -10194},  sea=3},
    {name="Tiki Outpost",     pos={-16545, 60, -173},   sea=3},
}

--=====================================================================
--  THEME
--=====================================================================
local T = {
    Bg      = Color3.fromRGB(12, 12, 18),
    Top     = Color3.fromRGB(17, 17, 25),
    Panel   = Color3.fromRGB(21, 21, 31),
    Row     = Color3.fromRGB(30, 30, 43),
    RowHover= Color3.fromRGB(40, 40, 58),
    Stroke  = Color3.fromRGB(45, 45, 64),
    Text    = Color3.fromRGB(238, 238, 248),
    Dim     = Color3.fromRGB(148, 148, 174),
    Accent  = Color3.fromRGB(124, 92, 255),
    Accent2 = Color3.fromRGB(0, 222, 200),
    Green   = Color3.fromRGB(52, 205, 125),
    Red     = Color3.fromRGB(255, 86, 106),
    Yellow  = Color3.fromRGB(255, 198, 66),
    Font    = Enum.Font.GothamMedium,
    Bold    = Enum.Font.GothamBold,
    Black   = Enum.Font.GothamBlack,
}

--=====================================================================
--  UI  FRAMEWORK
--=====================================================================
local function new(class, props)
    local i = Instance.new(class)
    if props then
        for k, v in pairs(props) do i[k] = v end
    end
    return i
end

local function round(inst, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 8)
    c.Parent = inst
    return c
end

local function outline(inst, color, thick)
    local s = Instance.new("UIStroke")
    s.Color = color or T.Stroke
    s.Thickness = thick or 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = inst
    return s
end

local guiParent
do
    local ok, hui = pcall(function() return gethui and gethui() end)
    if ok and hui then
        guiParent = hui
    else
        local ok2, cg = pcall(function() return game:GetService("CoreGui") end)
        guiParent = (ok2 and cg) or LP:WaitForChild("PlayerGui")
    end
end

pcall(function()
    local old = guiParent:FindFirstChild("KaizenHub")
    if old then old:Destroy() end
end)

local ScreenGui = new("ScreenGui", {
    Name = "KaizenHub",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 999999,
})
ScreenGui.Parent = guiParent

local Main = new("Frame", {
    Name = "Main",
    Size = UDim2.new(0, 600, 0, 440),
    Position = UDim2.new(0.5, -300, 0.5, -220),
    BackgroundColor3 = T.Bg,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    Active = true,
})
Main.Parent = ScreenGui
round(Main, 14)
outline(Main, T.Stroke, 1)

-- // TOP BAR
local Top = new("Frame", {
    Name = "Top",
    Size = UDim2.new(1, 0, 0, 48),
    BackgroundColor3 = T.Top,
    BorderSizePixel = 0,
})
Top.Parent = Main

local AccentBar = new("Frame", {
    Size = UDim2.new(1, 0, 0, 2),
    Position = UDim2.new(0, 0, 1, -2),
    BackgroundColor3 = T.Accent,
    BorderSizePixel = 0,
})
AccentBar.Parent = Top
do
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, T.Accent),
        ColorSequenceKeypoint.new(1, T.Accent2),
    })
    g.Parent = AccentBar
end

local TitleLbl = new("TextLabel", {
    Size = UDim2.new(0, 260, 0, 26),
    Position = UDim2.new(0, 18, 0, 4),
    BackgroundTransparency = 1,
    Text = "KAIZEN HUB",
    Font = T.Black,
    TextSize = 19,
    TextColor3 = T.Text,
    TextXAlignment = Enum.TextXAlignment.Left,
})
TitleLbl.Parent = Top

local SubLbl = new("TextLabel", {
    Size = UDim2.new(0, 260, 0, 16),
    Position = UDim2.new(0, 19, 0, 27),
    BackgroundTransparency = 1,
    Text = "Blox Fruits  •  v1.0  •  Kaizen",
    Font = T.Font,
    TextSize = 11,
    TextColor3 = T.Dim,
    TextXAlignment = Enum.TextXAlignment.Left,
})
SubLbl.Parent = Top

local function topBtn(txt, xoff, cb)
    local b = new("TextButton", {
        Size = UDim2.new(0, 28, 0, 28),
        Position = UDim2.new(1, xoff, 0, 10),
        BackgroundColor3 = T.Row,
        BorderSizePixel = 0,
        Text = txt,
        Font = T.Bold,
        TextSize = 14,
        TextColor3 = T.Dim,
        AutoButtonColor = false,
    })
    b.Parent = Top
    round(b, 8)
    b.MouseEnter:Connect(function() b.TextColor3 = T.Text end)
    b.MouseLeave:Connect(function() b.TextColor3 = T.Dim end)
    b.MouseButton1Click:Connect(cb)
    return b
end

-- // FLOATING BUTTON
local Float = new("TextButton", {
    Name = "KaizenFloat",
    Size = UDim2.new(0, 46, 0, 46),
    Position = UDim2.new(0, 20, 0, 120),
    BackgroundColor3 = T.Accent,
    BorderSizePixel = 0,
    Text = "K",
    Font = T.Black,
    TextSize = 20,
    TextColor3 = T.Text,
    AutoButtonColor = false,
    Visible = false,
    Active = true,
})
Float.Parent = ScreenGui
round(Float, 23)
outline(Float, T.Accent2, 1)

local function setUiVisible(v)
    Main.Visible = v
    Float.Visible = not v
end

-- // DRAG
local function makeDraggable(frame, handle)
    local dragging, startPos, startInput
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            startInput = input.Position
            startPos = frame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - startInput
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
end

makeDraggable(Main, Top)
makeDraggable(Float, Float)

topBtn("-", -74, function() Main.Visible = false; Float.Visible = true end)
topBtn("X", -40, function() ScreenGui:Destroy() end)

Float.MouseButton1Click:Connect(function()
    setUiVisible(true)
end)

UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        setUiVisible(not Main.Visible)
    end
end)

-- // SIDEBAR + PAGES
local Sidebar = new("Frame", {
    Size = UDim2.new(0, 132, 1, -74),
    Position = UDim2.new(0, 0, 0, 48),
    BackgroundTransparency = 1,
})
Sidebar.Parent = Main

local Content = new("Frame", {
    Size = UDim2.new(1, -136, 1, -74),
    Position = UDim2.new(0, 132, 0, 48),
    BackgroundTransparency = 1,
})
Content.Parent = Main

local Pages = {}
local TabBtns = {}
local TabBars = {}
local activePopupCloser = nil

local function makeTab(id, label, order)
    local page = new("ScrollingFrame", {
        Name = id,
        Size = UDim2.new(1, -6, 1, -6),
        Position = UDim2.new(0, 3, 0, 3),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = T.Accent,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        Visible = false,
        ClipsDescendants = true,
    })
    page.Parent = Content
    local lay = Instance.new("UIListLayout")
    lay.Padding = UDim.new(0, 10)
    lay.SortOrder = Enum.SortOrder.LayoutOrder
    lay.Parent = page

    Pages[id] = page

    local b = new("TextButton", {
        Size = UDim2.new(1, -16, 0, 34),
        Position = UDim2.new(0, 8, 0, 8 + (order - 1) * 38),
        BackgroundColor3 = T.Row,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "   " .. label,
        Font = T.Font,
        TextSize = 13,
        TextColor3 = T.Dim,
        TextXAlignment = Enum.TextXAlignment.Left,
        AutoButtonColor = false,
        LayoutOrder = order,
    })
    b.Parent = Sidebar
    round(b, 8)
    local bar = new("Frame", {
        Size = UDim2.new(0, 3, 0, 16),
        Position = UDim2.new(0, 0, 0.5, -8),
        BackgroundColor3 = T.Accent2,
        BorderSizePixel = 0,
        Visible = false,
    })
    bar.Parent = b
    round(bar, 2)

    TabBtns[id] = b
    TabBars[id] = bar
    b.MouseButton1Click:Connect(function()
        if activePopupCloser then pcall(activePopupCloser) activePopupCloser = nil end
        for tid, p in pairs(Pages) do p.Visible = (tid == id) end
        for tid, btn in pairs(TabBtns) do
            local on = (tid == id)
            TweenService:Create(btn, TweenInfo.new(0.15), {
                BackgroundTransparency = on and 0 or 1,
                TextColor3 = on and T.Text or T.Dim,
            }):Play()
            TabBars[tid].Visible = on
        end
    end)
    return page
end

local function place(sec, inst)
    inst.LayoutOrder = #sec:GetChildren() + 1
    inst.Parent = sec
    return inst
end

local function section(page, title)
    local sec = new("Frame", {
        Size = UDim2.new(1, -4, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = T.Panel,
        BorderSizePixel = 0,
    })
    round(sec, 10)
    outline(sec, T.Stroke, 1)
    sec.Parent = page

    local pad = new("UIPadding", {
        PaddingTop = UDim.new(0, 10),
        PaddingBottom = UDim.new(0, 10),
        PaddingLeft = UDim.new(0, 10),
        PaddingRight = UDim.new(0, 10),
    })
    pad.Parent = sec

    local lay = Instance.new("UIListLayout")
    lay.Padding = UDim.new(0, 6)
    lay.SortOrder = Enum.SortOrder.LayoutOrder
    lay.Parent = sec

    if title then
        local h = new("TextLabel", {
            Size = UDim2.new(1, 0, 0, 18),
            BackgroundTransparency = 1,
            Text = string.upper(title),
            Font = T.Bold,
            TextSize = 11,
            TextColor3 = T.Accent2,
            TextXAlignment = Enum.TextXAlignment.Left,
        })
        place(sec, h)
    end
    return sec
end

local ToggleSetters = {}
local ToggleCbs = {}

local function applyFlag(key, v)
    Cfg[key] = v
    for _, fn in ipairs(ToggleSetters[key] or {}) do
        pcall(fn, v)
    end
    local cb = ToggleCbs[key]
    if cb then pcall(cb, v) end
end

local function addToggle(sec, label, key, cb)
    if Cfg[key] == nil then Cfg[key] = false end
    local row = new("Frame", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundColor3 = T.Row,
        BorderSizePixel = 0,
    })
    round(row, 8)
    place(sec, row)

    local lbl = new("TextLabel", {
        Size = UDim2.new(1, -70, 1, 0),
        Position = UDim2.new(0, 12, 0, 0),
        BackgroundTransparency = 1,
        Text = label,
        Font = T.Font,
        TextSize = 13,
        TextColor3 = T.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
    })
    lbl.Parent = row

    local sw = new("Frame", {
        Size = UDim2.new(0, 40, 0, 20),
        Position = UDim2.new(1, -52, 0.5, -10),
        BackgroundColor3 = T.Stroke,
        BorderSizePixel = 0,
    })
    round(sw, 10)
    sw.Parent = row

    local knob = new("Frame", {
        Size = UDim2.new(0, 16, 0, 16),
        Position = UDim2.new(0, 2, 0.5, -8),
        BackgroundColor3 = T.Text,
        BorderSizePixel = 0,
    })
    round(knob, 8)
    knob.Parent = sw

    local btn = new("TextButton", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
    })
    btn.Parent = row

    local function paint(v)
        TweenService:Create(sw, TweenInfo.new(0.18), {
            BackgroundColor3 = v and T.Accent or T.Stroke,
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.18), {
            Position = v and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8),
        }):Play()
    end

    ToggleSetters[key] = ToggleSetters[key] or {}
    table.insert(ToggleSetters[key], paint)
    if cb then ToggleCbs[key] = cb end

    btn.MouseButton1Click:Connect(function()
        applyFlag(key, not Cfg[key])
    end)

    paint(Cfg[key] == true)
    return row
end

local function addButton(sec, text, cb, bg, txtColor)
    local b = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundColor3 = bg or T.Row,
        BorderSizePixel = 0,
        Text = text,
        Font = T.Font,
        TextSize = 13,
        TextColor3 = txtColor or T.Text,
        AutoButtonColor = false,
    })
    round(b, 8)
    place(sec, b)

    b.MouseEnter:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.1), {BackgroundColor3 = bg or T.RowHover}):Play()
    end)
    b.MouseLeave:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.1), {BackgroundColor3 = bg or T.Row}):Play()
    end)
    b.MouseButton1Click:Connect(function()
        pcall(cb)
    end)
    return b
end

local function addLabel(sec, text, color)
    local l = new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Text = text,
        Font = T.Font,
        TextSize = 12,
        TextColor3 = color or T.Dim,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
    })
    place(sec, l)
    return l
end

local function addSlider(sec, label, key, minv, maxv, default, cb)
    Cfg[key] = default
    local row = new("Frame", {
        Size = UDim2.new(1, 0, 0, 46),
        BackgroundColor3 = T.Row,
        BorderSizePixel = 0,
    })
    round(row, 8)
    place(sec, row)

    local lbl = new("TextLabel", {
        Size = UDim2.new(1, -76, 0, 24),
        Position = UDim2.new(0, 12, 0, 4),
        BackgroundTransparency = 1,
        Text = label,
        Font = T.Font,
        TextSize = 13,
        TextColor3 = T.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
    })
    lbl.Parent = row

    local val = new("TextLabel", {
        Size = UDim2.new(0, 64, 0, 24),
        Position = UDim2.new(1, -76, 0, 4),
        BackgroundTransparency = 1,
        Text = tostring(default),
        Font = T.Bold,
        TextSize = 13,
        TextColor3 = T.Accent2,
        TextXAlignment = Enum.TextXAlignment.Right,
    })
    val.Parent = row

    local bar = new("Frame", {
        Size = UDim2.new(1, -24, 0, 6),
        Position = UDim2.new(0, 12, 0, 32),
        BackgroundColor3 = T.Stroke,
        BorderSizePixel = 0,
        Active = true,
    })
    round(bar, 3)
    bar.Parent = row

    local fill = new("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = T.Accent,
        BorderSizePixel = 0,
    })
    round(fill, 3)
    fill.Parent = bar

    local function paint(rel)
        fill.Size = UDim2.new(rel, 0, 1, 0)
    end

    local function applyFromX(x)
        local rel = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
        local v = math.floor(minv + (maxv - minv) * rel + 0.5)
        Cfg[key] = v
        val.Text = tostring(v)
        paint(rel)
        if cb then pcall(cb, v) end
    end

    paint(math.clamp((default - minv) / (maxv - minv), 0, 1))

    local dragging = false
    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            applyFromX(input.Position.X)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            applyFromX(input.Position.X)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    return row
end

local function addDropdown(sec, label, key, options, default, cb)
    Cfg[key] = default
    local row = new("Frame", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundColor3 = T.Row,
        BorderSizePixel = 0,
    })
    round(row, 8)
    place(sec, row)

    local lbl = new("TextLabel", {
        Size = UDim2.new(1, -180, 1, 0),
        Position = UDim2.new(0, 12, 0, 0),
        BackgroundTransparency = 1,
        Text = label,
        Font = T.Font,
        TextSize = 13,
        TextColor3 = T.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
    })
    lbl.Parent = row

    local val = new("TextLabel", {
        Size = UDim2.new(0, 150, 1, 0),
        Position = UDim2.new(1, -162, 0, 0),
        BackgroundTransparency = 1,
        Text = tostring(default),
        Font = T.Bold,
        TextSize = 13,
        TextColor3 = T.Accent2,
        TextXAlignment = Enum.TextXAlignment.Right,
    })
    val.Parent = row

    local btn = new("TextButton", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
    })
    btn.Parent = row

    local popup = nil

    local function closePopup()
        if popup then popup:Destroy() popup = nil end
        if activePopupCloser == closePopup then activePopupCloser = nil end
    end

    local function openPopup()
        if popup then return end
        local h = math.min(#options * 28 + 10, 180)
        local relX = row.AbsolutePosition.X - Main.AbsolutePosition.X
        local relY = row.AbsolutePosition.Y - Main.AbsolutePosition.Y + row.AbsoluteSize.Y + 4
        if relY + h > Main.AbsoluteSize.Y - 4 then
            relY = row.AbsolutePosition.Y - Main.AbsolutePosition.Y - h - 4
        end
        popup = new("ScrollingFrame", {
            Size = UDim2.new(0, row.AbsoluteSize.X, 0, h),
            Position = UDim2.new(0, relX, 0, relY),
            BackgroundColor3 = T.Top,
            BorderSizePixel = 0,
            ScrollBarThickness = 3,
            CanvasSize = UDim2.new(0, 0, #options * 28 + 10, 0),
            ZIndex = 50,
            ClipsDescendants = true,
        })
        round(popup, 8)
        outline(popup, T.Accent, 1)
        popup.Parent = Main
        local lay = Instance.new("UIListLayout")
        lay.Padding = UDim.new(0, 2)
        lay.SortOrder = Enum.SortOrder.LayoutOrder
        lay.Parent = popup
        local pp = new("UIPadding", {
            PaddingTop = UDim.new(0, 4),
            PaddingBottom = UDim.new(0, 4),
            PaddingLeft = UDim.new(0, 4),
            PaddingRight = UDim.new(0, 4),
        })
        pp.Parent = popup

        for i, opt in ipairs(options) do
            local ob = new("TextButton", {
                Size = UDim2.new(1, 0, 0, 24),
                BackgroundColor3 = T.Row,
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Text = "  " .. opt,
                Font = T.Font,
                TextSize = 12,
                TextColor3 = T.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                LayoutOrder = i,
                ZIndex = 51,
                AutoButtonColor = false,
            })
            round(ob, 6)
            ob.Parent = popup
            ob.MouseEnter:Connect(function() ob.BackgroundTransparency = 0 end)
            ob.MouseLeave:Connect(function() ob.BackgroundTransparency = 1 end)
            ob.MouseButton1Click:Connect(function()
                Cfg[key] = opt
                val.Text = tostring(opt)
                closePopup()
                if cb then pcall(cb, opt) end
            end)
        end

        activePopupCloser = closePopup
    end

    btn.MouseButton1Click:Connect(function()
        if popup then closePopup() else openPopup() end
    end)

    return row
end

--=====================================================================
--  NOTIFICATIONS
--=====================================================================
local NotifHolder = new("Frame", {
    Size = UDim2.new(0, 264, 0, 0),
    Position = UDim2.new(1, -284, 0, 58),
    AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundTransparency = 1,
})
NotifHolder.Parent = ScreenGui
do
    local l = Instance.new("UIListLayout")
    l.Padding = UDim.new(0, 6)
    l.SortOrder = Enum.SortOrder.LayoutOrder
    l.HorizontalAlignment = Enum.HorizontalAlignment.Right
    l.Parent = NotifHolder
end

local function notify(t, msg)
    local f = new("Frame", {
        Size = UDim2.new(1, 0, 0, 50),
        BackgroundColor3 = T.Panel,
        BorderSizePixel = 0,
        LayoutOrder = -math.floor(os.clock() * 1000),
    })
    round(f, 10)
    outline(f, T.Accent, 1)
    f.Parent = NotifHolder

    local a = new("TextLabel", {
        Size = UDim2.new(1, -20, 0, 20),
        Position = UDim2.new(0, 10, 0, 6),
        BackgroundTransparency = 1,
        Text = t,
        Font = T.Bold,
        TextSize = 13,
        TextColor3 = T.Accent2,
        TextXAlignment = Enum.TextXAlignment.Left,
    })
    a.Parent = f

    local b = new("TextLabel", {
        Size = UDim2.new(1, -20, 0, 18),
        Position = UDim2.new(0, 10, 0, 26),
        BackgroundTransparency = 1,
        Text = msg,
        Font = T.Font,
        TextSize = 11,
        TextColor3 = T.Dim,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    b.Parent = f

    task.delay(4, function()
        if f and f.Parent then
            TweenService:Create(f, TweenInfo.new(0.3), {BackgroundTransparency = 1}):Play()
            TweenService:Create(a, TweenInfo.new(0.3), {TextTransparency = 1}):Play()
            TweenService:Create(b, TweenInfo.new(0.3), {TextTransparency = 1}):Play()
            task.wait(0.32)
            if f then f:Destroy() end
        end
    end)
end

--=====================================================================
--  STATUS BAR
--=====================================================================
local StatusBar = new("Frame", {
    Size = UDim2.new(1, 0, 0, 26),
    Position = UDim2.new(0, 0, 1, -26),
    BackgroundColor3 = T.Top,
    BorderSizePixel = 0,
})
StatusBar.Parent = Main

local StatusLbl = new("TextLabel", {
    Size = UDim2.new(1, -190, 1, 0),
    Position = UDim2.new(0, 12, 0, 0),
    BackgroundTransparency = 1,
    Text = "Ready.",
    Font = T.Font,
    TextSize = 11,
    TextColor3 = T.Dim,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
})
StatusLbl.Parent = StatusBar

local InfoLbl = new("TextLabel", {
    Size = UDim2.new(0, 170, 1, 0),
    Position = UDim2.new(1, -182, 0, 0),
    BackgroundTransparency = 1,
    Text = "",
    Font = T.Bold,
    TextSize = 11,
    TextColor3 = T.Accent2,
    TextXAlignment = Enum.TextXAlignment.Right,
})
InfoLbl.Parent = StatusBar

--=====================================================================
--  MOBS / ATTACK
--=====================================================================
local function mobMatches(name, filter)
    if not filter then return true end
    return string.find(string.lower(name), string.lower(filter), 1, true) ~= nil
end

local function scanMobs()
    local list = {}
    local seen = {}
    local function add(m)
        if not m or seen[m] or not m:IsA("Model") then return end
        seen[m] = true
        local h = m:FindFirstChildOfClass("Humanoid")
        if not h or h.Health <= 0 then return end
        local r = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("UpperTorso") or m:FindFirstChild("Torso")
        if not r then return end
        list[#list + 1] = {model = m, hum = h, root = r, name = m.Name}
    end
    for _, c in ipairs(workspace:GetChildren()) do
        if c:IsA("Model") then
            add(c)
        elseif c.Name == "Enemies" or c.Name == "NPCs" or c.Name == "Mobs" then
            for _, m in ipairs(c:GetChildren()) do add(m) end
        end
    end
    return list
end

local function nearestMob(filter, radius)
    local h = hrp()
    if not h then return nil end
    local ppos = h.Position
    local best, bd = nil, radius or 200
    for _, m in ipairs(scanMobs()) do
        if mobMatches(m.name, filter) then
            local d = (m.root.Position - ppos).Magnitude
            if d < bd then
                best = m
                bd = d
            end
        end
    end
    return best, bd
end

local function clickAt(pos)
    local cam = workspace.CurrentCamera
    if not cam then return end
    local v, onScreen = cam:WorldToViewportPoint(pos)
    if onScreen then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton1(Vector2.new(v.X, v.Y))
        end)
    end
end

local function bringMobsTo(filter, radius)
    local h = hrp()
    if not h then return end
    for _, m in ipairs(scanMobs()) do
        if mobMatches(m.name, filter) then
            if (m.root.Position - h.Position).Magnitude < (radius or 180) then
                pcall(function()
                    m.root.CFrame = CFrame.new(h.Position + Vector3.new(math.random(-6, 6), 0, math.random(-6, 6)))
                end)
            end
        end
    end
end

local function doAttack(filter)
    local h = hrp()
    if not h then return end
    local mob = nearestMob(filter, Cfg.AttackRange)
    if not mob then return end
    if Cfg.BringMobs then
        if (mob.root.Position - h.Position).Magnitude > 6 then
            pcall(function()
                mob.root.CFrame = CFrame.new(h.Position + h.CFrame.LookVector * 4 + Vector3.new(0, 1, 0))
            end)
        end
    end
    clickAt(mob.root.Position)
    local tool = LP.Character and LP.Character:FindFirstChildOfClass("Tool")
    if tool then
        pcall(function() tool:Activate() end)
    end
end

--=====================================================================
--  FARM  (Quest Loop)
--=====================================================================
local FarmState = {mob = nil, q = nil, idx = nil, killT = 0, lastAccept = 0, status = "Idle"}

local function selectQuest(lvl, sea)
    local best
    for _, q in ipairs(QUESTS) do
        if q.sea == sea and q.lv <= lvl then
            best = q
        end
    end
    if not best then
        for _, q in ipairs(QUESTS) do
            if q.sea == sea then
                best = q
                break
            end
        end
    end
    return best
end

local function farmStep()
    local lvl = getLevel()
    local sea = SEA
    if Cfg.FarmSea == "Sea 1" then
        sea = 1
    elseif Cfg.FarmSea == "Sea 2" then
        sea = 2
    elseif Cfg.FarmSea == "Sea 3" then
        sea = 3
    end

    local q = selectQuest(lvl, sea)
    if not q then
        FarmState.status = "No quest data"
        return
    end

    FarmState.mob = q.mob
    FarmState.q = q.q
    FarmState.idx = q.idx

    local title = questTitle()
    local active = title ~= nil and string.find(string.lower(title), string.lower(q.mob), 1, true) ~= nil

    if active then
        FarmState.status = "Farming " .. q.mob
        local pos = q.mcf or q.npc
        if pos then
            local h = hrp()
            local target = Vector3.new(pos[1], pos[2] + 5, pos[3])
            if h and (h.Position - target).Magnitude > 80 then
                doTp(target)
                task.wait(0.25)
            end
        else
            -- no stored coordinates: jump to the nearest mob with that name
            local m = nearestMob(q.mob, 99999)
            if m then
                doTp(m.root.Position + Vector3.new(0, 5, 0))
                task.wait(0.25)
            end
        end

        if Cfg.AutoQuest then
            FarmState.killT = FarmState.killT + 0.25
            if FarmState.killT >= Cfg.KillSeconds then
                FarmState.killT = 0
                if q.npc then
                    doTp(Vector3.new(q.npc[1], q.npc[2] + 4, q.npc[3]))
                    task.wait(0.4)
                end
                touchObject(findInWorkspace(q.q))
                task.wait(0.3)
                if CommF then pcall(function() CommF:InvokeServer("CompleteQuest") end) end
                task.wait(0.2)
            end
        end
    else
        FarmState.status = "Quest: " .. q.q
        FarmState.killT = 0
        if Cfg.AutoQuest and (os.clock() - FarmState.lastAccept) > 1.5 then
            FarmState.lastAccept = os.clock()
            if q.npc then
                doTp(Vector3.new(q.npc[1], q.npc[2] + 4, q.npc[3]))
                task.wait(0.35)
            end
            touchObject(findInWorkspace(q.q))
            task.wait(0.15)
            startQuest(q.q, q.idx)
            task.wait(0.3)
        end
    end
end

--=====================================================================
--  COLLECT  (Fruits / Candy / Chests / Drops)
--=====================================================================
local FRUIT_NAMES = {}
for _, n in ipairs({
    "Rocket", "Spin", "Blade", "Spring", "Bomb", "Smoke", "Spike", "Flame",
    "Falcon", "Ice", "Sand", "Dark", "Diamond", "Light", "Rubber", "Barrier",
    "Ghost", "Magma", "Quake", "Buddha", "Love", "Spider", "Sound", "Phoenix",
    "Portal", "Rumble", "Pain", "Blizzard", "Gravity", "Mammoth", "T-Rex",
    "Dough", "Shadow", "Venom", "Control", "Spirit", "Dragon", "Leopard",
    "Kitsune", "Yeti", "Gas", "Chop",
}) do
    FRUIT_NAMES[string.lower(n)] = true
end

local function isFruitLike(name)
    local n = string.lower(name)
    if FRUIT_NAMES[n] then return true end
    if string.find(n, "fruit", 1, true) then return true end
    return false
end

local function scanCollectibles()
    local out, seen = {}, {}
    local function check(inst)
        if seen[inst] then return end
        local ln = string.lower(inst.Name)
        local ok = false
        if Cfg.CollectFruits and isFruitLike(inst.Name) then
            ok = true
        elseif Cfg.CollectCandy and string.find(ln, "candy", 1, true) then
            ok = true
        elseif Cfg.CollectChests and string.find(ln, "chest", 1, true) then
            ok = true
        elseif Cfg.CollectDrops and (string.find(ln, "drop", 1, true) or string.find(ln, "money", 1, true)) then
            ok = true
        end
        if ok then
            seen[inst] = true
            out[#out + 1] = inst
        end
    end

    for _, c in ipairs(workspace:GetChildren()) do
        if c:IsA("Model") or c:IsA("Folder") or c:IsA("Tool") or c:IsA("BasePart") then
            check(c)
            for _, g in ipairs(c:GetChildren()) do
                check(g)
                if g:IsA("Model") or g:IsA("Folder") then
                    for _, h2 in ipairs(g:GetChildren()) do
                        check(h2)
                    end
                end
            end
        end
    end
    return out
end

local function firePrompt(prompt)
    if not prompt then return end
    if typeof(fireproximityprompt) == "function" then
        pcall(function() fireproximityprompt(prompt) end)
        return
    end
    pcall(function()
        prompt:InputHoldBegin()
        task.wait(math.max(prompt.HoldDuration or 0, 0.05) + 0.05)
        prompt:InputHoldEnd()
    end)
end

local function collectStep()
    local h = hrp()
    if not h then return end
    if Cfg.AutoFarm and nearestMob(FarmState.mob, 70) then
        return
    end

    local best, bd = nil, nil
    for _, inst in ipairs(scanCollectibles()) do
        local part = inst:IsA("BasePart") and inst or inst:FindFirstChildWhichIsA("BasePart", true)
        if part then
            local d = (part.Position - h.Position).Magnitude
            if not bd or d < bd then
                best = inst
                bd = d
            end
        end
    end
    if not best then return end

    local part = best:IsA("BasePart") and best or best:FindFirstChildWhichIsA("BasePart", true)
    if not part then return end

    doTp(part.Position + Vector3.new(0, 3, 0))
    task.wait(0.12)
    local prompt = best:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt then firePrompt(prompt) end
    local h2 = hrp()
    if h2 and typeof(firetouchinterest) == "function" then
        pcall(function()
            firetouchinterest(h2, part, 0)
            task.wait(0.05)
            firetouchinterest(h2, part, 1)
        end)
    end
end

--=====================================================================
--  ESP
--=====================================================================
local espHolds = {}

local function setHl(inst, color)
    local hl = espHolds[inst]
    if not hl then
        hl = new("Highlight", {
            Name = "KaizenESP",
            FillColor = color,
            OutlineColor = color,
            FillTransparency = 0.55,
            OutlineTransparency = 0.08,
            DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
            Adornee = inst,
        })
        hl.Parent = inst
        espHolds[inst] = hl
    else
        hl.FillColor = color
        hl.OutlineColor = color
    end
end

local function espSync()
    local want = {}

    if Cfg.ESPPlayers then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and p.Character then
                want[p.Character] = T.Green
            end
        end
    end

    if Cfg.ESPMobs then
        local h = hrp()
        if h then
            local n = 0
            for _, m in ipairs(scanMobs()) do
                if n >= 60 then break end
                if (m.root.Position - h.Position).Magnitude < 600 then
                    want[m.model] = T.Red
                    n = n + 1
                end
            end
        end
    end

    if Cfg.ESPFruits or Cfg.ESPChests then
        for _, c in ipairs(workspace:GetChildren()) do
            local ln = string.lower(c.Name)
            if Cfg.ESPFruits and isFruitLike(c.Name) then want[c] = T.Yellow end
            if Cfg.ESPChests and string.find(ln, "chest", 1, true) then want[c] = T.Accent2 end
            for _, g in ipairs(c:GetChildren()) do
                local gl = string.lower(g.Name)
                if Cfg.ESPFruits and isFruitLike(g.Name) then want[g] = T.Yellow end
                if Cfg.ESPChests and string.find(gl, "chest", 1, true) then want[g] = T.Accent2 end
            end
        end
    end

    for inst, color in pairs(want) do
        if inst and inst.Parent then
            setHl(inst, color)
        end
    end

    local remove = {}
    for inst, hl in pairs(espHolds) do
        if not want[inst] or not inst.Parent then
            remove[#remove + 1] = inst
        end
    end
    for _, inst in ipairs(remove) do
        local hl = espHolds[inst]
        if hl then hl:Destroy() end
        espHolds[inst] = nil
    end
end

--=====================================================================
--  MISC HELPERS
--=====================================================================
local FB_ORIG = {
    Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    GlobalShadows = Lighting.GlobalShadows,
    FogEnd = Lighting.FogEnd,
    FogStart = Lighting.FogStart,
    ClockTime = Lighting.ClockTime,
    Brightness = Lighting.Brightness,
}

local function applyFullbright(on)
    if on then
        Lighting.Ambient = Color3.fromRGB(178, 178, 178)
        Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 100000
        Lighting.FogStart = 0
        Lighting.ClockTime = 12
        Lighting.Brightness = 2
    else
        for k, v in pairs(FB_ORIG) do
            pcall(function() Lighting[k] = v end)
        end
    end
end

local function applyFps(on)
    pcall(function()
        if on then
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        else
            settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic
        end
    end)
end

local function serverHop()
    local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100"
    local ok, res = pcall(function() return game:HttpGet(url) end)
    if not ok or not res then
        notify("Server Hop", "Could not fetch server list")
        return
    end
    local ok2, data = pcall(function() return HttpService:JSONDecode(res) end)
    if not ok2 or not data then
        notify("Server Hop", "Bad response")
        return
    end
    local ids = {}
    for _, s in ipairs(data.data or {}) do
        if s.id and s.id ~= game.JobId and (tonumber(s.playing) or 0) < (tonumber(s.maxPlayers) or 10) then
            ids[#ids + 1] = s.id
        end
    end
    if #ids == 0 then
        notify("Server Hop", "No open server found")
        return
    end
    local job = ids[math.random(1, #ids)]
    notify("Server Hop", "Joining server...")
    pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, job, LP) end)
end

local function rejoin()
    pcall(function() TeleportService:Teleport(game.PlaceId, LP) end)
end

local function unloadAll()
    pcall(function()
        if getgenv then getgenv().KaizenHubLoaded = nil end
    end)
    ScreenGui:Destroy()
end

local START_KEYS = {
    "AutoFarm", "AutoQuest", "AutoAttack", "BringMobs",
    "AutoSkill", "AutoHaki", "AutoStats",
    "CollectFruits", "CollectCandy", "CollectChests", "CollectDrops",
    "AntiAFK",
}

--=====================================================================
--  BUILD  UI  PAGES
--=====================================================================

-- ---------------- MAIN ----------------
local StatLbl, QuestLbl
local pMain = makeTab("Main", "Main", 1)
do
    local sec = section(pMain, "Status")
    StatLbl = addLabel(sec, "Level: -   |   Belly: -   |   Sea: -", T.Text)
    QuestLbl = addLabel(sec, "Quest: idle", T.Dim)
end

do
    local sec = section(pMain, "One Click")
    addButton(sec, "START FROM ZERO  (Level + Quests + Fruits)", function()
        for _, k in ipairs(START_KEYS) do
            applyFlag(k, true)
        end
        notify("Kaizen Hub", "Started everything from zero.")
    end, T.Green, Color3.fromRGB(8, 16, 10))

    addButton(sec, "STOP EVERYTHING", function()
        for _, k in ipairs(START_KEYS) do
            applyFlag(k, false)
        end
        notify("Kaizen Hub", "Everything stopped.")
    end, Color3.fromRGB(72, 30, 40), T.Text)

    addButton(sec, "Teleport To My Quest Area", function()
        local q = selectQuest(getLevel(), SEA)
        if not q then return end
        local pos = q.mcf or q.npc
        if pos then
            doTp(Vector3.new(pos[1], pos[2] + 5, pos[3]))
            notify("Teleport", "Sent to " .. q.mob)
        end
    end, T.Row, T.Text)
end

do
    local sec = section(pMain, "Quick Toggles")
    addToggle(sec, "Auto Farm (Quest + Level)", "AutoFarm")
    addToggle(sec, "Auto Attack", "AutoAttack")
    addToggle(sec, "Auto Collect Fruits", "CollectFruits")
    addToggle(sec, "Anti AFK", "AntiAFK")
end

-- ---------------- FARM ----------------
local pFarm = makeTab("Farm", "Farm", 2)
do
    local sec = section(pFarm, "Auto Farm")
    addToggle(sec, "Auto Farm (Quests + Level)", "AutoFarm")
    addToggle(sec, "Auto Accept / Complete Quests", "AutoQuest")
    addToggle(sec, "Auto Attack Mobs", "AutoAttack")
    addToggle(sec, "Bring Mobs To You", "BringMobs")
end

do
    local sec = section(pFarm, "Skills + Stats")
    addToggle(sec, "Auto Skill (Z X C V F)", "AutoSkill")
    addToggle(sec, "Auto Haki (Buso)", "AutoHaki")
    addToggle(sec, "Auto Allocate Stat Points", "AutoStats")
    addDropdown(sec, "Stat", "StatPick", {"Melee", "Sword", "Gun", "Fruit", "Defense"}, "Melee")
end

do
    local sec = section(pFarm, "Tuning")
    addDropdown(sec, "Farm Sea", "FarmSea", {"Auto", "Sea 1", "Sea 2", "Sea 3"}, "Auto")
    addSlider(sec, "Kill Time / Turn In (sec)", "KillSeconds", 5, 90, 20)
    addSlider(sec, "Attack Delay (sec)", "AttackDelay", 0.05, 0.5, 0.12)
    addSlider(sec, "Attack Range", "AttackRange", 10, 250, 60)
    addSlider(sec, "Skill Delay (sec)", "SkillDelay", 0.1, 3, 0.8)
end

do
    local sec = section(pFarm, "Actions")
    addButton(sec, "Teleport To Quest Area", function()
        local q = selectQuest(getLevel(), SEA)
        if q then
            local pos = q.mcf or q.npc
            if pos then doTp(Vector3.new(pos[1], pos[2] + 5, pos[3])) end
        end
    end)
    addButton(sec, "Teleport To Quest NPC", function()
        local q = selectQuest(getLevel(), SEA)
        if q and q.npc then
            doTp(Vector3.new(q.npc[1], q.npc[2] + 4, q.npc[3]))
        end
    end)
    addLabel(sec, "Farm uses a 110-quest database (Sea 1-3) with real NPC + mob positions.", T.Dim)
end

-- ---------------- COLLECT ----------------
local pCollect = makeTab("Collect", "Collect", 3)
do
    local sec = section(pCollect, "Auto Collect")
    addToggle(sec, "Collect Dropped Fruits", "CollectFruits")
    addToggle(sec, "Collect Candy", "CollectCandy")
    addToggle(sec, "Collect Chests", "CollectChests")
    addToggle(sec, "Collect Drops / Money", "CollectDrops")
end

do
    local sec = section(pCollect, "Actions")
    addButton(sec, "Collect Now (one pass)", function()
        collectStep()
    end)
    addLabel(sec, "Turns on: any fruit on the ground, candy, chests and money drops within reach are taken automatically.", T.Dim)
    addLabel(sec, "While Auto Farm is ON, killing mobs has priority over looting.", T.Dim)
end

-- ---------------- TELEPORT ----------------
local pTp = makeTab("Teleport", "Teleport", 4)
do
    local function islandSection(title, sea)
        local sec = section(pTp, title)
        for _, isl in ipairs(ISLANDS) do
            if isl.sea == sea then
                addButton(sec, isl.name, function()
                    doTp(Vector3.new(isl.pos[1], isl.pos[2], isl.pos[3]))
                    notify("Teleport", isl.name)
                end)
            end
        end
        return sec
    end
    islandSection("Sea 1 Islands", 1)
    islandSection("Sea 2 Islands", 2)
    islandSection("Sea 3 Islands", 3)

    local sec = section(pTp, "Sea Travel")
    addButton(sec, "Travel To Sea 2 (Dressrosa)", function()
        if CommF then pcall(function() CommF:InvokeServer("TravelDressrosa") end) end
    end)
    addButton(sec, "Travel To Sea 3 (Zou)", function()
        if CommF then pcall(function() CommF:InvokeServer("TravelZou") end) end
    end)
    addButton(sec, "Rejoin Server", rejoin)
end

-- ---------------- VISUALS ----------------
local pVis = makeTab("Visuals", "Visuals", 5)
do
    local sec = section(pVis, "ESP")
    addToggle(sec, "ESP Players", "ESPPlayers")
    addToggle(sec, "ESP Mobs", "ESPMobs")
    addToggle(sec, "ESP Fruits", "ESPFruits")
    addToggle(sec, "ESP Chests", "ESPChests")
end
do
    local sec = section(pVis, "Graphics")
    addToggle(sec, "Fullbright", "Fullbright", function(v) applyFullbright(v) end)
    addToggle(sec, "FPS Boost (Low Quality)", "FpsBoost", function(v) applyFps(v) end)
    addLabel(sec, "ESP = highlights (works on PC and mobile).", T.Dim)
end

-- ---------------- MISC ----------------
local pMisc = makeTab("Misc", "Misc", 6)
do
    local sec = section(pMisc, "Movement")
    addToggle(sec, "Speed Hack", "SpeedOn")
    addSlider(sec, "Walk Speed", "SpeedVal", 16, 400, 120)
    addToggle(sec, "Jump Power", "JumpOn")
    addSlider(sec, "Jump Value", "JumpVal", 50, 500, 150)
    addToggle(sec, "Noclip (walk through walls)", "Noclip")
    addToggle(sec, "Fly (WASD + Space / L-Ctrl)", "Fly")
    addSlider(sec, "Fly Speed", "FlySpeed", 20, 400, 60)
    addToggle(sec, "Smooth Teleport (Tween)", "TweenTp")
end
do
    local sec = section(pMisc, "Combat Extras")
    addToggle(sec, "Aimbot (camera lock on nearest player)", "Aimbot")
    addSlider(sec, "Aimbot Range", "AimbotRange", 50, 1000, 300)
end
do
    local sec = section(pMisc, "Server")
    addToggle(sec, "Anti AFK", "AntiAFK")
    addButton(sec, "Server Hop (find low player server)", serverHop)
    addButton(sec, "Rejoin Server", rejoin)
    addButton(sec, "Unload Kaizen Hub", unloadAll, Color3.fromRGB(72, 30, 40), T.Text)
end
do
    local sec = section(pMisc, "About")
    addLabel(sec, "Kaizen Hub v1.0  •  Blox Fruits  •  Toggle menu with RightShift", T.Dim)
    addLabel(sec, "Auto Farm: 110 quests / Sea 1-3 with real NPC + mob coordinates.", T.Dim)
end

--=====================================================================
--  LOOPS
--=====================================================================

-- // status HUD
task.spawn(function()
    while task.wait(0.5) do
        local pcallOk = pcall(function()
            local lvl = getLevel()
            local bel = getBelly()
            local q = selectQuest(lvl, SEA)
            if StatLbl then
                StatLbl.Text = string.format("Level: %s   |   Belly: %s   |   Sea: %d", tostring(lvl), fmt(bel), SEA)
            end
            if QuestLbl then
                local title = questTitle()
                if title and #title > 0 then
                    QuestLbl.Text = "Quest: " .. title
                elseif q then
                    QuestLbl.Text = "Quest: none  (next: " .. q.q .. " / " .. q.mob .. ")"
                else
                    QuestLbl.Text = "Quest: none"
                end
            end
            InfoLbl.Text = string.format("Lv %s  |  Sea %d", tostring(lvl), SEA)
            StatusLbl.Text = Cfg.AutoFarm and FarmState.status or "Idle"
        end)
    end
end)

-- // farm loop
task.spawn(function()
    while true do
        task.wait(0.25)
        if Cfg.AutoFarm then
            pcall(farmStep)
            StatusLbl.Text = FarmState.status
        end
    end
end)

-- // attack loop
task.spawn(function()
    local lastBring = 0
    while true do
        local delay = tonumber(Cfg.AttackDelay) or 0.12
        task.wait(math.max(0.05, delay))
        if Cfg.AutoAttack then
            local filter = nil
            if Cfg.AutoFarm and FarmState.mob then filter = FarmState.mob end
            pcall(function() doAttack(filter) end)
            if Cfg.BringMobs and os.clock() - lastBring > 0.4 then
                lastBring = os.clock()
                pcall(function() bringMobsTo(filter, Cfg.AttackRange) end)
            end
        end
    end
end)

-- // skill loop
task.spawn(function()
    local keys = {Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V, Enum.KeyCode.F}
    while true do
        task.wait(0.2)
        if Cfg.AutoSkill then
            for _, k in ipairs(keys) do
                pcall(function()
                    VirtualInputManager:SendKeyEvent(true, k, false, game)
                    task.wait(0.03)
                    VirtualInputManager:SendKeyEvent(false, k, false, game)
                end)
                task.wait((tonumber(Cfg.SkillDelay) or 0.8) / #keys)
            end
        end
    end
end)

-- // haki loop
task.spawn(function()
    while true do
        task.wait(5)
        if Cfg.AutoHaki and CommF then
            pcall(function()
                local on = LP.Character and LP.Character:GetAttribute("Buso")
                if not on then
                    CommF:InvokeServer("Buso")
                end
            end)
        end
    end
end)

-- // stat loop
task.spawn(function()
    while true do
        task.wait(1.5)
        if Cfg.AutoStats and CommF then
            pcall(function()
                for _ = 1, 3 do
                    CommF:InvokeServer("AddPoint", Cfg.StatPick, 1)
                end
            end)
        end
    end
end)

-- // collect loop
task.spawn(function()
    while true do
        task.wait(0.8)
        if Cfg.CollectFruits or Cfg.CollectCandy or Cfg.CollectChests or Cfg.CollectDrops then
            pcall(collectStep)
        end
    end
end)

-- // esp loop
task.spawn(function()
    while true do
        task.wait(0.9)
        if Cfg.ESPPlayers or Cfg.ESPMobs or Cfg.ESPFruits or Cfg.ESPChests or next(espHolds) ~= nil then
            pcall(espSync)
        end
    end
end)

-- // aimbot loop
task.spawn(function()
    while true do
        task.wait(0.05)
        if Cfg.Aimbot then
            pcall(function()
                local cam = workspace.CurrentCamera
                local h = hrp()
                if not cam or not h then return end
                local best, bd = nil, tonumber(Cfg.AimbotRange) or 300
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= LP and p.Character then
                        local r = p.Character:FindFirstChild("HumanoidRootPart")
                        local hm = p.Character:FindFirstChildOfClass("Humanoid")
                        if r and hm and hm.Health > 0 then
                            local d = (r.Position - h.Position).Magnitude
                            if d < bd then
                                best = r
                                bd = d
                            end
                        end
                    end
                end
                if best then
                    cam.CFrame = CFrame.lookAt(cam.CFrame.Position, best.Position)
                end
            end)
        end
    end
end)

-- // anti afk
LP.Idled:Connect(function()
    if Cfg.AntiAFK then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end)

-- // movement heartbeat
local speedApplied = false
local jumpApplied = false
local flyActive = false

RunService.Heartbeat:Connect(function(dt)
    local hm = hum()
    if hm then
        if Cfg.SpeedOn then
            hm.WalkSpeed = tonumber(Cfg.SpeedVal) or 120
            speedApplied = true
        elseif speedApplied then
            hm.WalkSpeed = 16
            speedApplied = false
        end

        if Cfg.JumpOn then
            hm.UseJumpPower = true
            hm.JumpPower = tonumber(Cfg.JumpVal) or 150
            jumpApplied = true
        elseif jumpApplied then
            hm.UseJumpPower = true
            hm.JumpPower = 50
            jumpApplied = false
        end
    end

    if Cfg.Noclip then
        local c = LP.Character
        if c then
            for _, v in ipairs(c:GetDescendants()) do
                if v:IsA("BasePart") and v.CanCollide then
                    v.CanCollide = false
                end
            end
        end
    end

    if Cfg.Fly then
        local h = hrp()
        local cam = workspace.CurrentCamera
        if h and cam and hm then
            if not flyActive then
                flyActive = true
                hm.PlatformStand = true
            end
            local dir = Vector3.new()
            local look = cam.CFrame.LookVector
            local right = cam.CFrame.RightVector
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir = dir + look end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir = dir - look end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir = dir - right end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir = dir + right end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0, 1, 0) end
            if dir.Magnitude > 0 then
                h.CFrame = h.CFrame + dir.Unit * (tonumber(Cfg.FlySpeed) or 60) * dt
            end
        end
    elseif flyActive then
        flyActive = false
        if hm then hm.PlatformStand = false end
    end
end)

--=====================================================================
--  BOOT
--=====================================================================
TabBtns["Main"].MouseButton1Click:Fire()
notify("Kaizen Hub", "Loaded — press RightShift to hide/show")

if getgenv then
    getgenv().KaizenHubUnload = unloadAll
end
