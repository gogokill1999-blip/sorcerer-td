-- ============================================================
-- Sorcerer TD | Premium Hub v5.8 (Strict Event Check Fix)
-- ============================================================
-- CHANGELOG v5.8:
-- [FIX] Скрипт больше не меняет сервер, если эвент еще не начался.
-- [FIX] Убрана ошибочная проверка not isPinataActive() из авто-реджойна.
-- [FIX] Добавлено строгое ожидание текста "Open" перед любыми действиями.
-- ============================================================

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

local SCRIPT_URL = "https://raw.githubusercontent.com/gogokill1999-blip/sorcerer-td/refs/heads/main/script.lua"
pcall(function()
    if queue_on_teleport then
        queue_on_teleport(string.format('loadstring(game:HttpGet("%s"))()', SCRIPT_URL))
    end
end)

-- ============ REMOTE LOOKUP ============
local function getRemote(...)
    local cur = ReplicatedStorage
    for _, name in ipairs({...}) do
        cur = cur:FindFirstChild(name)
        if not cur then return nil end
    end
    return cur
end
local function findRemote(name, cls)
    for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
        if obj.Name == name and (not cls or obj:IsA(cls)) then return obj end
    end
    return nil
end

local R = {
    Summon          = getRemote("Remotes", "Crates", "Summon"),
    OpenCrate       = getRemote("Remotes", "Crates", "OpenCrate"),
    PiniataSummon   = getRemote("Remotes", "Anniversary", "PiniataSummon"),
    ClaimGift       = getRemote("Remotes", "ClaimGift"),
    ClaimDaily      = findRemote("ClaimDaily", "RemoteEvent"),
    BuyShopItem     = getRemote("Remotes", "Anniversary", "BuyShopItem"),
    ClaimQuest      = getRemote("Remotes", "Quests", "ClaimQuest"),
    ClaimTutorial   = getRemote("Remotes", "Questline", "ClaimTutorial"),
    ClaimBattlepass = getRemote("Remotes", "Battlepass", "ClaimBattlepass"),
    EquipTower      = getRemote("Remotes", "Towers", "EquipTower"),
    UnequipTower    = getRemote("Remotes", "Towers", "UnequipTower"),
    RollTrait       = getRemote("Remotes", "Traits", "RollTrait"),
    BuyTraitItem    = getRemote("Remotes", "Traits", "BuyItem"),
    UpdateTrait     = getRemote("Remotes", "Traits", "UpdateTrait"),
    RedeemCode      = findRemote("RedeemCode", "RemoteFunction"),
    GetAllData      = findRemote("GetAllData", "RemoteFunction"),
    Leave           = getRemote("Remotes", "Leave"),
    StartWave       = findRemote("Start", "RemoteEvent"),
}

-- ============ DATA CACHE ============
local CachedData = nil
local function refreshData()
    if not R.GetAllData then return false end
    local ok, data = pcall(function() return R.GetAllData:InvokeServer() end)
    if ok and type(data) == "table" then
        CachedData = data
        return true
    end
    return false
end
task.spawn(refreshData)

-- ============ SETTINGS ============
local SETTINGS_FILE = "SorcererTD_Settings.json"
local DefaultSettings = {
    PinataState = false, AutoStartState = false, AutoRestartState = false,
    PinataAutoRejoin = false, PinataMinPlayers = 15, PinataRejoinMode = "Teleport (новый сервер)",
    CrateType = "GoldCrate", ShopItem = "CursedScroll",
    AnnShopItem = "AnniversaryCrystals", AnnShopQty = 1,
    RollUUID = "", RollTarget = "", RollDelay = 0.5,
    Scale = 1, PosX = 0.5, PosXOffset = -240, PosY = 0.5, PosYOffset = -160,
    AutoLeaveState = false, AutoPlayState = false, AutoPlayMap = "Disaster"
}
local Settings = {}
for k, v in pairs(DefaultSettings) do Settings[k] = v end
pcall(function()
    if isfile(SETTINGS_FILE) then
        local data = HttpService:JSONDecode(readfile(SETTINGS_FILE))
        for k, v in pairs(data) do Settings[k] = v end
    end
end)
local function saveSettings()
    pcall(function() writefile(SETTINGS_FILE, HttpService:JSONEncode(Settings)) end)
end

-- ============ UI BASE ============
local GUI_PARENT = LocalPlayer:WaitForChild("PlayerGui")
local old = GUI_PARENT:FindFirstChild("SorcererTD_Hub")
if old then old:Destroy() end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SorcererTD_Hub"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = GUI_PARENT

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 540 * Settings.Scale, 0, 440 * Settings.Scale)
MainFrame.Position = UDim2.new(Settings.PosX, Settings.PosXOffset, Settings.PosY, Settings.PosYOffset)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
MainFrame.BackgroundTransparency = 0.05
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)
Instance.new("UIStroke", MainFrame).Color = Color3.fromRGB(80, 70, 120)

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 45)
TopBar.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
TopBar.BorderSizePixel = 0
TopBar.Parent = MainFrame
Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 10)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -100, 1, 0)
Title.Position = UDim2.new(0, 20, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "Sorcerer Hub | v5.8"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextSize = 16
Title.Font = Enum.Font.GothamBold
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = TopBar

local HideBtn = Instance.new("TextButton")
HideBtn.Size = UDim2.new(0, 30, 0, 30)
HideBtn.Position = UDim2.new(1, -75, 0, 7)
HideBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
HideBtn.BackgroundTransparency = 0.9
HideBtn.Text = "—"
HideBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
HideBtn.Font = Enum.Font.GothamBold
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
CloseBtn.Parent = TopBar
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)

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

local Tabs, TabButtons, CurrentTab = {}, {}, nil

local function createTab(name)
    local Page = Instance.new("ScrollingFrame")
    Page.Size = UDim2.new(1, 0, 1, 0)
    Page.BackgroundTransparency = 1
    Page.BorderSizePixel = 0
    Page.ScrollBarThickness = 2
    Page.ScrollBarImageColor3 = Color3.fromRGB(100, 70, 200)
    Page.Visible = false
    Page.CanvasSize = UDim2.new(0, 0, 0, 0)
    Page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    Page.Parent = ContentArea
    local L = Instance.new("UIListLayout")
    L.SortOrder = Enum.SortOrder.LayoutOrder
    L.Padding = UDim.new(0, 8)
    L.Parent = Page
    Tabs[name] = Page
end

local function switchTab(name)
    for tName, page in pairs(Tabs) do page.Visible = (tName == name) end
    for tName, btn in pairs(TabButtons) do
        if tName == name then
            btn.BackgroundColor3 = Color3.fromRGB(60, 50, 90)
            btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        else
            btn.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
            btn.TextColor3 = Color3.fromRGB(150, 150, 160)
        end
    end
    CurrentTab = name
end

local function addTabButton(name)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -10, 0, 30)
    btn.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(150, 150, 160)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.Parent = Sidebar
    local L = Sidebar:FindFirstChildOfClass("UIListLayout")
    if not L then
        L = Instance.new("UIListLayout")
        L.SortOrder = Enum.SortOrder.LayoutOrder
        L.Padding = UDim.new(0, 4)
        L.Parent = Sidebar
    end
    btn.LayoutOrder = #TabButtons + 1
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    TabButtons[name] = btn
    btn.MouseButton1Click:Connect(function() switchTab(name) end)
    createTab(name)
    if not CurrentTab then switchTab(name) end
end

local function createCard(parent, title, height)
    local Card = Instance.new("Frame")
    Card.Size = UDim2.new(1, -10, 0, height)
    Card.BackgroundColor3 = Color3.fromRGB(35, 35, 50)
    Card.BackgroundTransparency = 0.2
    Card.BorderSizePixel = 0
    Card.Parent = parent
    Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 8)
    Instance.new("UIStroke", Card).Color = Color3.fromRGB(70, 70, 100)
    local Lbl = Instance.new("TextLabel")
    Lbl.Size = UDim2.new(1, -20, 0, 25)
    Lbl.Position = UDim2.new(0, 15, 0, 5)
    Lbl.BackgroundTransparency = 1
    Lbl.Text = title
    Lbl.TextColor3 = Color3.fromRGB(220, 220, 255)
    Lbl.TextSize = 13
    Lbl.Font = Enum.Font.GothamBold
    Lbl.TextXAlignment = Enum.TextXAlignment.Left
    Lbl.Parent = Card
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
        if btn.BackgroundColor3 ~= Color3.fromRGB(40, 150, 60) and btn.BackgroundColor3 ~= Color3.fromRGB(150, 50, 50) then
            btn.BackgroundColor3 = Color3.fromRGB(55, 55, 75)
        end
    end)
    return btn
end

local function createLabel(parent, text, pos, size, color, sz)
    local lbl = Instance.new("TextLabel")
    lbl.Size = size or UDim2.new(1, -20, 0, 16)
    lbl.Position = pos or UDim2.new(0, 15, 0, 30)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = color or Color3.fromRGB(200, 200, 255)
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = sz or 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = parent
    return lbl
end

-- ============ SELECTOR ============
local function createSelector(getOptions, onPick, title)
    local overlay = Instance.new("Frame")
    overlay.Size = UDim2.new(1, 0, 1, 0)
    overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    overlay.BackgroundTransparency = 0.4
    overlay.BorderSizePixel = 0
    overlay.ZIndex = 50
    overlay.Parent = ScreenGui

    local panel = Instance.new("Frame")
    panel.Size = UDim2.new(0, 420, 0, 500)
    panel.Position = UDim2.new(0.5, -210, 0.5, -250)
    panel.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
    panel.BorderSizePixel = 0
    panel.ZIndex = 51
    panel.Parent = overlay
    Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)
    Instance.new("UIStroke", panel).Color = Color3.fromRGB(100, 80, 160)

    local tl = Instance.new("TextLabel")
    tl.Size = UDim2.new(1, -70, 0, 35)
    tl.Position = UDim2.new(0, 15, 0, 5)
    tl.BackgroundTransparency = 1
    tl.Text = title or "Выбор"
    tl.TextColor3 = Color3.fromRGB(255, 255, 255)
    tl.Font = Enum.Font.GothamBold
    tl.TextSize = 14
    tl.TextXAlignment = Enum.TextXAlignment.Left
    tl.ZIndex = 52
    tl.Parent = panel

    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 30, 0, 30)
    closeBtn.Position = UDim2.new(1, -40, 0, 5)
    closeBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.ZIndex = 52
    closeBtn.Parent = panel
    Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 5)

    local searchBox = Instance.new("TextBox")
    searchBox.Size = UDim2.new(1, -30, 0, 30)
    searchBox.Position = UDim2.new(0, 15, 0, 45)
    searchBox.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
    searchBox.Text = ""
    searchBox.PlaceholderText = "Поиск..."
    searchBox.TextColor3 = Color3.fromRGB(255, 255, 255)
    searchBox.PlaceholderColor3 = Color3.fromRGB(120, 120, 140)
    searchBox.Font = Enum.Font.GothamMedium
    searchBox.TextSize = 12
    searchBox.ZIndex = 52
    searchBox.Parent = panel
    Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 6)

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -30, 1, -90)
    scroll.Position = UDim2.new(0, 15, 0, 85)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4
    scroll.ScrollBarImageColor3 = Color3.fromRGB(100, 70, 200)
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.ZIndex = 52
    scroll.Parent = panel
    local sl = Instance.new("UIListLayout")
    sl.SortOrder = Enum.SortOrder.LayoutOrder
    sl.Padding = UDim.new(0, 3)
    sl.Parent = scroll

    local options = {}
    local function rebuild(filter)
        for _, c in ipairs(scroll:GetChildren()) do
            if c:IsA("TextButton") then c:Destroy() end
        end
        local filterL = string.lower(filter or "")
        for i, opt in ipairs(options) do
            if filterL == "" or string.find(string.lower(opt), filterL, 1, true) then
                local b = Instance.new("TextButton")
                b.Size = UDim2.new(1, -6, 0, 30)
                b.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
                b.Text = opt
                b.TextColor3 = Color3.fromRGB(230, 230, 255)
                b.Font = Enum.Font.GothamMedium
                b.TextSize = 12
                b.TextXAlignment = Enum.TextXAlignment.Left
                b.LayoutOrder = i
                b.ZIndex = 53
                b.Parent = scroll
                Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
                b.MouseEnter:Connect(function() b.BackgroundColor3 = Color3.fromRGB(70, 60, 110) end)
                b.MouseLeave:Connect(function() b.BackgroundColor3 = Color3.fromRGB(40, 40, 55) end)
                b.MouseButton1Click:Connect(function()
                    if onPick then onPick(opt) end
                    overlay:Destroy()
                end)
            end
        end
    end

    options = getOptions() or {}
    rebuild("")
    searchBox:GetPropertyChangedSignal("Text"):Connect(function() rebuild(searchBox.Text) end)
    closeBtn.MouseButton1Click:Connect(function() overlay:Destroy() end)
    overlay.MouseButton1Click:Connect(function(input)
        if input.Target == overlay then overlay:Destroy() end
    end)
end

local function createInputWithSelector(parent, text, pos, width, placeholder, getOptionsFn, title, onPickCallback)
    local box = Instance.new("TextBox")
    box.Size = UDim2.new(0, width - 32, 0, 28)
    box.Position = pos
    box.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
    box.Text = text or ""
    box.PlaceholderText = placeholder or ""
    box.TextColor3 = Color3.fromRGB(255, 255, 255)
    box.PlaceholderColor3 = Color3.fromRGB(120, 120, 140)
    box.Font = Enum.Font.GothamMedium
    box.TextSize = 12
    box.ClearTextOnFocus = false
    box.Parent = parent
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)
    Instance.new("UIStroke", box).Color = Color3.fromRGB(80, 80, 110)

    local arrow = Instance.new("TextButton")
    arrow.Size = UDim2.new(0, 28, 0, 28)
    arrow.Position = UDim2.new(0, pos.X.Offset + width - 30, 0, pos.Y.Offset)
    arrow.BackgroundColor3 = Color3.fromRGB(70, 60, 110)
    arrow.Text = "▼"
    arrow.TextColor3 = Color3.fromRGB(255, 255, 255)
    arrow.Font = Enum.Font.GothamBold
    arrow.TextSize = 12
    arrow.Parent = parent
    Instance.new("UICorner", arrow).CornerRadius = UDim.new(0, 6)

    arrow.MouseButton1Click:Connect(function()
        createSelector(getOptionsFn, function(picked)
            box.Text = picked
            if onPickCallback then onPickCallback(picked) end
        end, title)
    end)

    return box, arrow
end

addTabButton("Farm")
addTabButton("Map")
addTabButton("Shop")
addTabButton("Roll")
addTabButton("Codes")
addTabButton("Equip")
addTabButton("Data")
addTabButton("Settings")

-- ============ СПИСКИ ============
local CRATE_OPTIONS = {"GoldCrate", "CasinoCrate", "SilverCrate", "BronzeCrate", "EventCrate", "BasicCrate"}
local SHOP_OPTIONS  = {"CursedScroll", "CursedCrystal", "CasinoCrate"}
local ANN_OPTIONS   = {"AnniversaryCrystals", "AnniversaryScroll"}

local function getTowerNameOptions()
    local set = {}
    if CachedData and CachedData.Towers then
        for _, t in pairs(CachedData.Towers) do
            if t.Name and t.Name ~= "BasicSorcerer" then set[t.Name] = true end
        end
    end
    local list = {}
    for n in pairs(set) do table.insert(list, n) end
    table.sort(list)
    return list
end

local function getTowerUuidOptions()
    local list = {}
    if CachedData and CachedData.Towers then
        for uuid, t in pairs(CachedData.Towers) do
            if t.Name and t.Name ~= "BasicSorcerer" then
                table.insert(list, t.Name .. " | " .. uuid)
            end
        end
    end
    table.sort(list)
    return list
end

-- ============ FARM TAB ============
local farmPage = Tabs["Farm"]

local pinataCard = createCard(farmPage, "Авто-Пеньята (Smart + Auto-Rejoin)", 195)
local pinataAutoState = Settings.PinataState
local pinataBtn = createBtn(pinataCard, pinataAutoState and "ВКЛ" or "ВЫКЛ", UDim2.new(0, 15, 0, 35), UDim2.new(0, 130, 0, 28))
pinataBtn.BackgroundColor3 = pinataAutoState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
pinataBtn.MouseButton1Click:Connect(function()
    pinataAutoState = not pinataAutoState
    Settings.PinataState = pinataAutoState
    pinataBtn.Text = pinataAutoState and "ВКЛ" or "ВЫКЛ"
    pinataBtn.BackgroundColor3 = pinataAutoState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    saveSettings()
end)

local pinataStatus = createLabel(pinataCard, "Ожидание...", UDim2.new(0, 155, 0, 40), UDim2.new(1, -170, 0, 20), Color3.fromRGB(180, 220, 255), 11)

createLabel(pinataCard, "Авто-реджойн если игроков < N:", UDim2.new(0, 15, 0, 72), UDim2.new(0, 230, 0, 16), Color3.fromRGB(200, 200, 255), 11)
local autoRejoinState = Settings.PinataAutoRejoin or false
local autoRejoinBtn = createBtn(pinataCard, autoRejoinState and "ВКЛ" or "ВЫКЛ", UDim2.new(0, 245, 0, 70), UDim2.new(0, 55, 0, 28))
autoRejoinBtn.BackgroundColor3 = autoRejoinState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
autoRejoinBtn.MouseButton1Click:Connect(function()
    autoRejoinState = not autoRejoinState
    Settings.PinataAutoRejoin = autoRejoinState
    autoRejoinBtn.Text = autoRejoinState and "ВКЛ" or "ВЫКЛ"
    autoRejoinBtn.BackgroundColor3 = autoRejoinState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    saveSettings()
end)

local minPlayersBox = createInputWithSelector(pinataCard, tostring(Settings.PinataMinPlayers or 15), UDim2.new(0, 305, 0, 70), 70, "15", function() return {"5","10","15","20","25","30","40"} end, "Минимум игроков", function(val) Settings.PinataMinPlayers = tonumber(val) or 15; saveSettings() end)
minPlayersBox.FocusLost:Connect(function()
    Settings.PinataMinPlayers = tonumber(minPlayersBox.Text) or 15
    saveSettings()
end)

createLabel(pinataCard, "Действие при малом онлайне:", UDim2.new(0, 15, 0, 110), UDim2.new(0, 230, 0, 16), Color3.fromRGB(200, 200, 255), 11)
local rejoinModeBox = createInputWithSelector(pinataCard, Settings.PinataRejoinMode or "Teleport (новый сервер)", UDim2.new(0, 15, 0, 128), 300, "Teleport (новый сервер)", function() return {"Teleport (новый сервер)", "Leave (лобби)", "Wait (ничего не делать)"} end, "Режим реджойна", function(val) Settings.PinataRejoinMode = val; saveSettings() end)
rejoinModeBox.FocusLost:Connect(function()
    Settings.PinataRejoinMode = rejoinModeBox.Text
    saveSettings()
end)

local pinataInfo = createLabel(pinataCard, "Smart: ждет 30 сек, если пусто - ждет до 45 сек, затем меняет сервер.", UDim2.new(0, 15, 0, 165), UDim2.new(1, -30, 0, 25), Color3.fromRGB(150, 150, 190), 9)
pinataInfo.TextWrapped = true

local claimCard = createCard(farmPage, "Забрать всё (data-driven)", 95)
local claimBtn = createBtn(claimCard, "Забрать всё", UDim2.new(0, 15, 0, 35), UDim2.new(0, 200, 0, 28))
local claimStatus = createLabel(claimCard, "", UDim2.new(0, 15, 0, 68), UDim2.new(1, -30, 0, 20), Color3.fromRGB(180, 255, 180))

local summonCard = createCard(farmPage, "Призыв крэйтов", 105)
local crateBox = createInputWithSelector(summonCard, Settings.CrateType, UDim2.new(0, 15, 0, 35), 160, "CrateType", function() return CRATE_OPTIONS end, "Выбор крэйта", function(val) Settings.CrateType = val; saveSettings() end)
crateBox.FocusLost:Connect(function() Settings.CrateType = crateBox.Text; saveSettings() end)
local summon1Btn = createBtn(summonCard, "x1", UDim2.new(0, 185, 0, 35), UDim2.new(0, 55, 0, 28))
local summon10Btn = createBtn(summonCard, "x10", UDim2.new(0, 245, 0, 35), UDim2.new(0, 55, 0, 28))
local summonAllBtn = createBtn(summonCard, "ALL", UDim2.new(0, 305, 0, 35), UDim2.new(0, 60, 0, 28))
local summonStatus = createLabel(summonCard, "", UDim2.new(0, 15, 0, 68), UDim2.new(1, -30, 0, 20), Color3.fromRGB(180, 255, 180))

local pinataSummonCard = createCard(farmPage, "Призыв пиньят", 70)
local pinataS1 = createBtn(pinataSummonCard, "x1", UDim2.new(0, 15, 0, 35), UDim2.new(0, 55, 0, 28))
local pinataS10 = createBtn(pinataSummonCard, "x10", UDim2.new(0, 80, 0, 35), UDim2.new(0, 55, 0, 28))
local pinataSAll = createBtn(pinataSummonCard, "Все", UDim2.new(0, 145, 0, 35), UDim2.new(0, 55, 0, 28))

-- ============ MAP TAB ============
local mapPage = Tabs["Map"]
local modeCard = createCard(mapPage, "Быстрый телепорт", 110)
local disBtn = createBtn(modeCard, "Disaster", UDim2.new(0, 15, 0, 35), UDim2.new(0, 100, 0, 28))
local cullingBtn = createBtn(modeCard, "Culling", UDim2.new(0, 125, 0, 35), UDim2.new(0, 100, 0, 28))
local endlessBtn = createBtn(modeCard, "Endless", UDim2.new(0, 15, 0, 70), UDim2.new(0, 100, 0, 28))

local autoCard = createCard(mapPage, "Авто-Запуск волн", 70)
local autoStartState = Settings.AutoStartState
local autoStartBtn = createBtn(autoCard, autoStartState and "ВКЛ" or "ВЫКЛ", UDim2.new(0, 15, 0, 35), UDim2.new(0, 120, 0, 28))
autoStartBtn.BackgroundColor3 = autoStartState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
autoStartBtn.MouseButton1Click:Connect(function()
    autoStartState = not autoStartState
    Settings.AutoStartState = autoStartState
    autoStartBtn.Text = autoStartState and "ВКЛ" or "ВЫКЛ"
    autoStartBtn.BackgroundColor3 = autoStartState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    saveSettings()
end)

local postMatchCard = createCard(mapPage, "После матча (Auto-Leave / Auto-Play)", 135)

local autoLeaveState = Settings.AutoLeaveState
local autoLeaveBtn = createBtn(postMatchCard, autoLeaveState and "ВКЛ" or "ВЫКЛ", UDim2.new(0, 15, 0, 35), UDim2.new(0, 55, 0, 28))
autoLeaveBtn.BackgroundColor3 = autoLeaveState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
autoLeaveBtn.MouseButton1Click:Connect(function()
    autoLeaveState = not autoLeaveState
    Settings.AutoLeaveState = autoLeaveState
    autoLeaveBtn.Text = autoLeaveState and "ВКЛ" or "ВЫКЛ"
    autoLeaveBtn.BackgroundColor3 = autoLeaveState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    saveSettings()
end)
createLabel(postMatchCard, "Авто-выход в лобби после Win/Lose", UDim2.new(0, 80, 0, 40), UDim2.new(0, 200, 0, 16), Color3.fromRGB(200, 200, 255), 11)

local autoPlayState = Settings.AutoPlayState
local autoPlayBtn = createBtn(postMatchCard, autoPlayState and "ВКЛ" or "ВЫКЛ", UDim2.new(0, 15, 0, 70), UDim2.new(0, 55, 0, 28))
autoPlayBtn.BackgroundColor3 = autoPlayState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
autoPlayBtn.MouseButton1Click:Connect(function()
    autoPlayState = not autoPlayState
    Settings.AutoPlayState = autoPlayState
    autoPlayBtn.Text = autoPlayState and "ВКЛ" or "ВЫКЛ"
    autoPlayBtn.BackgroundColor3 = autoPlayState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    saveSettings()
end)
createLabel(postMatchCard, "Авто-плей (рестарт):", UDim2.new(0, 80, 0, 75), UDim2.new(0, 200, 0, 16), Color3.fromRGB(200, 200, 255), 11)

local mapSelectBox = createInputWithSelector(postMatchCard, Settings.AutoPlayMap or "Disaster", UDim2.new(0, 15, 0, 95), 180, "Map", function() return {"Disaster", "Culling", "Endless"} end, "Карта для авто-плея", function(val) Settings.AutoPlayMap = val; saveSettings() end)
mapSelectBox.FocusLost:Connect(function() Settings.AutoPlayMap = mapSelectBox.Text; saveSettings() end)

local restartCard = createCard(mapPage, "Авто-Рестарт (Leave)", 70)
local autoRestartState = Settings.AutoRestartState
local autoRestartBtn = createBtn(restartCard, autoRestartState and "ВКЛ" or "ВЫКЛ", UDim2.new(0, 15, 0, 35), UDim2.new(0, 120, 0, 28))
autoRestartBtn.BackgroundColor3 = autoRestartState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
autoRestartBtn.MouseButton1Click:Connect(function()
    autoRestartState = not autoRestartState
    Settings.AutoRestartState = autoRestartState
    autoRestartBtn.Text = autoRestartState and "ВКЛ" or "ВЫКЛ"
    autoRestartBtn.BackgroundColor3 = autoRestartState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    saveSettings()
end)

local exitCard = createCard(mapPage, "Управление сервером", 70)
local leaveBtn = createBtn(exitCard, "В лобби (Leave)", UDim2.new(0, 15, 0, 35), UDim2.new(0, 140, 0, 28))

-- ============ SHOP TAB ============
local shopPage = Tabs["Shop"]
local traitShopCard = createCard(shopPage, "Trait Shop", 95)
local shopItemBox = createInputWithSelector(traitShopCard, Settings.ShopItem, UDim2.new(0, 15, 0, 35), 200, "ItemName", function() return SHOP_OPTIONS end, "Trait Shop Items", function(val) Settings.ShopItem = val; saveSettings() end)
shopItemBox.FocusLost:Connect(function() Settings.ShopItem = shopItemBox.Text; saveSettings() end)
local buyTraitBtn = createBtn(traitShopCard, "Buy", UDim2.new(0, 225, 0, 35), UDim2.new(0, 70, 0, 28))
local shopStatus = createLabel(traitShopCard, "CursedScroll / CursedCrystal / CasinoCrate", UDim2.new(0, 15, 0, 68), UDim2.new(1, -30, 0, 20))

local annShopCard = createCard(shopPage, "Anniversary Shop", 105)
local annItemBox = createInputWithSelector(annShopCard, Settings.AnnShopItem, UDim2.new(0, 15, 0, 35), 200, "AnniversaryCrystals", function() return ANN_OPTIONS end, "Anniversary Shop", function(val) Settings.AnnShopItem = val; saveSettings() end)
annItemBox.FocusLost:Connect(function() Settings.AnnShopItem = annItemBox.Text; saveSettings() end)
local annQtyBox = createBtn(annShopCard, "x" .. tostring(Settings.AnnShopQty), UDim2.new(0, 225, 0, 35), UDim2.new(0, 55, 0, 28))
annQtyBox.MouseButton1Click:Connect(function()
    local opts = {"1","5","10","25","50","100","250","500"}
    createSelector(function() return opts end, function(picked)
        Settings.AnnShopQty = tonumber(picked) or 1
        annQtyBox.Text = "x" .. tostring(Settings.AnnShopQty)
        saveSettings()
    end, "Количество")
end)
local buyAnnBtn = createBtn(annShopCard, "Buy", UDim2.new(0, 285, 0, 35), UDim2.new(0, 70, 0, 28))
local annStatus = createLabel(annShopCard, "Например: AnniversaryCrystals, 1", UDim2.new(0, 15, 0, 68), UDim2.new(1, -30, 0, 20))

-- ============ ROLL TAB ============
local rollPage = Tabs["Roll"]
local rollCard = createCard(rollPage, "Auto-Roll Trait", 240)
createLabel(rollCard, "Tower name (▼ = выбор из твоих башен):", UDim2.new(0, 15, 0, 30), UDim2.new(1, -30, 0, 16))
local rollNameBox = createInputWithSelector(rollCard, "", UDim2.new(0, 15, 0, 48), 200, "Например: RedScarfSorcererAwk", function() return getTowerNameOptions() end, "Выбор башни")
local findUuidBtn = createBtn(rollCard, "Найти UUID", UDim2.new(0, 225, 0, 48), UDim2.new(0, 100, 0, 28))

createLabel(rollCard, "Tower UUID (▼ = выбор по UUID):", UDim2.new(0, 15, 0, 82), UDim2.new(1, -30, 0, 16))
local uuidBox = createInputWithSelector(rollCard, Settings.RollUUID, UDim2.new(0, 15, 0, 100), 330, "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx", function() return getTowerUuidOptions() end, "UUID → нажми чтобы вставить", 
    function(val)
        local uuidOnly = val:match("|%s*([%w%-]+)$") or val
        uuidBox.Text = uuidOnly
        Settings.RollUUID = uuidOnly
        saveSettings()
    end
)
uuidBox.FocusLost:Connect(function()
    local text = uuidBox.Text
    local uuidOnly = text:match("|%s*([%w%-]+)$")
    if uuidOnly then uuidBox.Text = uuidOnly; text = uuidOnly end
    Settings.RollUUID = text
    saveSettings()
end)

createLabel(rollCard, "Target trait (стоп когда выпадет):", UDim2.new(0, 15, 0, 132), UDim2.new(1, -30, 0, 16))
local targetBox = createInputWithSelector(rollCard, Settings.RollTarget, UDim2.new(0, 15, 0, 150), 200, "Mythic / Divine / Haste3", function() return {"Haste1","Haste2","Haste3","Efficiency","Power","Divine","Mythic","Legendary","Epic","Rare"} end, "Target Trait", function(val) Settings.RollTarget = val; saveSettings() end)
targetBox.FocusLost:Connect(function() Settings.RollTarget = targetBox.Text; saveSettings() end)

local roll1Btn = createBtn(rollCard, "Roll x1", UDim2.new(0, 15, 0, 190), UDim2.new(0, 80, 0, 28))
local rollLoopBtn = createBtn(rollCard, "LOOP: OFF", UDim2.new(0, 105, 0, 190), UDim2.new(0, 110, 0, 28))
rollLoopBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)

local rollLogCard = createCard(rollPage, "Лог роллов", 150)
local rollLog = Instance.new("TextLabel")
rollLog.Size = UDim2.new(1, -20, 1, -35)
rollLog.Position = UDim2.new(0, 15, 0, 30)
rollLog.BackgroundTransparency = 1
rollLog.Text = ""
rollLog.TextColor3 = Color3.fromRGB(200, 200, 200)
rollLog.Font = Enum.Font.Code
rollLog.TextSize = 11
rollLog.TextXAlignment = Enum.TextXAlignment.Left
rollLog.TextYAlignment = Enum.TextYAlignment.Top
rollLog.TextWrapped = true
rollLog.Parent = rollLogCard

-- ============ CODES TAB ============
local codesPage = Tabs["Codes"]
local codesCard = createCard(codesPage, "Коды", 150)
local codesCountLabel = createLabel(codesCard, "Нажми 'Обновить'", UDim2.new(0, 15, 0, 30), UDim2.new(1, -30, 0, 16))
local refreshCodesBtn = createBtn(codesCard, "Обновить данные", UDim2.new(0, 15, 0, 52), UDim2.new(0, 160, 0, 28))
local redeemAllBtn = createBtn(codesCard, "Активировать все", UDim2.new(0, 185, 0, 52), UDim2.new(0, 180, 0, 28))
redeemAllBtn.BackgroundColor3 = Color3.fromRGB(40, 150, 60)
local codesStatus = createLabel(codesCard, "", UDim2.new(0, 15, 0, 88), UDim2.new(1, -30, 0, 16))
local codesLogCard = createCard(codesPage, "Лог кодов", 200)
local codesLog = Instance.new("TextLabel")
codesLog.Size = UDim2.new(1, -20, 1, -35)
codesLog.Position = UDim2.new(0, 15, 0, 30)
codesLog.BackgroundTransparency = 1
codesLog.Text = ""
codesLog.TextColor3 = Color3.fromRGB(200, 200, 200)
codesLog.Font = Enum.Font.Code
codesLog.TextSize = 11
codesLog.TextXAlignment = Enum.TextXAlignment.Left
codesLog.TextYAlignment = Enum.TextYAlignment.Top
codesLog.TextWrapped = true
codesLog.Parent = codesLogCard

-- ============ EQUIP TAB ============
local equipPage = Tabs["Equip"]
local equipCard = createCard(equipPage, "Auto-Equip", 120)
local refreshEquipBtn = createBtn(equipCard, "Обновить данные", UDim2.new(0, 15, 0, 35), UDim2.new(0, 160, 0, 28))
local autoEquipBtn = createBtn(equipCard, "Авто-надеть лучшее", UDim2.new(0, 185, 0, 35), UDim2.new(0, 180, 0, 28))
autoEquipBtn.BackgroundColor3 = Color3.fromRGB(40, 150, 60)
local equipStatus = createLabel(equipCard, "", UDim2.new(0, 15, 0, 68), UDim2.new(1, -30, 0, 16))

local towersCard = createCard(equipPage, "Список башен", 240)
local towersList = Instance.new("ScrollingFrame")
towersList.Size = UDim2.new(1, -20, 1, -35)
towersList.Position = UDim2.new(0, 15, 0, 30)
towersList.BackgroundTransparency = 1
towersList.BorderSizePixel = 0
towersList.ScrollBarThickness = 2
towersList.CanvasSize = UDim2.new(0, 0, 0, 0)
towersList.AutomaticCanvasSize = Enum.AutomaticSize.Y
towersList.Parent = towersCard
local tl = Instance.new("UIListLayout")
tl.SortOrder = Enum.SortOrder.LayoutOrder
tl.Padding = UDim.new(0, 3)
tl.Parent = towersList

-- ============ DATA TAB ============
local dataPage = Tabs["Data"]
local dataCard = createCard(dataPage, "Копирование данных (по секциям)", 200)
local refreshDataBtn = createBtn(dataCard, "Обновить", UDim2.new(0, 15, 0, 35), UDim2.new(0, 100, 0, 28))
local copyAllBtn = createBtn(dataCard, "Всё (JSON)", UDim2.new(0, 125, 0, 35), UDim2.new(0, 130, 0, 28))
local dataInfoLabel = createLabel(dataCard, "Нажми Обновить", UDim2.new(0, 15, 0, 68), UDim2.new(1, -30, 0, 16))

local sections = {
    {name = "Codes",       get = function() return CachedData and CachedData.Codes or {} end},
    {name = "Towers",      get = function() return CachedData and CachedData.Towers or {} end},
    {name = "Battlepass",  get = function() return CachedData and CachedData.Battlepass or {} end},
    {name = "Quests",      get = function() return CachedData and CachedData.Quests or {} end},
    {name = "Anniversary", get = function() return CachedData and CachedData.Anniversary or {} end},
    {name = "Inventory",   get = function() return CachedData and CachedData.Inventory or {} end},
    {name = "DisasterIslands", get = function() return CachedData and CachedData.DisasterIslands or {} end},
}
for i, sec in ipairs(sections) do
    local col = (i - 1) % 2
    local row = math.floor((i - 1) / 2)
    local b = createBtn(dataCard, sec.name, UDim2.new(0, 15 + col * 195, 0, 90 + row * 32), UDim2.new(0, 185, 0, 28))
    b.MouseButton1Click:Connect(function()
        if not CachedData then
            dataInfoLabel.Text = "Сначала нажми Обновить"
            return
        end
        local json = HttpService:JSONEncode(sec.get())
        pcall(setclipboard, json)
        dataInfoLabel.Text = ("✓ %s: %d символов"):format(sec.name, #json)
    end)
end

local chunksCard = createCard(dataPage, "Копирование частями", 180)
local chunkInfoLabel = createLabel(chunksCard, "Сначала нажми 'Всё (JSON)'", UDim2.new(0, 15, 0, 30), UDim2.new(1, -30, 0, 16))
local chunkButtonsFrame = Instance.new("Frame")
chunkButtonsFrame.Size = UDim2.new(1, -30, 1, -55)
chunkButtonsFrame.Position = UDim2.new(0, 15, 0, 50)
chunkButtonsFrame.BackgroundTransparency = 1
chunkButtonsFrame.Parent = chunksCard
local chunkLayout = Instance.new("UIListLayout")
chunkLayout.SortOrder = Enum.SortOrder.LayoutOrder
chunkLayout.Padding = UDim.new(0, 3)
chunkLayout.Parent = chunkButtonsFrame

local function buildChunks()
    for _, c in ipairs(chunkButtonsFrame:GetChildren()) do
        if c:IsA("TextButton") then c:Destroy() end
    end
    if not CachedData then return end
    local json = HttpService:JSONEncode(CachedData)
    local totalLen = #json
    local CHUNK_SIZE = 2500
    local numChunks = math.ceil(totalLen / CHUNK_SIZE)
    chunkInfoLabel.Text = ("Всего %d символов → %d частей"):format(totalLen, numChunks)

    for i = 1, numChunks do
        local startPos = (i - 1) * CHUNK_SIZE + 1
        local endPos = math.min(i * CHUNK_SIZE, totalLen)
        local chunk = json:sub(startPos, endPos)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, 0, 0, 24)
        b.BackgroundColor3 = Color3.fromRGB(55, 55, 75)
        b.Text = ("Part %d/%d (%d симв)"):format(i, numChunks, #chunk)
        b.TextColor3 = Color3.fromRGB(255, 255, 255)
        b.Font = Enum.Font.GothamMedium
        b.TextSize = 11
        b.LayoutOrder = i
        b.Parent = chunkButtonsFrame
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)
        b.MouseButton1Click:Connect(function()
            pcall(setclipboard, chunk)
            b.BackgroundColor3 = Color3.fromRGB(40, 150, 60)
            task.delay(1, function() b.BackgroundColor3 = Color3.fromRGB(55, 55, 75) end)
        end)
    end
end

refreshDataBtn.MouseButton1Click:Connect(function()
    dataInfoLabel.Text = "Загружаю..."
    task.spawn(function()
        if refreshData() then
            dataInfoLabel.Text = "Данные обновлены."
            buildChunks()
            updateCodesDisplay()
            renderTowersList()
        else
            dataInfoLabel.Text = "Не удалось получить данные"
        end
    end)
end)
copyAllBtn.MouseButton1Click:Connect(function()
    if not CachedData then return end
    local json = HttpService:JSONEncode(CachedData)
    pcall(setclipboard, json)
    dataInfoLabel.Text = ("✓ Всё: %d символов"):format(#json)
    buildChunks()
end)

-- ============ SETTINGS TAB ============
local settingsPage = Tabs["Settings"]
local scaleCard = createCard(settingsPage, "Масштаб", 80)
local scaleLabel = createLabel(scaleCard, tostring(math.floor(Settings.Scale * 100)) .. "%", UDim2.new(1, -70, 0, 35), UDim2.new(0, 50, 0, 20), Color3.fromRGB(200, 200, 255), 14)
local minusBtn = createBtn(scaleCard, "-", UDim2.new(0, 15, 0, 35), UDim2.new(0, 35, 0, 28))
local plusBtn = createBtn(scaleCard, "+", UDim2.new(0, 60, 0, 35), UDim2.new(0, 35, 0, 28))
local function updateScale()
    scaleLabel.Text = tostring(math.floor(Settings.Scale * 100)) .. "%"
    MainFrame.Size = UDim2.new(0, 540 * Settings.Scale, 0, 440 * Settings.Scale)
    saveSettings()
end
minusBtn.MouseButton1Click:Connect(function() if Settings.Scale > 0.6 then Settings.Scale = Settings.Scale - 0.1; updateScale() end end)
plusBtn.MouseButton1Click:Connect(function() if Settings.Scale < 1.5 then Settings.Scale = Settings.Scale + 0.1; updateScale() end end)

-- ============================================================
-- ==================== ЛОГИКА =================================
-- ============================================================
local function teleportTo(pos)
    local char = LocalPlayer.Character
    if char and char:FindFirstChild("HumanoidRootPart") then
        char:PivotTo(CFrame.new(pos + Vector3.new(0, 3, 0)))
        return true
    end
    return false
end

local function getBestPortal()
    local tpFolder = Workspace:FindFirstChild("PinataTeleporters")
    if not tpFolder then return nil end
    local best, highest = nil, -1
    for _, portal in ipairs(tpFolder:GetChildren()) do
        if portal:IsA("Model") then
            local bb = portal:FindFirstChild("Billboard")
            local gui = bb and bb:FindFirstChild("BillboardGui")
            local lbl = gui and gui:FindFirstChild("PlayerCount")
            if lbl and lbl:IsA("TextLabel") then
                local curStr, maxStr = lbl.Text:match("(%d+)%s*/%s*(%d+)")
                if curStr and maxStr then
                    local cur, max = tonumber(curStr), tonumber(maxStr)
                    if cur < max and cur > highest then
                        highest, best = cur, portal
                    end
                end
            end
        end
    end
    return best, highest
end

local function triggerPrompt(prompt)
    if not prompt then return end
    if fireproximityprompt then
        pcall(fireproximityprompt, prompt)
    else
        pcall(function()
            prompt:InputHoldBegin()
            task.wait(prompt.HoldDuration or 0.1)
            prompt:InputHoldEnd()
        end)
    end
end

local function isInLobby()
    local lobbyMarkers = Workspace:FindFirstChild("DisasterEntry") or Workspace:FindFirstChild("PinataTeleporters") or Workspace:FindFirstChild("CullingEntry")
    return lobbyMarkers ~= nil
end

-- ============================================================
-- ============ MATCH END DETECTOR (Auto-Leave/Play) ==========
-- ============================================================
local MatchEnded = false

local function forceClick(btn)
    if not btn then return end
    print("[Hub] Попытка нажать: " .. btn.Name)
    if getconnections then
        local conns = getconnections(btn.MouseButton1Click)
        for _, c in ipairs(conns) do pcall(c.Fire) end
        local connsAct = getconnections(btn.Activated)
        for _, c in ipairs(connsAct) do pcall(c.Fire) end
    end
    if firesignal then
        pcall(firesignal, btn.MouseButton1Click)
        pcall(firesignal, btn.Activated)
    end
    pcall(function() btn:Click() end)
end

local function handleMatchEnd()
    if MatchEnded then return end
    MatchEnded = true
    
    if autoStartState then
        autoStartState = false
        autoStartBtn.Text = "ВЫКЛ"
        autoStartBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
    end

    task.spawn(function()
        local gameGui = LocalPlayer.PlayerGui:FindFirstChild("GameGui")
        local endScreen = gameGui and gameGui:FindFirstChild("EndScreen")
        
        if not endScreen then
            MatchEnded = false
            return
        end

        task.wait(3)

        if Settings.AutoPlayState and not Settings.AutoLeaveState then
            local replayBtn = endScreen:FindFirstChild("Replay")
            if replayBtn then
                forceClick(replayBtn)
                task.wait(5)
                MatchEnded = false
                return
            end
        end

        if Settings.AutoLeaveState then
            local exitBtn = endScreen:FindFirstChild("Exit")
            if exitBtn then
                forceClick(exitBtn)
            else
                if R.Leave then pcall(function() R.Leave:FireServer() end) end
            end
            
            task.wait(5)
            
            if Settings.AutoPlayState then
                local map = Settings.AutoPlayMap or "Disaster"
                local entryName = "DisasterEntry"
                if map == "Culling" then entryName = "CullingEntry"
                elseif map == "Endless" then entryName = "EndlessGauntlet" end
                
                local entry = Workspace:FindFirstChild(entryName)
                if entry then
                    local part = entry:FindFirstChildWhichIsA("BasePart")
                    if part then teleportTo(part.Position) end
                end
            end
        end
        task.wait(5)
        MatchEnded = false
    end)
end

task.spawn(function()
    while task.wait(1) do
        if MatchEnded then continue end
        local gameGui = LocalPlayer.PlayerGui:FindFirstChild("GameGui")
        if gameGui then
            local endScreen = gameGui:FindFirstChild("EndScreen")
            if endScreen and endScreen.Visible then
                handleMatchEnd()
            end
        end
    end
end)

-- ============================================================
-- ============ SMART AUTO-PINIATA (v5.8) =====================
-- ============================================================
local pinataRejoinCooldown = 0
local pinataLastState = ""
local pinataRushStartTime = nil
local portalSearchStartTime = nil

local function getPinataTimerGui()
    local info = Workspace:FindFirstChild("PinataInfo")
    if not info then return nil end
    local rushInfo = info:FindFirstChild("PinataRushInfo")
    if not rushInfo then return nil end
    local timer = rushInfo:FindFirstChild("Timer")
    if not timer then return nil end
    local bbGui = timer:FindFirstChild("BillboardGui")
    if not bbGui then return nil end
    local title = bbGui:FindFirstChild("Title")
    if title and title:IsA("TextLabel") then return title end
    return nil
end

-- ГЛАВНОЕ ИСПРАВЛЕНИЕ: Строгая проверка, что ивент начался ("Open")
local function isPinataActive()
    local timerLabel = getPinataTimerGui()
    if not timerLabel then return false end 
    local text = timerLabel.Text
    if string.find(text, "Next") or string.find(text, "in:") then
        return false
    end
    if string.find(text, "Open") then
        return true
    end
    return false
end

local function doPinataRejoin()
    local mode = Settings.PinataRejoinMode or "Teleport (новый сервер)"

    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local ptGui = pg and pg:FindFirstChild("PinataTeleport")
    if ptGui and ptGui.Enabled then
        local leaveBtn = ptGui:FindFirstChild("Leave", true)
        if leaveBtn and leaveBtn:IsA("TextButton") then
            pcall(function() firesignal(leaveBtn.MouseButton1Click) end)
        else
            if R.Leave then pcall(function() R.Leave:FireServer() end) end
        end
        task.wait(2.5)
    end

    task.wait(1.5)
    local best, bestCount = getBestPortal()
    
    if best and bestCount > 0 then
        pinataStatus.Text = ("Найден портал с %d игроками!"):format(bestCount)
        pinataStatus.TextColor3 = Color3.fromRGB(100, 255, 100)
        local targetPart = best:FindFirstChildWhichIsA("BasePart")
        local prompt = best:FindFirstChildWhichIsA("ProximityPrompt", true)
        if targetPart and prompt then
            teleportTo(targetPart.Position)
            task.wait(1.5)
            triggerPrompt(prompt)
            task.wait(5)
            return true
        end
    end

    if mode == "Teleport (новый сервер)" then
        pinataStatus.Text = "Порталов с людьми нет, ищу новый сервер..."
        pinataStatus.TextColor3 = Color3.fromRGB(255, 180, 80)
        if R.Leave then pcall(function() R.Leave:FireServer() end) end
        task.wait(3)
        pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
        return true
    elseif mode == "Leave (лобби)" then
        if R.Leave then pcall(function() R.Leave:FireServer() end) end
        return true
    end
    return false
end

local function tryPortalHop()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local ptGui = pg and pg:FindFirstChild("PinataTeleport")
    
    if not ptGui or not ptGui.Enabled then return false end 

    local progressBar = ptGui:FindFirstChild("ProgressBar", true)
    local timerLbl = progressBar and progressBar:FindFirstChild("Title")
    if not timerLbl then return false end

    local timeStr = string.match(timerLbl.Text, "([%d%.]+)")
    local timeLeft = tonumber(timeStr)
    
    if not timeLeft or timeLeft > 5 then return false end
    
    local currentCount = 0
    local pcLbl = ptGui:FindFirstChild("PlayerCount", true)
    if pcLbl and pcLbl:IsA("TextLabel") then
        local curStr = pcLbl.Text:match("(%d+)%s*/")
        if curStr then currentCount = tonumber(curStr) end
    end
    
    if currentCount >= 3 then return false end
    
    local best, bestCount = getBestPortal()
    if best and bestCount > currentCount and bestCount > 0 then
        pinataStatus.Text = ("Переход: %d -> %d игр..."):format(currentCount, bestCount)
        pinataStatus.TextColor3 = Color3.fromRGB(255, 100, 255)
        
        local leaveBtn = ptGui:FindFirstChild("Leave", true)
        if leaveBtn and leaveBtn:IsA("TextButton") then
            pcall(function() firesignal(leaveBtn.MouseButton1Click) end)
        else
            if R.Leave then pcall(function() R.Leave:FireServer() end) end
        end
        
        task.wait(1.5)
        
        local targetPart = best:FindFirstChildWhichIsA("BasePart")
        local prompt = best:FindFirstChildWhichIsA("ProximityPrompt", true)
        if targetPart then
            teleportTo(targetPart.Position)
            task.wait(1.5)
            triggerPrompt(prompt)
            return true
        end
    end
    return false
end

task.spawn(function()
    while task.wait(1.5) do
        if not pinataAutoState then
            if pinataLastState ~= "off" then
                pinataStatus.Text = "Авто-пеньята выключена"
                pinataStatus.TextColor3 = Color3.fromRGB(180, 180, 220)
                pinataLastState = "off"
            end
            pinataRushStartTime = nil
            portalSearchStartTime = nil
            continue
        end

        if not isInLobby() then
            if pinataLastState ~= "in_match" then
                pinataStatus.Text = "В матче (ожидание лобби)"
                pinataStatus.TextColor3 = Color3.fromRGB(150, 150, 150)
                pinataLastState = "in_match"
            end
            pinataRushStartTime = nil
            portalSearchStartTime = nil
            continue
        end

        -- ГЛАВНОЕ ИСПРАВЛЕНИЕ: Если эвент не активен (висит таймер), мы НИЧЕГО не делаем и просто ждем.
        if not isPinataActive() then
            local timerLabel = getPinataTimerGui()
            pinataStatus.Text = timerLabel and timerLabel.Text or "Жду информацию о пеньяте..."
            pinataStatus.TextColor3 = Color3.fromRGB(180, 180, 220)
            pinataLastState = "wait_event"
            pinataRushStartTime = nil
            portalSearchStartTime = nil
            continue
        end

        -- Если мы здесь, значит текст "Piñata Rush Open!"
        if not pinataRushStartTime then
            pinataRushStartTime = tick()
        end

        local timeSinceEventStart = tick() - pinataRushStartTime
        local now = tick()
        local minP = tonumber(Settings.PinataMinPlayers) or 15
        local pcount = #Players:GetPlayers()
        
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        local ptGui = pg and pg:FindFirstChild("PinataTeleport")
        local inPortal = ptGui and ptGui.Enabled

        -- Авто-реджойн (срабатывает ТОЛЬКО если ивент уже начался и мы не в портале)
        if not inPortal and autoRejoinState and Settings.PinataRejoinMode ~= "Wait (ничего не делать)" and pcount < minP and now > pinataRejoinCooldown then
            pinataStatus.Text = ("Сервер пустой (%d/%d), ищу другой..."):format(pcount, minP)
            pinataStatus.TextColor3 = Color3.fromRGB(255, 180, 80)
            pinataRejoinCooldown = now + 30
            pinataLastState = "rejoining"
            doPinataRejoin()
            task.wait(20)
            continue
        end

        if inPortal then
            if tryPortalHop() then
                task.wait(3)
                continue
            else
                local currentCount = 0
                local pcLbl = ptGui:FindFirstChild("PlayerCount", true)
                if pcLbl and pcLbl:IsA("TextLabel") then
                    local curStr = pcLbl.Text:match("(%d+)%s*/")
                    if curStr then currentCount = tonumber(curStr) end
                end
                
                if autoRejoinState and currentCount < 3 and now > pinataRejoinCooldown then
                    pinataRejoinCooldown = now + 30
                    pinataStatus.Text = ("В портале мало людей (%d), ищу другой..."):format(currentCount)
                    pinataStatus.TextColor3 = Color3.fromRGB(255, 180, 80)
                    doPinataRejoin()
                    task.wait(20)
                    continue
                else
                    local progressBar = ptGui:FindFirstChild("ProgressBar", true)
                    local timerLbl = progressBar and progressBar:FindFirstChild("Title")
                    pinataStatus.Text = "Ожидание: " .. (timerLbl and timerLbl.Text or "...")
                    pinataStatus.TextColor3 = Color3.fromRGB(100, 255, 100)
                    pinataLastState = "in_portal_wait"
                    pinataRushStartTime = nil
                    portalSearchStartTime = nil
                    continue
                end
            end
        end

        local tpFolder = Workspace:FindFirstChild("PinataTeleporters")
        if not tpFolder or #tpFolder:GetChildren() == 0 then
            if pinataLastState ~= "wait_portals" then
                pinataStatus.Text = "Событие активно, жду порталы..."
                pinataStatus.TextColor3 = Color3.fromRGB(180, 220, 255)
                pinataLastState = "wait_portals"
            end
            continue
        end

        local bestPortal, bestCount = getBestPortal()

        if not bestPortal or bestCount == 0 then
            portalSearchStartTime = nil
            
            if timeSinceEventStart < 30 then
                pinataStatus.Text = ("Порталы пусты. Ищем людей... (запрет смены сервера: %d сек)"):format(math.ceil(30 - timeSinceEventStart))
                pinataStatus.TextColor3 = Color3.fromRGB(255, 200, 100)
                task.wait(1)
                continue
            elseif timeSinceEventStart >= 45 then
                if autoRejoinState and Settings.PinataRejoinMode ~= "Wait (ничего не делать)" then
                    pinataStatus.Text = "45 сек прошло, порталы пусты. Меняем сервер..."
                    pinataStatus.TextColor3 = Color3.fromRGB(255, 100, 100)
                    pinataRejoinCooldown = tick() + 30
                    doPinataRejoin()
                    task.wait(20)
                    continue
                else
                    pinataStatus.Text = "Порталы пусты, но авто-реджойн выключен."
                    task.wait(1)
                    continue
                end
            else
                pinataStatus.Text = ("Нет игроков. Смена сервера через %d сек..."):format(math.ceil(45 - timeSinceEventStart))
                pinataStatus.TextColor3 = Color3.fromRGB(255, 200, 100)
                task.wait(1)
                continue
            end
        end

        if bestCount > 0 then
            if bestCount >= 5 or timeSinceEventStart >= 25 then
                portalSearchStartTime = nil
            else
                if not portalSearchStartTime then
                    portalSearchStartTime = tick()
                end
                local waitTime = tick() - portalSearchStartTime
                if waitTime < 10 then
                    pinataStatus.Text = ("Ждем заполнения (%.0f/10 сек) - %d игр. в лучшем портале"):format(waitTime, bestCount)
                    pinataStatus.TextColor3 = Color3.fromRGB(200, 255, 100)
                    task.wait(1)
                    continue
                end
            end

            local targetPart = bestPortal:FindFirstChildWhichIsA("BasePart")
            local prompt = bestPortal:FindFirstChildWhichIsA("ProximityPrompt", true)
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")

            if targetPart and hrp then
                pinataStatus.Text = ("Вход в портал (%d игр.)..."):format(bestCount)
                pinataStatus.TextColor3 = Color3.fromRGB(100, 255, 100)
                pinataLastState = "teleporting"

                if (hrp.Position - targetPart.Position).Magnitude > 15 then
                    teleportTo(targetPart.Position)
                    task.wait(1.5)
                end
                triggerPrompt(prompt)
                task.wait(6)
                pinataLastState = ""
                pinataRushStartTime = nil
                portalSearchStartTime = nil
            end
        end
    end
end)

-- ============ АВТО-РЕСТАРТ ============
local function setupCharacter(char)
    local hum = char:WaitForChild("Humanoid", 5)
    if hum then
        hum.Died:Connect(function()
            if autoRestartState then
                task.wait(5)
                if R.Leave then
                    pcall(function() R.Leave:FireServer() end)
                else
                    TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
                end
            end
        end)
    end
end
if LocalPlayer.Character then setupCharacter(LocalPlayer.Character) end
LocalPlayer.CharacterAdded:Connect(setupCharacter)

-- ============ ТЕЛЕПОРТЫ ============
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

-- ============ АВТО-СТАРТ ВОЛН ============
local lastStartFire = 0
task.spawn(function()
    while task.wait(2) do
        if autoStartState and not isInLobby() and tick() - lastStartFire > 8 then
            if R.StartWave then
                lastStartFire = tick()
                pcall(function() R.StartWave:FireServer() end)
            end
        end
    end
end)

leaveBtn.MouseButton1Click:Connect(function()
    if R.Leave then
        pcall(function() R.Leave:FireServer() end)
    else
        TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
    end
end)

-- ============ CLAIM ALL ============
local function claimAll()
    if not CachedData then refreshData() end
    if not CachedData then return 0 end
    local fired = 0

    if R.ClaimGift then
        local pg = CachedData.PlaytimeGifts
        if pg and type(pg.ClaimedGifts) == "table" then
            for i, claimed in ipairs(pg.ClaimedGifts) do
                if not claimed then
                    pcall(function() R.ClaimGift:InvokeServer(i) end)
                    fired = fired + 1
                    task.wait(0.05)
                end
            end
        end
        for i = 1, 20 do
            pcall(function() R.ClaimGift:InvokeServer(i) end)
            task.wait(0.03)
        end
    end

    if R.ClaimDaily then
        pcall(function() R.ClaimDaily:FireServer() end)
        fired = fired + 1
    end

    if R.ClaimBattlepass and type(CachedData.Battlepass) == "table" then
        for season, sdata in pairs(CachedData.Battlepass) do
            if type(sdata) == "table" and type(sdata.Normal) == "table" then
                for lvl, claimed in ipairs(sdata.Normal) do
                    if not claimed then
                        pcall(function() R.ClaimBattlepass:FireServer(season, "Normal", lvl) end)
                        fired = fired + 1
                        task.wait(0.03)
                    end
                end
            end
        end
    end

    if R.ClaimTutorial then
        for i = 1, 20 do
            pcall(function() R.ClaimTutorial:FireServer(i) end)
            task.wait(0.03)
        end
    end

    if R.ClaimQuest then
        local categories = {"Daily","Weekly","Summer","Christmas25","Casino","Xmass","Anniversary","Hakari","Sukuna","Halloween"}
        for _, cat in ipairs(categories) do
            pcall(function() R.ClaimQuest:FireServer(cat, "AllQuests") end)
            task.wait(0.05)
            if type(CachedData.Quests) == "table" and type(CachedData.Quests[cat]) == "table" then
                for qn, qd in pairs(CachedData.Quests[cat]) do
                    if type(qd) == "table" and qd.Claimed == false then
                        pcall(function() R.ClaimQuest:FireServer(cat, qn) end)
                        fired = fired + 1
                        task.wait(0.03)
                    end
                end
            end
        end
    end
    return fired
end

claimBtn.MouseButton1Click:Connect(function()
    claimBtn.Text = "Работаю..."
    claimBtn.BackgroundColor3 = Color3.fromRGB(150, 100, 40)
    claimStatus.Text = "Загружаю..."
    task.spawn(function()
        refreshData()
        claimStatus.Text = "Шлю запросы..."
        local n = claimAll()
        claimStatus.Text = ("Отправлено %d"):format(n)
        claimBtn.Text = "Забрать всё"
        claimBtn.BackgroundColor3 = Color3.fromRGB(55, 55, 75)
    end)
end)

-- ============ SUMMON ============
local function summonCrates(qty)
    if not R.Summon then summonStatus.Text = "Summon не найден"; return end
    local ok = pcall(function() R.Summon:InvokeServer(Settings.CrateType, qty) end)
    summonStatus.Text = ok and ("Summon('%s', %d) ✓"):format(Settings.CrateType, qty) or "Ошибка"
end
summon1Btn.MouseButton1Click:Connect(function() summonCrates(1) end)
summon10Btn.MouseButton1Click:Connect(function() summonCrates(10) end)
summonAllBtn.MouseButton1Click:Connect(function()
    summonCrates(50)
    summonStatus.Text = "Готово 50"
end)

local function summonPinatas(qty)
    if not R.PiniataSummon then return end
    pcall(function() R.PiniataSummon:InvokeServer(qty) end)
end
pinataS1.MouseButton1Click:Connect(function() summonPinatas(1) end)
pinataS10.MouseButton1Click:Connect(function() summonPinatas(10) end)
pinataSAll.MouseButton1Click:Connect(function()
    summonPinatas(200)
end)

-- ============ SHOP ============
buyTraitBtn.MouseButton1Click:Connect(function()
    if not R.BuyTraitItem then return end
    pcall(function() R.BuyTraitItem:FireServer(Settings.ShopItem) end)
    shopStatus.Text = ("BuyItem('%s') ✓"):format(Settings.ShopItem)
end)
buyAnnBtn.MouseButton1Click:Connect(function()
    if not R.BuyShopItem then return end
    pcall(function() R.BuyShopItem:FireServer(Settings.AnnShopItem, Settings.AnnShopQty) end)
    annStatus.Text = ("BuyShopItem('%s', %d) ✓"):format(Settings.AnnShopItem, Settings.AnnShopQty)
end)

-- ============ ROLL ============
local rollActive = false
local rollCount = 0
local function logRoll(msg)
    rollCount = rollCount + 1
    local line = ("[%d] %s"):format(rollCount, msg)
    local lines = {}
    for l in rollLog.Text:gmatch("[^\n]+") do table.insert(lines, l) end
    table.insert(lines, line)
    while #lines > 10 do table.remove(lines, 1) end
    rollLog.Text = table.concat(lines, "\n")
    print("[ROLL] " .. msg)
end

if R.UpdateTrait then
    R.UpdateTrait.OnClientEvent:Connect(function(...)
        local args = {...}
        local text = ""
        for _, a in ipairs(args) do
            if type(a) == "table" then text = text .. " " .. HttpService:JSONEncode(a)
            else text = text .. " " .. tostring(a) end
        end
        logRoll("UPDATE" .. text)
        if rollActive and Settings.RollTarget ~= "" and string.find(string.lower(text), string.lower(Settings.RollTarget)) then
            logRoll("★ TARGET HIT: " .. Settings.RollTarget)
            rollActive = false
            rollLoopBtn.Text = "LOOP: OFF"
            rollLoopBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
        end
    end)
end

local function doRoll()
    if not R.RollTrait or Settings.RollUUID == "" then
        logRoll("UUID пустой / RollTrait нет")
        return false
    end
    return pcall(function() R.RollTrait:InvokeServer(Settings.RollUUID) end)
end

findUuidBtn.MouseButton1Click:Connect(function()
    if not CachedData then refreshData() end
    local name = rollNameBox.Text
    if CachedData and CachedData.Towers then
        for uuid, t in pairs(CachedData.Towers) do
            if t.Name == name and t.UUID then
                Settings.RollUUID = uuid
                uuidBox.Text = uuid
                saveSettings()
                logRoll("UUID для " .. name .. ": " .. uuid)
                return
            end
        end
    end
    logRoll("Не найден: " .. name)
end)
roll1Btn.MouseButton1Click:Connect(function() doRoll() end)
rollLoopBtn.MouseButton1Click:Connect(function()
    if rollActive then
        rollActive = false
        rollLoopBtn.Text = "LOOP: OFF"
        rollLoopBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
        logRoll("Стоп")
    else
        rollActive = true
        rollLoopBtn.Text = "LOOP: ON"
        rollLoopBtn.BackgroundColor3 = Color3.fromRGB(40, 150, 60)
        logRoll("Старт target=" .. (Settings.RollTarget == "" and "-" or Settings.RollTarget))
        task.spawn(function()
            while rollActive do doRoll(); task.wait(Settings.RollDelay) end
        end)
    end
end)

-- ============ CODES ============
local function getUnredeemedCodes()
    if not CachedData or not CachedData.Codes then return {} end
    local list = {}
    for code, redeemed in pairs(CachedData.Codes) do
        if redeemed == false then table.insert(list, code) end
    end
    table.sort(list)
    return list
end
function updateCodesDisplay()
    local codes = getUnredeemedCodes()
    codesCountLabel.Text = ("Не активировано: %d"):format(#codes)
    if #codes > 0 then codesStatus.Text = "Пример: " .. codes[1] end
end
refreshCodesBtn.MouseButton1Click:Connect(function()
    codesStatus.Text = "Обновляю..."
    task.spawn(function()
        if refreshData() then updateCodesDisplay(); codesStatus.Text = "Готово: " .. codesCountLabel.Text
        else codesStatus.Text = "Нет данных" end
    end)
end)
redeemAllBtn.MouseButton1Click:Connect(function()
    if not R.RedeemCode then codesStatus.Text = "RedeemCode не найден"; return end
    if not CachedData then refreshData() end
    local codes = getUnredeemedCodes()
    if #codes == 0 then codesStatus.Text = "Нет кодов"; return end
    redeemAllBtn.Text = "Работаю..."
    codesStatus.Text = ("Активирую %d..."):format(#codes)
    task.spawn(function()
        local log = {}
        local ok_count = 0
        for _, code in ipairs(codes) do
            local ok, res = pcall(function() return R.RedeemCode:InvokeServer(code) end)
            if ok then ok_count = ok_count + 1; table.insert(log, "✓ " .. code .. " → " .. tostring(res))
            else table.insert(log, "✗ " .. code) end
            local show = {}
            for i = math.max(1, #log - 9), #log do table.insert(show, log[i]) end
            codesLog.Text = table.concat(show, "\n")
            task.wait(0.4)
        end
        codesStatus.Text = ("Готово: %d"):format(ok_count)
        codesLog.Text = table.concat(log, "\n")
        redeemAllBtn.Text = "Активировать все"
        task.wait(2)
        refreshData(); updateCodesDisplay()
    end)
end)

-- ============ EQUIP ============
local TOWER_PRIORITY = {
    "Sukuna", "Gojo", "Megumi", "Toji", "Mahito", "Yuta",
    "RedScarfSorcererAwk", "SukunaAwk", "SorcererAgent", "FingerBearer",
    "RedScarfSorcerer", "KatanaSorcerer", "BowSorcerer", "PartySorcerer", "BasicSorcerer"
}
local function towerRank(name)
    for i, pattern in ipairs(TOWER_PRIORITY) do
        if string.find(name, pattern) then return i end
    end
    return #TOWER_PRIORITY + 1
end

function renderTowersList()
    for _, child in ipairs(towersList:GetChildren()) do
        if child:IsA("TextButton") or child:IsA("Frame") then child:Destroy() end
    end
    if not CachedData or not CachedData.Towers then
        equipStatus.Text = "Нет данных"
        return
    end
    local list = {}
    for uuid, t in pairs(CachedData.Towers) do
        if t.UUID and t.Name ~= "BasicSorcerer" then
            table.insert(list, {UUID=uuid, Name=t.Name, Equipped=t.Equipped, Trait=t.Trait or "", Rank=towerRank(t.Name)})
        end
    end
    table.sort(list, function(a,b) return a.Rank < b.Rank end)
    for i, t in ipairs(list) do
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 24)
        row.BackgroundColor3 = t.Equipped and Color3.fromRGB(40,100,50) or Color3.fromRGB(40,40,55)
        row.BorderSizePixel = 0
        row.LayoutOrder = i
        row.Parent = towersList
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 4)
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -70, 1, 0)
        lbl.Position = UDim2.new(0, 5, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = t.Name .. (t.Trait ~= "" and (" [" .. t.Trait .. "]") or "")
        lbl.TextColor3 = Color3.fromRGB(230, 230, 255)
        lbl.Font = Enum.Font.GothamMedium
        lbl.TextSize = 11
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Parent = row
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 60, 0, 20)
        btn.Position = UDim2.new(1, -65, 0, 2)
        btn.BackgroundColor3 = t.Equipped and Color3.fromRGB(150,50,50) or Color3.fromRGB(40,150,60)
        btn.Text = t.Equipped and "Снять" or "Надеть"
        btn.TextColor3 = Color3.fromRGB(255,255,255)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 10
        btn.Parent = row
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
        btn.MouseButton1Click:Connect(function()
            if t.Equipped then
                if R.UnequipTower then pcall(function() R.UnequipTower:FireServer(t.UUID) end) end
            else
                if R.EquipTower then pcall(function() R.EquipTower:FireServer(t.UUID) end) end
            end
            task.wait(0.5)
            if refreshData() then renderTowersList() end
        end)
    end
    equipStatus.Text = ("%d башен"):format(#list)
end

refreshEquipBtn.MouseButton1Click:Connect(function()
    equipStatus.Text = "Обновляю..."
    task.spawn(function()
        if refreshData() then renderTowersList()
        else equipStatus.Text = "Нет данных" end
    end)
end)
autoEquipBtn.MouseButton1Click:Connect(function()
    autoEquipBtn.Text = "Работаю..."
    task.spawn(function()
        if not refreshData() then autoEquipBtn.Text = "Авто-надеть лучшее"; return end
        local towers = CachedData.Towers
        if not towers then autoEquipBtn.Text = "Авто-надеть лучшее"; return end
        local list = {}
        for uuid, t in pairs(towers) do
            if t.UUID and t.Name ~= "BasicSorcerer" then
                table.insert(list, {UUID=uuid, Name=t.Name, Equipped=t.Equipped, Rank=towerRank(t.Name)})
            end
        end
        table.sort(list, function(a,b) return a.Rank < b.Rank end)
        equipStatus.Text = "Снимаю..."
        for _, t in ipairs(list) do
            if t.Equipped and R.UnequipTower then
                pcall(function() R.UnequipTower:FireServer(t.UUID) end)
                task.wait(0.15)
            end
        end
        equipStatus.Text = "Надеваю..."
        for i = 1, math.min(5, #list) do
            if R.EquipTower then
                pcall(function() R.EquipTower:FireServer(list[i].UUID) end)
                task.wait(0.2)
            end
        end
        equipStatus.Text = ("Надето: %d"):format(math.min(5, #list))
        autoEquipBtn.Text = "Авто-надеть лучшее"
        task.wait(1)
        if refreshData() then renderTowersList() end
    end)
end)

-- ============ DRAG & HIDE ============
local function makeDraggable(frame, dragFrame)
    local dragging, dragInput, dragStart, startPos
    dragFrame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragStart = input.Position; startPos = frame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    if frame == MainFrame then
                        Settings.PosX = frame.Position.X.Scale
                        Settings.PosXOffset = frame.Position.X.Offset
                        Settings.PosY = frame.Position.Y.Scale
                        Settings.PosYOffset = frame.Position.Y.Offset
                        saveSettings()
                    end
                end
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

HideBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = false
    local reopen = Instance.new("TextButton")
    reopen.Size = UDim2.new(0, 45, 0, 45)
    reopen.Position = UDim2.new(0, 20, 0.5, -22)
    reopen.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
    reopen.Text = "TD"
    reopen.TextColor3 = Color3.fromRGB(255, 255, 255)
    reopen.Font = Enum.Font.GothamBold
    reopen.TextSize = 14
    reopen.Parent = ScreenGui
    Instance.new("UICorner", reopen).CornerRadius = UDim.new(1, 0)
    Instance.new("UIStroke", reopen).Color = Color3.fromRGB(100, 70, 200)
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
