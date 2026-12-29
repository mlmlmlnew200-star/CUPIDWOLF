--[[ CUPIDWOLF HUB - Mobile Luau GUI Version: 3.3.0 Purpose: Standalone interface / UI prototype. This file manages interface state only. It does not automate a third-party game, bypass anti-cheat, or invoke remote events. ]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
if not player then
    warn("[CUPIDWOLF] Run this as a LocalScript in your own Roblox experience.")
    return
end

local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("CUPIDWOLF_GUI")
if old then old:Destroy() end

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
    off = Color3.fromRGB(65, 57, 77),
    stroke = Color3.fromRGB(76, 53, 111),
}

local gui = Instance.new("ScreenGui")
gui.Name = "CUPIDWOLF_GUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 20
gui.Parent = playerGui

local function make(className, props, parent)
    local obj = Instance.new(className)
    for key, value in pairs(props or {}) do
        obj[key] = value
    end
    obj.Parent = parent
    return obj
end

local function corner(parent, radius)
    return make("UICorner", {
        CornerRadius = UDim.new(0, radius or 10)
    }, parent)
end

local function addStroke(parent, color, thickness, transparency)
    return make("UIStroke", {
        Color = color or COLORS.stroke,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
    }, parent)
end

local function makeLabel(parent, text, size, color, bold)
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
    ClipsDescendants = true,
}, gui)
corner(main, 15)
addStroke(main, COLORS.purple, 1.5)

-- Minimum size supports both the full and minimized layouts.
make("UISizeConstraint", {
    MinSize = Vector2.new(250, 56),
    MaxSize = Vector2.new(600, 520),
}, main)

local uiScale = make("UIScale", {}, main)
local minimized = false

local function updateScale()
    local camera = workspace.CurrentCamera
    if not camera then return end

    local viewport = camera.ViewportSize
    local safeWidth = math.max(1, viewport.X - 24)
    local safeHeight = math.max(1, viewport.Y - 48)
    local targetWidth = minimized and 250 or 540
    local targetHeight = minimized and 56 or 390

    -- Scale against the active layout, so minimizing does not shrink the
    -- already-small title bar a second time.
    uiScale.Scale = math.clamp(
        math.min(safeWidth / targetWidth, safeHeight / targetHeight, 1),
        0.55,
        1
    )
end

local cameraConnection
local function watchCamera()
    if cameraConnection then
        cameraConnection:Disconnect()
        cameraConnection = nil
    end

    local camera = workspace.CurrentCamera
    if camera then
        cameraConnection =
            camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
    end
    updateScale()
end

watchCamera()

local workspaceCameraConnection =
    workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)

local top = make("Frame", {
    Name = "TopBar",
    Size = UDim2.new(1, 0, 0, 56),
    BackgroundColor3 = COLORS.panel,
    BorderSizePixel = 0,
}, main)
corner(top, 15)

make("Frame", {
    Position = UDim2.new(0, 0, 1, -14),
    Size = UDim2.new(1, 0, 0, 14),
    BackgroundColor3 = COLORS.panel,
    BorderSizePixel = 0,
}, top)

local dragArea = make("Frame", {
    Name = "DragArea",
    Position = UDim2.fromOffset(0, 0),
    Size = UDim2.new(1, -82, 1, 0),
    BackgroundTransparency = 1,
    Active = true,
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
    Text = "­Ъљ║",
    Font = Enum.Font.GothamBold,
    TextSize = 20,
    TextColor3 = COLORS.text,
}, logo)

make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(59, 8),
    Size = UDim2.new(1, -160, 0, 23),
    Text = "CUPIDWOLF",
    Font = Enum.Font.GothamBold,
    TextSize = 17,
    TextColor3 = COLORS.text,
    TextXAlignment = Enum.TextXAlignment.Left,
}, top)

make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(60, 30),
    Size = UDim2.new(1, -160, 0, 16),
    Text = "MOBILE HUB Рђб UI EDITION 3.3.0",
    Font = Enum.Font.Gotham,
    TextSize = 9,
    TextColor3 = COLORS.muted,
    TextXAlignment = Enum.TextXAlignment.Left,
}, top)

local function topButton(text, x, color)
    local button = make("TextButton", {
        Position = UDim2.new(1, x, 0, 13),
        Size = UDim2.fromOffset(30, 30),
        BackgroundColor3 = color,
        Text = text,
        Font = Enum.Font.GothamBold,
        TextSize = 15,
        TextColor3 = COLORS.text,
        BorderSizePixel = 0,
        AutoButtonColor = true,
        ZIndex = 5,
    }, top)
    corner(button, 9)
    return button
end

local minimizeButton = topButton("Рђћ", -73, COLORS.panel2)
local closeButton = topButton("├Ќ", -37, Color3.fromRGB(111, 39, 65))

local body = make("Frame", {
    Name = "Body",
    Position = UDim2.fromOffset(12, 67),
    Size = UDim2.new(1, -24, 1, -79),
    BackgroundTransparency = 1,
}, main)

local sidebar = make("ScrollingFrame", {
    Name = "Sidebar",
    Size = UDim2.new(0, 128, 1, 0),
    BackgroundColor3 = COLORS.panel,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = COLORS.purple,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, body)
corner(sidebar, 12)

local navLayout = make("UIListLayout", {
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, sidebar)

make("UIPadding", {
    PaddingTop = UDim.new(0, 10),
    PaddingLeft = UDim.new(0, 8),
    PaddingRight = UDim.new(0, 8),
}, sidebar)

local content = make("Frame", {
    Name = "Content",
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
    Text = "Welcome to your CUPIDWOLF interface.",
    Font = Enum.Font.Gotham,
    TextSize = 10,
    TextColor3 = COLORS.muted,
    TextXAlignment = Enum.TextXAlignment.Left,
}, content)

local page = make("ScrollingFrame", {
    Name = "Page",
    Position = UDim2.fromOffset(12, 62),
    Size = UDim2.new(1, -24, 1, -74),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = COLORS.purple,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, content)

local pageLayout = make("UIListLayout", {
    Padding = UDim.new(0, 8),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, page)

make("UIPadding", {
    PaddingBottom = UDim.new(0, 8)
}, page)

local toggleStates = {}
local toggleButtons = {}
local activePage = "Dashboard"
local closed = false

local function clearPage()
    for _, child in ipairs(page:GetChildren()) do
        if child:IsA("GuiObject") and child ~= pageLayout then
            child:Destroy()
        end
    end
    table.clear(toggleButtons)
end

local function sectionCard(titleText, description)
    local card = make("Frame", {
        Size = UDim2.new(1, -2, 0, 66),
        BackgroundColor3 = COLORS.panel2,
        BorderSizePixel = 0,
    }, page)
    corner(card, 10)
    addStroke(card, COLORS.stroke, 1, 0.55)

    local title = makeLabel(card, titleText, 12, COLORS.text, true)
    title.Position = UDim2.fromOffset(12, 8)
    title.Size = UDim2.new(1, -24, 0, 20)

    local descriptionLabel =
        makeLabel(card, description or "", 10, COLORS.muted, false)
    descriptionLabel.Position = UDim2.fromOffset(12, 30)
    descriptionLabel.Size = UDim2.new(1, -24, 0, 22)

    return card
end

local function addActionCard(titleText, description, buttonText, callback)
    local card = make("Frame", {
        Size = UDim2.new(1, -2, 0, 76),
        BackgroundColor3 = COLORS.panel2,
        BorderSizePixel = 0,
    }, page)
    corner(card, 10)
    addStroke(card, COLORS.stroke, 1, 0.55)

    local title = makeLabel(card, titleText, 11, COLORS.text, true)
    title.Position = UDim2.fromOffset(12, 8)
    title.Size = UDim2.new(1, -112, 0, 20)

    local detail = makeLabel(card, description, 9, COLORS.muted, false)
    detail.Position = UDim2.fromOffset(12, 31)
    detail.Size = UDim2.new(1, -112, 0, 30)
    detail.TextWrapped = true

    local button = make("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(86, 30),
        BackgroundColor3 = COLORS.purpleDark,
        Text = buttonText,
        Font = Enum.Font.GothamBold,
        TextSize = 9,
        TextColor3 = COLORS.text,
        BorderSizePixel = 0,
        AutoButtonColor = true,
    }, card)
    corner(button, 8)
    button.Activated:Connect(callback)
    return card
end

local function setToggle(name, enabled)
    toggleStates[name] = enabled == true

    local button = toggleButtons[name]
    if button and button.Parent then
        button.Text = enabled and "ON" or "OFF"
        local target = enabled and COLORS.purple or COLORS.off
        TweenService:Create(button, TweenInfo.new(0.15), {
            BackgroundColor3 = target,
        }):Play()
    end
end

local function resetAllToggles()
    for name in pairs(toggleStates) do
        toggleStates[name] = false
    end

    for name in pairs(toggleButtons) do
        setToggle(name, false)
    end
end

local function addToggle(name, description)
    local card = make("Frame", {
        Size = UDim2.new(1, -2, 0, 66),
        BackgroundColor3 = COLORS.panel2,
        BorderSizePixel = 0,
    }, page)
    corner(card, 10)
    addStroke(card, COLORS.stroke, 1, 0.55)

    local title = makeLabel(card, name, 12, COLORS.text, true)
    title.Position = UDim2.fromOffset(12, 8)
    title.Size = UDim2.new(1, -100, 0, 20)

    local detail = makeLabel(
        card,
        description or "Interface control only.",
        9,
        COLORS.muted,
        false
    )
    detail.Position = UDim2.fromOffset(12, 31)
    detail.Size = UDim2.new(1, -100, 0, 18)

    local enabled = toggleStates[name] == true
    local button = make("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -11, 0.5, 0),
        Size = UDim2.fromOffset(64, 29),
        BackgroundColor3 = enabled and COLORS.purple or COLORS.off,
        Text = enabled and "ON" or "OFF",
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        TextColor3 = COLORS.text,
        BorderSizePixel = 0,
    }, card)
    corner(button, 9)
    toggleButtons[name] = button

    button.Activated:Connect(function()
        setToggle(name, not toggleStates[name])
    end)
end

local function showDashboard()
    activePage = "Dashboard"
    pageTitle.Text = "DASHBOARD"
    pageSubtitle.Text = "Welcome to your CUPIDWOLF interface."
    clearPage()

    sectionCard("SYSTEM STATUS", "GUI loaded successfully.")
    sectionCard("BUILD", "CUPIDWOLF HUB Рђб Version 3.3.0")
    sectionCard("MODULES", "Mining Рђб Fish Рђб Forge Рђб Utility Рђб Safety")
    sectionCard("NOTICE", "Controls change local interface state only.")
    sectionCard("SETTINGS", "Open Settings to center, restore, or reset the interface.")
end

local function showModule(moduleName)
    activePage = moduleName
    pageTitle.Text = string.upper(moduleName)
    pageSubtitle.Text = "Configure the " .. moduleName .. " interface."
    clearPage()

    if moduleName == "Mining" then
        addToggle("Auto Mining", "Local UI toggle; no game actions connected.")
        sectionCard("ROCK ROUTE", "Rock 1 Рєњ Rock 2 Рєњ Rock 3 (display plan)")
        sectionCard("MODULE STATUS", "IDLE Рђћ interface demonstration.")

    elseif moduleName == "Fish" then
        addToggle("Auto Cast", "Local interface toggle.")
        addToggle("Auto Wait Fish", "Local interface toggle.")
        addToggle("Auto Reel", "Local interface toggle.")
        addToggle("Auto Repeat", "Local interface toggle.")
        sectionCard("FISH STATUS", "WAITING FOR FISH Рђћ display only.")

    elseif moduleName == "Forge" then
        addToggle("Auto Forge", "Local interface toggle.")
        sectionCard("MATERIAL", "Material selection is a UI placeholder.")
        sectionCard("FORGE STATUS", "WAITING Рђћ display only.")

    elseif moduleName == "Utility" then
        addToggle("Auto Eat", "Local interface toggle.")
        addToggle("Auto Drink", "Local interface toggle.")
        sectionCard("HUNGER THRESHOLD", "Default display value: 30%.")
        sectionCard("THIRST THRESHOLD", "Default display value: 30%.")
        sectionCard("ORE CHECKER", "No game data source connected.")
        sectionCard("ORE PRICE CHECKER", "No price source connected.")

    elseif moduleName == "Safety" then
        sectionCard("SAFETY MONITOR", "Stops all interface toggle states.")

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
            resetAllToggles()
            pageSubtitle.Text =
                "SAFETY STOP Рђћ all local toggle states are OFF."
        end)

        sectionCard("RESUME", "Turn individual interface toggles on manually.")

    elseif moduleName == "Settings" then
        sectionCard("INTERFACE SETTINGS", "These actions affect the local GUI only.")
        addActionCard(
            "CENTER WINDOW",
            "Move CUPIDWOLF back to the center of the screen.",
            "CENTER",
            function()
                main.Position = UDim2.fromScale(0.5, 0.5)
                updateScale()
                pageSubtitle.Text = "WINDOW CENTERED."
            end
        )
        addActionCard(
            "RESET UI TOGGLES",
            "Turn every local interface toggle OFF.",
            "RESET",
            function()
                resetAllToggles()
                pageSubtitle.Text = "ALL LOCAL TOGGLE STATES ARE OFF."
            end
        )
        addActionCard(
            "RESTORE FULL SIZE",
            "Show the full interface and restore its default size.",
            "RESTORE",
            function()
                minimized = false
                body.Visible = true
                main.Size = UDim2.fromOffset(540, 390)
                minimizeButton.Text = "Рђћ"
                updateScale()
                pageSubtitle.Text = "FULL INTERFACE RESTORED."
            end
        )
        sectionCard("ABOUT", "CUPIDWOLF v3.3.0 Рђб Local UI prototype.")
    end
end

local navItems = {
    {"Dashboard", "Рїѓ"},
    {"Mining", "РЏЈ"},
    {"Fish", "РЎД"},
    {"Forge", "Рџњ"},
    {"Utility", "Рюд"},
    {"Safety", "уЏЙ"},
    {"Settings", "РџЎ"},
}

local function addNav(name, symbol, order)
    local button = make("TextButton", {
        Name = name .. "Nav",
        LayoutOrder = order,
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundColor3 =
            name == "Dashboard" and COLORS.purpleDark or COLORS.panel,
        Text = symbol .. " " .. name,
        Font = Enum.Font.GothamSemibold,
        TextSize = 11,
        TextColor3 = COLORS.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        BorderSizePixel = 0,
    }, sidebar)
    corner(button, 8)

    make("UIPadding", {
        PaddingLeft = UDim.new(0, 10)
    }, button)

    button.Activated:Connect(function()
        for _, child in ipairs(sidebar:GetChildren()) do
            if child:IsA("TextButton") then
                child.BackgroundColor3 = COLORS.panel
            end
        end

        button.BackgroundColor3 = COLORS.purpleDark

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

-- Drag only from the title-bar area.
local dragging = false
local dragInput
local dragStart
local startPosition

dragArea.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = main.Position
        dragInput = input
    end
end)

local inputChangedConnection = UserInputService.InputChanged:Connect(function(input)
    if dragging and (
        input.UserInputType == Enum.UserInputType.MouseMovement
        or input == dragInput
    ) then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

local inputEndedConnection = UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
        dragInput = nil
    end
end)

minimizeButton.Activated:Connect(function()
    minimized = not minimized
    body.Visible = not minimized
    main.Size = minimized
        and UDim2.fromOffset(250, 56)
        or UDim2.fromOffset(540, 390)
    minimizeButton.Text = minimized and "+" or "Рђћ"
    updateScale()
end)

closeButton.Activated:Connect(function()
    if closed then return end
    closed = true

    if cameraConnection then
        cameraConnection:Disconnect()
        cameraConnection = nil
    end

    if workspaceCameraConnection then
        workspaceCameraConnection:Disconnect()
        workspaceCameraConnection = nil
    end

    if inputChangedConnection then
        inputChangedConnection:Disconnect()
        inputChangedConnection = nil
    end

    if inputEndedConnection then
        inputEndedConnection:Disconnect()
        inputEndedConnection = nil
    end

    gui:Destroy()
end)

print("[CUPIDWOLF] v3.3.0 UI loaded. Interface controls are local-only.")
