--========================================================
-- KJ | DARK RAINBOW - REWORKED
-- LocalScript | Mobile + PC
--========================================================

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")
local MarketplaceService = game:GetService("MarketplaceService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("KJ")
if old then old:Destroy() end

-- THEME
local Theme = {
    Accent = Color3.fromRGB(164, 92, 255),
    Accent2 = Color3.fromRGB(75, 220, 255),
    Background = Color3.fromRGB(12, 10, 19),
    Panel = Color3.fromRGB(25, 20, 36),
    Card = Color3.fromRGB(36, 28, 51),
    Text = Color3.fromRGB(248, 244, 255),
    Muted = Color3.fromRGB(185, 171, 207),
    Danger = Color3.fromRGB(220, 65, 92),
    Success = Color3.fromRGB(76, 205, 145),
}

local speed, jump = 16, 50
local humanoid
local checkpoint
local afk = false
local lowGraphics = false
local protectionEnabled = false
local xp, coins = 0, 0
local history, favorites = {}, {}
local savedSpeed, savedJump = 16, 50
local rainbowEnabled = true
local connections = {}
local pageButtons = {}
local currentPage = "Dashboard"
local sessionStartedAt = os.clock()
local placeTitle = game.Name
local dashboardPlaceTitleLabel
local originalMaterials = {}

local function track(connection)
    table.insert(connections, connection)
    return connection
end

local function make(className, props, parent)
    local obj = Instance.new(className)
    for key, value in pairs(props or {}) do
        obj[key] = value
    end
    obj.Parent = parent
    return obj
end

local function corner(obj, radius)
    make("UICorner", {CornerRadius = UDim.new(0, radius or 10)}, obj)
end

local function stroke(obj, color, thickness, transparency)
    return make("UIStroke", {
        Color = color or Theme.Accent,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
    }, obj)
end

local function addGradient(obj, a, b, rotation)
    make("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, a or Theme.Accent),
            ColorSequenceKeypoint.new(1, b or Theme.Accent2),
        }),
        Rotation = rotation or 0,
    }, obj)
end

local gui = make("ScreenGui", {
    Name = "KJ",
    ResetOnSpawn = false,
    IgnoreGuiInset = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local main = make("Frame", {
    Name = "Main",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Size = UDim2.new(0.94, 0, 0.82, 0),
    Position = UDim2.new(0.5, 0, 0.5, 0),
    BackgroundColor3 = Theme.Background,
    BorderSizePixel = 0,
    ClipsDescendants = true,
}, gui)
corner(main, 16)
local mainStroke = stroke(main, Theme.Accent, 2, 0.05)

make("UISizeConstraint", {
    MinSize = Vector2.new(310, 350),
    MaxSize = Vector2.new(760, 560),
}, main)

-- HEADER
local header = make("Frame", {
    Size = UDim2.new(1, 0, 0, 54),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
}, main)
addGradient(header, Color3.fromRGB(47, 28, 75), Color3.fromRGB(22, 38, 57), 0)
make("TextLabel", {
    Size = UDim2.new(1, -130, 1, 0),
    Position = UDim2.fromOffset(16, 0),
    BackgroundTransparency = 1,
    Text = "KJ  |  DARK RAINBOW",
    TextColor3 = Theme.Text,
    Font = Enum.Font.GothamBlack,
    TextSize = 18,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local minimize = make("TextButton", {
    Size = UDim2.fromOffset(34, 32),
    Position = UDim2.new(1, -78, 0, 11),
    BackgroundColor3 = Theme.Accent,
    Text = "—",
    TextColor3 = Theme.Text,
    Font = Enum.Font.GothamBold,
    TextSize = 18,
    AutoButtonColor = true,
}, header)
corner(minimize, 8)

local close = make("TextButton", {
    Size = UDim2.fromOffset(34, 32),
    Position = UDim2.new(1, -38, 0, 11),
    BackgroundColor3 = Theme.Danger,
    Text = "×",
    TextColor3 = Theme.Text,
    Font = Enum.Font.GothamBold,
    TextSize = 20,
    AutoButtonColor = true,
}, header)
corner(close, 8)

local reopen = make("TextButton", {
    Size = UDim2.fromOffset(52, 52),
    Position = UDim2.new(0, 16, 0.5, -26),
    BackgroundColor3 = Theme.Accent,
    Text = "KJ",
    TextColor3 = Theme.Text,
    Font = Enum.Font.GothamBlack,
    TextSize = 17,
    Visible = false,
}, gui)
corner(reopen, 26)
stroke(reopen, Theme.Accent2, 2)

minimize.Activated:Connect(function()
    main.Visible = false
    reopen.Visible = true
end)
reopen.Activated:Connect(function()
    main.Visible = true
    reopen.Visible = false
end)
close.Activated:Connect(function()
    for _, connection in ipairs(connections) do
        pcall(function() connection:Disconnect() end)
    end
    gui:Destroy()
end)

-- DRAG: header and compact reopen button
local function makeDraggable(handle, target)
    local dragging, dragInput, dragStart, startPos = false, nil, nil, nil
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = target.Position
            dragInput = input
        end
    end)
    handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    track(UIS.InputChanged:Connect(function(input)
        if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseMovement) then
            local delta = input.Position - dragStart
            target.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end))
    track(UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))
end
makeDraggable(header, main)
makeDraggable(reopen, reopen)

-- PROFILE STRIP
local profile = make("Frame", {
    Size = UDim2.new(1, -24, 0, 72),
    Position = UDim2.fromOffset(12, 64),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
}, main)
corner(profile, 12)

local avatar = make("ImageLabel", {
    Size = UDim2.fromOffset(52, 52),
    Position = UDim2.fromOffset(10, 10),
    BackgroundColor3 = Theme.Card,
    BackgroundTransparency = 0,
    Image = "",
}, profile)
corner(avatar, 26)

task.spawn(function()
    local ok, image = pcall(function()
        return Players:GetUserThumbnailAsync(
            player.UserId,
            Enum.ThumbnailType.HeadShot,
            Enum.ThumbnailSize.Size150x150
        )
    end)
    if ok and avatar.Parent then avatar.Image = image end
end)

make("TextLabel", {
    Size = UDim2.new(0.55, 0, 0, 24),
    Position = UDim2.fromOffset(72, 10),
    BackgroundTransparency = 1,
    Text = player.DisplayName,
    TextColor3 = Theme.Text,
    Font = Enum.Font.GothamBold,
    TextSize = 16,
    TextXAlignment = Enum.TextXAlignment.Left,
}, profile)

make("TextLabel", {
    Size = UDim2.new(0.55, 0, 0, 20),
    Position = UDim2.fromOffset(72, 34),
    BackgroundTransparency = 1,
    Text = "@" .. player.Name,
    TextColor3 = Theme.Muted,
    Font = Enum.Font.Gotham,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
}, profile)

local gameIconImage = ""
if game.GameId and game.GameId > 0 then
    gameIconImage = "rbxthumb://type=GameIcon&id=" .. tostring(game.GameId) .. "&w=150&h=150"
end

local statsLabel = make("TextLabel", {
    Size = UDim2.new(0.22, -8, 1, 0),
    Position = UDim2.new(0.78, 0, 0, 0),
    BackgroundTransparency = 1,
    Text = "FPS: --\nPING: --",
    TextColor3 = Theme.Accent2,
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Right,
}, profile)

task.spawn(function()
    local ok, info = pcall(function()
        return MarketplaceService:GetProductInfo(game.PlaceId)
    end)
    if ok and info and info.Name then
        placeTitle = info.Name
        if dashboardPlaceTitleLabel and dashboardPlaceTitleLabel.Parent then
            dashboardPlaceTitleLabel.Text = placeTitle
        end
    end
end)

-- BODY / NAVIGATION
local body = make("Frame", {
    Size = UDim2.new(1, -24, 1, -150),
    Position = UDim2.fromOffset(12, 144),
    BackgroundTransparency = 1,
}, main)

local sidebar = make("ScrollingFrame", {
    Size = UDim2.new(0, 145, 1, 0),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = Theme.Accent,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(),
}, body)
corner(sidebar, 12)

local content = make("ScrollingFrame", {
    Size = UDim2.new(1, -155, 1, 0),
    Position = UDim2.fromOffset(155, 0),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = Theme.Accent2,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(),
}, body)
corner(content, 12)

local sidePadding = make("UIPadding", {
    PaddingTop = UDim.new(0, 8),
    PaddingLeft = UDim.new(0, 7),
    PaddingRight = UDim.new(0, 7),
    PaddingBottom = UDim.new(0, 8),
}, sidebar)
local sideLayout = make("UIListLayout", {
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, sidebar)

local contentPadding = make("UIPadding", {
    PaddingTop = UDim.new(0, 10),
    PaddingLeft = UDim.new(0, 10),
    PaddingRight = UDim.new(0, 10),
    PaddingBottom = UDim.new(0, 12),
}, content)
local contentLayout = make("UIListLayout", {
    Padding = UDim.new(0, 8),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, content)

local function clearContent()
    for _, child in ipairs(content:GetChildren()) do
        if child:IsA("GuiObject") and child ~= contentPadding and child ~= contentLayout then
            child:Destroy()
        end
    end
    content.CanvasPosition = Vector2.zero
end

local function notify(message, good)
    local toast = make("TextLabel", {
        Size = UDim2.new(0, 260, 0, 42),
        Position = UDim2.new(0.5, -130, 0, 18),
        BackgroundColor3 = good == false and Theme.Danger or Theme.Accent,
        Text = message,
        TextColor3 = Theme.Text,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        TextWrapped = true,
        ZIndex = 30,
    }, gui)
    corner(toast, 10)
    stroke(toast, Theme.Accent2, 1)
    task.delay(2.4, function()
        if toast.Parent then toast:Destroy() end
    end)
end

local function label(text, height)
    return make("TextLabel", {
        Size = UDim2.new(1, -4, 0, height or 30),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = Theme.Text,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, content)
end

local function button(text, callback, color)
    local b = make("TextButton", {
        Size = UDim2.new(1, -4, 0, 38),
        BackgroundColor3 = color or Theme.Card,
        Text = text,
        TextColor3 = Theme.Text,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextWrapped = true,
        AutoButtonColor = true,
    }, content)
    corner(b, 9)
    stroke(b, Theme.Accent, 1, 0.55)
    b.Activated:Connect(callback)
    return b
end

local function setActivePage(name)
    currentPage = name
    for pageName, nav in pairs(pageButtons) do
        nav.BackgroundColor3 = pageName == name and Theme.Accent or Theme.Card
    end
end

local function section(name, callback)
    local b = make("TextButton", {
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = Theme.Card,
        Text = name,
        TextColor3 = Theme.Text,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextWrapped = true,
        AutoButtonColor = true,
    }, sidebar)
    corner(b, 8)
    pageButtons[name] = b
    b.Activated:Connect(function()
        setActivePage(name)
        callback()
    end)
end

-- CHARACTER / MOVEMENT
local function applyMovement()
    if humanoid then
        humanoid.WalkSpeed = speed
        humanoid.UseJumpPower = true
        humanoid.JumpPower = jump
    end
end

local function updateCharacter(character)
    humanoid = character:WaitForChild("Humanoid", 10)
    applyMovement()
end

if player.Character then task.spawn(updateCharacter, player.Character) end
track(player.CharacterAdded:Connect(updateCharacter))

local function setSpeed(value)
    speed = math.clamp(math.floor(value + 0.5), 0, 100)
    if humanoid then humanoid.WalkSpeed = speed end
end

local function setJump(value)
    jump = math.clamp(math.floor(value + 0.5), 0, 200)
    if humanoid then
        humanoid.UseJumpPower = true
        humanoid.JumpPower = jump
    end
end

local function makeSlider(title, minimum, maximum, getValue, setter, defaultValue)
    local box = make("Frame", {
        Size = UDim2.new(1, -4, 0, 96),
        BackgroundColor3 = Theme.Card,
        BorderSizePixel = 0,
    }, content)
    corner(box, 10)
    stroke(box, Theme.Accent, 1, 0.7)

    local valueLabel = make("TextLabel", {
        Size = UDim2.new(1, -80, 0, 25),
        Position = UDim2.fromOffset(10, 5),
        BackgroundTransparency = 1,
        Text = title .. ": " .. getValue(),
        TextColor3 = Theme.Text,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, box)

    local reset = make("TextButton", {
        Size = UDim2.fromOffset(52, 24),
        Position = UDim2.new(1, -62, 0, 5),
        BackgroundColor3 = Theme.Accent,
        Text = "RESET",
        TextColor3 = Theme.Text,
        Font = Enum.Font.GothamBold,
        TextSize = 9,
    }, box)
    corner(reset, 7)

    local trackBar = make("Frame", {
        Size = UDim2.new(1, -28, 0, 10),
        Position = UDim2.fromOffset(14, 43),
        BackgroundColor3 = Color3.fromRGB(75, 65, 88),
    }, box)
    corner(trackBar, 8)

    local function ratio()
        return math.clamp((getValue() - minimum) / (maximum - minimum), 0, 1)
    end

    local fill = make("Frame", {
        Size = UDim2.new(ratio(), 0, 1, 0),
        BackgroundColor3 = Theme.Accent,
    }, trackBar)
    corner(fill, 8)
    addGradient(fill, Theme.Accent, Theme.Accent2)

    local knob = make("Frame", {
        Size = UDim2.fromOffset(18, 18),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(ratio(), 0, 0.5, 0),
        BackgroundColor3 = Theme.Text,
    }, trackBar)
    corner(knob, 9)
    stroke(knob, Theme.Accent, 2)

    local function refresh()
        local r = ratio()
        valueLabel.Text = title .. ": " .. getValue()
        fill.Size = UDim2.new(r, 0, 1, 0)
        knob.Position = UDim2.new(r, 0, 0.5, 0)
    end

    local function updateAt(x)
        if trackBar.AbsoluteSize.X <= 0 then return end
        local r = math.clamp((x - trackBar.AbsolutePosition.X) / trackBar.AbsoluteSize.X, 0, 1)
        setter(minimum + r * (maximum - minimum))
        refresh()
    end

    local active = false
    local function begin(input)
        active = true
        updateAt(input.Position.X)
    end

    trackBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            begin(input)
        end
    end)

    track(knob.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            begin(input)
        end
    end))

    local moveConnection = UIS.InputChanged:Connect(function(input)
        if active and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
            updateAt(input.Position.X)
        end
    end)
    local endConnection = UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            active = false
        end
    end)
    box.Destroying:Connect(function()
        moveConnection:Disconnect()
        endConnection:Disconnect()
    end)

    reset.Activated:Connect(function()
        setter(defaultValue)
        refresh()
    end)
end

local function showMovement()
    clearContent()
    label("MOVEMENT CENTER  /  LOCAL SETTINGS", 32)
    makeSlider("Walk Speed", 0, 100, function() return speed end, setSpeed, 16)
    makeSlider("Jump Power", 0, 200, function() return jump end, setJump, 50)
    button("Reset Movement", function()
        setSpeed(16)
        setJump(50)
        showMovement()
        notify("Movement values reset")
    end)
    label("Values apply to your local character. Game servers may override them.", 42)
end

-- PROTECTION (ATTRIBUTE ONLY; NOT SERVER SECURITY)
local function showProtection()
    clearContent()
    label("PROTECTION CENTER", 32)
    button("Toggle Local Protection Flag", function()
        protectionEnabled = not protectionEnabled
        player:SetAttribute("KJ_Protection", protectionEnabled)
        notify(protectionEnabled and "Local flag enabled" or "Local flag disabled")
        showProtection()
    end)
    label("Status: " .. (protectionEnabled and "ON" or "OFF"))
    label("This is a local attribute only. It does not prevent damage or protect the server.", 52)
end

-- PLAYER LIST (DISPLAY ONLY)
local function showPlayers()
    clearContent()
    label("PLAYER LIST", 32)
    local list = Players:GetPlayers()
    table.sort(list, function(a, b) return a.DisplayName:lower() < b.DisplayName:lower() end)
    for _, target in ipairs(list) do
        if target ~= player then
            button(target.DisplayName .. "  |  @" .. target.Name, function()
                notify("Player: " .. target.Name)
            end)
        end
    end
    if #list <= 1 then label("No other players in this server.") end
    button("Refresh Player List", showPlayers)
end

-- CHECKPOINT
local function showCheckpoints()
    clearContent()
    label("CHECKPOINTS", 32)
    button("Save Current Position", function()
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if root then
            checkpoint = root.CFrame
            notify("Checkpoint saved")
        else
            notify("Character not ready", false)
        end
    end)
    button("Return to Checkpoint", function()
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if root and checkpoint then
            root.CFrame = checkpoint
            notify("Returned to saved checkpoint")
        else
            notify("No checkpoint saved", false)
        end
    end)
    label("Checkpoint is temporary and lasts only while this script is running.", 42)
end

-- AFK / REJOIN
local function showAFK()
    clearContent()
    label("AFK CENTER", 32)
    button("Toggle AFK Status", function()
        afk = not afk
        player:SetAttribute("KJ_AFK", afk)
        notify(afk and "AFK status ON" or "AFK status OFF")
        showAFK()
    end)
    label("Status: " .. (afk and "AFK" or "ACTIVE"))
    button("Rejoin Information", function()
        notify("Automatic rejoin is not enabled in this LocalScript.")
    end)
end

-- MUSIC
local currentSound
local function showMusic()
    clearContent()
    label("MUSIC CENTER", 32)
    label("Use only audio assets you own or are allowed to play.", 40)
    button("Stop KJ Music", function()
        if currentSound then
            currentSound:Stop()
            currentSound:Destroy()
            currentSound = nil
        end
        notify("Music stopped")
    end)
    button("Audio Setup Info", function()
        notify("Set an authorized audio asset ID in your own script.")
    end)
end

-- PERFORMANCE
local function showPerformance()
    clearContent()
    label("PERFORMANCE CENTER", 32)
    button("Toggle Low Graphics", function()
        lowGraphics = not lowGraphics
        Lighting.GlobalShadows = not lowGraphics
        for _, item in ipairs(workspace:GetDescendants()) do
            if item:IsA("BasePart") then
                if lowGraphics then
                    if originalMaterials[item] == nil then
                        originalMaterials[item] = item.Material
                    end
                    item.Material = Enum.Material.Plastic
                elseif originalMaterials[item] ~= nil then
                    item.Material = originalMaterials[item]
                    originalMaterials[item] = nil
                end
            end
        end
        notify(lowGraphics and "Reduced local graphics" or "Original materials restored")
        showPerformance()
    end)
    label("Low Graphics: " .. (lowGraphics and "ON" or "OFF"))
    label("This changes local visual settings; it cannot guarantee higher FPS.", 42)
end

-- MINI GAMES
local function showGames()
    clearContent()
    label("MINI GAMES", 32)
    button("Lucky Number", function()
        notify("Your number: " .. math.random(1, 10))
    end)
    button("Lucky Wheel", function()
        local reward = math.random(10, 100)
        coins += reward
        notify("Session coins +" .. reward)
        showGames()
    end)
    label("Coins are session-only and are not real game currency.", 42)
end

-- REWARDS
local function showRewards()
    clearContent()
    label("XP / SESSION REWARDS", 32)
    label("XP: " .. xp .. "     |     Coins: " .. coins, 28)
    button("Claim Session Reward", function()
        xp += 50
        coins += 100
        notify("+50 XP  |  +100 session coins")
        showRewards()
    end)
    button("Achievements Info", function()
        notify("Permanent achievements require game server support.")
    end)
end

-- THEMES
local function applyTheme()
    main.BackgroundColor3 = Theme.Background
    header.BackgroundColor3 = Theme.Panel
    profile.BackgroundColor3 = Theme.Panel
    sidebar.BackgroundColor3 = Theme.Panel
    content.BackgroundColor3 = Theme.Panel
    mainStroke.Color = Theme.Accent
    for _, nav in pairs(pageButtons) do
        nav.BackgroundColor3 = nav == pageButtons[currentPage] and Theme.Accent or Theme.Card
    end
end

local function showThemes()
    clearContent()
    label("THEMES & CUSTOMIZATION", 32)
    button("Dark Rainbow", function()
        Theme.Accent = Color3.fromRGB(164, 92, 255)
        Theme.Accent2 = Color3.fromRGB(75, 220, 255)
        Theme.Background = Color3.fromRGB(12, 10, 19)
        Theme.Panel = Color3.fromRGB(25, 20, 36)
        Theme.Card = Color3.fromRGB(36, 28, 51)
        rainbowEnabled = true
        applyTheme()
        notify("Dark Rainbow selected")
    end)
    button("Violet Night", function()
        Theme.Accent = Color3.fromRGB(177, 80, 255)
        Theme.Accent2 = Color3.fromRGB(255, 95, 190)
        rainbowEnabled = false
        mainStroke.Color = Theme.Accent
        notify("Violet Night selected")
    end)
    button("Ocean Neon", function()
        Theme.Accent = Color3.fromRGB(40, 180, 255)
        Theme.Accent2 = Color3.fromRGB(70, 255, 210)
        rainbowEnabled = false
        mainStroke.Color = Theme.Accent
        notify("Ocean Neon selected")
    end)
end

-- FAVORITES / HISTORY
local function showFavorites()
    clearContent()
    label("FAVORITES & HISTORY", 32)
    button("Add Movement to Favorites", function()
        favorites.Movement = true
        table.insert(history, "Added Movement to favorites")
        notify("Movement saved to favorites")
    end)
    button("Show History", function()
        clearContent()
        label("COMMAND HISTORY", 32)
        if #history == 0 then label("No history yet.") end
        for _, item in ipairs(history) do label("• " .. item, 26) end
        button("Back", showFavorites)
    end)
    button("Show Favorites", function()
        clearContent()
        label("FAVORITES", 32)
        local count = 0
        for name in pairs(favorites) do
            count += 1
            label("★ " .. name, 26)
        end
        if count == 0 then label("No favorites yet.") end
        button("Back", showFavorites)
    end)
end

-- BACKUP (SESSION MEMORY)
local function showBackup()
    clearContent()
    label("BACKUP SETTINGS", 32)
    button("Save Settings", function()
        savedSpeed, savedJump = speed, jump
        notify("Settings saved for this session")
    end)
    button("Restore Settings", function()
        setSpeed(savedSpeed)
        setJump(savedJump)
        showMovement()
        notify("Settings restored")
    end)
    label("Saved values reset when the game session ends. Permanent saving needs a server DataStore.", 52)
end

-- ADMIN / SECRET
local function isCreator()
    return game.CreatorType == Enum.CreatorType.User and game.CreatorId == player.UserId
end

local function showAdmin()
    clearContent()
    label("ADMIN CENTER", 32)
    if not isCreator() then
        label("Creator-only controls are unavailable in this experience.", 48)
        return
    end
    label("Experience creator detected.")
    button("Heal My Character", function()
        local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if h then
            h.Health = h.MaxHealth
            notify("Character healed locally")
        end
    end)
    button("Reset My Character", function()
        local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if h then h.Health = 0 end
    end)
    label("Secure moderation commands must be implemented and permission-checked on the server.", 55)
end

local function showCommands()
    clearContent()
    label("QUICK COMMANDS", 32)
    button("Speed Reset", function()
        setSpeed(16)
        table.insert(history, "Speed Reset")
        notify("Speed reset")
        showCommands()
    end)
    button("Jump Reset", function()
        setJump(50)
        table.insert(history, "Jump Reset")
        notify("Jump reset")
        showCommands()
    end)
    button("Save Checkpoint", function()
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if root then
            checkpoint = root.CFrame
            table.insert(history, "Save Checkpoint")
            notify("Checkpoint saved")
        end
    end)
end

local function showSecret()
    clearContent()
    label("KJ SECRET ROOM", 32)
    if not isCreator() then
        label("Creator-only testing page.", 40)
        return
    end
    button("Show Creator Status", function()
        notify("Creator access confirmed")
    end)
    button("Reset Local Settings", function()
        setSpeed(16)
        setJump(50)
        afk = false
        lowGraphics = false
        protectionEnabled = false
        player:SetAttribute("KJ_AFK", false)
        player:SetAttribute("KJ_Protection", false)
        notify("Local settings reset")
        showSecret()
    end)
end

local function showSettings()
    clearContent()
    label("SETTINGS", 32)
    button("Panic Mode", function()
        main.Visible = false
        reopen.Visible = false
        notify("Panic mode activated")
    end)
    button("Show Interface", function()
        main.Visible = true
        reopen.Visible = false
    end)
    button("Reset UI Position", function()
        main.Position = UDim2.new(0.5, 0, 0.5, 0)
        notify("Position reset")
    end)
    button("Toggle Rainbow Border", function()
        rainbowEnabled = not rainbowEnabled
        notify(rainbowEnabled and "Rainbow border ON" or "Rainbow border OFF")
    end)
end

-- DASHBOARD / PREMIUM OVERVIEW
local dashboardStats = {}
local function makeInfoCard(titleText, initialValue, order, parent)
    parent = parent or content
    local card = make("Frame", {
        Size = UDim2.new(0.5, -5, 0, 76),
        BackgroundColor3 = Theme.Card,
        BorderSizePixel = 0,
        LayoutOrder = order or 1,
    }, parent)
    corner(card, 11)
    stroke(card, Theme.Accent, 1, 0.65)
    make("TextLabel", {
        Size = UDim2.new(1, -16, 0, 22),
        Position = UDim2.fromOffset(9, 8),
        BackgroundTransparency = 1,
        Text = titleText,
        TextColor3 = Theme.Muted,
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, card)
    local value = make("TextLabel", {
        Size = UDim2.new(1, -16, 0, 30),
        Position = UDim2.fromOffset(9, 34),
        BackgroundTransparency = 1,
        Text = initialValue,
        TextColor3 = Theme.Text,
        Font = Enum.Font.GothamBlack,
        TextSize = 16,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, card)
    dashboardStats[titleText] = value
    return card
end

local function showDashboard()
    clearContent()
    label("KJ CONTROL HUB  /  LIVE OVERVIEW", 32)
    local mapCard = make("Frame", {
        Size = UDim2.new(1, -4, 0, 88),
        BackgroundColor3 = Theme.Card,
        BorderSizePixel = 0,
    }, content)
    corner(mapCard, 12)
    stroke(mapCard, Theme.Accent2, 1, 0.45)
    local largeIcon = make("ImageLabel", {
        Size = UDim2.fromOffset(66, 66),
        Position = UDim2.fromOffset(10, 11),
        BackgroundColor3 = Theme.Panel,
        Image = gameIconImage,
        ScaleType = Enum.ScaleType.Crop,
    }, mapCard)
    corner(largeIcon, 10)
    make("TextLabel", {
        Size = UDim2.new(1, -92, 0, 25),
        Position = UDim2.fromOffset(86, 15),
        BackgroundTransparency = 1,
        Text = "CURRENT EXPERIENCE",
        TextColor3 = Theme.Accent2,
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, mapCard)
    dashboardPlaceTitleLabel = make("TextLabel", {
        Size = UDim2.new(1, -96, 0, 35),
        Position = UDim2.fromOffset(86, 38),
        BackgroundTransparency = 1,
        Text = placeTitle,
        TextColor3 = Theme.Text,
        Font = Enum.Font.GothamBlack,
        TextSize = 15,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, mapCard)

    local grid = make("Frame", {
        Size = UDim2.new(1, -4, 0, 160),
        BackgroundTransparency = 1,
    }, content)
    make("UIGridLayout", {
        CellSize = UDim2.new(0.5, -5, 0, 76),
        CellPadding = UDim2.fromOffset(10, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, grid)
    makeInfoCard("PLAYERS ONLINE", tostring(#Players:GetPlayers()), 1, grid)
    makeInfoCard("PLACE ID", tostring(game.PlaceId), 2, grid)
    makeInfoCard("SESSION TIME", "00:00:00", 3, grid)
    makeInfoCard("SERVER", game.JobId ~= "" and (string.sub(game.JobId, 1, 8) .. "…") or "Local", 4, grid)
    button("Refresh Experience Info", function()
        local ok, info = pcall(function()
            return MarketplaceService:GetProductInfo(game.PlaceId)
        end)
        if ok and info and info.Name then
            placeTitle = info.Name
            dashboardPlaceTitleLabel.Text = placeTitle
            notify("Experience information refreshed")
        else
            notify("Could not refresh experience info", false)
        end
    end)
    button("Open Movement Controls", function()
        setActivePage("✦  Movement")
        showMovement()
    end)
    label("Premium tools: live session monitor, experience identity, player count and quick access.", 42)
end

-- NAVIGATION
section("⌂  Overview", showDashboard)
section("✦  Movement", showMovement)
section("◇  Protection", showProtection)
section("♛  Admin Center", showAdmin)
section("⌘  Commands", showCommands)
section("◎  Players", showPlayers)
section("⌖  Checkpoints", showCheckpoints)
section("◷  AFK / Rejoin", showAFK)
section("♫  Music", showMusic)
section("⚡  Performance", showPerformance)
section("✧  Mini Games", showGames)
section("★  XP / Rewards", showRewards)
section("◈  Themes", showThemes)
section("☆  Favorites", showFavorites)
section("▣  Backup", showBackup)
section("♜  Secret Room", showSecret)
section("⚙  Settings", showSettings)

setActivePage("⌂  Overview")
showDashboard()

-- RAINBOW BORDER
local hue = 0
track(RunService.RenderStepped:Connect(function(dt)
    if rainbowEnabled and main.Parent then
        hue = (hue + dt * 0.12) % 1
        mainStroke.Color = Color3.fromHSV(hue, 0.82, 1)
    end
end))

-- FPS / PING
local frames, elapsed = 0, 0
track(RunService.RenderStepped:Connect(function(dt)
    frames += 1
    elapsed += dt
    if elapsed >= 1 then
        local fps = math.floor(frames / elapsed)
        frames, elapsed = 0, 0
        local ping = "--"
        pcall(function()
            ping = Stats.Network.ServerStatsItem["Data Ping"]:GetValueString()
        end)
        if statsLabel.Parent then
            statsLabel.Text = "FPS: " .. fps .. "\nPING: " .. ping
        end
        if dashboardStats["PLAYERS ONLINE"] and dashboardStats["PLAYERS ONLINE"].Parent then
            dashboardStats["PLAYERS ONLINE"].Text = tostring(#Players:GetPlayers())
        end
        if dashboardStats["SESSION TIME"] and dashboardStats["SESSION TIME"].Parent then
            local total = math.floor(os.clock() - sessionStartedAt)
            local minutes = math.floor(total / 60)
            local seconds = total % 60
            local hours = math.floor(minutes / 60)
            minutes = minutes % 60
            dashboardStats["SESSION TIME"].Text = string.format("%02d:%02d:%02d", hours, minutes, seconds)
        end
    end
end))

notify("KJ Dark Rainbow loaded")
print("KJ | DARK RAINBOW loaded successfully")
