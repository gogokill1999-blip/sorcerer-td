-- ============================================================
-- Sorcerer TD | Premium Hub v4.6 (Data-Driven)
-- ============================================================
-- CHANGELOG v4.6:
-- [FIX] ClaimGift path: Remotes.ClaimGift (был Anniversary.ClaimGift)
-- [NEW] GetAllData cache — используется везде
-- [NEW] Tab "Codes": все ~80 кодов, 1 кнопка на редим
-- [NEW] Tab "Equip": auto-equip по приоритету башен
-- [NEW] Auto-Roll: автопоиск UUID по имени башни
-- [NEW] Claim All: data-driven (только неполученное)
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
    PinataInventory = getRemote("Remotes", "Anniversary", "PinataInventory"),
    ClaimGift       = getRemote("Remotes", "ClaimGift"),           -- FIX: top-level!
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

-- Загружаем при старте
task.spawn(refreshData)

-- ============ SETTINGS ============
local SETTINGS_FILE = "SorcererTD_Settings.json"
local DefaultSettings = {
    PinataState = false, AutoStartState = false, AutoRestartState = false,
    CrateType = "GoldCrate", CrateQty = 10,
    ShopItem = "CursedScroll", ShopQty = 1,
    AnnShopItem = "AnniversaryCrystals", AnnShopQty = 1,
    RollUUID = "", RollTarget = "", RollDelay = 0.5,
    Scale = 1, PosX = 0.5, PosXOffset = -240, PosY = 0.5, PosYOffset = -160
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

-- ============ UI HELPERS ============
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
MainFrame.Size = UDim2.new(0, 540 * Settings.Scale, 0, 420 * Settings.Scale)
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
Title.Text = "Sorcerer Hub | v4.6"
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

local function createTextbox(parent, text, pos, size, placeholder)
    local box = Instance.new("TextBox")
    box.Size = size or UDim2.new(0, 140, 0, 28)
    box.Position = pos or UDim2.new(0, 15, 0, 35)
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
    return box
end

local function createLabel(parent, text, pos, size, color, size_)
    local lbl = Instance.new("TextLabel")
    lbl.Size = size or UDim2.new(1, -20, 0, 16)
    lbl.Position = pos or UDim2.new(0, 15, 0, 30)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = color or Color3.fromRGB(200, 200, 255)
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = size_ or 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = parent
    return lbl
end

addTabButton("Farm")
addTabButton("Map")
addTabButton("Shop")
addTabButton("Roll")
addTabButton("Codes")
addTabButton("Equip")
addTabButton("Data")
addTabButton("Settings")

-- ============ FARM TAB ============
local farmPage = Tabs["Farm"]

local pinataCard = createCard(farmPage, "Авто-Пеньята", 70)
local pinataAutoState = Settings.PinataState
local pinataBtn = createBtn(pinataCard, pinataAutoState and "ВКЛ" or "ВЫКЛ", UDim2.new(0, 15, 0, 35), UDim2.new(0, 150, 0, 28))
pinataBtn.BackgroundColor3 = pinataAutoState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
pinataBtn.MouseButton1Click:Connect(function()
    pinataAutoState = not pinataAutoState
    Settings.PinataState = pinataAutoState
    pinataBtn.Text = pinataAutoState and "ВКЛ" or "ВЫКЛ"
    pinataBtn.BackgroundColor3 = pinataAutoState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    saveSettings()
end)

local claimCard = createCard(farmPage, "Забрать всё (по данным — только неполученное)", 95)
local claimBtn = createBtn(claimCard, "Забрать всё", UDim2.new(0, 15, 0, 35), UDim2.new(0, 200, 0, 28))
local claimStatus = createLabel(claimCard, "", UDim2.new(0, 15, 0, 68), UDim2.new(1, -30, 0, 20), Color3.fromRGB(180, 255, 180))

local summonCard = createCard(farmPage, "Призыв крэйтов (Summon)", 105)
local crateBox = createTextbox(summonCard, Settings.CrateType, UDim2.new(0, 15, 0, 35), UDim2.new(0, 140, 0, 28), "CrateType")
crateBox.FocusLost:Connect(function() Settings.CrateType = crateBox.Text; saveSettings() end)
local summon1Btn = createBtn(summonCard, "x1", UDim2.new(0, 165, 0, 35), UDim2.new(0, 55, 0, 28))
local summon10Btn = createBtn(summonCard, "x10", UDim2.new(0, 230, 0, 35), UDim2.new(0, 55, 0, 28))
local summonAllBtn = createBtn(summonCard, "ALL", UDim2.new(0, 295, 0, 35), UDim2.new(0, 60, 0, 28))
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

local traitShopCard = createCard(shopPage, "Trait Shop (CursedScroll / CursedCrystal / CasinoCrate)", 95)
local shopItemBox = createTextbox(traitShopCard, Settings.ShopItem, UDim2.new(0, 15, 0, 35), UDim2.new(0, 160, 0, 28), "ItemName")
shopItemBox.FocusLost:Connect(function() Settings.ShopItem = shopItemBox.Text; saveSettings() end)
local buyTraitBtn = createBtn(traitShopCard, "Buy", UDim2.new(0, 185, 0, 35), UDim2.new(0, 70, 0, 28))
local shopStatus = createLabel(traitShopCard, "CursedScroll / CursedCrystal / CasinoCrate", UDim2.new(0, 15, 0, 68), UDim2.new(1, -30, 0, 20))

local annShopCard = createCard(shopPage, "Anniversary Shop (item, qty)", 105)
local annItemBox = createTextbox(annShopCard, Settings.AnnShopItem, UDim2.new(0, 15, 0, 35), UDim2.new(0, 160, 0, 28), "AnniversaryCrystals")
annItemBox.FocusLost:Connect(function() Settings.AnnShopItem = annItemBox.Text; saveSettings() end)
local annQtyBox = createTextbox(annShopCard, tostring(Settings.AnnShopQty), UDim2.new(0, 185, 0, 35), UDim2.new(0, 50, 0, 28), "qty")
annQtyBox.FocusLost:Connect(function()
    Settings.AnnShopQty = tonumber(annQtyBox.Text) or 1
    saveSettings()
end)
local buyAnnBtn = createBtn(annShopCard, "Buy", UDim2.new(0, 245, 0, 35), UDim2.new(0, 70, 0, 28))
local annStatus = createLabel(annShopCard, "Например: AnniversaryCrystals, 1", UDim2.new(0, 15, 0, 68), UDim2.new(1, -30, 0, 20))

-- ============ ROLL TAB ============
local rollPage = Tabs["Roll"]

local rollCard = createCard(rollPage, "Auto-Roll Trait", 200)
createLabel(rollCard, "Tower name (для автопоиска UUID):", UDim2.new(0, 15, 0, 30), UDim2.new(1, -30, 0, 16))
local rollNameBox = createTextbox(rollCard, "", UDim2.new(0, 15, 0, 48), UDim2.new(0, 220, 0, 28), "Например: RedScarfSorcererAwk")
local findUuidBtn = createBtn(rollCard, "Найти UUID", UDim2.new(0, 245, 0, 48), UDim2.new(0, 100, 0, 28))

createLabel(rollCard, "Tower UUID:", UDim2.new(0, 15, 0, 82), UDim2.new(1, -30, 0, 16))
local uuidBox = createTextbox(rollCard, Settings.RollUUID, UDim2.new(0, 15, 0, 100), UDim2.new(1, -30, 0, 28), "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx")
uuidBox.FocusLost:Connect(function() Settings.RollUUID = uuidBox.Text; saveSettings() end)

createLabel(rollCard, "Target trait (стоп когда выпадет):", UDim2.new(0, 15, 0, 132), UDim2.new(1, -30, 0, 16))
local targetBox = createTextbox(rollCard, Settings.RollTarget, UDim2.new(0, 15, 0, 150), UDim2.new(0, 200, 0, 28), "Mythic / Divine / Haste3")
targetBox.FocusLost:Connect(function() Settings.RollTarget = targetBox.Text; saveSettings() end)

local roll1Btn = createBtn(rollCard, "Roll x1", UDim2.new(0, 15, 0, 187), UDim2.new(0, 80, 0, 28))
local rollLoopBtn = createBtn(rollCard, "LOOP: OFF", UDim2.new(0, 105, 0, 187), UDim2.new(0, 110, 0, 28))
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

local codesCard = createCard(codesPage, "Коды (из GetAllData)", 150)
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

local equipCard = createCard(equipPage, "Auto-Equip башен", 120)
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
local dataCard = createCard(dataPage, "Данные игрока", 130)
local dumpBtn = createBtn(dataCard, "Get Data → буфер", UDim2.new(0, 15, 0, 35), UDim2.new(0, 200, 0, 28))
local dumpStatus = createLabel(dataCard, "", UDim2.new(0, 15, 0, 68), UDim2.new(1, -30, 0, 40))
dumpStatus.TextWrapped = true
dumpStatus.TextYAlignment = Enum.TextYAlignment.Top

-- ============ SETTINGS TAB ============
local settingsPage = Tabs["Settings"]
local scaleCard = createCard(settingsPage, "Масштаб интерфейса", 80)
local scaleLabel = Instance.new("TextLabel")
scaleLabel.Size = UDim2.new(0, 50, 0, 20)
scaleLabel.Position = UDim2.new(1, -70, 0, 35)
scaleLabel.BackgroundTransparency = 1
scaleLabel.Text = tostring(math.floor(Settings.Scale * 100)) .. "%"
scaleLabel.TextColor3 = Color3.fromRGB(200, 200, 255)
scaleLabel.Font = Enum.Font.GothamBold
scaleLabel.TextSize = 14
scaleLabel.Parent = scaleCard
local minusBtn = createBtn(scaleCard, "-", UDim2.new(0, 15, 0, 35), UDim2.new(0, 35, 0, 28))
local plusBtn = createBtn(scaleCard, "+", UDim2.new(0, 60, 0, 35), UDim2.new(0, 35, 0, 28))
local function updateScale()
    scaleLabel.Text = tostring(math.floor(Settings.Scale * 100)) .. "%"
    MainFrame.Size = UDim2.new(0, 540 * Settings.Scale, 0, 420 * Settings.Scale)
    saveSettings()
end
minusBtn.MouseButton1Click:Connect(function() if Settings.Scale > 0.6 then Settings.Scale = Settings.Scale - 0.1; updateScale() end end)
plusBtn.MouseButton1Click:Connect(function() if Settings.Scale < 1.5 then Settings.Scale = Settings.Scale + 0.1; updateScale() end end)

-- ============================================================
-- =================== ЛОГИКА =================================
-- ============================================================

-- ============ TELEPORT / PORTALS ============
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
    return best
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

task.spawn(function()
    while task.wait(3) do
        if pinataAutoState then
            local best = getBestPortal()
            if best then
                local part = best:FindFirstChildWhichIsA("BasePart")
                local prompt = best:FindFirstChildWhichIsA("ProximityPrompt", true)
                local char = LocalPlayer.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if part and hrp then
                    if (hrp.Position - part.Position).Magnitude > 15 then
                        teleportTo(part.Position)
                        task.wait(1.5)
                    end
                    triggerPrompt(prompt)
                    task.wait(5)
                end
            end
        end
    end
end)

-- ============ AUTO-RESTART ============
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

-- ============ MAP TP ============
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

-- ============ AUTO-START ============
local lastStartFire = 0
task.spawn(function()
    while task.wait(2) do
        if autoStartState and tick() - lastStartFire > 8 then
            lastStartFire = tick()
            for _, r in ipairs(ReplicatedStorage:GetDescendants()) do
                if r.Name == "Start" and r:IsA("RemoteEvent") then
                    pcall(function() r:FireServer() end)
                end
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

-- ============ CLAIM ALL (DATA-DRIVEN) ============
local function claimAll()
    if not CachedData then refreshData() end
    if not CachedData then return 0, "нет данных" end

    local fired = 0

    -- Playtime gifts: индексы где ClaimedGifts[i] == false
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
        -- Плюс старый range 1..20 (fallback для anniversary)
        for i = 1, 20 do
            pcall(function() R.ClaimGift:InvokeServer(i) end)
            task.wait(0.03)
        end
    end

    -- Daily rewards (Anniversary)
    if R.ClaimDaily then
        pcall(function() R.ClaimDaily:FireServer() end)
        fired = fired + 1
        task.wait(0.1)
    end

    -- Battlepass: только unclaimed
    if R.ClaimBattlepass then
        if type(CachedData.Battlepass) == "table" then
            for season, sdata in pairs(CachedData.Battlepass) do
                if type(sdata) == "table" and type(sdata.Normal) == "table" then
                    for lvl, claimed in ipairs(sdata.Normal) do
                        if not claimed then
                            pcall(function() R.ClaimBattlepass:FireServer(season, "Normal", lvl) end)
                            fired = fired + 1
                            task.wait(0.03)
                        end
                    end
                    -- Premium только если куплен
                    if sdata.HasPremium and type(sdata.Premium) == "table" then
                        for lvl, claimed in ipairs(sdata.Premium) do
                            if not claimed then
                                pcall(function() R.ClaimBattlepass:FireServer(season, "Premium", lvl) end)
                                fired = fired + 1
                                task.wait(0.03)
                            end
                        end
                    end
                end
            end
        end
    end

    -- Tutorial (disaster questline и т.д.)
    if R.ClaimTutorial then
        for i = 1, 20 do
            pcall(function() R.ClaimTutorial:FireServer(i) end)
            task.wait(0.03)
        end
    end

    -- Quests: все категории
    if R.ClaimQuest then
        local categories = {"Daily", "Weekly", "Summer", "Christmas25", "Casino", "Xmass", "Anniversary", "Hakari", "Sukuna", "Halloween"}
        for _, cat in ipairs(categories) do
            -- Сначала AllQuests
            pcall(function() R.ClaimQuest:FireServer(cat, "AllQuests") end)
            task.wait(0.05)
            -- Потом individual
            if type(CachedData.Quests) == "table" and type(CachedData.Quests[cat]) == "table" then
                for questName, qdata in pairs(CachedData.Quests[cat]) do
                    if type(qdata) == "table" and qdata.Claimed == false then
                        pcall(function() R.ClaimQuest:FireServer(cat, questName) end)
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
    claimStatus.Text = "Обновляю данные..."
    task.spawn(function()
        if refreshData() then
            claimStatus.Text = "Данные обновлены, шлю запросы..."
        else
            claimStatus.Text = "Не удалось получить данные, всё равно пробую..."
        end
        local n = claimAll()
        claimStatus.Text = ("Отправлено %d запросов"):format(n)
        claimBtn.Text = "Забрать всё"
        claimBtn.BackgroundColor3 = Color3.fromRGB(55, 55, 75)
    end)
end)

-- ============ SUMMON ============
local function summonCrates(qty)
    if not R.Summon then
        summonStatus.Text = "Summon remote не найден"
        return
    end
    local ok = pcall(function() R.Summon:InvokeServer(Settings.CrateType, qty) end)
    if ok then
        summonStatus.Text = ("Summon('%s', %d) ✓"):format(Settings.CrateType, qty)
    else
        summonStatus.Text = "Ошибка призыва"
    end
end

summon1Btn.MouseButton1Click:Connect(function() summonCrates(1) end)
summon10Btn.MouseButton1Click:Connect(function() summonCrates(10) end)
summonAllBtn.MouseButton1Click:Connect(function()
    task.spawn(function()
        summonStatus.Text = "Суммоню 50 подряд..."
        for i = 1, 50 do
            if R.Summon then
                pcall(function() R.Summon:InvokeServer(Settings.CrateType, 1) end)
            end
            task.wait(0.1)
        end
        summonStatus.Text = "Готово (50)"
    end)
end)

local function summonPinatas(qty)
    if not R.PiniataSummon then return end
    pcall(function() R.PiniataSummon:InvokeServer(qty) end)
end
pinataS1.MouseButton1Click:Connect(function() summonPinatas(1) end)
pinataS10.MouseButton1Click:Connect(function() summonPinatas(10) end)
pinataSAll.MouseButton1Click:Connect(function()
    task.spawn(function()
        for i = 1, 200 do
            pcall(function() R.PiniataSummon:InvokeServer(1) end)
            task.wait(0.05)
        end
    end)
end)

-- ============ SHOP BUY ============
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

-- ============ ROLL TRAIT ============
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
            if type(a) == "table" then
                text = text .. " " .. HttpService:JSONEncode(a)
            else
                text = text .. " " .. tostring(a)
            end
        end
        logRoll("UPDATE" .. text)
        if rollActive and Settings.RollTarget ~= "" then
            if string.find(string.lower(text), string.lower(Settings.RollTarget)) then
                logRoll("★ TARGET HIT: " .. Settings.RollTarget)
                rollActive = false
                rollLoopBtn.Text = "LOOP: OFF"
                rollLoopBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
            end
        end
    end)
end

local function doRoll()
    if not R.RollTrait or Settings.RollUUID == "" then
        logRoll("UUID пустой / RollTrait не найден")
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
                logRoll("Найден UUID для " .. name .. ": " .. uuid)
                return
            end
        end
    end
    logRoll("UUID не найден для: " .. name)
end)

roll1Btn.MouseButton1Click:Connect(function() doRoll() end)

rollLoopBtn.MouseButton1Click:Connect(function()
    if rollActive then
        rollActive = false
        rollLoopBtn.Text = "LOOP: OFF"
        rollLoopBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
        logRoll("Остановлено")
    else
        rollActive = true
        rollLoopBtn.Text = "LOOP: ON"
        rollLoopBtn.BackgroundColor3 = Color3.fromRGB(40, 150, 60)
        logRoll("Старт (target=" .. (Settings.RollTarget == "" and "нет" or Settings.RollTarget) .. ")")
        task.spawn(function()
            while rollActive do
                doRoll()
                task.wait(Settings.RollDelay)
            end
        end)
    end
end)

-- ============ CODES ============
local function getUnredeemedCodes()
    if not CachedData or not CachedData.Codes then return {} end
    local list = {}
    for code, redeemed in pairs(CachedData.Codes) do
        if redeemed == false then
            table.insert(list, code)
        end
    end
    table.sort(list)
    return list
end

local function updateCodesDisplay()
    local codes = getUnredeemedCodes()
    codesCountLabel.Text = ("Не активировано: %d кодов"):format(#codes)
    if #codes > 0 then
        codesStatus.Text = "Пример: " .. codes[1] .. (codes[2] and (", " .. codes[2]) or "")
    end
end

refreshCodesBtn.MouseButton1Click:Connect(function()
    codesStatus.Text = "Обновляю..."
    task.spawn(function()
        if refreshData() then
            updateCodesDisplay()
            codesStatus.Text = "Готово: " .. codesCountLabel.Text
        else
            codesStatus.Text = "Не удалось получить данные"
        end
    end)
end)

redeemAllBtn.MouseButton1Click:Connect(function()
    if not R.RedeemCode then
        codesStatus.Text = "RedeemCode remote не найден"
        return
    end
    if not CachedData then refreshData() end
    local codes = getUnredeemedCodes()
    if #codes == 0 then
        codesStatus.Text = "Нет кодов для активации"
        return
    end
    redeemAllBtn.Text = "Работаю..."
    codesStatus.Text = ("Активирую %d кодов..."):format(#codes)
    local log = {}
    task.spawn(function()
        local successCount = 0
        for _, code in ipairs(codes) do
            local ok, res = pcall(function() return R.RedeemCode:InvokeServer(code) end)
            if ok then
                successCount = successCount + 1
                table.insert(log, "✓ " .. code .. " → " .. tostring(res))
            else
                table.insert(log, "✗ " .. code)
            end
            -- показываем последние 10
            local show = {}
            for i = math.max(1, #log - 9), #log do
                table.insert(show, log[i])
            end
            codesLog.Text = table.concat(show, "\n")
            task.wait(0.4)
        end
        codesStatus.Text = ("Готово. Попыток: %d"):format(successCount)
        codesLog.Text = table.concat(log, "\n")
        redeemAllBtn.Text = "Активировать все"
        task.wait(2)
        refreshData()
        updateCodesDisplay()
    end)
end)

-- ============ EQUIP ============
local TOWER_PRIORITY = {
    "Sukuna", "Gojo", "Megumi", "Toji", "Mahito", "Yuta",
    "RedScarfSorcererAwk", "SukunaAwk",
    "SorcererAgent", "FingerBearer",
    "RedScarfSorcerer", "KatanaSorcerer", "BowSorcerer", "PartySorcerer",
    "BasicSorcerer"
}
local function towerRank(name)
    for i, pattern in ipairs(TOWER_PRIORITY) do
        if string.find(name, pattern) then return i end
    end
    return #TOWER_PRIORITY + 1
end

local function renderTowersList()
    for _, child in ipairs(towersList:GetChildren()) do
        if child:IsA("TextButton") or child:IsA("Frame") then child:Destroy() end
    end
    if not CachedData or not CachedData.Towers then
        equipStatus.Text = "Нет данных (нажми 'Обновить')"
        return
    end
    local list = {}
    for uuid, t in pairs(CachedData.Towers) do
        if t.UUID and t.Name ~= "BasicSorcerer" then
            table.insert(list, {UUID = uuid, Name = t.Name, Equipped = t.Equipped, Trait = t.Trait or "", Rank = towerRank(t.Name)})
        end
    end
    table.sort(list, function(a, b) return a.Rank < b.Rank end)

    for i, t in ipairs(list) do
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 24)
        row.BackgroundColor3 = t.Equipped and Color3.fromRGB(40, 100, 50) or Color3.fromRGB(40, 40, 55)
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
        btn.BackgroundColor3 = t.Equipped and Color3.fromRGB(150, 50, 50) or Color3.fromRGB(40, 150, 60)
        btn.Text = t.Equipped and "Снять" or "Надеть"
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 10
        btn.Parent = row
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)

        btn.MouseButton1Click:Connect(function()
            if t.Equipped then
                if R.UnequipTower then
                    pcall(function() R.UnequipTower:FireServer(t.UUID) end)
                end
            else
                if R.EquipTower then
                    pcall(function() R.EquipTower:FireServer(t.UUID) end)
                end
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
        if refreshData() then
            renderTowersList()
        else
            equipStatus.Text = "Не удалось получить данные"
        end
    end)
end)

autoEquipBtn.MouseButton1Click:Connect(function()
    autoEquipBtn.Text = "Работаю..."
    task.spawn(function()
        if not refreshData() then
            equipStatus.Text = "Нет данных"
            autoEquipBtn.Text = "Авто-надеть лучшее"
            return
        end
        local towers = CachedData.Towers
        if not towers then
            equipStatus.Text = "Нет башен"
            autoEquipBtn.Text = "Авто-надеть лучшее"
            return
        end

        -- Собираем все
        local list = {}
        for uuid, t in pairs(towers) do
            if t.UUID and t.Name ~= "BasicSorcerer" then
                table.insert(list, {UUID = uuid, Name = t.Name, Equipped = t.Equipped, Rank = towerRank(t.Name)})
            end
        end
        table.sort(list, function(a, b) return a.Rank < b.Rank end)

        -- Снимаем все
        equipStatus.Text = "Снимаю..."
        for _, t in ipairs(list) do
            if t.Equipped and R.UnequipTower then
                pcall(function() R.UnequipTower:FireServer(t.UUID) end)
                task.wait(0.15)
            end
        end

        -- Надеваем топ 5
        equipStatus.Text = "Надеваю..."
        local equipped = 0
        for i = 1, math.min(5, #list) do
            if R.EquipTower then
                pcall(function() R.EquipTower:FireServer(list[i].UUID) end)
                equipped = equipped + 1
                task.wait(0.2)
            end
        end

        equipStatus.Text = ("Надето: %d"):format(equipped)
        autoEquipBtn.Text = "Авто-надеть лучшее"
        task.wait(1)
        if refreshData() then renderTowersList() end
    end)
end)

-- ============ DATA DUMP ============
dumpBtn.MouseButton1Click:Connect(function()
    dumpBtn.Text = "Читаю..."
    dumpStatus.Text = ""
    task.spawn(function()
        if refreshData() then
            local json = HttpService:JSONEncode(CachedData)
            pcall(setclipboard, json)
            dumpStatus.Text = ("Скопировано (%d символов). Обновлены Codes и Equip."):format(#json)
            updateCodesDisplay()
            renderTowersList()
        else
            dumpStatus.Text = "Не удалось получить данные"
        end
        task.wait(2)
        dumpBtn.Text = "Get Data → буфер"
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

print(">>> [Sorcerer Hub v4.6] loaded")
