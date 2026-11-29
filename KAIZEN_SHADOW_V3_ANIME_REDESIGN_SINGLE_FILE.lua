--[[
KAIZEN SHADOW V3 - COMPLETE SINGLE FILE / 8 PAGES
Embedded core + chat + members + JOIN + two-stage shutdown + eight-page UI.
- Members list + JOIN to the member's recorded PlaceId/JobId
- Members refresh: 2 seconds
- Heartbeat: 5 seconds
- Chat receive polling: 0.1 seconds (10 checks/second)
- Chat send: immediate on button/Enter + immediate post-send refresh
- Chat message font: 15
- Two-stage shutdown:
  Stage 1 Yes -> Stage 2 prompt
  Stage 2 Yes -> stop core + chat + members
  Stage 2 No  -> stop core only; chat + members continue
No overhead chat bubbles are added.
]]

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

local CORE_SOURCE = [==[
--[[
KAIZEN SHADOW V3
Mobile client UI for a Roblox experience you own or are authorized to test.

Features:
- Camera-direction flight and flight speed controls
- Walk speed and jump power controls
- Discord link copy (when executor exposes setclipboard)
- Draggable black/red Arabic UI
- External Wall Hop loader button and client-side Anti-Slap controls; player ESP
- Hide/show panel controls and confirmed permanent shutdown

Important:
Client-side movement may be overridden by the game server.
This is a test build, not a guarantee of compatibility with every executor.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local CONFIG = {
    Discord = "https://discord.gg/ADMjh44ug",
    WalkSpeed = 16,
    JumpPower = 50,
    FlySpeed = 55,
    MinWalkSpeed = 5,
    MaxWalkSpeed = 100,
    MinJumpPower = 10,
    MaxJumpPower = 250,
    MinFlySpeed = 10,
    MaxFlySpeed = 250,
    DiscordToastSeconds = 8,
    WallHopInterval = 0.26,
    WallHopDistance = 3.6,
    WallHopUpVelocity = 43,
    WallHopPushVelocity = 22,
    AntiSlapDeltaThreshold = 38,
}

local walkSpeed = CONFIG.WalkSpeed
local jumpPower = CONFIG.JumpPower
local flySpeed = CONFIG.FlySpeed
local afkEnabled = false
local afkConnection
local scriptStopped = false
local SETTINGS_FILE = "KAIZEN_SHADOW_V3_SETTINGS.json"
local function saveSettings()
    local data = {walkSpeed = walkSpeed, jumpPower = jumpPower, flySpeed = flySpeed}
    local ok, encoded = pcall(function() return HttpService:JSONEncode(data) end)
    if not ok then return false end
    if type(writefile) == "function" then
        local wrote = pcall(writefile, SETTINGS_FILE, encoded)
        if wrote then return true end
    end
    _G.KAIZEN_SAVED_SETTINGS = data
    return false
end
local function loadSettings()
    local data
    if type(readfile) == "function" and type(isfile) == "function" then
        local ok, raw = pcall(function() if isfile(SETTINGS_FILE) then return readfile(SETTINGS_FILE) end end)
        if ok and type(raw) == "string" and raw ~= "" then
            local decodedOk, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
            if decodedOk then data = decoded end
        end
    end
    if type(data) ~= "table" and type(_G.KAIZEN_SAVED_SETTINGS) == "table" then data = _G.KAIZEN_SAVED_SETTINGS end
    if type(data) == "table" then
        walkSpeed = math.clamp(tonumber(data.walkSpeed) or CONFIG.WalkSpeed, CONFIG.MinWalkSpeed, CONFIG.MaxWalkSpeed)
        jumpPower = math.clamp(tonumber(data.jumpPower) or CONFIG.JumpPower, CONFIG.MinJumpPower, CONFIG.MaxJumpPower)
        flySpeed = math.clamp(tonumber(data.flySpeed) or CONFIG.FlySpeed, CONFIG.MinFlySpeed, CONFIG.MaxFlySpeed)
    end
end
local function setAFK(enabled)
    afkEnabled = enabled
    if afkConnection then afkConnection:Disconnect(); afkConnection = nil end
    if not enabled then return end
    afkConnection = LocalPlayer.Idled:Connect(function()
        if not afkEnabled or scriptStopped then return end
        pcall(function()
            local virtualUser = game:GetService("VirtualUser")
            virtualUser:CaptureController()
            virtualUser:ClickButton2(Vector2.new(0, 0))
        end)
    end)
end
loadSettings()
local flying = false
local flyUpHeld = false
local flyDownHeld = false

local flyVelocity
local flyGyro
local flyConnection
local flyAnimateScript
local flyAnimateWasEnabled
local flyAutoRotateBefore
local dragEndConnection
local wallHopEnabled = false
local wallHopLaunchBusy = false
local espEnabled = false
local espObjects = {}
local espConnections = {}
local wallHopConnection
local jumpConnection
local lastWallHop = 0
local pendingWallJumpUntil = 0
local antiSlapEnabled = false
local antiSlapConnection
local previousHorizontalVelocity = Vector3.zero
local mainVisible = true

local function getCharacter()
    return LocalPlayer.Character
end

local function getHumanoid()
    local character = getCharacter()
    return character and character:FindFirstChildOfClass("Humanoid")
end

local function getRoot()
    local character = getCharacter()
    return character and character:FindFirstChild("HumanoidRootPart")
end

local function applyMovement()
    local humanoid = getHumanoid()
    if not humanoid then return end
    humanoid.WalkSpeed = walkSpeed
    humanoid.UseJumpPower = true
    humanoid.JumpPower = jumpPower
end

local function make(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local gui = make("ScreenGui", {
    Name = "KAIZEN_SHADOW_V3",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, PlayerGui)

-- Compact landscape-style panel sized to stay inside smaller phone screens.
local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(390, 844)
local panelWidth = math.clamp(viewport.X - 24, 280, 410)
local panelHeight = 340
local main = make("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(panelWidth, panelHeight),
    Position = UDim2.new(0.5, -panelWidth / 2, 0.5, -panelHeight / 2),
    BackgroundColor3 = Color3.fromRGB(8, 10, 22),
    BorderSizePixel = 0,
    Active = true,
}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 14)}, main)
make("UIStroke", {
    Color = Color3.fromRGB(150, 90, 255),
    Thickness = 2.2,
}, main)
make("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(28, 16, 54)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(5, 10, 24)),
    }),
    Rotation = 35,
}, main)

local header = make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 42),
    BackgroundColor3 = Color3.fromRGB(31, 18, 62),
    Text = "✦  KAIZEN SHADOW  V3  ✦",
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBlack,
    TextSize = 16,
}, main)
make("UICorner", {CornerRadius = UDim.new(0, 12)}, header)
make("UIGradient", {Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(75, 35, 145)), ColorSequenceKeypoint.new(0.55, Color3.fromRGB(28, 35, 86)), ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 30, 105))}), Rotation = 0}, header)

local closeButton = make("TextButton", {
    Name = "CloseButton",
    Size = UDim2.fromOffset(28, 28),
    Position = UDim2.new(1, -36, 0, 7),
    BackgroundColor3 = Color3.fromRGB(145, 8, 35),
    Text = "×",
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBlack,
    TextSize = 23,
    AutoButtonColor = true,
    ZIndex = 5,
}, main)
make("UICorner", {CornerRadius = UDim.new(0, 8)}, closeButton)

-- Drag support for touch and mouse.
do
    local dragging = false
    local dragStart
    local startPosition
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPosition = main.Position
        end
    end)
    dragInputConnection = UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            main.Position = UDim2.new(
                startPosition.X.Scale, startPosition.X.Offset + delta.X,
                startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
            )
        end
    end)
    dragEndConnection = UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

local scroll = make("ScrollingFrame", {
    Position = UDim2.fromOffset(8, 54),
    Size = UDim2.new(1, -16, 1, -109),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(0, 0, 0, 0),
}, main)
make("UIListLayout", {
    Padding = UDim.new(0, 7),
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    SortOrder = Enum.SortOrder.LayoutOrder,
}, scroll)
make("UIPadding", {
    PaddingTop = UDim.new(0, 5),
    PaddingBottom = UDim.new(0, 10),
}, scroll)

-- The old anime banner is intentionally removed; the redesigned home page
-- uses the player's real Roblox avatar instead.
local order = 1
local function section(title)
    order += 1
    return make("TextLabel", {
        LayoutOrder = order,
        Size = UDim2.new(1, -8, 0, 27),
        BackgroundTransparency = 1,
        Text = "  " .. title,
        TextColor3 = Color3.fromRGB(255, 65, 90),
        TextXAlignment = Enum.TextXAlignment.Left,
        Font = Enum.Font.GothamBold,
        TextSize = 14,
    }, scroll)
end

local function button(title, callback)
    order += 1
    local b = make("TextButton", {
        LayoutOrder = order,
        Size = UDim2.new(1, -8, 0, 38),
        BackgroundColor3 = Color3.fromRGB(65, 8, 22),
        TextColor3 = Color3.new(1, 1, 1),
        Text = title,
        Font = Enum.Font.GothamBold,
        TextSize = 14,
        AutoButtonColor = true,
    }, scroll)
    make("UICorner", {CornerRadius = UDim.new(0, 8)}, b)
    make("UIStroke", {
        Color = Color3.fromRGB(150, 15, 40),
        Thickness = 1,
    }, b)
    b.Activated:Connect(callback)
    return b
end

local function holdButton(title, onBegin, onEnd)
    local b = button(title, function() end)
    b.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            onBegin()
        end
    end)
    b.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            onEnd()
        end
    end)
    return b
end

-- Flight uses the camera's pitch and the mobile movement joystick.
local flyButton

local function stopFlying()
    flying = false
    flyUpHeld = false
    flyDownHeld = false

    if flyConnection then
        flyConnection:Disconnect()
        flyConnection = nil
    end
    if flyVelocity then
        flyVelocity:Destroy()
        flyVelocity = nil
    end
    if flyGyro then
        flyGyro:Destroy()
        flyGyro = nil
    end

    -- Restore normal character animation and rotation after flight ends.
    local humanoid = getHumanoid()
    if humanoid then
        if flyAutoRotateBefore ~= nil then
            humanoid.AutoRotate = flyAutoRotateBefore
        else
            humanoid.AutoRotate = true
        end
        pcall(function()
            humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
        end)
    end
    if flyAnimateScript and flyAnimateScript.Parent and flyAnimateWasEnabled ~= nil then
        flyAnimateScript.Disabled = not flyAnimateWasEnabled
    end
    flyAnimateScript = nil
    flyAnimateWasEnabled = nil
    flyAutoRotateBefore = nil

    if flyButton then
        flyButton.Text = "الطيران: إيقاف"
    end
end

local characterAddedConnection
local characterRemovingConnection
local dragInputConnection
local toggleDragChangedConnection
local toggleDragEndedConnection
local setNoclip, setInfiniteJump, setAntiVoid
local restoreAntiSlapMovement
local function setPanelVisible(value)
    mainVisible = value
    main.Visible = value
end

local function shutdownScript()
    if scriptStopped then return end
    scriptStopped = true

    stopFlying()
    setNoclip(false)
    setInfiniteJump(false)
    setAntiVoid(false)
    flyUpHeld = false
    flyDownHeld = false
    wallHopEnabled = false
    espEnabled = false
    for _, connection in ipairs(espConnections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(espConnections)
    if wallHopConnection then wallHopConnection:Disconnect(); wallHopConnection = nil end
    if jumpConnection then jumpConnection:Disconnect(); jumpConnection = nil end
    if antiSlapConnection then antiSlapConnection:Disconnect(); antiSlapConnection = nil end
    if afkConnection then afkConnection:Disconnect(); afkConnection = nil end
    afkEnabled = false
    restoreAntiSlapMovement()
    for player, objects in pairs(espObjects) do
        for _, object in ipairs(objects) do
            if object and object.Parent then object:Destroy() end
        end
    end
    table.clear(espObjects)

    if characterAddedConnection then
        characterAddedConnection:Disconnect()
        characterAddedConnection = nil
    end
    if characterRemovingConnection then
        characterRemovingConnection:Disconnect()
        characterRemovingConnection = nil
    end
    if dragInputConnection then dragInputConnection:Disconnect(); dragInputConnection = nil end
    if dragEndConnection then dragEndConnection:Disconnect(); dragEndConnection = nil end
    if toggleDragChangedConnection then toggleDragChangedConnection:Disconnect(); toggleDragChangedConnection = nil end
    if toggleDragEndedConnection then toggleDragEndedConnection:Disconnect(); toggleDragEndedConnection = nil end

    -- Restore the ordinary movement values before removing the interface.
    local humanoid = getHumanoid()
    if humanoid then
        humanoid.WalkSpeed = 16
        humanoid.UseJumpPower = true
        humanoid.JumpPower = 50
    end

    if gui and gui.Parent then
        gui:Destroy()
    end
    _G.KAIZEN_SHUTDOWN = nil
    print("[KAIZEN SHADOW] تم إيقاف السكربت.")
end

-- X only hides the panel; the floating anime-style toggle restores it.
closeButton.Activated:Connect(function()
    setPanelVisible(false)
end)

-- Confirmation dialog for permanent shutdown.
local confirm = make("Frame", {
    Name = "ShutdownConfirm",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(280, 142),
    BackgroundColor3 = Color3.fromRGB(17, 12, 18),
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 50,
}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 14)}, confirm)
make("UIStroke", {Color = Color3.fromRGB(235, 25, 65), Thickness = 2}, confirm)
make("TextLabel", {
    Size = UDim2.new(1, -20, 0, 56), Position = UDim2.fromOffset(10, 12),
    BackgroundTransparency = 1, Text = "هل تريد إيقاف السكربت نهائياً؟",
    TextColor3 = Color3.new(1,1,1), Font = Enum.Font.GothamBold,
    TextSize = 16, TextWrapped = true, ZIndex = 51,
}, confirm)
local yesButton = make("TextButton", {
    Size = UDim2.new(0.43, 0, 0, 36), Position = UDim2.new(0.06, 0, 1, -48),
    BackgroundColor3 = Color3.fromRGB(155, 8, 38), Text = "نعم",
    TextColor3 = Color3.new(1,1,1), Font = Enum.Font.GothamBold, TextSize = 15, ZIndex = 51,
}, confirm)
make("UICorner", {CornerRadius = UDim.new(0, 8)}, yesButton)
local noButton = make("TextButton", {
    Size = UDim2.new(0.43, 0, 0, 36), Position = UDim2.new(0.51, 0, 1, -48),
    BackgroundColor3 = Color3.fromRGB(55, 48, 55), Text = "لا",
    TextColor3 = Color3.new(1,1,1), Font = Enum.Font.GothamBold, TextSize = 15, ZIndex = 51,
}, confirm)
make("UICorner", {CornerRadius = UDim.new(0, 8)}, noButton)
yesButton.Activated:Connect(shutdownScript)
noButton.Activated:Connect(function() confirm.Visible = false end)

-- Dedicated permanent shutdown button, kept separate from the small X.
local shutdownButton = make("TextButton", {
    Name = "PermanentShutdownButton",
    Position = UDim2.new(0, 10, 1, -47),
    Size = UDim2.new(1, -20, 0, 37),
    BackgroundColor3 = Color3.fromRGB(150, 5, 35),
    Text = "إلغاء السكربت نهائياً",
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBlack,
    TextSize = 14,
    AutoButtonColor = true,
    ZIndex = 6,
}, main)
make("UICorner", {CornerRadius = UDim.new(0, 9)}, shutdownButton)
make("UIStroke", {Color = Color3.fromRGB(255, 65, 90), Thickness = 1.4}, shutdownButton)
shutdownButton.Activated:Connect(function() confirm.Visible = true end)

local function startFlying()
    local root = getRoot()
    if not root then return end

    stopFlying()
    root = getRoot()
    if not root then return end
    local humanoid = getHumanoid()
    if not humanoid then return end

    flying = true
    flyButton.Text = "الطيران: تشغيل"

    -- Hold the avatar in a steady upright pose while flying: pause the default
    -- animation controller and let the gyro control only the body's yaw.
    flyAutoRotateBefore = humanoid and humanoid.AutoRotate
    if humanoid then
        humanoid.AutoRotate = false
        local animator = humanoid:FindFirstChildOfClass("Animator")
        if animator then
            for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
                pcall(function() track:Stop(0.1) end)
            end
        end
        pcall(function() humanoid:ChangeState(Enum.HumanoidStateType.Physics) end)
    end
    local character = getCharacter()
    flyAnimateScript = character and character:FindFirstChild("Animate")
    if flyAnimateScript and flyAnimateScript:IsA("LocalScript") then
        flyAnimateWasEnabled = not flyAnimateScript.Disabled
        flyAnimateScript.Disabled = true
    else
        flyAnimateScript = nil
    end

    flyVelocity = make("BodyVelocity", {
        MaxForce = Vector3.new(1e6, 1e6, 1e6),
        P = 30000,
        Velocity = Vector3.zero,
    }, root)

    local initialLook = Vector3.new(Camera.CFrame.LookVector.X, 0, Camera.CFrame.LookVector.Z)
    if initialLook.Magnitude < 0.001 then
        initialLook = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
    end
    if initialLook.Magnitude < 0.001 then
        initialLook = Vector3.new(0, 0, -1)
    end
    flyGyro = make("BodyGyro", {
        MaxTorque = Vector3.new(1e6, 1e6, 1e6),
        P = 30000,
        CFrame = CFrame.lookAt(root.Position, root.Position + initialLook.Unit, Vector3.yAxis),
    }, root)

    flyConnection = RunService.Heartbeat:Connect(function()
        if not flying or not root.Parent then
            stopFlying()
            return
        end

        local humanoid = getHumanoid()
        if not humanoid then return end

        -- Convert joystick movement into camera-relative forward/right input.
        -- Camera pitch affects forward movement, so looking up/down changes altitude.
        local move = humanoid.MoveDirection
        local cameraLook = Camera.CFrame.LookVector
        local cameraRight = Camera.CFrame.RightVector

        local forwardAmount = move:Dot(Vector3.new(cameraLook.X, 0, cameraLook.Z).Magnitude > 0
            and Vector3.new(cameraLook.X, 0, cameraLook.Z).Unit or cameraLook)
        local rightAmount = move:Dot(cameraRight)

        local direction = cameraLook * forwardAmount + cameraRight * rightAmount

        -- Explicit hold controls remain available as an accessibility fallback.
        if flyUpHeld then
            direction = direction + Vector3.new(0, 1, 0)
        elseif flyDownHeld then
            direction = direction + Vector3.new(0, -1, 0)
        end

        if direction.Magnitude > 0.05 then
            flyVelocity.Velocity = direction.Unit * flySpeed
        else
            flyVelocity.Velocity = Vector3.zero
        end

        local flatLook = Vector3.new(Camera.CFrame.LookVector.X, 0, Camera.CFrame.LookVector.Z)
        if flatLook.Magnitude < 0.001 then
            flatLook = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
        end
        if flatLook.Magnitude > 0.001 then
            -- Keep the torso upright; camera pitch changes travel direction, not body pose.
            flyGyro.CFrame = CFrame.lookAt(root.Position, root.Position + flatLook.Unit, Vector3.yAxis)
        end
    end)
end

-- Wall Hop: one outward/upward impulse for each explicit jump request near a wall.
local function findNearbyWall(character, root)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {character}
    params.IgnoreWater = true

    local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
    local right = Vector3.new(root.CFrame.RightVector.X, 0, root.CFrame.RightVector.Z)
    if look.Magnitude > 0 then look = look.Unit end
    if right.Magnitude > 0 then right = right.Unit end

    local directions = {look, -look, right, -right}
    local bestHit, bestDistance = nil, math.huge
    for _, direction in ipairs(directions) do
        if direction.Magnitude > 0 then
            local hit = workspace:Raycast(root.Position, direction * CONFIG.WallHopDistance, params)
            if hit and math.abs(hit.Normal.Y) < 0.35 then
                local distance = (hit.Position - root.Position).Magnitude
                if distance < bestDistance then bestHit, bestDistance = hit, distance end
            end
        end
    end
    return bestHit
end

local function setWallHop(enabled)
    wallHopEnabled = enabled
    if wallHopConnection then wallHopConnection:Disconnect(); wallHopConnection = nil end
    if jumpConnection then jumpConnection:Disconnect(); jumpConnection = nil end
    pendingWallJumpUntil = 0

    if enabled then
        -- JumpRequest is fired by Roblox's keyboard/gamepad/mobile jump controls.
        -- A request is consumed exactly once after the avatar enters an airborne state.
        jumpConnection = UserInputService.JumpRequest:Connect(function()
            if not scriptStopped and wallHopEnabled then
                pendingWallJumpUntil = os.clock() + 0.65
            end
        end)

        wallHopConnection = RunService.Heartbeat:Connect(function()
            if scriptStopped or not wallHopEnabled then return end
            local now = os.clock()
            if now > pendingWallJumpUntil then return end

            local character, root, humanoid = getCharacter(), getRoot(), getHumanoid()
            if not character or not root or not humanoid or humanoid.Health <= 0 then return end
            local state = humanoid:GetState()
            local airborne = state == Enum.HumanoidStateType.Freefall
                or state == Enum.HumanoidStateType.Jumping
            if not airborne then return end

            local hit = findNearbyWall(character, root)
            if not hit or now - lastWallHop < CONFIG.WallHopInterval then return end

            -- Consume before applying force: one jump press can never repeat the boost.
            pendingWallJumpUntil = 0
            lastWallHop = now
            local normal = Vector3.new(hit.Normal.X, 0, hit.Normal.Z)
            if normal.Magnitude < 0.001 then return end
            normal = normal.Unit

            local current = root.AssemblyLinearVelocity
            local target = Vector3.new(
                normal.X * CONFIG.WallHopPushVelocity,
                math.max(current.Y, CONFIG.WallHopUpVelocity),
                normal.Z * CONFIG.WallHopPushVelocity
            )
            -- ApplyImpulse gives the avatar a physical kick away from the wall,
            -- rather than teleporting it or repeatedly setting velocity each frame.
            root:ApplyImpulse((target - current) * root.AssemblyMass)
            humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        end)
    end
end

-- Anti-Slap: local movement lock while enabled.
-- Blocks local walking/jumping and continuously cancels knockback impulses.
local antiSlapSaved = nil

restoreAntiSlapMovement = function()
    local humanoid = getHumanoid()
    if humanoid and antiSlapSaved then
        humanoid.WalkSpeed = antiSlapSaved.WalkSpeed or CONFIG.WalkSpeed
        humanoid.UseJumpPower = antiSlapSaved.UseJumpPower
        if antiSlapSaved.UseJumpPower then
            humanoid.JumpPower = antiSlapSaved.JumpPower or CONFIG.JumpPower
        else
            humanoid.JumpHeight = antiSlapSaved.JumpHeight or 7.2
        end
        humanoid.AutoRotate = antiSlapSaved.AutoRotate
    end
    antiSlapSaved = nil
end

local function setAntiSlap(enabled)
    antiSlapEnabled = enabled
    if antiSlapConnection then
        antiSlapConnection:Disconnect()
        antiSlapConnection = nil
    end

    if not enabled then
        restoreAntiSlapMovement()
        return
    end

    local humanoid = getHumanoid()
    if humanoid then
        antiSlapSaved = {
            WalkSpeed = humanoid.WalkSpeed,
            UseJumpPower = humanoid.UseJumpPower,
            JumpPower = humanoid.JumpPower,
            JumpHeight = humanoid.JumpHeight,
            AutoRotate = humanoid.AutoRotate,
        }
        humanoid.WalkSpeed = 0
        if humanoid.UseJumpPower then
            humanoid.JumpPower = 0
        else
            humanoid.JumpHeight = 0
        end
    end

    antiSlapConnection = RunService.Heartbeat:Connect(function()
        if scriptStopped or not antiSlapEnabled or flying then return end
        local currentHumanoid, currentRoot = getHumanoid(), getRoot()
        if not currentHumanoid or not currentRoot or currentHumanoid.Health <= 0 then return end
        currentHumanoid.WalkSpeed = 0
        if currentHumanoid.UseJumpPower then
            currentHumanoid.JumpPower = 0
        else
            currentHumanoid.JumpHeight = 0
        end
        currentHumanoid:Move(Vector3.zero, true)
        currentRoot.AssemblyLinearVelocity = Vector3.zero
        currentRoot.AssemblyAngularVelocity = Vector3.zero
    end)
end

-- Player ESP uses local Highlight + name tags with AlwaysOnTop; no remote/server changes.
local function clearPlayerEsp()
    for _, objects in pairs(espObjects) do
        for _, object in ipairs(objects) do
            if object and object.Parent then object:Destroy() end
        end
    end
    table.clear(espObjects)
end

local function addPlayerEsp(player)
    if not espEnabled or player == LocalPlayer or espObjects[player] then return end
    local character = player.Character
    if not character then return end
    local highlight = Instance.new("Highlight")
    highlight.Name = "KaizenPlayerHighlight"
    highlight.Adornee = character
    highlight.FillColor = Color3.fromRGB(220, 20, 55)
    highlight.OutlineColor = Color3.fromRGB(255, 90, 115)
    highlight.FillTransparency = 0.72
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Parent = gui
    local tag = Instance.new("BillboardGui")
    tag.Name = "KaizenPlayerName"
    tag.Adornee = character:FindFirstChild("Head")
    tag.Size = UDim2.fromOffset(150, 28)
    tag.StudsOffset = Vector3.new(0, 2.5, 0)
    tag.AlwaysOnTop = true
    tag.Parent = gui
    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Text = player.DisplayName .. "  (" .. player.Name .. ")"
    label.TextColor3 = Color3.fromRGB(255, 90, 115)
    label.TextStrokeTransparency = 0.25
    label.Font = Enum.Font.GothamBold
    label.TextSize = 12
    label.Parent = tag
    espObjects[player] = {highlight, tag}
end

local function setEsp(enabled)
    espEnabled = enabled
    for _, connection in ipairs(espConnections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(espConnections)
    clearPlayerEsp()
    if not enabled then return end
    for _, player in ipairs(Players:GetPlayers()) do addPlayerEsp(player) end
    table.insert(espConnections, Players.PlayerAdded:Connect(function(player)
        table.insert(espConnections, player.CharacterAdded:Connect(function()
            task.wait(0.5)
            addPlayerEsp(player)
        end))
    end))
    table.insert(espConnections, Players.PlayerRemoving:Connect(function(player)
        local objects = espObjects[player]
        if objects then
            for _, object in ipairs(objects) do if object and object.Parent then object:Destroy() end end
            espObjects[player] = nil
        end
    end))
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            table.insert(espConnections, player.CharacterAdded:Connect(function()
                task.wait(0.5)
                addPlayerEsp(player)
            end))
        end
    end
end

section("الطيران")
flyButton = button("الطيران: إيقاف", function()
    if flying then stopFlying() else startFlying() end
end)
button("زيادة سرعة الطيران +", function()
    flySpeed = math.min(flySpeed + 10, CONFIG.MaxFlySpeed)
end)
button("تقليل سرعة الطيران -", function()
    flySpeed = math.max(flySpeed - 10, CONFIG.MinFlySpeed)
end)
holdButton("اضغط مطولاً للصعود", function()
    if flying then flyUpHeld = true end
end, function() flyUpHeld = false end)
holdButton("اضغط مطولاً للنزول", function()
    if flying then flyDownHeld = true end
end, function() flyDownHeld = false end)

section("السرعة")
button("زيادة سرعة المشي +", function()
    walkSpeed = math.min(walkSpeed + 5, CONFIG.MaxWalkSpeed)
    applyMovement()
end)
button("تقليل سرعة المشي -", function()
    walkSpeed = math.max(walkSpeed - 5, CONFIG.MinWalkSpeed)
    applyMovement()
end)

section("القفز")
button("زيادة قوة القفز +", function()
    jumpPower = math.min(jumpPower + 10, CONFIG.MaxJumpPower)
    applyMovement()
end)
button("تقليل قوة القفز -", function()
    jumpPower = math.max(jumpPower - 10, CONFIG.MinJumpPower)
    applyMovement()
end)

section("مميزات إضافية")
-- Wall Hop button re-runs the supplied external loader whenever tapped.
-- This lets the user restore the external script UI if it was dismissed.
local wallHopButton
wallHopButton = button("Wall Hop: تشغيل / إظهار", function()
    if wallHopLaunchBusy then return end
    wallHopLaunchBusy = true
    task.spawn(function()
        local ok, err = pcall(function()
            local source = game:HttpGet("https://raw.githubusercontent.com/Rawbr10/Roblox-Scripts/refs/heads/main/Ladder%20Flick%20And%20Wallhop")
            local loader = loadstring(source)
            assert(type(loader) == "function", "تعذر تحميل سكربت Wall Hop")
            loader()
        end)
        if not ok then
            warn("[KAIZEN] Wall Hop load failed: " .. tostring(err))
        end
        task.wait(0.8)
        wallHopLaunchBusy = false
    end)
end)

-- The pin opens a separate on-screen Anti-Slap switch.
local antiSlapRow = make("Frame", {
    Name = "AntiSlapRow",
    LayoutOrder = 0,
    Size = UDim2.new(1, -8, 0, 38),
    BackgroundTransparency = 1,
}, scroll)
-- Build the Anti-Slap control and pin side by side.
order += 1
antiSlapRow.LayoutOrder = order
local antiSlapMainButton = make("TextButton", {
    Size = UDim2.new(1, -49, 1, 0),
    Position = UDim2.fromOffset(0, 0),
    BackgroundColor3 = Color3.fromRGB(65, 8, 22),
    TextColor3 = Color3.new(1, 1, 1),
    Text = "مضاد الصفع: تشغيل",
    Font = Enum.Font.GothamBold,
    TextSize = 14,
    AutoButtonColor = true,
}, antiSlapRow)
make("UICorner", {CornerRadius = UDim.new(0, 8)}, antiSlapMainButton)
make("UIStroke", {Color = Color3.fromRGB(150, 15, 40), Thickness = 1}, antiSlapMainButton)
local pinButton = make("TextButton", {
    Size = UDim2.fromOffset(42, 38),
    Position = UDim2.new(1, -42, 0, 0),
    BackgroundColor3 = Color3.fromRGB(85, 0, 22),
    Text = "📌",
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBold,
    TextSize = 19,
    AutoButtonColor = true,
}, antiSlapRow)
make("UICorner", {CornerRadius = UDim.new(0, 8)}, pinButton)
make("UIStroke", {Color = Color3.fromRGB(180, 20, 50), Thickness = 1}, pinButton)

local floatingAntiSlap = make("TextButton", {
    Name = "AntiSlapFloatingToggle",
    Size = UDim2.fromOffset(154, 42),
    Position = UDim2.new(1, -166, 0.72, 0),
    BackgroundColor3 = Color3.fromRGB(65, 8, 22),
    TextColor3 = Color3.new(1, 1, 1),
    Text = "مضاد الصفع: تشغيل",
    Font = Enum.Font.GothamBold,
    TextSize = 13,
    Visible = false,
    Active = true,
    AutoButtonColor = true,
    ZIndex = 30,
}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 10)}, floatingAntiSlap)
make("UIStroke", {Color = Color3.fromRGB(235, 25, 65), Thickness = 2}, floatingAntiSlap)

local function refreshAntiSlapLabels()
    local label = antiSlapEnabled and "مضاد الصفع: تشغيل" or "مضاد الصفع: إيقاف"
    antiSlapMainButton.Text = label
    floatingAntiSlap.Text = label
end
local function toggleAntiSlap()
    setAntiSlap(not antiSlapEnabled)
    refreshAntiSlapLabels()
end
antiSlapMainButton.Activated:Connect(toggleAntiSlap)
floatingAntiSlap.Activated:Connect(toggleAntiSlap)
pinButton.Activated:Connect(function()
    floatingAntiSlap.Visible = not floatingAntiSlap.Visible
end)
setAntiSlap(false)
refreshAntiSlapLabels()

local espButton
espButton = button("كشف اللاعبين: إيقاف", function()
    setEsp(not espEnabled)
    espButton.Text = espEnabled and "كشف اللاعبين: تشغيل" or "كشف اللاعبين: إيقاف"
end)

-- Additional core protections retained in the redesigned interface.
local noclipEnabled = false
local noclipConnection
local noclipOriginal = {}
local infiniteJumpEnabled = false
local infiniteJumpConnection
local antiVoidEnabled = false
local antiVoidConnection
local antiVoidSafeCFrame
local antiVoidCharacter

setNoclip = function(enabled)
    noclipEnabled = enabled
    if noclipConnection then noclipConnection:Disconnect(); noclipConnection = nil end
    if not enabled then
        for part, oldValue in pairs(noclipOriginal) do
            if part and part.Parent then pcall(function() part.CanCollide = oldValue end) end
        end
        table.clear(noclipOriginal)
        return
    end
    local function disableCollisions()
        local character = getCharacter()
        if not character then return end
        for _, item in ipairs(character:GetDescendants()) do
            if item:IsA("BasePart") then
                if noclipOriginal[item] == nil then noclipOriginal[item] = item.CanCollide end
                item.CanCollide = false
            end
        end
    end
    disableCollisions()
    noclipConnection = RunService.Stepped:Connect(function()
        if scriptStopped or not noclipEnabled then setNoclip(false); return end
        disableCollisions()
    end)
end

setInfiniteJump = function(enabled)
    infiniteJumpEnabled = enabled
    if infiniteJumpConnection then infiniteJumpConnection:Disconnect(); infiniteJumpConnection = nil end
    if not enabled then return end
    infiniteJumpConnection = UserInputService.JumpRequest:Connect(function()
        if scriptStopped or not infiniteJumpEnabled then return end
        local humanoid = getHumanoid()
        if humanoid and humanoid.Health > 0 then humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end
    end)
end

setAntiVoid = function(enabled)
    antiVoidEnabled = enabled
    if antiVoidConnection then antiVoidConnection:Disconnect(); antiVoidConnection = nil end
    if not enabled then antiVoidSafeCFrame = nil; antiVoidCharacter = nil; return end
    antiVoidConnection = RunService.Heartbeat:Connect(function()
        if scriptStopped or not antiVoidEnabled then setAntiVoid(false); return end
        local character, humanoid, root = getCharacter(), getHumanoid(), getRoot()
        if not character or not humanoid or not root or humanoid.Health <= 0 then return end
        if character ~= antiVoidCharacter then antiVoidCharacter = character; antiVoidSafeCFrame = nil end
        local destroyHeight = workspace.FallenPartsDestroyHeight
        if humanoid.FloorMaterial ~= Enum.Material.Air and root.Position.Y > destroyHeight + 30 then
            antiVoidSafeCFrame = root.CFrame
        elseif root.Position.Y <= destroyHeight + 12 and antiVoidSafeCFrame then
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
            root.CFrame = antiVoidSafeCFrame + Vector3.new(0, 4, 0)
            humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
    end)
end

-- KAIZEN SHADOW V3: compact black/red navigation with eight independent pages.
scroll.Visible = false
main.Size = UDim2.fromOffset(math.clamp(viewport.X - 12, 280, 540), math.clamp(viewport.Y - 100, 320, 430))
main.Position = UDim2.new(0.5, -main.Size.X.Offset / 2, 0.5, -main.Size.Y.Offset / 2)
shutdownButton.Position = UDim2.new(0, 10, 1, -43)
shutdownButton.Size = UDim2.new(1, -20, 0, 33)

local pageHost = make("Frame", {
    Name = "KAIZEN_PAGE_HOST",
    Position = UDim2.fromOffset(122, 52),
    Size = UDim2.new(1, -130, 1, -102),
    BackgroundTransparency = 1,
}, main)
local sidebar = make("ScrollingFrame", {
    Name = "KAIZEN_SIDEBAR",
    Position = UDim2.fromOffset(8, 52),
    Size = UDim2.new(0, 108, 1, -102),
    BackgroundColor3 = Color3.fromRGB(13, 13, 34),
    BorderSizePixel = 0,
    ScrollBarThickness = 2,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(0, 0, 0, 0),
}, main)
make("UICorner", {CornerRadius = UDim.new(0, 10)}, sidebar)
make("UIStroke", {Color = Color3.fromRGB(115, 75, 205), Thickness = 1.25}, sidebar)
make("UIGradient", {Color = ColorSequence.new(Color3.fromRGB(25, 22, 57), Color3.fromRGB(8, 13, 29)), Rotation = 90}, sidebar)
make("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder}, sidebar)
make("UIPadding", {PaddingTop = UDim.new(0, 7), PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5)}, sidebar)

local language = "ar"
local localized = {}
local function localizedText(object, ar, en)
    table.insert(localized, {object = object, ar = ar, en = en})
    object.Text = language == "ar" and ar or en
end
local pages = {}
local pageTitles = {
    home = {"الرئيسية", "HOME"}, fly = {"الطيران", "FLIGHT"},
    movement = {"السرعة والقفز", "MOVEMENT"}, chat = {"الشات", "CHAT"},
    members = {"الأعضاء و JOIN", "MEMBERS & JOIN"}, features = {"المميزات", "FEATURES"},
    settings = {"الإعدادات", "SETTINGS"}, discord = {"الديسكورد", "DISCORD"},
}
local activePage = "home"
local navIcons = {home="⌂", fly="✈", movement="⚡", chat="▤", members="♙", features="✧", settings="⚙", discord="◎"}
local navButtons = {}
local pageOrder = {"home", "fly", "movement", "chat", "members", "features", "settings", "discord"}
for _, pageId in ipairs(pageOrder) do
    local page = make("ScrollingFrame", {
        Name = "Page_" .. pageId,
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(8, 12, 27),
        BackgroundTransparency = 0.04,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Visible = pageId == "home",
    }, pageHost)
    make("UICorner", {CornerRadius = UDim.new(0, 10)}, page)
    make("UIListLayout", {Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder}, page)
    make("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7)}, page)
    pages[pageId] = page
end
local function switchPage(pageId)
    if not pages[pageId] then return end
    activePage = pageId
    for id, page in pairs(pages) do page.Visible = id == pageId end
    for id, nav in pairs(navButtons) do
        nav.BackgroundColor3 = id == pageId and Color3.fromRGB(88, 48, 160) or Color3.fromRGB(27, 24, 55)
    end
end
for index, pageId in ipairs(pageOrder) do
    local nav = make("TextButton", {
        Name = "Nav_" .. pageId,
        LayoutOrder = index,
        Size = UDim2.new(1, 0, 0, 31),
        BackgroundColor3 = pageId == "home" and Color3.fromRGB(88, 48, 160) or Color3.fromRGB(27, 24, 55),
        TextColor3 = Color3.new(1, 1, 1),
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        TextWrapped = true,
        AutoButtonColor = true,
    }, sidebar)
    localizedText(nav, navIcons[pageId] .. "   " .. pageTitles[pageId][1], navIcons[pageId] .. "   " .. pageTitles[pageId][2])
    nav.Activated:Connect(function() switchPage(pageId) end)
    navButtons[pageId] = nav
end

local function pageHeader(pageId)
    local label = make("TextLabel", {
        Size = UDim2.new(1, -4, 0, 30),
        BackgroundColor3 = Color3.fromRGB(35, 25, 75),
        TextColor3 = Color3.fromRGB(195, 155, 255),
        Font = Enum.Font.GothamBlack,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Center,
    }, pages[pageId])
    localizedText(label, pageTitles[pageId][1], pageTitles[pageId][2])
    make("UICorner", {CornerRadius = UDim.new(0, 7)}, label)
    return label
end
local function pageLabel(pageId, ar, en, height)
    local label = make("TextLabel", {
        Size = UDim2.new(1, -4, 0, height or 28),
        BackgroundTransparency = 1,
        TextColor3 = Color3.fromRGB(235, 220, 226),
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextWrapped = true,
    }, pages[pageId])
    localizedText(label, ar, en)
    return label
end
local function pageButton(pageId, ar, en, callback)
    local b = make("TextButton", {
        Size = UDim2.new(1, -4, 0, 36),
        BackgroundColor3 = Color3.fromRGB(35, 29, 76),
        TextColor3 = Color3.new(1, 1, 1),
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextWrapped = true,
        AutoButtonColor = true,
    }, pages[pageId])
    localizedText(b, ar, en)
    make("UICorner", {CornerRadius = UDim.new(0, 8)}, b)
    make("UIStroke", {Color = Color3.fromRGB(125, 75, 205), Thickness = 1}, b)
    b.Activated:Connect(callback)
    return b
end
local function pageHoldButton(pageId, ar, en, onBegin, onEnd)
    local b = pageButton(pageId, ar, en, function() end)
    b.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then onBegin() end
    end)
    b.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then onEnd() end
    end)
    return b
end
local function pageToggle(pageId, arName, enName, getEnabled, setEnabled)
    local buttonObject
    local function refreshLabel()
        local enabled = getEnabled()
        local arText = arName .. (enabled and " • تشغيل" or " • إيقاف")
        local enText = enName .. (enabled and " • ON" or " • OFF")
        for _, item in ipairs(localized) do
            if item.object == buttonObject then item.ar = arText; item.en = enText end
        end
        buttonObject.Text = language == "ar" and arText or enText
    end
    buttonObject = pageButton(pageId, arName, enName, function()
        setEnabled(not getEnabled())
        refreshLabel()
    end)
    refreshLabel()
    return buttonObject
end

-- Home: real avatar plus live player/server identifiers.
pageHeader("home")
local avatar = make("ImageLabel", {
    Size = UDim2.fromOffset(86, 86),
    BackgroundColor3 = Color3.fromRGB(35, 12, 22),
    Image = "",
    ScaleType = Enum.ScaleType.Fit,
}, pages.home)
make("UICorner", {CornerRadius = UDim.new(1, 0)}, avatar)
make("UIStroke", {Color = Color3.fromRGB(230, 25, 65), Thickness = 2}, avatar)
task.spawn(function()
    local ok, image = pcall(function()
        return Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
    end)
    if ok and avatar.Parent then avatar.Image = image end
end)
pageLabel("home", "الاسم: " .. LocalPlayer.DisplayName, "Display name: " .. LocalPlayer.DisplayName)
pageLabel("home", "Username: @" .. LocalPlayer.Name, "Username: @" .. LocalPlayer.Name)
pageLabel("home", "UserId: " .. tostring(LocalPlayer.UserId), "UserId: " .. tostring(LocalPlayer.UserId))
local mapLabel = pageLabel("home", "الماب: جارٍ التحميل", "Place: loading")
task.spawn(function()
    local ok, info = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId) end)
    if ok and mapLabel.Parent then
        local arText = "الماب: " .. tostring(info.Name or game.PlaceId)
        local enText = "Place: " .. tostring(info.Name or game.PlaceId)
        for _, item in ipairs(localized) do if item.object == mapLabel then item.ar = arText; item.en = enText end end
        mapLabel.Text = language == "ar" and arText or enText
    end
end)
pageLabel("home", "PlaceId: " .. tostring(game.PlaceId), "PlaceId: " .. tostring(game.PlaceId))
pageLabel("home", "JobId: " .. tostring(game.JobId), "JobId: " .. tostring(game.JobId), 44)

-- Flight page.
pageHeader("fly")
pageToggle("fly", "الطيران", "Flight", function() return flying end, function(enabled)
    if enabled then startFlying() else stopFlying() end
end)
pageButton("fly", "زيادة سرعة الطيران", "Increase flight speed", function() flySpeed = math.min(flySpeed + 10, CONFIG.MaxFlySpeed) end)
pageButton("fly", "تقليل سرعة الطيران", "Decrease flight speed", function() flySpeed = math.max(flySpeed - 10, CONFIG.MinFlySpeed) end)
pageButton("fly", "إعادة سرعة الطيران", "Reset flight speed", function() flySpeed = CONFIG.FlySpeed end)
pageHoldButton("fly", "اضغط مطولاً للصعود", "Hold to ascend", function() if flying then flyUpHeld = true end end, function() flyUpHeld = false end)
pageHoldButton("fly", "اضغط مطولاً للنزول", "Hold to descend", function() if flying then flyDownHeld = true end end, function() flyDownHeld = false end)

-- Movement page.
pageHeader("movement")
pageButton("movement", "زيادة سرعة المشي +", "Increase walk speed +", function() walkSpeed = math.min(walkSpeed + 5, CONFIG.MaxWalkSpeed); applyMovement() end)
pageButton("movement", "تقليل سرعة المشي -", "Decrease walk speed -", function() walkSpeed = math.max(walkSpeed - 5, CONFIG.MinWalkSpeed); applyMovement() end)
pageButton("movement", "زيادة قوة القفز +", "Increase jump power +", function() jumpPower = math.min(jumpPower + 10, CONFIG.MaxJumpPower); applyMovement() end)
pageButton("movement", "تقليل قوة القفز -", "Decrease jump power -", function() jumpPower = math.max(jumpPower - 10, CONFIG.MinJumpPower); applyMovement() end)
pageButton("movement", "إعادة السرعة والقفز", "Reset walk speed and jump", function() walkSpeed, jumpPower = CONFIG.WalkSpeed, CONFIG.JumpPower; applyMovement() end)

-- Chat and members pages call the live companion windows created by the same file.
pageHeader("chat")
pageButton("chat", "فتح الشات", "Open chat", function()
    if type(_G.KAIZEN_OPEN_CHAT) == "function" then _G.KAIZEN_OPEN_CHAT() end
end)
pageLabel("chat", "الإرسال فوري والاستقبال سريع.", "Instant sending and fast message polling.")
pageButton("chat", "فتح الأعضاء", "Open members", function() switchPage("members"); if type(_G.KAIZEN_OPEN_MEMBERS) == "function" then _G.KAIZEN_OPEN_MEMBERS() end end)
pageButton("chat", "إخفاء واجهة السكربت", "Hide script interface", function() setPanelVisible(false) end)
pageButton("chat", "تشغيل / إظهار الواجهة", "Start / show interface", function() setPanelVisible(true) end)
pageButton("chat", "إغلاق السكربت نهائيًا", "Close script permanently", function() if type(_G.KAIZEN_TWO_STAGE_STOP) == "function" then _G.KAIZEN_TWO_STAGE_STOP() else confirm.Visible = true end end)
pageHeader("members")
pageButton("members", "عرض الأعضاء", "Show members", function()
    if type(_G.KAIZEN_OPEN_MEMBERS) == "function" then _G.KAIZEN_OPEN_MEMBERS() end
end)
pageLabel("members", "تحديث قائمة الأعضاء كل ثانيتين.", "Member list refreshes every 2 seconds.")
pageButton("members", "فتح الشات", "Open chat", function() switchPage("chat"); if type(_G.KAIZEN_OPEN_CHAT) == "function" then _G.KAIZEN_OPEN_CHAT() end end)
pageButton("members", "إظهار واجهة السكربت", "Show script interface", function() setPanelVisible(true) end)

-- Extra features.
pageHeader("features")
pageToggle("features", "Noclip", "Noclip", function() return noclipEnabled end, setNoclip)
pageToggle("features", "القفز اللانهائي", "Infinite Jump", function() return infiniteJumpEnabled end, setInfiniteJump)
pageToggle("features", "مضاد السقوط", "Anti-Void", function() return antiVoidEnabled end, setAntiVoid)
pageToggle("features", "القفز على الجدران", "Wall Hop", function() return wallHopEnabled end, setWallHop)
pageToggle("features", "مضاد الصفع", "Anti-Slap", function() return antiSlapEnabled end, setAntiSlap)
pageToggle("features", "وضع AFK", "AFK Mode", function() return afkEnabled end, setAFK)
pageToggle("features", "كشف اللاعبين", "Player ESP", function() return espEnabled end, setEsp)
pageButton("features", "الرقصات", "Dances", function()
    task.spawn(function()
        local ok, err = pcall(function()
            local src = game:HttpGet("https://rawscripts.net/raw/Universal-Script-7yd7-I-Emote-Script-48024")
            local fn, compileErr = loadstring(src)
            assert(type(fn) == "function", tostring(compileErr or "Dance script compile failed"))
            fn()
        end)
        if not ok then warn("[KAIZEN] Dance loader failed: " .. tostring(err)) end
    end)
end)

-- Settings: Arabic/English UI switch.
pageHeader("settings")
pageButton("settings", "اللغة: عربي / English", "Language: Arabic / English", function()
    language = language == "ar" and "en" or "ar"
    for _, item in ipairs(localized) do
        if item.object and item.object.Parent then item.object.Text = language == "ar" and item.ar or item.en end
    end
end)
pageLabel("settings", "تغيير اللغة يترجم عناوين الصفحات وأزرار التنقل والنصوص الجديدة.", "Language switch translates page titles, navigation, and new page labels.", 44)
pageButton("settings", "حفظ إعدادات السرعة والقفز والطيران", "Save speed, jump and flight settings", function()
    local saved = saveSettings()
    pageLabel("settings", saved and "تم حفظ الإعدادات على الجهاز" or "تم حفظها مؤقتًا؛ executor لا يدعم writefile", saved and "Settings saved to device" or "Saved for this session; writefile is unavailable", 32)
end)
pageButton("settings", "استعادة الإعدادات الافتراضية", "Restore default settings", function()
    stopFlying()
    walkSpeed, jumpPower, flySpeed = CONFIG.WalkSpeed, CONFIG.JumpPower, CONFIG.FlySpeed
    applyMovement()
    saveSettings()
end)
pageButton("settings", "إخفاء / إظهار الواجهة", "Hide / show interface", function()
    setPanelVisible(not mainVisible)
end)
pageButton("settings", "إغلاق السكربت نهائيًا", "Close script permanently", function() if type(_G.KAIZEN_TWO_STAGE_STOP) == "function" then _G.KAIZEN_TWO_STAGE_STOP() else confirm.Visible = true end end)


-- Discord page keeps the requested invitation wording verbatim.
pageHeader("discord")
pageLabel("discord", "يرجى دخول سيرفر الديسكورد", "Please join the Discord server", 32)
pageLabel("discord", CONFIG.Discord, CONFIG.Discord, 42)
pageButton("discord", "نسخ رابط الديسكورد", "Copy Discord invite", function()
    if typeof(setclipboard) == "function" then
        local ok = pcall(setclipboard, CONFIG.Discord)
        if not ok then warn("[KAIZEN] Discord invite: " .. CONFIG.Discord) end
    else
        warn("[KAIZEN] Discord invite: " .. CONFIG.Discord)
    end
end)
switchPage("home")

-- Arabic welcome message (shown once when the script starts)
local welcome = make("Frame", {
    Name = "Welcome",
    Size = UDim2.fromOffset(270, 112),
    Position = UDim2.new(0.5, -135, 0.5, -56),
    BackgroundColor3 = Color3.fromRGB(12, 12, 32),
    BorderSizePixel = 0,
    ZIndex = 20,
}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 14)}, welcome)
make("UIStroke", {
    Color = Color3.fromRGB(155, 95, 255),
    Thickness = 2,
}, welcome)

make("TextLabel", {
    Size = UDim2.new(1, -16, 0, 48),
    Position = UDim2.fromOffset(8, 8),
    BackgroundTransparency = 1,
    Text = "أهلاً بيك في KAIZEN SHADOW",
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBold,
    TextSize = 17,
    TextWrapped = true,
    ZIndex = 21,
}, welcome)

local welcomeButton = make("TextButton", {
    Size = UDim2.new(1, -28, 0, 34),
    Position = UDim2.fromOffset(14, 66),
    BackgroundColor3 = Color3.fromRGB(120, 0, 30),
    Text = "ابدأ",
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBold,
    TextSize = 15,
    ZIndex = 21,
}, welcome)
make("UICorner", {CornerRadius = UDim.new(0, 8)}, welcomeButton)
welcomeButton.Activated:Connect(function()
    welcome:Destroy()
    main.Visible = true
end)
main.Visible = false

section("الديسكورد")
button("نسخ رابط الديسكورد", function()
    local copied = false
    if typeof(setclipboard) == "function" then
        copied = pcall(setclipboard, CONFIG.Discord)
    end
    if copied then
        print("[KAIZEN] Discord invite copied.")
    else
        print("[KAIZEN] Discord invite: " .. CONFIG.Discord)
    end
end)

-- Floating anime portrait button: tap it to show/hide the main panel.
local toggle = make("TextButton", {
    Name = "KAIZEN_FLOATING_TOGGLE",
    Size = UDim2.fromOffset(34, 34),
    Position = UDim2.new(0, 8, 0, 8),
    BackgroundColor3 = Color3.fromRGB(120, 0, 30),
    Text = "K",
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBlack,
    TextSize = 18,
    AutoButtonColor = true,
    Active = true,
}, gui)
make("UICorner", {CornerRadius = UDim.new(1, 0)}, toggle)
make("UIStroke", {Color = Color3.fromRGB(255, 65, 90), Thickness = 2.2}, toggle)
toggle.Activated:Connect(function()
    setPanelVisible(not mainVisible)
end)
do
    local dragging = false
    local dragStart, startPosition
    toggle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPosition = toggle.Position
        end
    end)
    toggleDragChangedConnection = UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            toggle.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X,
                startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
        end
    end)
    toggleDragEndedConnection = UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

-- Professional bottom Discord invitation toast (shown on activation)
local toast = make("Frame", {
    Name = "DiscordWelcomeToast",
    AnchorPoint = Vector2.new(0.5, 1),
    Position = UDim2.new(0.5, 0, 1, 90),
    Size = UDim2.new(0.88, 0, 0, 62),
    BackgroundColor3 = Color3.fromRGB(18, 18, 25),
    BorderSizePixel = 0,
    ZIndex = 30,
}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 13)}, toast)
make("UIStroke", {
    Color = Color3.fromRGB(190, 15, 45),
    Thickness = 1.6,
}, toast)

make("Frame", {
    Size = UDim2.new(0, 5, 1, -14),
    Position = UDim2.fromOffset(7, 7),
    BackgroundColor3 = Color3.fromRGB(235, 25, 60),
    BorderSizePixel = 0,
    ZIndex = 31,
}, toast)

make("TextLabel", {
    Size = UDim2.new(1, -24, 0, 27),
    Position = UDim2.fromOffset(18, 5),
    BackgroundTransparency = 1,
    Text = "يرجى دخول سيرفر الديسكورد",
    TextColor3 = Color3.fromRGB(255, 255, 255),
    Font = Enum.Font.GothamBold,
    TextSize = 15,
    TextXAlignment = Enum.TextXAlignment.Center,
    ZIndex = 31,
}, toast)

local discordToastButton = make("TextButton", {
    Size = UDim2.new(1, -34, 0, 23),
    Position = UDim2.fromOffset(20, 33),
    BackgroundTransparency = 1,
    Text = "اضغط لنسخ رابط الدعوة",
    TextColor3 = Color3.fromRGB(255, 95, 120),
    Font = Enum.Font.GothamMedium,
    TextSize = 12,
    ZIndex = 31,
}, toast)

local toastCountdown = make("TextLabel", {
    Name = "ToastCountdown",
    Size = UDim2.fromOffset(72, 18),
    Position = UDim2.new(1, -78, 0, -18),
    BackgroundTransparency = 1,
    Text = tostring(CONFIG.DiscordToastSeconds) .. " ث",
    TextColor3 = Color3.fromRGB(255, 120, 140),
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Right,
    ZIndex = 32,
}, toast)

discordToastButton.Activated:Connect(function()
    if typeof(setclipboard) == "function" then
        local ok = pcall(setclipboard, CONFIG.Discord)
        if ok then
            discordToastButton.Text = "تم نسخ رابط الديسكورد"
        else
            discordToastButton.Text = CONFIG.Discord
        end
    else
        discordToastButton.Text = CONFIG.Discord
    end
end)

TweenService:Create(
    toast,
    TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
    {Position = UDim2.new(0.5, 0, 1, -18)}
):Play()

task.spawn(function()
    for secondsLeft = CONFIG.DiscordToastSeconds, 1, -1 do
        if not toast or not toast.Parent or scriptStopped then return end
        toastCountdown.Text = tostring(secondsLeft) .. " ث"
        task.wait(1)
    end
    if toast and toast.Parent then
        local hideTween = TweenService:Create(
            toast,
            TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.In),
            {Position = UDim2.new(0.5, 0, 1, 90)}
        )
        hideTween:Play()
        hideTween.Completed:Wait()
        if toast and toast.Parent then toast:Destroy() end
    end
end)


characterAddedConnection = LocalPlayer.CharacterAdded:Connect(function()
    task.wait(1)
    if not scriptStopped then
        applyMovement()
        if flying then
            stopFlying()
        end
    end
end)

characterRemovingConnection = LocalPlayer.CharacterRemoving:Connect(function()
    stopFlying()
end)

gui.Destroying:Connect(function()
    stopFlying()
end)

applyMovement()
print("[KAIZEN SHADOW V3] تم تشغيل السكربت.")

]==]

local API = "https://kaizen-chat-api.aafsugjgkfhhn.workers.dev"
local DANCE_URL = "https://rawscripts.net/raw/Universal-Script-7yd7-I-Emote-Script-48024"

local function getRequest()
    if type(request) == "function" then return request end
    if type(http_request) == "function" then return http_request end
    if syn and type(syn.request) == "function" then return syn.request end
    return nil
end

local http = getRequest()
local function apiCall(method, path, body)
    assert(http, "Executor HTTP request API is unavailable")
    local options = {
        Url = API .. path,
        Method = method,
        Headers = {["Content-Type"] = "application/json"},
    }
    if body ~= nil then options.Body = HttpService:JSONEncode(body) end
    local response = http(options)
    local status = response.StatusCode or response.Status or 0
    local responseBody = response.Body or response.body or ""
    if status < 200 or status >= 300 then
        error("HTTP " .. tostring(status) .. ": " .. tostring(responseBody))
    end
    if responseBody == "" then return {} end
    return HttpService:JSONDecode(responseBody)
end

local function __KAIZEN_START_RUNTIME__()
-- Patch only the core shutdown hooks so the existing core shutdown function
-- can be called by the two-stage dialog below. The core feature code is unchanged.
local originalOk, originalErr = pcall(function()
    local source = CORE_SOURCE
    assert(type(source) == "string" and #source > 0, "Original script download was empty")

    local exportMarker = "-- X only hides the panel; the floating anime-style toggle restores it."
    local exportPos = string.find(source, exportMarker, 1, true)
    assert(exportPos, "Could not locate core shutdown export marker")

    source = string.sub(source, 1, exportPos - 1)
        .. "_G.KAIZEN_SHUTDOWN = shutdownScript\n"
        .. string.sub(source, exportPos)

    local oldBinding = "shutdownButton.Activated:Connect(function() confirm.Visible = true end)"
    local newBinding = [[shutdownButton.Activated:Connect(function()
    if type(_G.KAIZEN_TWO_STAGE_STOP) == "function" then
        _G.KAIZEN_TWO_STAGE_STOP()
    else
        confirm.Visible = true
    end
end)]]
    local bindStart, bindEnd = string.find(source, oldBinding, 1, true)
    assert(bindStart, "Could not locate original shutdown button binding")
    source = string.sub(source, 1, bindStart - 1)
        .. newBinding
        .. string.sub(source, bindEnd + 1)

    -- The outer KAIZEN start gate is the only start button.
    local welcomeMarker = "-- Arabic welcome message (shown once when the script starts)"
    local welcomeStart = string.find(source, welcomeMarker, 1, true)
    assert(welcomeStart, "Could not locate the core's second welcome screen")
    local welcomeEnd = string.find(source, "main.Visible = false", welcomeStart, true)
    assert(welcomeEnd, "Could not locate the end of the core welcome screen")
    local welcomeEndAfter = welcomeEnd + #"main.Visible = false" - 1
    source = string.sub(source, 1, welcomeStart - 1)
        .. "main.Visible = true"
        .. string.sub(source, welcomeEndAfter + 1)

    local chunk, compileError = loadstring(source)
    assert(type(chunk) == "function", "Original script compile failed: " .. tostring(compileError))
    chunk()
end)

if not originalOk then
    warn("[KAIZEN] Original script failed: " .. tostring(originalErr))
    return false
end

task.wait(1)

local function make(className, props, parent)
    local obj = Instance.new(className)
    for k, v in pairs(props or {}) do obj[k] = v end
    obj.Parent = parent
    return obj
end

local red = Color3.fromRGB(145, 8, 35)
local dark = Color3.fromRGB(15, 12, 18)
local white = Color3.new(1, 1, 1)

local gui = Instance.new("ScreenGui")
gui.Name = "KAIZEN_CHAT_ADDON"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local alive = true
local coreStopped = false
local addonDragConnections = {}
gui.Destroying:Connect(function()
    alive = false
    for _, connection in ipairs(addonDragConnections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(addonDragConnections)
    if _G.KAIZEN_TWO_STAGE_STOP then _G.KAIZEN_TWO_STAGE_STOP = nil end
    _G.KAIZEN_OPEN_CHAT = nil
    _G.KAIZEN_OPEN_MEMBERS = nil
end)

-- Two-stage shutdown dialog, invoked by the original core menu's shutdown button.
local dialog = make("Frame", {
    Name = "KAIZEN_TWO_STAGE_CONFIRM",
    Size = UDim2.fromOffset(286, 154),
    Position = UDim2.new(0.5, -143, 0.5, -77),
    BackgroundColor3 = Color3.fromRGB(18, 12, 18),
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 100,
}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 12)}, dialog)
make("UIStroke", {Color = Color3.fromRGB(235, 25, 65), Thickness = 1.8}, dialog)

local dialogText = make("TextLabel", {
    Size = UDim2.new(1, -20, 0, 72),
    Position = UDim2.fromOffset(10, 8),
    BackgroundTransparency = 1,
    Text = "هل تريد إيقاف السكربت؟",
    TextColor3 = white,
    Font = Enum.Font.GothamBold,
    TextSize = 16,
    TextWrapped = true,
    ZIndex = 101,
}, dialog)

local yesButton = make("TextButton", {
    Size = UDim2.new(0.43, 0, 0, 36),
    Position = UDim2.new(0.06, 0, 1, -46),
    BackgroundColor3 = Color3.fromRGB(155, 8, 38),
    Text = "نعم",
    TextColor3 = white,
    Font = Enum.Font.GothamBold,
    TextSize = 15,
    ZIndex = 101,
}, dialog)
make("UICorner", {CornerRadius = UDim.new(0, 8)}, yesButton)

local noButton = make("TextButton", {
    Size = UDim2.new(0.43, 0, 0, 36),
    Position = UDim2.new(0.51, 0, 1, -46),
    BackgroundColor3 = Color3.fromRGB(55, 48, 55),
    Text = "لا",
    TextColor3 = white,
    Font = Enum.Font.GothamBold,
    TextSize = 15,
    ZIndex = 101,
}, dialog)
make("UICorner", {CornerRadius = UDim.new(0, 8)}, noButton)

local dialogStage = 1
local function closeDialog()
    dialog.Visible = false
    dialogStage = 1
    dialogText.Text = "هل تريد إيقاف السكربت؟"
end

local function stopCore()
    if coreStopped then return end
    coreStopped = true
    local shutdown = _G.KAIZEN_SHUTDOWN
    if type(shutdown) == "function" then
        local ok, err = pcall(shutdown)
        if not ok then
            warn("[KAIZEN] Core shutdown error: " .. tostring(err))
        end
    else
        warn("[KAIZEN] Core shutdown function was not exported")
    end
end

_G.KAIZEN_TWO_STAGE_STOP = function()
    if not alive or coreStopped then return end
    dialogStage = 1
    dialogText.Text = "هل تريد إيقاف السكربت؟"
    dialog.Visible = true
end

yesButton.Activated:Connect(function()
    if dialogStage == 1 then
        dialogStage = 2
        dialogText.Text = "هل تريد إيقاف الشات والأعضاء أيضًا؟"
        return
    end

    -- Stage 2: Yes stops everything.
    stopCore()
    closeDialog()
    if gui and gui.Parent then
        gui:Destroy()
    end
end)

noButton.Activated:Connect(function()
    if dialogStage == 1 then
        -- Stage 1: No cancels without changing anything.
        closeDialog()
        return
    end

    -- Stage 2: No stops only the core script; chat/members stay active.
    stopCore()
    closeDialog()
end)

-- Floating buttons share one draggable holder.
local holder = make("Frame", {
    Name = "KAIZEN_FLOATING_BUTTONS",
    Size = UDim2.fromOffset(122, 88),
    Position = UDim2.new(1, -136, 0.58, 0),
    BackgroundTransparency = 1,
    Active = true,
}, gui)

local launcher = make("TextButton", {
    Name = "KAIZEN_CHAT_BUTTON",
    Size = UDim2.fromOffset(116, 42),
    Position = UDim2.fromOffset(0, 0),
    BackgroundColor3 = red,
    Text = "KAIZEN CHAT",
    TextColor3 = white,
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    AutoButtonColor = true,
    Active = true,
}, holder)
make("UICorner", {CornerRadius = UDim.new(0, 9)}, launcher)
make("UIStroke", {Color = Color3.fromRGB(235, 25, 65), Thickness = 1.5}, launcher)

local membersButton = make("TextButton", {
    Name = "KAIZEN_MEMBERS_BUTTON",
    Size = UDim2.fromOffset(116, 36),
    Position = UDim2.fromOffset(0, 47),
    BackgroundColor3 = Color3.fromRGB(65, 8, 22),
    Text = "عرض الأعضاء",
    TextColor3 = white,
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    AutoButtonColor = true,
    Active = true,
}, holder)
make("UICorner", {CornerRadius = UDim.new(0, 9)}, membersButton)
make("UIStroke", {Color = Color3.fromRGB(235, 25, 65), Thickness = 1.2}, membersButton)

local function makeDraggable(target, handle)
    local dragging = false
    local dragStart, startPosition
    handle.InputBegan:Connect(function(inputObject)
        if inputObject.UserInputType == Enum.UserInputType.MouseButton1
            or inputObject.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = inputObject.Position
            startPosition = target.Position
        end
    end)
    table.insert(addonDragConnections, UserInputService.InputChanged:Connect(function(inputObject)
        if dragging and (inputObject.UserInputType == Enum.UserInputType.MouseMovement
            or inputObject.UserInputType == Enum.UserInputType.Touch) then
            local delta = inputObject.Position - dragStart
            target.Position = UDim2.new(
                startPosition.X.Scale, startPosition.X.Offset + delta.X,
                startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
            )
        end
    end))
    table.insert(addonDragConnections, UserInputService.InputEnded:Connect(function(inputObject)
        if inputObject.UserInputType == Enum.UserInputType.MouseButton1
            or inputObject.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))
end
makeDraggable(holder, launcher)
holder.Visible = false

-- Original KAIZEN menu: dance button and one toggle for both floating buttons.
local playerGui = LocalPlayer:WaitForChild("PlayerGui")
local originalGui = playerGui:WaitForChild("KAIZEN_SHADOW_V3", 8)
local originalMain = originalGui and originalGui:FindFirstChild("Main")
local originalScroll = originalMain and originalMain:FindFirstChildWhichIsA("ScrollingFrame")

if originalScroll then
    local danceButton = make("TextButton", {
        Name = "KAIZEN_DANCES_BUTTON",
        LayoutOrder = 99999,
        Size = UDim2.new(1, -8, 0, 38),
        BackgroundColor3 = Color3.fromRGB(65, 8, 22),
        TextColor3 = white,
        Text = "رقصات",
        Font = Enum.Font.GothamBold,
        TextSize = 14,
        AutoButtonColor = true,
    }, originalScroll)
    make("UICorner", {CornerRadius = UDim.new(0, 8)}, danceButton)
    make("UIStroke", {Color = Color3.fromRGB(150, 15, 40), Thickness = 1}, danceButton)

    local danceBusy = false
    danceButton.Activated:Connect(function()
        if danceBusy or not alive then return end
        danceBusy = true
        task.spawn(function()
            local ok, err = pcall(function()
                local source = game:HttpGet(DANCE_URL)
                local loader, compileError = loadstring(source)
                assert(type(loader) == "function", tostring(compileError or "تعذر تحميل سكربت الرقصات"))
                loader()
            end)
            if not ok then warn("[KAIZEN] Dance loader failed: " .. tostring(err)) end
            task.wait(1)
            danceBusy = false
        end)
    end)

    local toggleButton = make("TextButton", {
        Name = "KAIZEN_FLOATING_TOGGLE",
        LayoutOrder = 100000,
        Size = UDim2.new(1, -8, 0, 38),
        BackgroundColor3 = red,
        Text = "إخفاء أزرار الشات والأعضاء",
        TextColor3 = white,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
    }, originalScroll)
    make("UICorner", {CornerRadius = UDim.new(0, 8)}, toggleButton)
    make("UIStroke", {Color = Color3.fromRGB(150, 15, 40), Thickness = 1}, toggleButton)

    local hidden = false
    toggleButton.Activated:Connect(function()
        hidden = not hidden
        holder.Visible = not hidden
        toggleButton.Text = hidden
            and "إظهار أزرار الشات والأعضاء"
            or "إخفاء أزرار الشات والأعضاء"
    end)
else
    warn("[KAIZEN] Original menu not found; dance/toggle buttons were not inserted")
end

-- Chat window.
local panel = make("Frame", {
    Name = "KAIZEN_CHAT_WINDOW",
    Size = UDim2.new(0, 250, 0, 285),
    Position = UDim2.new(0.5, -125, 0.5, -142),
    BackgroundColor3 = dark,
    BorderSizePixel = 0,
    Visible = false,
}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 12)}, panel)
make("UIStroke", {Color = Color3.fromRGB(235, 25, 65), Thickness = 1.7}, panel)

local title = make("TextLabel", {
    Size = UDim2.new(1, -42, 0, 34),
    Position = UDim2.fromOffset(8, 4),
    BackgroundTransparency = 1,
    Active = true,
    Text = "KAIZEN CHAT • عام",
    TextColor3 = white,
    Font = Enum.Font.GothamBlack,
    TextSize = 15,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local close = make("TextButton", {
    Size = UDim2.fromOffset(30, 28),
    Position = UDim2.new(1, -35, 0, 5),
    BackgroundColor3 = red,
    Text = "×",
    TextColor3 = white,
    Font = Enum.Font.GothamBold,
    TextSize = 20,
}, panel)
make("UICorner", {CornerRadius = UDim.new(0, 6)}, close)
close.Activated:Connect(function() panel.Visible = false end)
launcher.Activated:Connect(function() panel.Visible = not panel.Visible end)
_G.KAIZEN_OPEN_CHAT = function() if panel and panel.Parent then panel.Visible = true end end
makeDraggable(panel, title)

local status = make("TextLabel", {
    Size = UDim2.new(1, -16, 0, 20),
    Position = UDim2.fromOffset(8, 38),
    BackgroundTransparency = 1,
    Text = "جارٍ الاتصال...",
    TextColor3 = Color3.fromRGB(255, 125, 145),
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local messagesFrame = make("ScrollingFrame", {
    Size = UDim2.new(1, -16, 1, -112),
    Position = UDim2.fromOffset(8, 62),
    BackgroundColor3 = Color3.fromRGB(24, 19, 25),
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(),
}, panel)
make("UICorner", {CornerRadius = UDim.new(0, 7)}, messagesFrame)
make("UIListLayout", {
    Padding = UDim.new(0, 5),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, messagesFrame)
make("UIPadding", {
    PaddingTop = UDim.new(0, 6),
    PaddingBottom = UDim.new(0, 6),
    PaddingLeft = UDim.new(0, 6),
    PaddingRight = UDim.new(0, 6),
}, messagesFrame)

local input = make("TextBox", {
    Size = UDim2.new(1, -82, 0, 34),
    Position = UDim2.new(0, 8, 1, -42),
    BackgroundColor3 = Color3.fromRGB(35, 28, 35),
    TextColor3 = white,
    PlaceholderText = "اكتب رسالتك...",
    PlaceholderColor3 = Color3.fromRGB(180, 160, 170),
    ClearTextOnFocus = false,
    Font = Enum.Font.Gotham,
    TextSize = 13,
    Text = "",
}, panel)
make("UICorner", {CornerRadius = UDim.new(0, 7)}, input)

local send = make("TextButton", {
    Size = UDim2.fromOffset(66, 34),
    Position = UDim2.new(1, -74, 1, -42),
    BackgroundColor3 = red,
    Text = "إرسال",
    TextColor3 = white,
    Font = Enum.Font.GothamBold,
    TextSize = 13,
}, panel)
make("UICorner", {CornerRadius = UDim.new(0, 7)}, send)

local lastMessageId = 0
local sending = false
local MAX_VISIBLE_MESSAGES = 100
local messageNodes = {}

local function addMessage(item)
    local id = tonumber(item.id) or 0
    if id <= lastMessageId then return end
    lastMessageId = math.max(lastMessageId, id)

    local label = make("TextLabel", {
        Size = UDim2.new(1, -4, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = id,
        BackgroundColor3 = Color3.fromRGB(42, 24, 32),
        BorderSizePixel = 0,
        Text = tostring(item.sender_id or item.username or "مستخدم") .. ": " .. tostring(item.message or ""),
        TextColor3 = Color3.fromRGB(255, 235, 240),
        Font = Enum.Font.Gotham,
        TextSize = 15,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
    }, messagesFrame)
    make("UICorner", {CornerRadius = UDim.new(0, 6)}, label)
    make("UIPadding", {
        PaddingLeft = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 8),
        PaddingTop = UDim.new(0, 5),
        PaddingBottom = UDim.new(0, 5),
    }, label)

    table.insert(messageNodes, label)
    if #messageNodes > MAX_VISIBLE_MESSAGES then
        local oldest = table.remove(messageNodes, 1)
        if oldest and oldest.Parent then oldest:Destroy() end
    end

    task.defer(function()
        if messagesFrame.Parent then
            messagesFrame.CanvasPosition = Vector2.new(0, math.max(0, messagesFrame.AbsoluteCanvasSize.Y))
        end
    end)
end

local function pollMessages()
    local ok, result = pcall(function()
        return apiCall("GET", "/messages?after=" .. tostring(lastMessageId))
    end)

    if ok and type(result) == "table" and type(result.messages) == "table" then
        for _, item in ipairs(result.messages) do
            addMessage(item)
        end
        return true
    elseif not ok then
        status.Text = "انقطع الاتصال - إعادة المحاولة..."
    end
    return false
end

local function sendMessage()
    if sending or not alive then return end
    local message = input.Text:gsub("^%s+", ""):gsub("%s+$", "")
    if message == "" then return end
    if #message > 500 then
        status.Text = "الرسالة أطول من 500 حرف"
        return
    end
    sending = true
    send.Text = "..."
    task.spawn(function()
        local ok, err = pcall(function()
            apiCall("POST", "/send", {
                senderId = LocalPlayer.Name,
                message = message,
            })
        end)
        if not alive then return end
        if ok then
            input.Text = ""
            status.Text = "تم إرسال الرسالة"
            -- Pull the accepted message immediately; do not wait for the next poll.
            pollMessages()
        else
            status.Text = "فشل الإرسال: " .. tostring(err):sub(1, 70)
        end
        send.Text = "إرسال"
        sending = false
    end)
end
send.Activated:Connect(sendMessage)
input.FocusLost:Connect(function(enterPressed)
    if enterPressed then sendMessage() end
end)

-- Independent members window with JOIN.
local membersPanel = make("Frame", {
    Name = "KAIZEN_MEMBERS_WINDOW",
    Size = UDim2.fromOffset(270, 320),
    Position = UDim2.new(0.5, -135, 0.5, -160),
    BackgroundColor3 = dark,
    BorderSizePixel = 0,
    Visible = false,
}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 12)}, membersPanel)
make("UIStroke", {Color = Color3.fromRGB(235, 25, 65), Thickness = 1.7}, membersPanel)

local membersTitle = make("TextLabel", {
    Size = UDim2.new(1, -45, 0, 36),
    Position = UDim2.fromOffset(10, 4),
    BackgroundTransparency = 1,
    Text = "KAIZEN • الأعضاء النشطون",
    TextColor3 = white,
    Font = Enum.Font.GothamBlack,
    TextSize = 13,
    TextXAlignment = Enum.TextXAlignment.Left,
    Active = true,
}, membersPanel)

local membersClose = make("TextButton", {
    Size = UDim2.fromOffset(30, 28),
    Position = UDim2.new(1, -36, 0, 5),
    BackgroundColor3 = red,
    Text = "×",
    TextColor3 = white,
    Font = Enum.Font.GothamBold,
    TextSize = 20,
}, membersPanel)
make("UICorner", {CornerRadius = UDim.new(0, 6)}, membersClose)
membersClose.Activated:Connect(function() membersPanel.Visible = false end)
_G.KAIZEN_OPEN_MEMBERS = function() if membersPanel and membersPanel.Parent then membersPanel.Visible = true end end

local membersStatus = make("TextLabel", {
    Size = UDim2.new(1, -16, 0, 22),
    Position = UDim2.fromOffset(8, 40),
    BackgroundTransparency = 1,
    Text = "جارٍ تحميل الأعضاء...",
    TextColor3 = Color3.fromRGB(255, 125, 145),
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
}, membersPanel)

local membersList = make("ScrollingFrame", {
    Size = UDim2.new(1, -16, 1, -76),
    Position = UDim2.fromOffset(8, 66),
    BackgroundColor3 = Color3.fromRGB(24, 19, 25),
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(),
}, membersPanel)
make("UICorner", {CornerRadius = UDim.new(0, 7)}, membersList)
make("UIListLayout", {
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, membersList)
make("UIPadding", {
    PaddingTop = UDim.new(0, 6),
    PaddingBottom = UDim.new(0, 6),
    PaddingLeft = UDim.new(0, 6),
    PaddingRight = UDim.new(0, 6),
}, membersList)

membersButton.Activated:Connect(function()
    membersPanel.Visible = not membersPanel.Visible
end)
makeDraggable(membersPanel, membersTitle)

local function clearMembers()
    for _, child in ipairs(membersList:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextLabel") then
            child:Destroy()
        end
    end
end

local function refreshMembers()
    local success, result = pcall(function()
        return apiCall("GET", "/members")
    end)
    if not success then
        membersStatus.Text = "تعذر تحميل الأعضاء"
        return
    end
    if type(result) ~= "table" or type(result.members) ~= "table" then
        membersStatus.Text = "استجابة الأعضاء غير صحيحة"
        return
    end

    clearMembers()
    local count = 0
    for _, member in ipairs(result.members) do
        local userId = tostring(member.user_id or "")
        local username = tostring(member.username or "Player")
        local placeId = tostring(member.place_id or "")
        local jobId = tostring(member.job_id or "")

        if userId ~= tostring(LocalPlayer.UserId) then
            count += 1
            local row = make("Frame", {
                Name = "MemberRow_" .. count,
                Size = UDim2.new(1, -4, 0, 48),
                BackgroundColor3 = Color3.fromRGB(42, 24, 32),
                BorderSizePixel = 0,
                LayoutOrder = count,
            }, membersList)
            make("UICorner", {CornerRadius = UDim.new(0, 6)}, row)

            make("TextLabel", {
                Size = UDim2.new(1, -75, 1, 0),
                Position = UDim2.fromOffset(7, 0),
                BackgroundTransparency = 1,
                Text = username,
                TextColor3 = white,
                Font = Enum.Font.GothamBold,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, row)

            local joinButton = make("TextButton", {
                Size = UDim2.fromOffset(60, 30),
                Position = UDim2.new(1, -66, 0.5, -15),
                BackgroundColor3 = Color3.fromRGB(20, 115, 65),
                Text = "JOIN",
                TextColor3 = white,
                Font = Enum.Font.GothamBold,
                TextSize = 11,
            }, row)
            make("UICorner", {CornerRadius = UDim.new(0, 6)}, joinButton)

            joinButton.Activated:Connect(function()
                local numericPlaceId = tonumber(placeId)
                if not numericPlaceId or jobId == "" then
                    membersStatus.Text = "بيانات سيرفر العضو غير متاحة"
                    return
                end
                membersStatus.Text = "جارٍ الانضمام إلى " .. username
                joinButton.Text = "..."
                local teleportOk, teleportError = pcall(function()
                    TeleportService:TeleportToPlaceInstance(numericPlaceId, jobId, LocalPlayer)
                end)
                if not teleportOk then
                    membersStatus.Text = "تعذر الانضمام إلى السيرفر"
                    joinButton.Text = "JOIN"
                    warn("[KAIZEN] Join error: " .. tostring(teleportError))
                end
            end)
        end
    end

    membersStatus.Text = "الأعضاء النشطون: " .. tostring(count)
end

-- Register once, then poll messages/members and send presence heartbeat.
task.spawn(function()
    if not http then
        status.Text = "المشغّل لا يدعم طلبات HTTP"
        membersStatus.Text = "المشغّل لا يدعم HTTP"
        return
    end

    local registered, registerError = pcall(function()
        apiCall("POST", "/register", {
            userId = tostring(LocalPlayer.UserId),
            username = tostring(LocalPlayer.Name),
        })
    end)
    if registered then
        status.Text = "متصل • الشات العام"
    else
        status.Text = "تعذر التسجيل: " .. tostring(registerError):sub(1, 65)
        membersStatus.Text = "تعذر التسجيل في النظام"
        return
    end

    task.spawn(function()
        while alive and gui.Parent do
            pollMessages()
            task.wait(0.1)
        end
    end)

    task.spawn(function()
        while alive and gui.Parent do
            local success, heartbeatError = pcall(function()
                apiCall("POST", "/heartbeat", {
                    userId = tostring(LocalPlayer.UserId),
                    username = tostring(LocalPlayer.Name),
                    placeId = tostring(game.PlaceId),
                    jobId = tostring(game.JobId),
                })
            end)
            if not success then
                warn("[KAIZEN] Heartbeat error: " .. tostring(heartbeatError))
            end
            task.wait(5)
        end
    end)

    task.spawn(function()
        while alive and gui.Parent do
            refreshMembers()
            task.wait(2)
        end
    end)
end)

print("[KAIZEN] Chat + Members + Two-stage shutdown loaded")
return true
end
-- Start gate: nothing in the core/chat/members addon starts until Start is pressed.
local gateGui = Instance.new("ScreenGui")
gateGui.Name = "KAIZEN_START_GATE"
gateGui.ResetOnSpawn = false
gateGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gateGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local gateFrame = Instance.new("Frame")
gateFrame.Name = "StartFrame"
gateFrame.Size = UDim2.fromOffset(292, 184)
gateFrame.Position = UDim2.new(0.5, -146, 0.5, -92)
gateFrame.BackgroundColor3 = Color3.fromRGB(9, 12, 30)
gateFrame.BorderSizePixel = 0
gateFrame.Parent = gateGui

local gateCorner = Instance.new("UICorner")
gateCorner.CornerRadius = UDim.new(0, 14)
gateCorner.Parent = gateFrame

local gateStroke = Instance.new("UIStroke")
gateStroke.Color = Color3.fromRGB(155, 95, 255)
gateStroke.Thickness = 2.4
gateStroke.Parent = gateFrame
local gateGradient = Instance.new("UIGradient")
gateGradient.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(38, 22, 82)), ColorSequenceKeypoint.new(0.55, Color3.fromRGB(12, 22, 52)), ColorSequenceKeypoint.new(1, Color3.fromRGB(56, 20, 72))})
gateGradient.Rotation = 35
gateGradient.Parent = gateFrame
local gateTweenService = game:GetService("TweenService")
gateTweenService:Create(gateGradient, TweenInfo.new(18, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), {Rotation = 395}):Play()
local gateGlow = Instance.new("TextLabel")
gateGlow.Size = UDim2.new(1, -20, 0, 30)
gateGlow.Position = UDim2.fromOffset(10, 4)
gateGlow.BackgroundTransparency = 1
gateGlow.Text = "☾   ✦   SHADOW AWAKENING   ✦   ☽"
gateGlow.TextColor3 = Color3.fromRGB(190, 155, 255)
gateGlow.Font = Enum.Font.GothamBold
gateGlow.TextSize = 11
gateGlow.Parent = gateFrame

local gateTitle = Instance.new("TextLabel")
gateTitle.Size = UDim2.new(1, -20, 0, 48)
gateTitle.Position = UDim2.fromOffset(10, 32)
gateTitle.BackgroundTransparency = 1
gateTitle.Text = "✦  KAIZEN SHADOW V3  ✦"
gateTitle.TextColor3 = Color3.new(1, 1, 1)
gateTitle.Font = Enum.Font.GothamBlack
gateTitle.TextSize = 19
gateTitle.Parent = gateFrame

local gateSubtitle = Instance.new("TextLabel")
gateSubtitle.Size = UDim2.new(1, -20, 0, 24)
gateSubtitle.Position = UDim2.fromOffset(10, 78)
gateSubtitle.BackgroundTransparency = 1
gateSubtitle.Text = "اضغط ابدأ لتشغيل السكربت والشات والأعضاء"
gateSubtitle.TextColor3 = Color3.fromRGB(205, 195, 235)
gateSubtitle.Font = Enum.Font.Gotham
gateSubtitle.TextSize = 11
gateSubtitle.Parent = gateFrame

local startButton = Instance.new("TextButton")
startButton.Size = UDim2.new(1, -36, 0, 42)
startButton.Position = UDim2.new(0, 18, 1, -56)
startButton.BackgroundColor3 = Color3.fromRGB(85, 45, 160)
startButton.Text = "ابدأ"
startButton.TextColor3 = Color3.new(1, 1, 1)
startButton.Font = Enum.Font.GothamBold
startButton.TextSize = 16
startButton.Parent = gateFrame

local startCorner = Instance.new("UICorner")
startCorner.CornerRadius = UDim.new(0, 9)
startCorner.Parent = startButton
local startGradient = Instance.new("UIGradient")
startGradient.Color = ColorSequence.new(Color3.fromRGB(135, 70, 220), Color3.fromRGB(45, 75, 165))
startGradient.Rotation = 0
startGradient.Parent = startButton

local started = false
startButton.Activated:Connect(function()
    if started then return end
    started = true
    startButton.Text = "جارٍ التشغيل..."
    startButton.Active = false

    task.spawn(function()
        local callOk, runtimeOk = pcall(__KAIZEN_START_RUNTIME__)
        if not callOk or runtimeOk ~= true then
            local failure = callOk and "Runtime did not finish initialization" or tostring(runtimeOk)
            warn("[KAIZEN] Startup failed: " .. failure)
            local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
            local partialAddon = playerGui and playerGui:FindFirstChild("KAIZEN_CHAT_ADDON")
            if partialAddon then pcall(function() partialAddon:Destroy() end) end
            if type(_G.KAIZEN_SHUTDOWN) == "function" then
                pcall(_G.KAIZEN_SHUTDOWN)
                _G.KAIZEN_SHUTDOWN = nil
            end
            if gateGui.Parent then
                gateFrame.Visible = true
                startButton.Text = "فشل التشغيل - حاول مرة أخرى"
                gateSubtitle.Text = "راجع سجل الأخطاء في المشغّل ثم أعد المحاولة"
                startButton.Active = true
                started = false
            end
        else
            if gateGui and gateGui.Parent then gateGui:Destroy() end
        end
    end)
end)
