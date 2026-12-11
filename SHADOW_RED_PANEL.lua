local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer

local Gui = Instance.new("ScreenGui")
Gui.Name = "SHADOW_PANEL"
Gui.ResetOnSpawn = false
Gui.Parent = player:WaitForChild("PlayerGui")

local Panel = Instance.new("Frame")
Panel.Size = UDim2.fromOffset(155, 76)
Panel.Position = UDim2.new(0.5, -77, 0.5, -38)
Panel.BackgroundColor3 = Color3.fromRGB(20, 8, 10)
Panel.Parent = Gui

Instance.new("UICorner", Panel).CornerRadius = UDim.new(0, 9)

local Stroke = Instance.new("UIStroke")
Stroke.Color = Color3.fromRGB(190, 25, 40)
Stroke.Thickness = 1.8
Stroke.Parent = Panel

local function makeButton(name, y, color)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -12, 0, 27)
    b.Position = UDim2.fromOffset(6, y)
    b.BackgroundColor3 = color
    b.Text = name
    b.TextColor3 = Color3.fromRGB(255, 245, 245)
    b.TextSize = 11
    b.Font = Enum.Font.GothamBold
    b.Parent = Panel

    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)

    local outline = Instance.new("UIStroke")
    outline.Color = Color3.fromRGB(225, 65, 75)
    outline.Thickness = 0.8
    outline.Transparency = 0.25
    outline.Parent = b

    return b
end

local RunButton = makeButton(
    "▶ تشغيل السكربت",
    5,
    Color3.fromRGB(125, 18, 30)
)

local DiscordButton = makeButton(
    "رابط سيرفر ديسكورد",
    39,
    Color3.fromRGB(85, 12, 24)
)

RunButton.Activated:Connect(function()
    RunButton.Text = "جاري التشغيل..."

    local success = pcall(function()
        loadstring(game:HttpGet(
            "https://raw.githubusercontent.com/alix77-r/Krov/refs/heads/main/AntiHitKrovScript.txt"
        ))()
    end)

    RunButton.Text = success and "✓ تم التشغيل" or "فشل التشغيل"
end)

DiscordButton.Activated:Connect(function()
    if setclipboard then
        setclipboard("https://discord.gg/4vWEbjPcM")
        DiscordButton.Text = "تم نسخ الرابط ✓"
    else
        DiscordButton.Text = "انسخ الرابط يدويًا"
    end
end)

-- سحب اللوحة بالكامل، بما فيها الزرين
local dragging = false
local dragStart
local startPos
local dragInput

Panel.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPos = Panel.Position

        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

UIS.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)

UIS.InputChanged:Connect(function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart
        Panel.Position = UDim2.new(
            startPos.X.Scale,
            startPos.X.Offset + delta.X,
            startPos.Y.Scale,
            startPos.Y.Offset + delta.Y
        )
    end
end)
