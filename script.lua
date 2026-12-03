-- ============================================================
-- Sorcerer TD | Premium Hub v4.4 (Smart Portal + Visibility Check)
-- ============================================================
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

local SCRIPT_URL = "https://raw.githubusercontent.com/gogokill1999-blip/sorcerer-td/main/script.lua"

pcall(function()
    queue_on_teleport(string.format('loadstring(game:HttpGet("%s"))()', SCRIPT_URL))
end)

local GUI_PARENT = LocalPlayer:WaitForChild("PlayerGui")
local old = GUI_PARENT:FindFirstChild("SorcererTD_Hub")
if old then old:Destroy() end

--// ================== 0. СИСТЕМА СОХРАНЕНИЙ ==================
local SETTINGS_FILE = "SorcererTD_Settings.json"
local DefaultSettings = {
    PinataState = false, AutoStartState = false, AutoRestartState = false,
    Scale = 1, PosX = 0.5, PosXOffset = -240, PosY = 0.5, PosYOffset = -160
}

local Settings = DefaultSettings
pcall(function()
    if isfile(SETTINGS_FILE) then
        local success, data = pcall(function() return HttpService:JSONDecode(readfile(SETTINGS_FILE)) end)
        if success and type(data) == "table" then
            for k, v in pairs(data) do Settings[k] = v end
        end
    end
end)

local function saveSettings()
    pcall(function() writefile(SETTINGS_FILE, HttpService:JSONEncode(Settings)) end)
end

--// ================== 1. ОСНОВА ==================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SorcererTD_Hub"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = GUI_PARENT

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 480 * Settings.Scale, 0, 320 * Settings.Scale)
MainFrame.Position = UDim2.new(Settings.PosX, Settings.PosXOffset, Settings.PosY, Settings.PosYOffset)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
MainFrame.BackgroundTransparency = 0.05
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)
Instance.new("UIStroke", MainFrame).Color = Color3.fromRGB(80, 70, 120)

--// ================== 2. ВЕРХНЯЯ ПАНЕЛЬ ==================
local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 45)
TopBar.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
TopBar.BorderSizePixel = 0
TopBar.Parent = MainFrame
Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 10)

local TopBarFix = Instance.new("Frame")
TopBarFix.Size = UDim2.new(1, 0, 0, 10)
TopBarFix.Position = UDim2.new(0, 0, 1, -10)
TopBarFix.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
TopBarFix.BorderSizePixel = 0
TopBarFix.Parent = TopBar

local TopGradient = Instance.new("UIGradient")
TopGradient.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(100, 70, 200)), ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 40, 60)) })
TopGradient.Rotation = 45
TopGradient.Parent = TopBar

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -100, 1, 0)
Title.Position = UDim2.new(0, 20, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "Sorcerer Hub | v4.4"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextSize = 16
Title.Font = Enum.Font.GothamBold
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.ZIndex = 2
Title.Parent = TopBar

local HideBtn = Instance.new("TextButton")
HideBtn.Size = UDim2.new(0, 30, 0, 30)
HideBtn.Position = UDim2.new(1, -75, 0, 7)
HideBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
HideBtn.BackgroundTransparency = 0.9
HideBtn.Text = "—"
HideBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
HideBtn.Font = Enum.Font.GothamBold
HideBtn.TextSize = 16
HideBtn.ZIndex = 2
HideBtn.Parent = TopBar
Instance.new("UICorner", HideBtn).CornerRadius = UDim.new(0, 6)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 30, 0, 30)
CloseBtn.Position = UDim2.new(1, -40, 0, 7)
CloseBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
CloseBtn.BackgroundTransparency = 0.2
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 14
CloseBtn.ZIndex = 2
CloseBtn.Parent = TopBar
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)

--// ================== 3. САЙДБАР И КОНТЕНТ ==================
local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0, 130, 1, -60)
Sidebar.Position = UDim2.new(0, 10, 0, 50)
Sidebar.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
Sidebar.BackgroundTransparency = 0.3
Sidebar.BorderSizePixel = 0
Sidebar.Parent = MainFrame
Instance.new("UICorner", Sidebar).CornerRadius = UDim.new(0, 8)

local ContentArea = Instance.new("Frame")
ContentArea.Size = UDim2.new(1, -155, 1, -65)
ContentArea.Position = UDim2.new(0, 145, 0, 50)
ContentArea.BackgroundTransparency = 1
ContentArea.Parent = MainFrame

local Tabs = {}
local function createTab(name)
    local Page = Instance.new("ScrollingFrame")
    Page.Size = UDim2.new(1, 0, 1, 0)
    Page.BackgroundTransparency = 1
    Page.BorderSizePixel = 0
    Page.ScrollBarThickness = 2
    Page.ScrollBarImageColor3 = Color3.fromRGB(100, 70, 200)
    Page.Visible = false
    Page.Parent = ContentArea
    local Layout = Instance.new("UIListLayout")
    Layout.SortOrder = Enum.SortOrder.LayoutOrder
    Layout.Padding = UDim.new(0, 8)
    Layout.Parent = Page
    Tabs[name] = Page
    return Page
end

--// ================== 4. ЭЛЕМЕНТЫ UI ==================
local function createCard(parent, titleText, height)
    local Card = Instance.new("Frame")
    Card.Size = UDim2.new(1, -10, 0, height)
    Card.BackgroundColor3 = Color3.fromRGB(35, 35, 50)
    Card.BackgroundTransparency = 0.2
    Card.BorderSizePixel = 0
    Card.Parent = parent
    Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 8)
    Instance.new("UIStroke", Card).Color = Color3.fromRGB(70, 70, 100)
    local CardTitle = Instance.new("TextLabel")
    CardTitle.Size = UDim2.new(1, -20, 0, 25)
    CardTitle.Position = UDim2.new(0, 15, 0, 5)
    CardTitle.BackgroundTransparency = 1
    CardTitle.Text = titleText
    CardTitle.TextColor3 = Color3.fromRGB(220, 220, 255)
    CardTitle.TextSize = 13
    CardTitle.Font = Enum.Font.GothamBold
    CardTitle.TextXAlignment = Enum.TextXAlignment.Left
    CardTitle.Parent = Card
    return Card
end

local function createBtn(parent, text, pos, size)
    local btn = Instance.new("TextButton")
    btn.Size = size or UDim2.new(0, 120, 0, 28)
    btn.Position = pos or UDim2.new(0, 15, 0, 35)
    btn.BackgroundColor3 = Color3.fromRGB(55, 55, 75)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamMedium
    btn.TextSize = 12
    btn.Parent = parent
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    Instance.new("UIStroke", btn).Color = Color3.fromRGB(80, 80, 110)
    btn.MouseEnter:Connect(function() btn.BackgroundColor3 = Color3.fromRGB(75, 75, 100) end)
    btn.MouseLeave:Connect(function() 
        if btn.BackgroundColor3 ~= Color3.fromRGB(40, 150, 60) and btn.BackgroundColor3 ~= Color3.fromRGB(150, 50, 50) then btn.BackgroundColor3 = Color3.fromRGB(55, 55, 75) end
    end)
    return btn
end

--// ================== 5. ВКЛАДКИ ==================
local currentTab = nil
local tabButtons = {}

local function switchTab(name)
    for tName, page in pairs(Tabs) do page.Visible = (tName == name) end
    for tName, btn in pairs(tabButtons) do
        if tName == name then btn.BackgroundColor3 = Color3.fromRGB(60, 50, 90); btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        else btn.BackgroundColor3 = Color3.fromRGB(25, 25, 35); btn.TextColor3 = Color3.fromRGB(150, 150, 160) end
    end
    currentTab = name
end

local function addTabButton(name)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -10, 0, 35)
    btn.Position = UDim2.new(0, 5, 0, 5)
    btn.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(150, 150, 160)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.Parent = Sidebar
    local layout = Sidebar:FindFirstChildOfClass("UIListLayout")
    if not layout then layout = Instance.new("UIListLayout"); layout.SortOrder = Enum.SortOrder.LayoutOrder; layout.Padding = UDim.new(0, 5); layout.Parent = Sidebar end
    btn.LayoutOrder = #tabButtons + 1
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    tabButtons[name] = btn
    btn.MouseButton1Click:Connect(function() switchTab(name) end)
    createTab(name)
    if not currentTab then switchTab(name) end
end

addTabButton("Farm")
addTabButton("Map")
addTabButton("Settings")

--// ================== 6. НАПОЛНЕНИЕ (FARM) ==================
local farmPage = Tabs["Farm"]
local pinataCard = createCard(farmPage, "Авто-Пеньята (Умный поиск)", 100)
local pinataAutoState = Settings.PinataState
local pinataBtn = createBtn(pinataCard, "ВЫКЛ", UDim2.new(0, 15, 0, 35), UDim2.new(0, 150, 0, 28))

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -30, 0, 20)
statusLabel.Position = UDim2.new(0, 15, 0, 70)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Ожидание включения..."
statusLabel.TextColor3 = Color3.fromRGB(150, 150, 170)
statusLabel.TextSize = 11
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.Parent = pinataCard

local function updatePinataBtn()
    if pinataAutoState then pinataBtn.Text = "ВКЛ"; pinataBtn.BackgroundColor3 = Color3.fromRGB(40, 150, 60)
    else pinataBtn.Text = "ВЫКЛ"; pinataBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50); statusLabel.Text = "Ожидание включения..." end
end
updatePinataBtn()

--// ================== 7. НАПОЛНЕНИЕ (MAP) ==================
local mapPage = Tabs["Map"]
local modeCard = createCard(mapPage, "Быстрый телепорт", 110)
local disBtn = createBtn(modeCard, "Disaster", UDim2.new(0, 15, 0, 35), UDim2.new(0, 100, 0, 28))
local cullingBtn = createBtn(modeCard, "Culling", UDim2.new(0, 125, 0, 35), UDim2.new(0, 100, 0, 28))
local endlessBtn = createBtn(modeCard, "Endless", UDim2.new(0, 15, 0, 70), UDim2.new(0, 100, 0, 28))

local autoCard = createCard(mapPage, "Авто-Запуск волн", 70)
local autoStartState = Settings.AutoStartState
local autoStartBtn = createBtn(autoCard, "ВЫКЛ", UDim2.new(0, 15, 0, 35), UDim2.new(0, 120, 0, 28))
local function updateAutoStartBtn() if autoStartState then autoStartBtn.Text = "ВКЛ"; autoStartBtn.BackgroundColor3 = Color3.fromRGB(40, 150, 60) else autoStartBtn.Text = "ВЫКЛ"; autoStartBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50) end end
updateAutoStartBtn()

local restartCard = createCard(mapPage, "Авто-Рестарт (Выход в лобби)", 70)
local autoRestartState = Settings.AutoRestartState
local autoRestartBtn = createBtn(restartCard, "ВЫКЛ", UDim2.new(0, 15, 0, 35), UDim2.new(0, 120, 0, 28))
local function updateAutoRestartBtn() if autoRestartState then autoRestartBtn.Text = "ВКЛ"; autoRestartBtn.BackgroundColor3 = Color3.fromRGB(40, 150, 60) else autoRestartBtn.Text = "ВЫКЛ"; autoRestartBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50) end end
updateAutoRestartBtn()

local exitCard = createCard(mapPage, "Управление сервером", 70)
local leaveBtn = createBtn(exitCard, "В лобби (Ре-джойн)", UDim2.new(0, 15, 0, 35), UDim2.new(0, 140, 0, 28))

--// ================== 8. НАПОЛНЕНИЕ (SETTINGS) ==================
local settingsPage = Tabs["Settings"]
local scaleCard = createCard(settingsPage, "Масштаб интерфейса", 80)
local scaleLabel = Instance.new("TextLabel")
scaleLabel.Size = UDim2.new(0, 40, 0, 20)
scaleLabel.Position = UDim2.new(1, -60, 0, 35)
scaleLabel.BackgroundTransparency = 1
scaleLabel.Text = tostring(math.floor(Settings.Scale * 100)) .. "%"
scaleLabel.TextColor3 = Color3.fromRGB(200, 200, 255)
scaleLabel.Font = Enum.Font.GothamBold
scaleLabel.TextSize = 14
scaleLabel.Parent = scaleCard
local minusBtn = createBtn(scaleCard, "-", UDim2.new(0, 15, 0, 35), UDim2.new(0, 35, 0, 28))
local plusBtn = createBtn(scaleCard, "+", UDim2.new(0, 60, 0, 35), UDim2.new(0, 35, 0, 28))

--// ================== 9. ЛОГИКА СОХРАНЕНИЯ ==================
local function updateScale()
    scaleLabel.Text = tostring(math.floor(Settings.Scale * 100)) .. "%"
    MainFrame.Size = UDim2.new(0, 480 * Settings.Scale, 0, 320 * Settings.Scale)
    saveSettings()
end
minusBtn.MouseButton1Click:Connect(function() if Settings.Scale > 0.6 then Settings.Scale = Settings.Scale - 0.1; updateScale() end end)
plusBtn.MouseButton1Click:Connect(function() if Settings.Scale < 1.5 then Settings.Scale = Settings.Scale + 0.1; updateScale() end end)

pinataBtn.MouseButton1Click:Connect(function() pinataAutoState = not pinataAutoState; Settings.PinataState = pinataAutoState; updatePinataBtn(); saveSettings() end)
autoStartBtn.MouseButton1Click:Connect(function() autoStartState = not autoStartState; Settings.AutoStartState = autoStartState; updateAutoStartBtn(); saveSettings() end)
autoRestartBtn.MouseButton1Click:Connect(function() autoRestartState = not autoRestartState; Settings.AutoRestartState = autoRestartState; updateAutoRestartBtn(); saveSettings() end)

--// ================== 10. ИГРОВАЯ ЛОГИКА ==================
local function teleportTo(pos)
    local char = LocalPlayer.Character
    if char and char:FindFirstChild("HumanoidRootPart") then
        char:PivotTo(CFrame.new(pos + Vector3.new(0, 5, 0)))
        return true
    end
    return false
end

-- УМНЫЙ ПОИСК ПОРТАЛА (С ПРОВЕРКОЙ НА ВИДИМОСТЬ)
local function getBestPortal()
    local tpFolder = Workspace:FindFirstChild("PinataTeleporters")
    if not tpFolder then return nil, 0 end

    local bestPortal = nil
    local highestCount = -1

    for _, portal in ipairs(tpFolder:GetChildren()) do
        if portal:IsA("Model") then
            -- 1. Проверяем, видим ли сам портал (часть не должна быть прозрачной)
            local mainPart = portal:FindFirstChildWhichIsA("BasePart")
            if mainPart and mainPart.Transparency < 0.9 then
                
                -- 2. Проверяем, включена ли табличка
                local billboard = portal:FindFirstChild("Billboard")
                local gui = billboard and billboard:FindFirstChild("BillboardGui")
                local textLabel = gui and gui:FindFirstChild("PlayerCount")
                
                if gui and gui.Enabled and textLabel and textLabel:IsA("TextLabel") then
                    local currentStr, maxStr = string.match(textLabel.Text, "(%d+)/(%d+)")
                    if currentStr and maxStr then
                        local current = tonumber(currentStr)
                        local max = tonumber(maxStr)
                        
                        -- Ищем, где больше всего людей, но есть свободные места
                        if current < max and current > highestCount then
                            highestCount = current
                            bestPortal = portal
                        end
                    end
                end
            end
        end
    end
    return bestPortal, highestCount
end

-- ЦИКЛ АВТО-ПЕНЬЯТЫ
task.spawn(function()
    while task.wait(2) do
        if pinataAutoState then
            statusLabel.Text = "Сканирую порталы..."
            statusLabel.TextColor3 = Color3.fromRGB(255, 255, 100)
            
            local bestPortal, count = getBestPortal()
            
            if bestPortal then
                local targetPart = bestPortal:FindFirstChildWhichIsA("BasePart")
                local prompt = bestPortal:FindFirstChildWhichIsA("ProximityPrompt", true)
                
                if targetPart then
                    statusLabel.Text = "Телепорт в "..bestPortal.Name.." ("..count.."/10)"
                    statusLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
                    
                    teleportTo(targetPart.Position)
                    task.wait(0.8) 
                    
                    if prompt then
                        pcall(function() fireproximityprompt(prompt) end)
                    else
                        pcall(function()
                            VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                            task.wait(0.5)
                            VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
                        end)
                    end
                    task.wait(4) -- Пауза после захода
                end
            else
                statusLabel.Text = "Активных порталов нет. Жду..."
                statusLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
            end
        end
    end
end)

-- ЛОГИКА АВТО-РЕСТАРТА ПРИ СМЕРТИ
local function setupCharacter(char)
    local humanoid = char:WaitForChild("Humanoid", 5)
    if humanoid then
        humanoid.Died:Connect(function()
            if autoRestartState then
                task.wait(5)
                TeleportService:Teleport(game.PlaceId, LocalPlayer)
            end
        end)
    end
end
if LocalPlayer.Character then setupCharacter(LocalPlayer.Character) end
LocalPlayer.CharacterAdded:Connect(setupCharacter)

-- ТЕЛЕПОРТЫ И АВТО-СТАРТ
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

leaveBtn.MouseButton1Click:Connect(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)

--// ================== 11. ПЕРЕТАСКИВАНИЕ И СКРЫТИЕ ==================
local function makeDraggable(frame, dragFrame)
    local dragging, dragInput, dragStart, startPos
    dragFrame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragStart = input.Position; startPos = frame.Position
            input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragging = false; if frame == MainFrame then Settings.PosX = frame.Position.X.Scale; Settings.PosXOffset = frame.Position.X.Offset; Settings.PosY = frame.Position.Y.Scale; Settings.PosYOffset = frame.Position.Y.Offset; saveSettings() end end end)
        end
    end)
    dragFrame.InputChanged:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end end)
    UserInputService.InputChanged:Connect(function(input) if input == dragInput and dragging then local delta = input.Position - dragStart; frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y) end end)
end
makeDraggable(MainFrame, TopBar)

HideBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = false
    local reopen = Instance.new("TextButton")
    reopen.Size = UDim2.new(0, 45, 0, 45); reopen.Position = UDim2.new(0, 20, 0.5, -22); reopen.BackgroundColor3 = Color3.fromRGB(30, 30, 45); reopen.Text = "TD"; reopen.TextColor3 = Color3.fromRGB(255, 255, 255); reopen.Font = Enum.Font.GothamBold; reopen.TextSize = 14; reopen.Parent = ScreenGui
    Instance.new("UICorner", reopen).CornerRadius = UDim.new(1, 0); Instance.new("UIStroke", reopen).Color = Color3.fromRGB(100, 70, 200)
    makeDraggable(reopen, reopen)
    local startClickPos
    reopen.MouseButton1Down:Connect(function() startClickPos = UserInputService:GetMouseLocation() end)
    reopen.MouseButton1Click:Connect(function() if (startClickPos - UserInputService:GetMouseLocation()).Magnitude < 10 then MainFrame.Visible = true; reopen:Destroy() end end)
end)

CloseBtn.MouseButton1Click:Connect(function() ScreenGui:Destroy() end)
