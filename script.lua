-- ============================================================
-- Sorcerer TD | Modern Hub v3.3 (Transparency + Map Tab)
-- ============================================================
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local LocalPlayer = Players.LocalPlayer

local GUI_PARENT = LocalPlayer:WaitForChild("PlayerGui")
local old = GUI_PARENT:FindFirstChild("SorcererTD_Hub")
if old then old:Destroy() end

--// ================== 1. ОСНОВА (ПОЛУПРОЗРАЧНОСТЬ) ==================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SorcererTD_Hub"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = GUI_PARENT

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 450, 0, 300)
MainFrame.Position = UDim2.new(0.5, -225, 0.5, -150)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
MainFrame.BackgroundTransparency = 0.2 -- Прозрачность 20%
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)

--// ================== 2. ВЕРХНЯЯ ПАНЕЛЬ ==================
local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 40)
TopBar.BackgroundTransparency = 1
TopBar.Parent = MainFrame

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -100, 1, 0)
Title.Position = UDim2.new(0, 20, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "Sorcerer Hub | v3.3"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextSize = 16
Title.Font = Enum.Font.GothamBold
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = TopBar

local HideBtn = Instance.new("TextButton")
HideBtn.Size = UDim2.new(0, 30, 0, 30)
HideBtn.Position = UDim2.new(1, -70, 0, 5)
HideBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
HideBtn.Text = "—"
HideBtn.TextColor3 = Color3.fromRGB(200, 200, 200)
HideBtn.Font = Enum.Font.GothamBold
HideBtn.TextSize = 16
HideBtn.Parent = TopBar
Instance.new("UICorner", HideBtn).CornerRadius = UDim.new(0, 6)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 30, 0, 30)
CloseBtn.Position = UDim2.new(1, -35, 0, 5)
CloseBtn.BackgroundColor3 = Color3.fromRGB(60, 25, 25)
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Color3.fromRGB(255, 100, 100)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 14
CloseBtn.Parent = TopBar
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)

--// ================== 3. САЙДБАР ==================
local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0, 120, 1, -50)
Sidebar.Position = UDim2.new(0, 10, 0, 45)
Sidebar.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
Sidebar.BackgroundTransparency = 0.2
Sidebar.BorderSizePixel = 0
Sidebar.Parent = MainFrame
Instance.new("UICorner", Sidebar).CornerRadius = UDim.new(0, 8)

--// ================== 4. КОНТЕНТ ==================
local ContentArea = Instance.new("Frame")
ContentArea.Size = UDim2.new(1, -145, 1, -55)
ContentArea.Position = UDim2.new(0, 135, 0, 45)
ContentArea.BackgroundTransparency = 1
ContentArea.Parent = MainFrame

local Tabs = {}
local function createTab(name)
    local Page = Instance.new("ScrollingFrame")
    Page.Size = UDim2.new(1, 0, 1, 0)
    Page.BackgroundTransparency = 1
    Page.BorderSizePixel = 0
    Page.ScrollBarThickness = 2
    Page.Visible = false
    Page.Parent = ContentArea
    
    local Layout = Instance.new("UIListLayout")
    Layout.SortOrder = Enum.SortOrder.LayoutOrder
    Layout.Padding = UDim.new(0, 8)
    Layout.Parent = Page
    
    Tabs[name] = Page
    return Page
end

local function createCard(parent, titleText, height)
    local Card = Instance.new("Frame")
    Card.Size = UDim2.new(1, -10, 0, height)
    Card.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    Card.BackgroundTransparency = 0.1 -- Карточки чуть плотнее
    Card.BorderSizePixel = 0
    Card.Parent = parent
    Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 6)
    
    local CardTitle = Instance.new("TextLabel")
    CardTitle.Size = UDim2.new(1, -20, 0, 25)
    CardTitle.Position = UDim2.new(0, 10, 0, 5)
    CardTitle.BackgroundTransparency = 1
    CardTitle.Text = titleText
    CardTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
    CardTitle.TextSize = 13
    CardTitle.Font = Enum.Font.GothamBold
    CardTitle.TextXAlignment = Enum.TextXAlignment.Left
    CardTitle.Parent = Card
    
    return Card
end

local function createBtn(parent, text, pos, size)
    local btn = Instance.new("TextButton")
    btn.Size = size or UDim2.new(0, 120, 0, 25)
    btn.Position = pos or UDim2.new(0, 10, 0, 30)
    btn.BackgroundColor3 = Color3.fromRGB(60, 60, 80)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 12
    btn.Parent = parent
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
    return btn
end

--// ================== 5. ВКЛАДКИ ==================
local currentTab = nil
local tabButtons = {}

local function switchTab(name)
    for tName, page in pairs(Tabs) do page.Visible = (tName == name) end
    for tName, btn in pairs(tabButtons) do
        btn.BackgroundColor3 = (tName == name) and Color3.fromRGB(50, 50, 65) or Color3.fromRGB(35, 35, 45)
    end
    currentTab = name
end

local function addTabButton(name)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -10, 0, 30)
    btn.Position = UDim2.new(0, 5, 0, 5)
    btn.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(200, 200, 200)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 12
    btn.Parent = Sidebar
    
    local layout = Sidebar:FindFirstChildOfClass("UIListLayout")
    if not layout then
        layout = Instance.new("UIListLayout")
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Padding = UDim.new(0, 5)
        layout.Parent = Sidebar
    end
    btn.LayoutOrder = #tabButtons + 1
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
    
    tabButtons[name] = btn
    btn.MouseButton1Click:Connect(function() switchTab(name) end)
    createTab(name)
    if not currentTab then switchTab(name) end
end

addTabButton("Farm")
addTabButton("Map")
addTabButton("Settings")

--// ================== 6. НАПОЛНЕНИЕ: FARM ==================
local farmPage = Tabs["Farm"]
local pinataCard = createCard(farmPage, "Событие: Пеньята", 60)
local pinataBtn = createBtn(pinataCard, "ТП + Зажать E", UDim2.new(0, 10, 0, 30), UDim2.new(0, 150, 0, 25))

--// ================== 7. НАПОЛНЕНИЕ: MAP (КАРТА) ==================
local mapPage = Tabs["Map"]

-- Выбор режима
local modeCard = createCard(mapPage, "Выбор режима", 100)
local disBtn = createBtn(modeCard, "Disaster", UDim2.new(0, 10, 0, 30), UDim2.new(0, 90, 0, 25))
local cullingBtn = createBtn(modeCard, "Culling", UDim2.new(0, 110, 0, 30), UDim2.new(0, 90, 0, 25))
local endlessBtn = createBtn(modeCard, "Endless", UDim2.new(0, 10, 0, 60), UDim2.new(0, 90, 0, 25))

-- Авто-запуск (Auto-Play)
local autoCard = createCard(mapPage, "Авто-Запуск волн", 60)
local autoStartState = false
local autoStartBtn = createBtn(autoCard, "ВЫКЛ", UDim2.new(0, 10, 0, 30), UDim2.new(0, 100, 0, 25))
autoStartBtn.BackgroundColor3 = Color3.fromRGB(80, 30, 30)

-- Выход / Ре-джойн
local exitCard = createCard(mapPage, "Лобби", 60)
local leaveBtn = createBtn(exitCard, "Выйти в лобби (Ре-джойн)", UDim2.new(0, 10, 0, 30), UDim2.new(0, 160, 0, 25))
leaveBtn.BackgroundColor3 = Color3.fromRGB(80, 40, 40)

--// ================== 8. НАПОЛНЕНИЕ: SETTINGS ==================
local settingsPage = Tabs["Settings"]
local scaleCard = createCard(settingsPage, "Размер интерфейса", 80)
local scaleLabel = Instance.new("TextLabel")
scaleLabel.Size = UDim2.new(0, 40, 0, 20)
scaleLabel.Position = UDim2.new(1, -50, 0, 30)
scaleLabel.BackgroundTransparency = 1
scaleLabel.Text = "100%"
scaleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
scaleLabel.Font = Enum.Font.GothamBold
scaleLabel.TextSize = 12
scaleLabel.Parent = scaleCard

local currentScale = 1
local minusBtn = createBtn(scaleCard, "-", UDim2.new(0, 10, 0, 35), UDim2.new(0, 30, 0, 30))
minusBtn.TextSize = 18
local plusBtn = createBtn(scaleCard, "+", UDim2.new(0, 50, 0, 35), UDim2.new(0, 30, 0, 30))
plusBtn.TextSize = 18

local function updateScale()
    scaleLabel.Text = tostring(math.floor(currentScale * 100)) .. "%"
    MainFrame.Size = UDim2.new(0, 450 * currentScale, 0, 300 * currentScale)
end

minusBtn.MouseButton1Click:Connect(function() if currentScale > 0.6 then currentScale = currentScale - 0.1; updateScale() end end)
plusBtn.MouseButton1Click:Connect(function() if currentScale < 1.5 then currentScale = currentScale + 0.1; updateScale() end end)

--// ================== 9. ЛОГИКА ИГРЫ ==================
local function teleportTo(pos)
    local char = LocalPlayer.Character
    if char and char:FindFirstChild("HumanoidRootPart") then
        char:PivotTo(CFrame.new(pos + Vector3.new(0, 3, 0)))
        return true
    end
    return false
end

-- Пеньята
pinataBtn.MouseButton1Click:Connect(function()
    local tpFolder = Workspace:FindFirstChild("PinataTeleporters")
    local targetPos = nil
    if tpFolder then
        for _, obj in ipairs(tpFolder:GetDescendants()) do
            if obj:IsA("BasePart") then targetPos = obj.Position break end
        end
    end
    if not targetPos then
        local pinata = Workspace:FindFirstChild("Piniata")
        if pinata then
            local mainPart = pinata:FindFirstChildWhichIsA("BasePart")
            if mainPart then targetPos = mainPart.Position end
        end
    end
    if targetPos then
        teleportTo(targetPos)
        task.wait(0.5)
        pcall(function()
            VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
            task.wait(1.5)
            VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
        end)
    end
end)

-- Телепорты к режимам
local function tpToMode(entryName)
    local entry = Workspace:FindFirstChild(entryName)
    if entry then
        local part = entry:FindFirstChildWhichIsA("BasePart")
        if part then teleportTo(part.Position) end
    end
end

disBtn.MouseButton1Click:Connect(function() tpToMode("DisasterEntry") end)
cullingBtn.MouseButton1Click:Connect(function() tpToMode("CullingEntry") end)
endlessBtn.MouseButton1Click:Connect(function() tpToMode("EndlessGauntlet") end)

-- Авто-старт
autoStartBtn.MouseButton1Click:Connect(function()
    autoStartState = not autoStartState
    if autoStartState then
        autoStartBtn.Text = "ВКЛ"
        autoStartBtn.BackgroundColor3 = Color3.fromRGB(30, 80, 30)
    else
        autoStartBtn.Text = "ВЫКЛ"
        autoStartBtn.BackgroundColor3 = Color3.fromRGB(80, 30, 30)
    end
end)

task.spawn(function()
    while task.wait(2.5) do
        if autoStartState then
            local startRemote = ReplicatedStorage:FindFirstChild("Start", true)
            if startRemote and startRemote:IsA("RemoteEvent") then
                pcall(function() startRemote:FireServer() end)
            end
        end
    end
end)

-- Выход (Ре-джойн на сервер)
leaveBtn.MouseButton1Click:Connect(function()
    TeleportService:Teleport(game.PlaceId, LocalPlayer)
end)

--// ================== 10. ПЕРЕТАСКИВАНИЕ ==================
local function makeDraggable(frame, dragFrame)
    local dragging, dragInput, dragStart, startPos
    dragFrame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragStart = input.Position; startPos = frame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    dragFrame.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
end

makeDraggable(MainFrame, TopBar)

--// ================== 11. СКРЫТЬ / ЗАКРЫТЬ ==================
HideBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = false
    local reopen = Instance.new("TextButton")
    reopen.Size = UDim2.new(0, 45, 0, 45)
    reopen.Position = UDim2.new(0, 20, 0.5, -22)
    reopen.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
    reopen.BackgroundTransparency = 0.2
    reopen.Text = "TD"
    reopen.TextColor3 = Color3.fromRGB(255, 255, 255)
    reopen.Font = Enum.Font.GothamBold
    reopen.TextSize = 14
    reopen.Parent = ScreenGui
    Instance.new("UICorner", reopen).CornerRadius = UDim.new(1, 0)
    
    makeDraggable(reopen, reopen)
    
    local startClickPos
    reopen.MouseButton1Down:Connect(function() startClickPos = UserInputService:GetMouseLocation() end)
    reopen.MouseButton1Click:Connect(function()
        if (startClickPos - UserInputService:GetMouseLocation()).Magnitude < 10 then
            MainFrame.Visible = true
            reopen:Destroy()
        end
    end)
end)

CloseBtn.MouseButton1Click:Connect(function() ScreenGui:Destroy() end)
