-- ============================================================
-- Sorcerer TD | Premium Hub v6.2 (All-in-One + Full Features)
-- ============================================================
-- [NEW] Вкладка "Tools": Магазин, Ролл, Коды, Экипировка, Данные
-- [FIX] Исправлена ошибка "attempt to call a nil value"
-- [NEW] Smart Server Hop (поиск сервера с макс. онлайном)
-- [NEW] Webhooks, Toast-уведомления, Anti-AFK, Auto-Claim
-- ============================================================

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local VirtualUser = game:GetService("VirtualUser")
local LocalPlayer = Players.LocalPlayer

-- Безопасный запуск через queue_on_teleport
pcall(function()
    if queue_on_teleport then
        queue_on_teleport('loadstring(game:HttpGet("https://raw.githubusercontent.com/gogokill1999-blip/sorcerer-td/refs/heads/main/script.lua"))()')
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
    AutoLeaveState = false, AutoPlayState = false, AutoPlayMap = "Disaster",
    AntiAFK = true, AutoClaim = false,
    WebhookEnabled = false, WebhookURL = "",
    LogJoin = true, LogMatch = true, LogPiñata = true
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

-- ============ UI BASE & TOAST SYSTEM ============
local GUI_PARENT = LocalPlayer:WaitForChild("PlayerGui")
local old = GUI_PARENT:FindFirstChild("SorcererTD_Hub")
if old then old:Destroy() end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SorcererTD_Hub"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = GUI_PARENT

local ToastContainer = Instance.new("Frame")
ToastContainer.Size = UDim2.new(0, 300, 1, -100)
ToastContainer.Position = UDim2.new(1, -310, 0, 50)
ToastContainer.BackgroundTransparency = 1
ToastContainer.Parent = ScreenGui
local toastLayout = Instance.new("UIListLayout")
toastLayout.SortOrder = Enum.SortOrder.LayoutOrder
toastLayout.VerticalAlignment = Enum.VerticalAlignment.Top
toastLayout.Padding = UDim.new(0, 10)
toastLayout.Parent = ToastContainer

local function showToast(title, msg, color)
    local toast = Instance.new("Frame")
    toast.Size = UDim2.new(1, 0, 0, 60)
    toast.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
    toast.BackgroundTransparency = 0.1
    toast.Parent = ToastContainer
    Instance.new("UICorner", toast).CornerRadius = UDim.new(0, 8)
    local stroke = Instance.new("UIStroke", toast)
    stroke.Color = color or Color3.fromRGB(100, 70, 200)
    stroke.Thickness = 2
    
    local tLbl = Instance.new("TextLabel")
    tLbl.Size = UDim2.new(1, -10, 0, 20)
    tLbl.Position = UDim2.new(0, 10, 0, 5)
    tLbl.BackgroundTransparency = 1
    tLbl.Text = title
    tLbl.TextColor3 = color or Color3.fromRGB(200, 200, 255)
    tLbl.Font = Enum.Font.GothamBold
    tLbl.TextSize = 14
    tLbl.TextXAlignment = Enum.TextXAlignment.Left
    tLbl.Parent = toast

    local mLbl = Instance.new("TextLabel")
    mLbl.Size = UDim2.new(1, -10, 0, 30)
    mLbl.Position = UDim2.new(0, 10, 0, 25)
    mLbl.BackgroundTransparency = 1
    mLbl.Text = msg
    mLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    mLbl.Font = Enum.Font.GothamMedium
    mLbl.TextSize = 12
    mLbl.TextXAlignment = Enum.TextXAlignment.Left
    mLbl.TextWrapped = true
    mLbl.Parent = toast

    toast.Position = UDim2.new(1, 0, 0, 0)
    TweenService:Create(toast, TweenInfo.new(0.3), {Position = UDim2.new(0, 0, 0, 0)}):Play()
    
    task.delay(4, function()
        local tween = TweenService:Create(toast, TweenInfo.new(0.3), {Position = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1})
        tween:Play()
        tween.Completed:Connect(function() toast:Destroy() end)
    end)
end

-- ============ WEBHOOK API ============
local function sendWebhook(title, desc, color)
    if not Settings.WebhookEnabled or Settings.WebhookURL == "" then return end
    local payload = {
        embeds = {{
            title = title,
            description = desc,
            color = color or 3447003,
            footer = { text = "Sorcerer TD Hub | " .. os.date("%H:%M:%S") }
        }}
    }
    task.spawn(function()
        pcall(function()
            HttpService:PostAsync(Settings.WebhookURL, HttpService:JSONEncode(payload), Enum.HttpContentType.ApplicationJson)
        end)
    end)
end

-- ============ MAIN UI ============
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
Title.Text = "Sorcerer Hub | v6.2"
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

local function createSelector(getOptions, onPick, title)
    local overlay = Instance.new("Frame")
    overlay.Size = UDim2.new(1, 0, 1, 0)
    overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    overlay.BackgroundTransparency = 0.4
    overlay.ZIndex = 50
    overlay.Parent = ScreenGui

    local panel = Instance.new("Frame")
    panel.Size = UDim2.new(0, 420, 0, 500)
    panel.Position = UDim2.new(0.5, -210, 0.5, -250)
    panel.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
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
    searchBox.ZIndex = 52
    searchBox.Parent = panel
    Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 6)

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -30, 1, -90)
    scroll.Position = UDim2.new(0, 15, 0, 85)
    scroll.BackgroundTransparency = 1
    scroll.ScrollBarThickness = 4
    scroll.ScrollBarImageColor3 = Color3.fromRGB(100, 70, 200)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.ZIndex = 52
    scroll.Parent = panel
    local sl = Instance.new("UIListLayout")
    sl.SortOrder = Enum.SortOrder.LayoutOrder
    sl.Padding = UDim.new(0, 3)
    sl.Parent = scroll

    local options = getOptions() or {}
    local function rebuild(filter)
        for _, c in ipairs(scroll:GetChildren()) do
            if c:IsA("TextButton") then c:Destroy() end
        end
        for i, opt in ipairs(options) do
            if filter == "" or string.find(string.lower(opt), string.lower(filter), 1, true) then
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
                b.MouseButton1Click:Connect(function()
                    if onPick then onPick(opt) end
                    overlay:Destroy()
                end)
            end
        end
    end
    rebuild("")
    searchBox:GetPropertyChangedSignal("Text"):Connect(function() rebuild(searchBox.Text) end)
    closeBtn.MouseButton1Click:Connect(function() overlay:Destroy() end)
end

local function createInputWithSelector(parent, text, pos, width, placeholder, getOptionsFn, title, onPickCallback)
    local box = Instance.new("TextBox")
    box.Size = UDim2.new(0, width - 32, 0, 28)
    box.Position = pos
    box.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
    box.Text = text or ""
    box.PlaceholderText = placeholder or ""
    box.TextColor3 = Color3.fromRGB(255, 255, 255)
    box.Font = Enum.Font.GothamMedium
    box.TextSize = 12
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
addTabButton("Tools")
addTabButton("Webhook")
addTabButton("Settings")

-- ============ FARM TAB ============
local farmPage = Tabs["Farm"]
local pinataCard = createCard(farmPage, "Авто-Пеньята (Smart Server Hop)", 195)
local pinataAutoState = Settings.PinataState
local pinataBtn = createBtn(pinataCard, pinataAutoState and "ВКЛ" or "ВЫКЛ", UDim2.new(0, 15, 0, 35), UDim2.new(0, 130, 0, 28))
pinataBtn.BackgroundColor3 = pinataAutoState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
pinataBtn.MouseButton1Click:Connect(function()
    pinataAutoState = not pinataAutoState
    Settings.PinataState = pinataAutoState
    pinataBtn.Text = pinataAutoState and "ВКЛ" or "ВЫКЛ"
    pinataBtn.BackgroundColor3 = pinataAutoState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    saveSettings()
    showToast("Пеньята", pinataAutoState and "Авто-фарм включен" or "Авто-фарм выключен", pinataAutoState and Color3.fromRGB(40, 255, 60) or Color3.fromRGB(255, 50, 50))
end)
local pinataStatus = createLabel(pinataCard, "Ожидание...", UDim2.new(0, 155, 0, 40), UDim2.new(1, -170, 0, 20), Color3.fromRGB(180, 220, 255), 11)

createLabel(pinataCard, "Авто-реджойн если игроков < N:", UDim2.new(0, 15, 0, 72), UDim2.new(0, 230, 0, 16), Color3.fromRGB(200, 200, 255), 11)
local autoRejoinState = Settings.PinataAutoRejoin
local autoRejoinBtn = createBtn(pinataCard, autoRejoinState and "ВКЛ" or "ВЫКЛ", UDim2.new(0, 245, 0, 70), UDim2.new(0, 55, 0, 28))
autoRejoinBtn.BackgroundColor3 = autoRejoinState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
autoRejoinBtn.MouseButton1Click:Connect(function()
    autoRejoinState = not autoRejoinState
    Settings.PinataAutoRejoin = autoRejoinState
    autoRejoinBtn.Text = autoRejoinState and "ВКЛ" or "ВЫКЛ"
    autoRejoinBtn.BackgroundColor3 = autoRejoinState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    saveSettings()
end)

local minPlayersBox = createInputWithSelector(pinataCard, tostring(Settings.PinataMinPlayers), UDim2.new(0, 305, 0, 70), 70, "15", function() return {"5","10","15","20","25","30","40"} end, "Минимум игроков", function(val) Settings.PinataMinPlayers = tonumber(val) or 15; saveSettings() end)

local claimCard = createCard(farmPage, "Авто-Сбор наград (каждые 5 минут)", 95)
local autoClaimState = Settings.AutoClaim
local autoClaimBtn = createBtn(claimCard, autoClaimState and "ВКЛ" or "ВЫКЛ", UDim2.new(0, 15, 0, 35), UDim2.new(0, 100, 0, 28))
autoClaimBtn.BackgroundColor3 = autoClaimState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
autoClaimBtn.MouseButton1Click:Connect(function()
    autoClaimState = not autoClaimState
    Settings.AutoClaim = autoClaimState
    autoClaimBtn.Text = autoClaimState and "ВКЛ" or "ВЫКЛ"
    autoClaimBtn.BackgroundColor3 = autoClaimState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    saveSettings()
end)
local claimBtn = createBtn(claimCard, "Забрать всё", UDim2.new(0, 125, 0, 35), UDim2.new(0, 150, 0, 28))
local claimStatus = createLabel(claimCard, "", UDim2.new(0, 15, 0, 68), UDim2.new(1, -30, 0, 20))

-- ============ MAP TAB ============
local mapPage = Tabs["Map"]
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
createLabel(postMatchCard, "Авто-выход в лобби после Win/Lose", UDim2.new(0, 80, 0, 40), UDim2.new(0, 200, 0, 16))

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
createLabel(postMatchCard, "Авто-плей (рестарт):", UDim2.new(0, 80, 0, 75), UDim2.new(0, 200, 0, 16))
local mapSelectBox = createInputWithSelector(postMatchCard, Settings.AutoPlayMap, UDim2.new(0, 15, 0, 95), 180, "Map", function() return {"Disaster", "Culling", "Endless"} end, "Карта", function(val) Settings.AutoPlayMap = val; saveSettings() end)

-- ============ TOOLS TAB (Старые фичи) ============
local toolsPage = Tabs["Tools"]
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

-- Auto Equip
local equipCard = createCard(toolsPage, "Auto-Equip (Лучшие башни)", 95)
local refreshEquipBtn = createBtn(equipCard, "Обновить данные", UDim2.new(0, 15, 0, 35), UDim2.new(0, 160, 0, 28))
local autoEquipBtn = createBtn(equipCard, "Надеть лучшее", UDim2.new(0, 185, 0, 35), UDim2.new(0, 180, 0, 28))
autoEquipBtn.BackgroundColor3 = Color3.fromRGB(40, 150, 60)
local equipStatus = createLabel(equipCard, "", UDim2.new(0, 15, 0, 68), UDim2.new(1, -30, 0, 16))

-- Auto Roll
local rollCard = createCard(toolsPage, "Auto-Roll Trait", 220)
createLabel(rollCard, "Tower UUID:", UDim2.new(0, 15, 0, 30), UDim2.new(1, -30, 0, 16))
local uuidBox = createInputWithSelector(rollCard, Settings.RollUUID, UDim2.new(0, 15, 0, 48), 330, "UUID", function() return getTowerUuidOptions() end, "UUID", function(val)
    local uuidOnly = val:match("|%s*([%w%-]+)$") or val
    uuidBox.Text = uuidOnly
    Settings.RollUUID = uuidOnly
    saveSettings()
end)
createLabel(rollCard, "Target trait:", UDim2.new(0, 15, 0, 82), UDim2.new(1, -30, 0, 16))
local targetBox = createInputWithSelector(rollCard, Settings.RollTarget, UDim2.new(0, 15, 0, 100), 200, "Mythic / Divine", function() return {"Haste3","Efficiency","Power","Divine","Mythic","Legendary"} end, "Trait", function(val) Settings.RollTarget = val; saveSettings() end)
local roll1Btn = createBtn(rollCard, "Roll x1", UDim2.new(0, 15, 0, 140), UDim2.new(0, 80, 0, 28))
local rollLoopBtn = createBtn(rollCard, "LOOP: OFF", UDim2.new(0, 105, 0, 140), UDim2.new(0, 110, 0, 28))
rollLoopBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
local rollLog = createLabel(rollCard, "", UDim2.new(0, 15, 0, 175), UDim2.new(1, -30, 0, 40), Color3.fromRGB(200, 200, 200), 10)

-- Shop & Codes
local shopCard = createCard(toolsPage, "Shop & Крэйты", 135)
local crateBox = createInputWithSelector(shopCard, Settings.CrateType, UDim2.new(0, 15, 0, 35), 160, "Crate", function() return {"GoldCrate", "CasinoCrate", "SilverCrate", "BronzeCrate", "EventCrate"} end, "Крэйт", function(val) Settings.CrateType = val; saveSettings() end)
local summon10Btn = createBtn(shopCard, "Summon x10", UDim2.new(0, 185, 0, 35), UDim2.new(0, 100, 0, 28))
local summonAllBtn = createBtn(shopCard, "Summon 50", UDim2.new(0, 295, 0, 35), UDim2.new(0, 100, 0, 28))
local redeemAllBtn = createBtn(shopCard, "Активировать коды", UDim2.new(0, 15, 0, 75), UDim2.new(0, 180, 0, 28))
redeemAllBtn.BackgroundColor3 = Color3.fromRGB(40, 150, 60)
local toolsStatus = createLabel(shopCard, "", UDim2.new(0, 15, 0, 108), UDim2.new(1, -30, 0, 20))

-- ============ WEBHOOK TAB ============
local webhookPage = Tabs["Webhook"]
local whCard = createCard(webhookPage, "Discord Webhook настройки", 135)
local whBox = Instance.new("TextBox")
whBox.Size = UDim2.new(1, -30, 0, 28)
whBox.Position = UDim2.new(0, 15, 0, 35)
whBox.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
whBox.Text = Settings.WebhookURL
whBox.PlaceholderText = "https://discord.com/api/webhooks/..."
whBox.TextColor3 = Color3.fromRGB(255, 255, 255)
whBox.Font = Enum.Font.GothamMedium
whBox.TextSize = 12
whBox.Parent = whCard
Instance.new("UICorner", whBox).CornerRadius = UDim.new(0, 6)
whBox.FocusLost:Connect(function() Settings.WebhookURL = whBox.Text; saveSettings() end)

local whState = Settings.WebhookEnabled
local whBtn = createBtn(whCard, whState and "ВКЛ" or "ВЫКЛ", UDim2.new(0, 15, 0, 75), UDim2.new(0, 100, 0, 28))
whBtn.BackgroundColor3 = whState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
whBtn.MouseButton1Click:Connect(function()
    whState = not whState
    Settings.WebhookEnabled = whState
    whBtn.Text = whState and "ВКЛ" or "ВЫКЛ"
    whBtn.BackgroundColor3 = whState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    saveSettings()
end)
local testWhBtn = createBtn(whCard, "Тест вебхука", UDim2.new(0, 125, 0, 75), UDim2.new(0, 120, 0, 28))
testWhBtn.MouseButton1Click:Connect(function()
    sendWebhook("Тест", "Скрипт успешно подключен!", 65280)
    showToast("Webhook", "Тестовое сообщение отправлено!", Color3.fromRGB(100, 255, 100))
end)

local logCard = createCard(webhookPage, "События для отправки", 150)
local logMatchState = Settings.LogMatch
local logMatchBtn = createBtn(logCard, (logMatchState and "✓ " or "✗ ") .. "Результат матча (Win/Lose)", UDim2.new(0, 15, 0, 35), UDim2.new(0, 220, 0, 28))
logMatchBtn.BackgroundColor3 = logMatchState and Color3.fromRGB(40, 100, 60) or Color3.fromRGB(100, 50, 50)
logMatchBtn.MouseButton1Click:Connect(function()
    logMatchState = not logMatchState
    Settings.LogMatch = logMatchState
    logMatchBtn.Text = (logMatchState and "✓ " or "✗ ") .. "Результат матча (Win/Lose)"
    logMatchBtn.BackgroundColor3 = logMatchState and Color3.fromRGB(40, 100, 60) or Color3.fromRGB(100, 50, 50)
    saveSettings()
end)

local logPinataState = Settings.LogPiñata
local logPinataBtn = createBtn(logCard, (logPinataState and "✓ " or "✗ ") .. "События Пеньяты (Реджойн)", UDim2.new(0, 15, 0, 70), UDim2.new(0, 220, 0, 28))
logPinataBtn.BackgroundColor3 = logPinataState and Color3.fromRGB(40, 100, 60) or Color3.fromRGB(100, 50, 50)
logPinataBtn.MouseButton1Click:Connect(function()
    logPinataState = not logPinataState
    Settings.LogPiñata = logPinataState
    logPinataBtn.Text = (logPinataState and "✓ " or "✗ ") .. "События Пеньяты (Реджойн)"
    logPinataBtn.BackgroundColor3 = logPinataState and Color3.fromRGB(40, 100, 60) or Color3.fromRGB(100, 50, 50)
    saveSettings()
end)

-- ============ SETTINGS TAB ============
local settingsPage = Tabs["Settings"]
local antiAfkCard = createCard(settingsPage, "Anti-AFK", 70)
local antiAfkState = Settings.AntiAFK
local antiAfkBtn = createBtn(antiAfkCard, antiAfkState and "ВКЛ" or "ВЫКЛ", UDim2.new(0, 15, 0, 35), UDim2.new(0, 100, 0, 28))
antiAfkBtn.BackgroundColor3 = antiAfkState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
antiAfkBtn.MouseButton1Click:Connect(function()
    antiAfkState = not antiAfkState
    Settings.AntiAFK = antiAfkState
    antiAfkBtn.Text = antiAfkState and "ВКЛ" or "ВЫКЛ"
    antiAfkBtn.BackgroundColor3 = antiAfkState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    saveSettings()
end)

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
    if fireproximityprompt then pcall(fireproximityprompt, prompt) end
end

local function isInLobby()
    return (Workspace:FindFirstChild("DisasterEntry") or Workspace:FindFirstChild("PinataTeleporters") or Workspace:FindFirstChild("CullingEntry")) ~= nil
end

-- ============ SMART SERVER HOP ============
local function getMaxServer()
    local placeId = game.PlaceId
    local currentJobId = game.JobId
    local url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Desc&limit=100", placeId)
    local success, response = pcall(function() return HttpService:JSONDecode(game:HttpGet(url)) end)
    if success and response and response.data then
        local bestServer = nil
        local maxPlayers = 0
        for _, server in ipairs(response.data) do
            if server.playing < server.maxPlayers and server.id ~= currentJobId then
                if server.playing > maxPlayers then
                    maxPlayers = server.playing
                    bestServer = server.id
                end
            end
        end
        if bestServer then return bestServer, maxPlayers end
    end
    return nil, 0
end

local function doPinataRejoin()
    local mode = Settings.PinataRejoinMode or "Teleport (новый сервер)"
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local ptGui = pg and pg:FindFirstChild("PinataTeleport")
    
    if ptGui and ptGui.Enabled then
        local leaveBtn = ptGui:FindFirstChild("Leave", true)
        if leaveBtn then pcall(function() firesignal(leaveBtn.MouseButton1Click) end) else
            if R.Leave then pcall(function() R.Leave:FireServer() end) end
        end
        task.wait(2.5)
    end
    
    if mode == "Teleport (новый сервер)" then
        pinataStatus.Text = "Ищу максимально заполненный сервер..."
        local targetJobId, targetPlayers = getMaxServer()
        if targetJobId then
            if Settings.LogPiñata then sendWebhook("📡 Смена сервера", ("Переход на сервер с %d игроками"):format(targetPlayers), 16776960) end
            showToast("Смена сервера", ("Найден сервер с %d игроками!"):format(targetPlayers), Color3.fromRGB(100, 255, 100))
            if R.Leave then pcall(function() R.Leave:FireServer() end) end
            task.wait(3)
            pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, targetJobId, LocalPlayer) end)
        else
            if R.Leave then pcall(function() R.Leave:FireServer() end) end
            task.wait(3)
            pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
        end
    end
end

-- ============ ANTI-AFK ============
task.spawn(function()
    while task.wait(60) do
        if Settings.AntiAFK then
            pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new())
            end)
        end
    end
end)

-- ============ MATCH END LOGIC ============
local MatchEnded = false
local lastGameMode = "Unknown"

local function forceClick(btn)
    if not btn then return end
    if getconnections then
        local conns = getconnections(btn.MouseButton1Click)
        for _, c in ipairs(conns) do pcall(c.Fire) end
        local connsAct = getconnections(btn.Activated)
        for _, c in ipairs(connsAct) do pcall(c.Fire) end
    end
    pcall(function() btn:Click() end)
end

local function handleMatchEnd()
    if MatchEnded then return end
    MatchEnded = true
    
    local gameGui = LocalPlayer.PlayerGui:FindFirstChild("GameGui")
    local endScreen = gameGui and gameGui:FindFirstChild("EndScreen")
    if not endScreen then MatchEnded = false; return end

    local isWin = false
    local waves = "0"
    local rewards = ""
    
    local title = endScreen:FindFirstChild("Title", true)
    if title and title:IsA("TextLabel") then
        if string.find(string.lower(title.Text), "victory") then isWin = true end
    end
    
    local subtitle = endScreen:FindFirstChild("Subtitle", true)
    if subtitle and subtitle:IsA("TextLabel") then
        local w = subtitle.Text:match("(%d+)")
        if w then waves = w end
    end

    for _, txt in ipairs(endScreen:GetDescendants()) do
        if txt:IsA("TextLabel") and not txt:IsDescendantOf(title) and not txt:IsDescendantOf(subtitle) then
            local clean = txt.Text:match("^%d+$")
            if clean then rewards = rewards .. " " .. clean end
        end
    end

    if Settings.LogMatch then
        local color = isWin and 65280 or 16711680
        local status = isWin and "ПОБЕДА" or "ПОРАЖЕНИЕ"
        sendWebhook("🏆 Матч окончен: " .. status, "**Режим:** " .. lastGameMode .. "\n**Волн пройдено:** " .. waves .. "\n**Награды:**" .. (rewards ~= "" and rewards or " Нет данных"), color)
        showToast("Матч завершен", status .. " в режиме " .. lastGameMode, isWin and Color3.fromRGB(100, 255, 100) or Color3.fromRGB(255, 100, 100))
    end

    if Settings.AutoStartState then
        autoStartState = false
        autoStartBtn.Text = "ВЫКЛ"
        autoStartBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
    end

    task.spawn(function()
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
            if exitBtn then forceClick(exitBtn) else if R.Leave then pcall(function() R.Leave:FireServer() end) end end
            task.wait(5)
            if Settings.AutoPlayState then
                local map = Settings.AutoPlayMap or "Disaster"
                local entryName = "DisasterEntry"
                if map == "Culling" then entryName = "CullingEntry" elseif map == "Endless" then entryName = "EndlessGauntlet" end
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
            if endScreen and endScreen.Visible then handleMatchEnd() end
        end
    end
end)

-- ============ SMART AUTO-PINIATA ============
local pinataRejoinCooldown = 0
local pinataRushStartTime = nil
local portalSearchStartTime = nil

local function getPinataTimerGui()
    local info = Workspace:FindFirstChild("PinataInfo")
    if not info then return nil end
    local rushInfo = info:FindFirstChild("PinataRushInfo")
    local timer = rushInfo and rushInfo:FindFirstChild("Timer")
    local bbGui = timer and timer:FindFirstChild("BillboardGui")
    local title = bbGui and bbGui:FindFirstChild("Title")
    return (title and title:IsA("TextLabel")) and title or nil
end

local function isPinataActive()
    local timerLabel = getPinataTimerGui()
    if not timerLabel then return false end 
    if string.find(timerLabel.Text, "Open") then return true end
    return false
end

task.spawn(function()
    while task.wait(1.5) do
        if not pinataAutoState then
            pinataStatus.Text = "Авто-пеньята выключена"
            pinataRushStartTime = nil; portalSearchStartTime = nil
            continue
        end
        if not isInLobby() then
            pinataStatus.Text = "В матче..."
            pinataRushStartTime = nil; portalSearchStartTime = nil
            continue
        end

        local now = tick()
        local minP = tonumber(Settings.PinataMinPlayers) or 15
        local pcount = #Players:GetPlayers()
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        local ptGui = pg and pg:FindFirstChild("PinataTeleport")
        local inPortal = ptGui and ptGui.Enabled

        if not isPinataActive() then
            local timerLabel = getPinataTimerGui()
            pinataStatus.Text = timerLabel and timerLabel.Text or "Жду информацию о пеньяте..."
            pinataRushStartTime = nil; portalSearchStartTime = nil
            continue
        end

        if not pinataRushStartTime then pinataRushStartTime = tick() end
        local timeSinceEventStart = tick() - pinataRushStartTime

        if not inPortal and autoRejoinState and Settings.PinataRejoinMode ~= "Wait (ничего не делать)" and pcount < minP and now > pinataRejoinCooldown then
            pinataRejoinCooldown = now + 30
            doPinataRejoin()
            task.wait(20)
            continue
        end

        if inPortal then
            local progressBar = ptGui:FindFirstChild("ProgressBar", true)
            local timerLbl = progressBar and progressBar:FindFirstChild("Title")
            pinataStatus.Text = "Ожидание: " .. (timerLbl and timerLbl.Text or "...")
            pinataRushStartTime = nil; portalSearchStartTime = nil
            continue
        end

        local bestPortal, bestCount = getBestPortal()
        if not bestPortal or bestCount == 0 then
            portalSearchStartTime = nil
            if timeSinceEventStart < 30 then
                pinataStatus.Text = ("Порталы пусты. Ждем: %d сек"):format(math.ceil(30 - timeSinceEventStart))
            elseif timeSinceEventStart >= 45 and autoRejoinState then
                doPinataRejoin()
                task.wait(20)
            else
                pinataStatus.Text = ("Нет игроков. Реджойн через %d сек"):format(math.ceil(45 - timeSinceEventStart))
            end
            continue
        end

        if bestCount > 0 then
            if bestCount < 5 and timeSinceEventStart < 25 then
                if not portalSearchStartTime then portalSearchStartTime = tick() end
                if tick() - portalSearchStartTime < 10 then
                    pinataStatus.Text = ("Ждем заполнения: %d/10 сек (Людей: %d)"):format(tick() - portalSearchStartTime, bestCount)
                    continue
                end
            end
            local targetPart = bestPortal:FindFirstChildWhichIsA("BasePart")
            local prompt = bestPortal:FindFirstChildWhichIsA("ProximityPrompt", true)
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if targetPart and hrp then
                pinataStatus.Text = ("Вход в портал (%d игр.)"):format(bestCount)
                if (hrp.Position - targetPart.Position).Magnitude > 15 then teleportTo(targetPart.Position); task.wait(1.5) end
                triggerPrompt(prompt)
                task.wait(6)
                pinataRushStartTime = nil; portalSearchStartTime = nil
            end
        end
    end
end)

-- ============ AUTO CLAIM LOOP ============
local function claimAll()
    if not CachedData then refreshData() end
    if not CachedData then return 0 end
    local fired = 0
    if R.ClaimGift then
        local pg = CachedData.PlaytimeGifts
        if pg and type(pg.ClaimedGifts) == "table" then
            for i, claimed in ipairs(pg.ClaimedGifts) do
                if not claimed then pcall(function() R.ClaimGift:InvokeServer(i) end); fired = fired + 1; task.wait(0.05) end
            end
        end
        for i = 1, 20 do pcall(function() R.ClaimGift:InvokeServer(i) end); task.wait(0.03) end
    end
    if R.ClaimDaily then pcall(function() R.ClaimDaily:FireServer() end); fired = fired + 1 end
    if R.ClaimBattlepass and type(CachedData.Battlepass) == "table" then
        for season, sdata in pairs(CachedData.Battlepass) do
            if type(sdata) == "table" and type(sdata.Normal) == "table" then
                for lvl, claimed in ipairs(sdata.Normal) do
                    if not claimed then pcall(function() R.ClaimBattlepass:FireServer(season, "Normal", lvl) end); fired = fired + 1; task.wait(0.03) end
                end
            end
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
                        pcall(function() R.ClaimQuest:FireServer(cat, qn) end); fired = fired + 1; task.wait(0.03)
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
    task.spawn(function()
        refreshData()
        local n = claimAll()
        claimStatus.Text = ("Отправлено %d"):format(n)
        claimBtn.Text = "Забрать всё"
        claimBtn.BackgroundColor3 = Color3.fromRGB(55, 55, 75)
        showToast("Награды", ("Собрано %d наград"):format(n), Color3.fromRGB(100, 255, 100))
    end)
end)

task.spawn(function()
    while task.wait(300) do
        if Settings.AutoClaim and isInLobby() then
            task.spawn(function()
                refreshData()
                local n = claimAll()
                if n > 0 then showToast("Auto-Claim", ("Собрано %d наград"):format(n), Color3.fromRGB(100, 255, 100)) end
            end)
        end
    end
end)

-- ============ TOOLS LOGIC ============
refreshEquipBtn.MouseButton1Click:Connect(function()
    equipStatus.Text = "Обновляю..."
    task.spawn(function()
        if refreshData() then equipStatus.Text = "Готово" else equipStatus.Text = "Нет данных" end
    end)
end)

autoEquipBtn.MouseButton1Click:Connect(function()
    autoEquipBtn.Text = "Работаю..."
    task.spawn(function()
        if not refreshData() then autoEquipBtn.Text = "Надеть лучшее"; return end
        local towers = CachedData.Towers
        if not towers then autoEquipBtn.Text = "Надеть лучшее"; return end
        local list = {}
        for uuid, t in pairs(towers) do
            if t.UUID and t.Name ~= "BasicSorcerer" then table.insert(list, {UUID=uuid, Name=t.Name, Equipped=t.Equipped, Rank=towerRank(t.Name)}) end
        end
        table.sort(list, function(a,b) return a.Rank < b.Rank end)
        equipStatus.Text = "Снимаю..."
        for _, t in ipairs(list) do
            if t.Equipped and R.UnequipTower then pcall(function() R.UnequipTower:FireServer(t.UUID) end); task.wait(0.15) end
        end
        equipStatus.Text = "Надеваю..."
        for i = 1, math.min(5, #list) do
            if R.EquipTower then pcall(function() R.EquipTower:FireServer(list[i].UUID) end); task.wait(0.2) end
        end
        equipStatus.Text = ("Надето: %d"):format(math.min(5, #list))
        autoEquipBtn.Text = "Надеть лучшее"
    end)
end)

local rollActive = false
local function doRoll()
    if not R.RollTrait or Settings.RollUUID == "" then return false end
    return pcall(function() R.RollTrait:InvokeServer(Settings.RollUUID) end)
end
roll1Btn.MouseButton1Click:Connect(function() doRoll() end)
rollLoopBtn.MouseButton1Click:Connect(function()
    if rollActive then
        rollActive = false
        rollLoopBtn.Text = "LOOP: OFF"
        rollLoopBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
    else
        rollActive = true
        rollLoopBtn.Text = "LOOP: ON"
        rollLoopBtn.BackgroundColor3 = Color3.fromRGB(40, 150, 60)
        task.spawn(function()
            while rollActive do doRoll(); task.wait(Settings.RollDelay) end
        end)
    end
end)
if R.UpdateTrait then
    R.UpdateTrait.OnClientEvent:Connect(function(...)
        local text = ""
        for _, a in ipairs({...}) do text = text .. " " .. tostring(a) end
        rollLog.Text = text:sub(1, 50)
        if rollActive and Settings.RollTarget ~= "" and string.find(string.lower(text), string.lower(Settings.RollTarget)) then
            rollActive = false
            rollLoopBtn.Text = "LOOP: OFF"
            rollLoopBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
            showToast("Ролл", "Выпал трейт: " .. Settings.RollTarget, Color3.fromRGB(255, 215, 0))
        end
    end)
end

summon10Btn.MouseButton1Click:Connect(function()
    if R.Summon then pcall(function() R.Summon:InvokeServer(Settings.CrateType, 10) end) end
    toolsStatus.Text = "Summon x10"
end)
summonAllBtn.MouseButton1Click:Connect(function()
    if R.Summon then pcall(function() R.Summon:InvokeServer(Settings.CrateType, 50) end) end
    toolsStatus.Text = "Summon x50"
end)
redeemAllBtn.MouseButton1Click:Connect(function()
    toolsStatus.Text = "Активирую коды..."
    task.spawn(function()
        if not CachedData then refreshData() end
        if not CachedData or not CachedData.Codes then return end
        local count = 0
        for code, redeemed in pairs(CachedData.Codes) do
            if redeemed == false then
                pcall(function() R.RedeemCode:InvokeServer(code) end)
                count = count + 1
                task.wait(0.4)
            end
        end
        toolsStatus.Text = ("Активировано: %d"):format(count)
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
                        Settings.PosX = frame.Position.X.Scale; Settings.PosXOffset = frame.Position.X.Offset
                        Settings.PosY = frame.Position.Y.Scale; Settings.PosYOffset = frame.Position.Y.Offset
                        saveSettings()
                    end
                end
            end)
        end
    end)
    dragFrame.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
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
