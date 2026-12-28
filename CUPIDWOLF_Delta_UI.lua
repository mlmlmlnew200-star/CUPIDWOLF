--[[
CUPIDWOLF HUB - Mobile Luau GUI
Version: 3.0.0
Purpose: Standalone interface / UI prototype.
This file creates the interface and local toggle states only.
It does not automate a third-party game, bypass anti-cheat, or invoke remote events.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Remove an older copy if this script is run again.
local old = playerGui:FindFirstChild("CUPIDWOLF_GUI")
if old then
    old:Destroy()
end

local COLORS = {
    background = Color3.fromRGB(12, 9, 19),
    panel = Color3.fromRGB(22, 16, 34),
    panel2 = Color3.fromRGB(31, 22, 48),
    purple = Color3.fromRGB(139, 92, 246),
    purpleDark = Color3.fromRGB(91, 55, 160),
    text = Color3.fromRGB(245, 240, 255),
    muted = Color3.fromRGB(165, 151, 190),
    green = Color3.fromRGB(91, 220, 151),
    red = Color3.fromRGB(255, 105, 125),
    stroke = Color3.fromRGB(76, 53, 111),
}

local gui = Instance.new("ScreenGui")
gui.Name = "CUPIDWOLF_GUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local function corner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 10)
    c.Parent = parent
    return c
end

local function stroke(parent, color, thickness, transparency)
    local s = Instance.new("UIStroke")
    s.Color = color or COLORS.stroke
    s.Thickness = thickness or 1
    s.Transparency = transparency or 0
    s.Parent = parent
    return s
end

local function make(className, props, parent)
    local obj = Instance.new(className)
    for k, v in pairs(props or {}) do
        obj[k] = v
    end
    obj.Parent = parent
    return obj
end

local function label(parent, text, size, color, bold)
    return make("TextLabel", {
        BackgroundTransparency = 1,
        Text = text,
        Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
        TextSize = size or 13,
        TextColor3 = color or COLORS.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        Size = UDim2.new(1, 0, 0, 22),
    }, parent)
end

local main = make("Frame", {
    Name = "Main",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(540, 390),
    BackgroundColor3 = COLORS.background,
    BorderSizePixel = 0,
}, gui)
corner(main, 15)
stroke(main, COLORS.purple, 1.5)

local sizeConstraint = Instance.new("UISizeConstraint")
sizeConstraint.MinSize = Vector2.new(310, 300)
sizeConstraint.MaxSize = Vector2.new(600, 520)
sizeConstraint.Parent = main

local scale = Instance.new("UIScale")
scale.Parent = main

local function updateScale()
    local camera = workspace.CurrentCamera
    if not camera then return end
    local viewport = camera.ViewportSize
    scale.Scale = math.clamp(math.min(viewport.X / 590, viewport.Y / 440), 0.62, 1)
end
updateScale()
if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
end

local top = make("Frame", {
    Name = "TopBar",
    Size = UDim2.new(1, 0, 0, 56),
    BackgroundColor3 = COLORS.panel,
    BorderSizePixel = 0,
}, main)
corner(top, 15)

local topCover = make("Frame", {
    Position = UDim2.new(0, 0, 1, -14),
    Size = UDim2.new(1, 0, 0, 14),
    BackgroundColor3 = COLORS.panel,
    BorderSizePixel = 0,
}, top)

local logo = make("Frame", {
    Position = UDim2.fromOffset(13, 10),
    Size = UDim2.fromOffset(36, 36),
    BackgroundColor3 = COLORS.purpleDark,
    BorderSizePixel = 0,
}, top)
corner(logo, 11)
make("TextLabel", {
    BackgroundTransparency = 1,
    Size = UDim2.fromScale(1, 1),
    Text = "🐺",
    Font = Enum.Font.GothamBold,
    TextSize = 20,
    TextColor3 = COLORS.text,
}, logo)

local title = make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(59, 8),
    Size = UDim2.new(1, -160, 0, 23),
    Text = "CUPIDWOLF",
    Font = Enum.Font.GothamBold,
    TextSize = 17,
    TextColor3 = COLORS.text,
    TextXAlignment = Enum.TextXAlignment.Left,
}, top)

local subtitle = make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(60, 30),
    Size = UDim2.new(1, -160, 0, 16),
    Text = "MOBILE HUB  •  UI EDITION",
    Font = Enum.Font.Gotham,
    TextSize = 9,
    TextColor3 = COLORS.muted,
    TextXAlignment = Enum.TextXAlignment.Left,
}, top)

local function topButton(text, x, color)
    local b = make("TextButton", {
        Position = UDim2.new(1, x, 0, 13),
        Size = UDim2.fromOffset(30, 30),
        BackgroundColor3 = color,
        Text = text,
        Font = Enum.Font.GothamBold,
        TextSize = 15,
        TextColor3 = COLORS.text,
        AutoButtonColor = true,
        BorderSizePixel = 0,
    }, top)
    corner(b, 9)
    return b
end

local minimizeButton = topButton("—", -73, COLORS.panel2)
local closeButton = topButton("×", -37, Color3.fromRGB(111, 39, 65))

local body = make("Frame", {
    Name = "Body",
    Position = UDim2.fromOffset(12, 67),
    Size = UDim2.new(1, -24, 1, -79),
    BackgroundTransparency = 1,
}, main)

local sidebar = make("Frame", {
    Size = UDim2.new(0, 128, 1, 0),
    BackgroundColor3 = COLORS.panel,
    BorderSizePixel = 0,
}, body)
corner(sidebar, 12)

local navLayout = Instance.new("UIListLayout")
navLayout.Padding = UDim.new(0, 6)
navLayout.SortOrder = Enum.SortOrder.LayoutOrder
navLayout.Parent = sidebar

local navPadding = Instance.new("UIPadding")
navPadding.PaddingTop = UDim.new(0, 10)
navPadding.PaddingLeft = UDim.new(0, 8)
navPadding.PaddingRight = UDim.new(0, 8)
navPadding.Parent = sidebar

local content = make("Frame", {
    Position = UDim2.new(0, 138, 0, 0),
    Size = UDim2.new(1, -138, 1, 0),
    BackgroundColor3 = COLORS.panel,
    BorderSizePixel = 0,
}, body)
corner(content, 12)

local pageTitle = make("TextLabel", {
    Position = UDim2.fromOffset(15, 11),
    Size = UDim2.new(1, -30, 0, 25),
    BackgroundTransparency = 1,
    Text = "DASHBOARD",
    Font = Enum.Font.GothamBold,
    TextSize = 14,
    TextColor3 = COLORS.text,
    TextXAlignment = Enum.TextXAlignment.Left,
}, content)

local pageSubtitle = make("TextLabel", {
    Position = UDim2.fromOffset(15, 36),
    Size = UDim2.new(1, -30, 0, 18),
    BackgroundTransparency = 1,
    Text = "Welcome back. Choose a module.",
    Font = Enum.Font.Gotham,
    TextSize = 10,
    TextColor3 = COLORS.muted,
    TextXAlignment = Enum.TextXAlignment.Left,
}, content)

local page = make("ScrollingFrame", {
    Position = UDim2.fromOffset(12, 62),
    Size = UDim2.new(1, -24, 1, -74),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = COLORS.purple,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, content)

local pageLayout = Instance.new("UIListLayout")
pageLayout.Padding = UDim.new(0, 8)
pageLayout.SortOrder = Enum.SortOrder.LayoutOrder
pageLayout.Parent = page

local pagePadding = Instance.new("UIPadding")
pagePadding.PaddingBottom = UDim.new(0, 8)
pagePadding.Parent = page

local function clearPage()
    for _, child in ipairs(page:GetChildren()) do
        if child:IsA("GuiObject") and child ~= pageLayout and child ~= pagePadding then
            child:Destroy()
        end
    end
end

local function sectionCard(titleText, description)
    local card = make("Frame", {
        Size = UDim2.new(1, -2, 0, 66),
        BackgroundColor3 = COLORS.panel2,
        BorderSizePixel = 0,
    }, page)
    corner(card, 10)
    stroke(card, COLORS.stroke, 1, 0.55)
    local t = label(card, titleText, 12, COLORS.text, true)
    t.Position = UDim2.fromOffset(12, 8)
    t.Size = UDim2.new(1, -24, 0, 20)
    local d = label(card, description or "", 10, COLORS.muted, false)
    d.Position = UDim2.fromOffset(12, 30)
    d.Size = UDim2.new(1, -24, 0, 22)
    return card
end

local toggleStates = {}
local toggleCallbacks = {}

local function addToggle(name, description, defaultValue, callback)
    local card = make("Frame", {
        Size = UDim2.new(1, -2, 0, 66),
        BackgroundColor3 = COLORS.panel2,
        BorderSizePixel = 0,
    }, page)
    corner(card, 10)
    stroke(card, COLORS.stroke, 1, 0.55)

    local t = label(card, name, 12, COLORS.text, true)
    t.Position = UDim2.fromOffset(12, 8)
    t.Size = UDim2.new(1, -100, 0, 20)

    local d = label(card, description or "Interface control", 9, COLORS.muted, false)
    d.Position = UDim2.fromOffset(12, 31)
    d.Size = UDim2.new(1, -100, 0, 18)

    local button = make("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -11, 0.5, 0),
        Size = UDim2.fromOffset(64, 29),
        BackgroundColor3 = defaultValue and COLORS.purple or Color3.fromRGB(65, 57, 77),
        Text = defaultValue and "ON" or "OFF",
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        TextColor3 = COLORS.text,
        BorderSizePixel = 0,
    }, card)
    corner(button, 9)

    toggleStates[name] = defaultValue == true
    toggleCallbacks[name] = callback

    button.Activated:Connect(function()
        toggleStates[name] = not toggleStates[name]
        local enabled = toggleStates[name]
        button.Text = enabled and "ON" or "OFF"
        local targetColor = enabled and COLORS.purple or Color3.fromRGB(65, 57, 77)
        TweenService:Create(button, TweenInfo.new(0.15), {BackgroundColor3 = targetColor}):Play()
        if callback then
            callback(enabled)
        end
    end)
end

local statusLabel
local function addStatus(text)
    local card = sectionCard("STATUS", text)
    statusLabel = card:FindFirstChildWhichIsA("TextLabel")
    return card
end

local function showDashboard()
    pageTitle.Text = "DASHBOARD"
    pageSubtitle.Text = "Welcome to your CUPIDWOLF interface."
    clearPage()
    sectionCard("SYSTEM STATUS", "GUI loaded successfully.")
    sectionCard("BUILD", "CUPIDWOLF HUB • Version 3.0.0")
    sectionCard("MODULES", "Mining • Fish • Forge • Utility • Safety")
    sectionCard("NOTICE", "Controls on this UI change local display state only.")
end

local function showModule(moduleName)
    pageTitle.Text = string.upper(moduleName)
    pageSubtitle.Text = "Configure the " .. moduleName .. " interface."
    clearPage()

    if moduleName == "Mining" then
        addToggle("Auto Mining", "Local UI toggle; no game actions connected.", false)
        sectionCard("ROCK ROUTE", "Rock 1 → Rock 2 → Rock 3 (display plan)")
        sectionCard("MODULE STATUS", "IDLE — connect only to an authorized test project.")
    elseif moduleName == "Fish" then
        addToggle("Auto Cast", "Local interface toggle.", false)
        addToggle("Auto Wait Fish", "Local interface toggle.", false)
        addToggle("Auto Reel", "Local interface toggle.", false)
        addToggle("Auto Repeat", "Local interface toggle.", false)
        sectionCard("FISH STATUS", "WAITING FOR FISH — display only")
    elseif moduleName == "Forge" then
        addToggle("Auto Forge", "Local interface toggle.", false)
        sectionCard("MATERIAL", "Material selection is a UI placeholder.")
        sectionCard("FORGE STATUS", "WAITING — display only")
    elseif moduleName == "Utility" then
        addToggle("Auto Eat", "Local interface toggle.", false)
        addToggle("Auto Drink", "Local interface toggle.", false)
        sectionCard("HUNGER THRESHOLD", "Default display value: 30%")
        sectionCard("THIRST THRESHOLD", "Default display value: 30%")
        sectionCard("ORE CHECKER", "No game data source connected.")
        sectionCard("ORE PRICE CHECKER", "No price source connected.")
    elseif moduleName == "Safety" then
        sectionCard("SAFETY MONITOR", "Manual stop control for this interface.")
        local stop = make("TextButton", {
            Size = UDim2.new(1, -2, 0, 42),
            BackgroundColor3 = Color3.fromRGB(130, 38, 61),
            Text = "STOP ALL UI TOGGLES",
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextColor3 = COLORS.text,
            BorderSizePixel = 0,
        }, page)
        corner(stop, 10)
        stop.Activated:Connect(function()
            for name, _ in pairs(toggleStates) do
                toggleStates[name] = false
            end
            -- Rebuild the current page so every toggle visibly resets.
            showModule("Safety")
            pageSubtitle.Text = "SAFETY STOP — local UI controls reset."
        end)
        sectionCard("RESUME", "Re-enable individual interface toggles manually.")
    end
end

local navItems = {
    {"Dashboard", "⌂"},
    {"Mining", "⛏"},
    {"Fish", "♧"},
    {"Forge", "⚒"},
    {"Utility", "✦"},
    {"Safety", "盾"},
}

local function addNav(name, symbol, order)
    local b = make("TextButton", {
        Name = name .. "Nav",
        LayoutOrder = order,
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundColor3 = name == "Dashboard" and COLORS.purpleDark or COLORS.panel,
        Text = symbol .. "   " .. name,
        Font = Enum.Font.GothamSemibold,
        TextSize = 11,
        TextColor3 = COLORS.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        BorderSizePixel = 0,
    }, sidebar)
    corner(b, 8)
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 10)
    pad.Parent = b

    b.Activated:Connect(function()
        for _, child in ipairs(sidebar:GetChildren()) do
            if child:IsA("TextButton") then
                child.BackgroundColor3 = COLORS.panel
            end
        end
        b.BackgroundColor3 = COLORS.purpleDark

        if name == "Dashboard" then
            showDashboard()
        else
            showModule(name)
        end
    end)
end

for index, item in ipairs(navItems) do
    addNav(item[1], item[2], index)
end

showDashboard()

-- Drag window using mouse or touch.
local dragging = false
local dragStart
local startPosition

top.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = main.Position
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

local minimized = false
minimizeButton.Activated:Connect(function()
    minimized = not minimized
    body.Visible = not minimized
    main.Size = minimized and UDim2.fromOffset(250, 56) or UDim2.fromOffset(540, 390)
    updateScale()
end)

closeButton.Activated:Connect(function()
    gui:Destroy()
end)

print("[CUPIDWOLF] UI loaded. Interface controls are local-only.")
