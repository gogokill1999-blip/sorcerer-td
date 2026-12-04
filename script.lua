-- ============================================================
-- Sorcerer TD | Premium Hub v6.4 (Text Case Fix)
-- ============================================================
-- [FIX] Исправлено распознавание текста "Open" (регистр букв)
-- [FIX] Эмуляция удержания кнопки (InputHoldBegin/End)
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
    Summon = getRemote("Remotes", "Crates", "Summon"),
    OpenCrate = getRemote("Remotes", "Crates", "OpenCrate"),
    PiniataSummon = getRemote("Remotes", "Anniversary", "PiniataSummon"),
    ClaimGift = getRemote("Remotes", "ClaimGift"),
    ClaimDaily = findRemote("ClaimDaily", "RemoteEvent"),
    BuyShopItem = getRemote("Remotes", "Anniversary", "BuyShopItem"),
    ClaimQuest = getRemote("Remotes", "Quests", "ClaimQuest"),
    ClaimTutorial = getRemote("Remotes", "Questline", "ClaimTutorial"),
    ClaimBattlepass = getRemote("Remotes", "Battlepass", "ClaimBattlepass"),
    EquipTower = getRemote("Remotes", "Towers", "EquipTower"),
    UnequipTower = getRemote("Remotes", "Towers", "UnequipTower"),
    RollTrait = getRemote("Remotes", "Traits", "RollTrait"),
    BuyTraitItem = getRemote("Remotes", "Traits", "BuyItem"),
    UpdateTrait = getRemote("Remotes", "Traits", "UpdateTrait"),
    RedeemCode = findRemote("RedeemCode", "RemoteFunction"),
    GetAllData = findRemote("GetAllData", "RemoteFunction"),
    Leave = getRemote("Remotes", "Leave"),
}

-- ============ DATA CACHE ============
local CachedData = nil
local function refreshData()
    if not R.GetAllData then return false end
    local ok, data = pcall(function() return R.GetAllData:InvokeServer() end)
    if ok and type(data) == "table" then CachedData = data return true end
    return false
end
task.spawn(refreshData)

-- ============ SETTINGS ============
local SETTINGS_FILE = "SorcererTD_Settings.json"
local DefaultSettings = {
    PinataState = false, AutoRestartState = false,
    PinataAutoRejoin = false, PinataMinPlayers = 15, PinataRejoinMode = "Teleport (новый сервер)",
    CrateType = "GoldCrate", ShopItem = "CursedScroll",
    AnnShopItem = "AnniversaryCrystals", AnnShopQty = 1,
    RollUUID = "", RollTarget = "", RollDelay = 0.5,
    Scale = 1, PosX = 0.5, PosXOffset = -240, PosY = 0.5, PosYOffset = -160,
    AutoLeaveState = false, AutoPlayState = false, AutoPlayMap = "Disaster",
    AntiAFK = true, AutoClaim = false, WebhookEnabled = false, WebhookURL = "",
}
local Settings = {}
for k, v in pairs(DefaultSettings) do Settings[k] = v end
pcall(function()
    if isfile(SETTINGS_FILE) then
        local data = HttpService:JSONDecode(readfile(SETTINGS_FILE))
        for k, v in pairs(data) do Settings[k] = v end
    end
end)
local function saveSettings() pcall(function() writefile(SETTINGS_FILE, HttpService:JSONEncode(Settings)) end) end

-- ============ TOAST & WEBHOOK ============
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
    pcall(function()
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
    end)
end

local function sendWebhook(title, desc, color)
    if not Settings.WebhookEnabled or Settings.WebhookURL == "" then return end
    task.spawn(function()
        pcall(function()
            HttpService:PostAsync(Settings.WebhookURL, HttpService:JSONEncode({
                embeds = {{ title = title, description = desc, color = color or 3447003, footer = { text = "Sorcerer TD Hub | " .. os.date("%H:%M:%S") } }}
            }), Enum.HttpContentType.ApplicationJson)
        end)
    end)
end

-- ============ UI BASE ============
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
Title.Text = "Sorcerer Hub | v6.4"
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
    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -30, 1, -50)
    scroll.Position = UDim2.new(0, 15, 0, 45)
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
    for i, opt in ipairs(options) do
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
addTabButton("Shop")
addTabButton("Roll")
addTabButton("Codes")
addTabButton("Equip")
addTabButton("Webhook")
addTabButton("Settings")

-- ============ FARM TAB ============
local farmPage = Tabs["Farm"]
local pinataCard = createCard(farmPage, "Авто-Пеньята (Smart + Hold E)", 195)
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

-- ============ SHOP TAB ============
local shopPage = Tabs["Shop"]
local traitShopCard = createCard(shopPage, "Trait Shop", 95)
local shopItemBox = createInputWithSelector(traitShopCard, Settings.ShopItem, UDim2.new(0, 15, 0, 35), 200, "ItemName", function() return {"CursedScroll", "CursedCrystal", "CasinoCrate"} end, "Items", function(val) Settings.ShopItem = val; saveSettings() end)
local buyTraitBtn = createBtn(traitShopCard, "Buy", UDim2.new(0, 225, 0, 35), UDim2.new(0, 70, 0, 28))
local shopStatus = createLabel(traitShopCard, "", UDim2.new(0, 15, 0, 68), UDim2.new(1, -30, 0, 20))

-- ============ ROLL TAB ============
local rollPage = Tabs["Roll"]
local rollCard = createCard(rollPage, "Auto-Roll Trait", 240)
local uuidBox = createInputWithSelector(rollCard, Settings.RollUUID, UDim2.new(0, 15, 0, 48), 330, "UUID", function() 
    local list = {} 
    if CachedData and CachedData.Towers then for uuid, t in pairs(CachedData.Towers) do if t.Name ~= "BasicSorcerer" then table.insert(list, t.Name.." | "..uuid) end end end 
    return list 
end, "UUID", function(val)
    local uuidOnly = val:match("|%s*([%w%-]+)$") or val
    uuidBox.Text = uuidOnly
    Settings.RollUUID = uuidOnly
    saveSettings()
end)
local targetBox = createInputWithSelector(rollCard, Settings.RollTarget, UDim2.new(0, 15, 0, 100), 200, "Mythic", function() return {"Haste3","Efficiency","Power","Divine","Mythic"} end, "Trait", function(val) Settings.RollTarget = val; saveSettings() end)
local roll1Btn = createBtn(rollCard, "Roll x1", UDim2.new(0, 15, 0, 140), UDim2.new(0, 80, 0, 28))
local rollLoopBtn = createBtn(rollCard, "LOOP: OFF", UDim2.new(0, 105, 0, 140), UDim2.new(0, 110, 0, 28))
rollLoopBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)

-- ============ CODES TAB ============
local codesPage = Tabs["Codes"]
local codesCard = createCard(codesPage, "Коды", 150)
local codesCountLabel = createLabel(codesCard, "Нажми 'Активировать'", UDim2.new(0, 15, 0, 30), UDim2.new(1, -30, 0, 16))
local redeemAllBtn = createBtn(codesCard, "Активировать все", UDim2.new(0, 15, 0, 52), UDim2.new(0, 180, 0, 28))
redeemAllBtn.BackgroundColor3 = Color3.fromRGB(40, 150, 60)

-- ============ EQUIP TAB ============
local equipPage = Tabs["Equip"]
local equipCard = createCard(equipPage, "Auto-Equip", 120)
local autoEquipBtn = createBtn(equipCard, "Авто-надеть лучшее", UDim2.new(0, 15, 0, 35), UDim2.new(0, 180, 0, 28))
autoEquipBtn.BackgroundColor3 = Color3.fromRGB(40, 150, 60)
local equipStatus = createLabel(equipCard, "", UDim2.new(0, 15, 0, 68), UDim2.new(1, -30, 0, 16))

-- ============ WEBHOOK TAB ============
local webhookPage = Tabs["Webhook"]
local whCard = createCard(webhookPage, "Discord Webhook", 135)
local whBox = Instance.new("TextBox")
whBox.Size = UDim2.new(1, -30, 0, 28)
whBox.Position = UDim2.new(0, 15, 0, 35)
whBox.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
whBox.Text = Settings.WebhookURL
whBox.PlaceholderText = "https://discord.com/api/webhooks/..."
whBox.TextColor3 = Color3.fromRGB(255, 255, 255)
whBox.Parent = whCard
Instance.new("UICorner", whBox).CornerRadius = UDim.new(0, 6)
whBox.FocusLost:Connect(function() Settings.WebhookURL = whBox.Text; saveSettings() end)
local whBtn = createBtn(whCard, Settings.WebhookEnabled and "ВКЛ" or "ВЫКЛ", UDim2.new(0, 15, 0, 75), UDim2.new(0, 100, 0, 28))
whBtn.BackgroundColor3 = Settings.WebhookEnabled and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
whBtn.MouseButton1Click:Connect(function()
    Settings.WebhookEnabled = not Settings.WebhookEnabled
    whBtn.Text = Settings.WebhookEnabled and "ВКЛ" or "ВЫКЛ"
    whBtn.BackgroundColor3 = Settings.WebhookEnabled and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    saveSettings()
end)

-- ============ SETTINGS TAB ============
local settingsPage = Tabs["Settings"]
local antiAfkCard = createCard(settingsPage, "Anti-AFK", 70)
local antiAfkBtn = createBtn(antiAfkCard, Settings.AntiAFK and "ВКЛ" or "ВЫКЛ", UDim2.new(0, 15, 0, 35), UDim2.new(0, 100, 0, 28))
antiAfkBtn.BackgroundColor3 = Settings.AntiAFK and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
antiAfkBtn.MouseButton1Click:Connect(function()
    Settings.AntiAFK = not Settings.AntiAFK
    antiAfkBtn.Text = Settings.AntiAFK and "ВКЛ" or "ВЫКЛ"
    antiAfkBtn.BackgroundColor3 = Settings.AntiAFK and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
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
                    if cur < max and cur > highest then highest, best = cur, portal end
                end
            end
        end
    end
    return best, highest
end

local function isInLobby()
    return (Workspace:FindFirstChild("DisasterEntry") or Workspace:FindFirstChild("PinataTeleporters") or Workspace:FindFirstChild("CullingEntry")) ~= nil
end

-- ============ ФУНКЦИЯ ВХОДА (HOLD E) ============
local function enterPortal(portal)
    local targetPart = portal:FindFirstChildWhichIsA("BasePart")
    local prompt = portal:FindFirstChildWhichIsA("ProximityPrompt", true)
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    
    if not (targetPart and prompt and hrp) then return false end

    teleportTo(targetPart.Position)
    task.wait(0.4)

    for i = 1, 3 do
        pcall(function()
            prompt:InputHoldBegin()
            task.wait(prompt.HoldDuration or 1.5)
            prompt:InputHoldEnd()
        end)

        if fireproximityprompt then
            pcall(fireproximityprompt, prompt)
        end

        task.wait(0.3)
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        local ptGui = pg and pg:FindFirstChild("PinataTeleport")
        if ptGui and ptGui.Enabled then
            return true
        end
        task.wait(0.5)
    end
    return false
end

-- ============ ANTI-AFK ============
task.spawn(function()
    while task.wait(60) do
        if Settings.AntiAFK then
            pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end)
        end
    end
end)

-- ============ MATCH END ============
local MatchEnded = false
local function forceClick(btn)
    if not btn then return end
    if getconnections then
        local conns = getconnections(btn.MouseButton1Click)
        for _, c in ipairs(conns) do pcall(c.Fire) end
    end
    pcall(function() btn:Click() end)
end

local function handleMatchEnd()
    if MatchEnded then return end
    MatchEnded = true
    task.spawn(function()
        local gameGui = LocalPlayer.PlayerGui:FindFirstChild("GameGui")
        local endScreen = gameGui and gameGui:FindFirstChild("EndScreen")
        if not endScreen then MatchEnded = false; return end
        task.wait(3)
        if Settings.AutoPlayState and not Settings.AutoLeaveState then
            local replayBtn = endScreen:FindFirstChild("Replay")
            if replayBtn then forceClick(replayBtn); task.wait(5); MatchEnded = false; return end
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
                if entry then local part = entry:FindFirstChildWhichIsA("BasePart"); if part then teleportTo(part.Position) end end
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

-- ============ SMART PINIATA ============
local pinataRejoinCooldown = 0
local pinataLastState = ""
local pinataRushStartTime = nil
local portalSearchStartTime = nil

-- ИСПРАВЛЕННЫЙ ПОИСК ГУИ (С проверкой на оба пути)
local function getPinataTimerGui()
    local info = Workspace:FindFirstChild("PinataInfo")
    if not info then return nil end
    local rushInfo = info:FindFirstChild("PinataRushInfo")
    if not rushInfo then return nil end
    
    -- Основной путь
    local timer = rushInfo:FindFirstChild("Timer")
    if timer then
        local bbGui = timer:FindFirstChild("BillboardGui")
        if bbGui and bbGui:FindFirstChild("Title") then
            return bbGui.Title
        end
    end
    
    -- Запасной путь (если игра переименует)
    local bb = rushInfo:FindFirstChild("Billboard")
    if bb then
        local bbGui = bb:FindFirstChild("BillboardGui")
        if bbGui and bbGui:FindFirstChild("Title") then
            return bbGui.Title
        end
    end
    return nil
end

-- ИСПРАВЛЕННАЯ ПРОВЕРКА (Приводим к нижнему регистру)
local function isPinataActive()
    local timerLabel = getPinataTimerGui()
    if not timerLabel then return false end 
    
    local text = string.lower(timerLabel.Text) -- Всё в нижний регистр
    
    if string.find(text, "next") or string.find(text, "in:") then return false end
    if string.find(text, "open") then return true end
    return false
end

local function doPinataRejoin()
    local mode = Settings.PinataRejoinMode or "Teleport (новый сервер)"
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local ptGui = pg and pg:FindFirstChild("PinataTeleport")
    if ptGui and ptGui.Enabled then
        local leaveBtn = ptGui:FindFirstChild("Leave", true)
        if leaveBtn then pcall(function() firesignal(leaveBtn.MouseButton1Click) end) else if R.Leave then pcall(function() R.Leave:FireServer() end) end end
        task.wait(2.5)
    end
    task.wait(1.5)
    local best, bestCount = getBestPortal()
    if best and bestCount > 0 then
        if enterPortal(best) then return true end
    end
    if mode == "Teleport (новый сервер)" then
        if R.Leave then pcall(function() R.Leave:FireServer() end) end
        task.wait(3)
        pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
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
    if pcLbl then local curStr = pcLbl.Text:match("(%d+)%s*/"); if curStr then currentCount = tonumber(curStr) end end
    if currentCount >= 3 then return false end
    
    local best, bestCount = getBestPortal()
    if best and bestCount > currentCount and bestCount > 0 then
        local leaveBtn = ptGui:FindFirstChild("Leave", true)
        if leaveBtn then pcall(function() firesignal(leaveBtn.MouseButton1Click) end) else if R.Leave then pcall(function() R.Leave:FireServer() end) end end
        task.wait(1)
        if enterPortal(best) then return true end
    end
    return false
end

task.spawn(function()
    while task.wait(1) do
        if not pinataAutoState then
            if pinataLastState ~= "off" then pinataStatus.Text = "Авто-пеньята выключена"; pinataLastState = "off" end
            pinataRushStartTime = nil; portalSearchStartTime = nil
            continue
        end
        if not isInLobby() then
            if pinataLastState ~= "in_match" then pinataStatus.Text = "В матче (ожидание лобби)"; pinataLastState = "in_match" end
            pinataRushStartTime = nil; portalSearchStartTime = nil
            continue
        end
        if not isPinataActive() then
            local timerLabel = getPinataTimerGui()
            pinataStatus.Text = timerLabel and timerLabel.Text or "Жду информацию о пеньяте..."
            pinataLastState = "wait_event"
            pinataRushStartTime = nil; portalSearchStartTime = nil
            continue
        end
        
        if not pinataRushStartTime then pinataRushStartTime = tick() end
        local timeSinceEventStart = tick() - pinataRushStartTime
        local now = tick()
        local minP = tonumber(Settings.PinataMinPlayers) or 15
        local pcount = #Players:GetPlayers()
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        local ptGui = pg and pg:FindFirstChild("PinataTeleport")
        local inPortal = ptGui and ptGui.Enabled

        if inPortal then
            if tryPortalHop() then task.wait(2); continue
            else
                local currentCount = 0
                local pcLbl = ptGui:FindFirstChild("PlayerCount", true)
                if pcLbl then local curStr = pcLbl.Text:match("(%d+)%s*/"); if curStr then currentCount = tonumber(curStr) end end
                if autoRejoinState and currentCount < 3 and now > pinataRejoinCooldown then
                    pinataRejoinCooldown = now + 30
                    doPinataRejoin()
                    task.wait(10)
                    continue
                else
                    local progressBar = ptGui:FindFirstChild("ProgressBar", true)
                    local timerLbl = progressBar and progressBar:FindFirstChild("Title")
                    pinataStatus.Text = "В портале, ожидание: " .. (timerLbl and timerLbl.Text or "...")
                    pinataLastState = "in_portal_wait"
                    pinataRushStartTime = nil; portalSearchStartTime = nil
                    continue
                end
            end
        end

        local tpFolder = Workspace:FindFirstChild("PinataTeleporters")
        if not tpFolder or #tpFolder:GetChildren() == 0 then
            if pinataLastState ~= "wait_portals" then pinataStatus.Text = "Событие активно, жду порталы..."; pinataLastState = "wait_portals" end
            continue
        end

        local bestPortal, bestCount = getBestPortal()
        if not bestPortal or bestCount == 0 then
            portalSearchStartTime = nil
            if timeSinceEventStart < 30 then
                pinataStatus.Text = ("Порталы пусты. Ждем (%d сек)"):format(math.ceil(30 - timeSinceEventStart))
                task.wait(1); continue
            elseif timeSinceEventStart >= 45 then
                if autoRejoinState and Settings.PinataRejoinMode ~= "Wait (ничего не делать)" then
                    pinataRejoinCooldown = tick() + 30
                    doPinataRejoin()
                    task.wait(10); continue
                else
                    pinataStatus.Text = "Порталы пусты, авто-реджойн выкл."; task.wait(1); continue
                end
            else
                pinataStatus.Text = ("Нет игроков. Реджойн через %d сек"):format(math.ceil(45 - timeSinceEventStart))
                task.wait(1); continue
            end
        end

        if bestCount > 0 then
            if bestCount >= 5 or timeSinceEventStart >= 25 then portalSearchStartTime = nil
            else
                if not portalSearchStartTime then portalSearchStartTime = tick() end
                if tick() - portalSearchStartTime < 8 then
                    pinataStatus.Text = ("Ждем заполнения (%d/8) - %d игр."):format(tick() - portalSearchStartTime, bestCount)
                    task.wait(1); continue
                end
            end
            
            pinataStatus.Text = ("Попытка входа (%d игр.)..."):format(bestCount)
            pinataLastState = "entering"
            if enterPortal(bestPortal) then
                pinataStatus.Text = "Успешно зашли в портал!"
                showToast("Пеньята", "Успешный вход!", Color3.fromRGB(100, 255, 100))
                task.wait(2)
            else
                pinataStatus.Text = "Не удалось зайти, пробуем еще..."
                task.wait(1)
            end
            pinataLastState = ""; pinataRushStartTime = nil; portalSearchStartTime = nil
        end
    end
end)

-- ============ ОСТАЛЬНЫЕ ФУНКЦИИ ============
local function claimAll()
    if not CachedData then refreshData() end
    if not CachedData then return 0 end
    local fired = 0
    if R.ClaimGift then for i = 1, 20 do pcall(function() R.ClaimGift:InvokeServer(i) end); task.wait(0.05) end end
    if R.ClaimDaily then pcall(function() R.ClaimDaily:FireServer() end) end
    if R.ClaimBattlepass and type(CachedData.Battlepass) == "table" then
        for season, sdata in pairs(CachedData.Battlepass) do
            if type(sdata) == "table" and type(sdata.Normal) == "table" then
                for lvl, claimed in ipairs(sdata.Normal) do
                    if not claimed then pcall(function() R.ClaimBattlepass:FireServer(season, "Normal", lvl) end); task.wait(0.05) end
                end
            end
        end
    end
    if R.ClaimQuest then
        for _, cat in ipairs({"Daily","Weekly","Anniversary","Hakari","Sukuna"}) do
            pcall(function() R.ClaimQuest:FireServer(cat, "AllQuests") end); task.wait(0.1)
        end
    end
end

claimBtn.MouseButton1Click:Connect(function()
    claimBtn.Text = "Работаю..."
    task.spawn(function()
        refreshData()
        claimAll()
        claimBtn.Text = "Забрать всё"
        showToast("Награды", "Собрано всё", Color3.fromRGB(100, 255, 100))
    end)
end)

task.spawn(function()
    while task.wait(300) do
        if Settings.AutoClaim and isInLobby() then task.spawn(function() refreshData(); claimAll() end) end
    end
end)

buyTraitBtn.MouseButton1Click:Connect(function() if R.BuyTraitItem then pcall(function() R.BuyTraitItem:FireServer(Settings.ShopItem) end) end; shopStatus.Text = "Куплено" end)

local rollActive = false
local function doRoll() if R.RollTrait and Settings.RollUUID ~= "" then pcall(function() R.RollTrait:InvokeServer(Settings.RollUUID) end) end end
roll1Btn.MouseButton1Click:Connect(function() doRoll() end)
rollLoopBtn.MouseButton1Click:Connect(function()
    rollActive = not rollActive
    rollLoopBtn.Text = rollActive and "LOOP: ON" or "LOOP: OFF"
    rollLoopBtn.BackgroundColor3 = rollActive and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    if rollActive then
        task.spawn(function() while rollActive do doRoll(); task.wait(Settings.RollDelay) end end)
    end
end)
if R.UpdateTrait then
    R.UpdateTrait.OnClientEvent:Connect(function(...)
        local text = "" for _, a in ipairs({...}) do text = text .. " " .. tostring(a) end
        if rollActive and Settings.RollTarget ~= "" and string.find(string.lower(text), string.lower(Settings.RollTarget)) then
            rollActive = false
            rollLoopBtn.Text = "LOOP: OFF"
            rollLoopBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
            showToast("Ролл", "Выпал: " .. Settings.RollTarget, Color3.fromRGB(255, 215, 0))
        end
    end)
end

redeemAllBtn.MouseButton1Click:Connect(function()
    task.spawn(function()
        if not CachedData then refreshData() end
        if not CachedData or not CachedData.Codes then return end
        for code, redeemed in pairs(CachedData.Codes) do
            if redeemed == false then pcall(function() R.RedeemCode:InvokeServer(code) end); task.wait(0.4) end
        end
        showToast("Коды", "Все коды активированы", Color3.fromRGB(100, 255, 100))
    end)
end)

autoEquipBtn.MouseButton1Click:Connect(function()
    task.spawn(function()
        if not refreshData() then return end
        local list = {}
        local TOWER_PRIORITY = {"Sukuna", "Gojo", "Megumi", "Toji", "Mahito", "Yuta", "RedScarfSorcererAwk"}
        for uuid, t in pairs(CachedData.Towers) do
            if t.Name ~= "BasicSorcerer" then
                local rank = 99
                for i, p in ipairs(TOWER_PRIORITY) do if string.find(t.Name, p) then rank = i break end end
                table.insert(list, {UUID=uuid, Equipped=t.Equipped, Rank=rank})
            end
        end
        table.sort(list, function(a,b) return a.Rank < b.Rank end)
        for _, t in ipairs(list) do if t.Equipped and R.UnequipTower then pcall(function() R.UnequipTower:FireServer(t.UUID) end); task.wait(0.1) end end
        for i = 1, math.min(5, #list) do if R.EquipTower then pcall(function() R.EquipTower:FireServer(list[i].UUID) end); task.wait(0.1) end end
        equipStatus.Text = "Надето"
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

CloseBtn.MouseButton1Click:Connect(function() ScreenGui:Destroy() end)-- ============================================================
-- Sorcerer TD | Premium Hub v6.3 (Hold E Simulation)
-- ============================================================
-- [FIX] Эмуляция удержания кнопки (InputHoldBegin/End) для обхода защиты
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
    Summon = getRemote("Remotes", "Crates", "Summon"),
    OpenCrate = getRemote("Remotes", "Crates", "OpenCrate"),
    PiniataSummon = getRemote("Remotes", "Anniversary", "PiniataSummon"),
    ClaimGift = getRemote("Remotes", "ClaimGift"),
    ClaimDaily = findRemote("ClaimDaily", "RemoteEvent"),
    BuyShopItem = getRemote("Remotes", "Anniversary", "BuyShopItem"),
    ClaimQuest = getRemote("Remotes", "Quests", "ClaimQuest"),
    ClaimTutorial = getRemote("Remotes", "Questline", "ClaimTutorial"),
    ClaimBattlepass = getRemote("Remotes", "Battlepass", "ClaimBattlepass"),
    EquipTower = getRemote("Remotes", "Towers", "EquipTower"),
    UnequipTower = getRemote("Remotes", "Towers", "UnequipTower"),
    RollTrait = getRemote("Remotes", "Traits", "RollTrait"),
    BuyTraitItem = getRemote("Remotes", "Traits", "BuyItem"),
    UpdateTrait = getRemote("Remotes", "Traits", "UpdateTrait"),
    RedeemCode = findRemote("RedeemCode", "RemoteFunction"),
    GetAllData = findRemote("GetAllData", "RemoteFunction"),
    Leave = getRemote("Remotes", "Leave"),
}

-- ============ DATA CACHE ============
local CachedData = nil
local function refreshData()
    if not R.GetAllData then return false end
    local ok, data = pcall(function() return R.GetAllData:InvokeServer() end)
    if ok and type(data) == "table" then CachedData = data return true end
    return false
end
task.spawn(refreshData)

-- ============ SETTINGS ============
local SETTINGS_FILE = "SorcererTD_Settings.json"
local DefaultSettings = {
    PinataState = false, AutoRestartState = false,
    PinataAutoRejoin = false, PinataMinPlayers = 15, PinataRejoinMode = "Teleport (новый сервер)",
    CrateType = "GoldCrate", ShopItem = "CursedScroll",
    AnnShopItem = "AnniversaryCrystals", AnnShopQty = 1,
    RollUUID = "", RollTarget = "", RollDelay = 0.5,
    Scale = 1, PosX = 0.5, PosXOffset = -240, PosY = 0.5, PosYOffset = -160,
    AutoLeaveState = false, AutoPlayState = false, AutoPlayMap = "Disaster",
    AntiAFK = true, AutoClaim = false, WebhookEnabled = false, WebhookURL = "",
}
local Settings = {}
for k, v in pairs(DefaultSettings) do Settings[k] = v end
pcall(function()
    if isfile(SETTINGS_FILE) then
        local data = HttpService:JSONDecode(readfile(SETTINGS_FILE))
        for k, v in pairs(data) do Settings[k] = v end
    end
end)
local function saveSettings() pcall(function() writefile(SETTINGS_FILE, HttpService:JSONEncode(Settings)) end) end

-- ============ TOAST & WEBHOOK ============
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
    pcall(function()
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
    end)
end

local function sendWebhook(title, desc, color)
    if not Settings.WebhookEnabled or Settings.WebhookURL == "" then return end
    task.spawn(function()
        pcall(function()
            HttpService:PostAsync(Settings.WebhookURL, HttpService:JSONEncode({
                embeds = {{ title = title, description = desc, color = color or 3447003, footer = { text = "Sorcerer TD Hub | " .. os.date("%H:%M:%S") } }}
            }), Enum.HttpContentType.ApplicationJson)
        end)
    end)
end

-- ============ UI BASE ============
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
Title.Text = "Sorcerer Hub | v6.3 Hold"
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
    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -30, 1, -50)
    scroll.Position = UDim2.new(0, 15, 0, 45)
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
    for i, opt in ipairs(options) do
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
addTabButton("Shop")
addTabButton("Roll")
addTabButton("Codes")
addTabButton("Equip")
addTabButton("Webhook")
addTabButton("Settings")

-- ============ FARM TAB ============
local farmPage = Tabs["Farm"]
local pinataCard = createCard(farmPage, "Авто-Пеньята (Smart + Hold E)", 195)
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

-- ============ SHOP TAB ============
local shopPage = Tabs["Shop"]
local traitShopCard = createCard(shopPage, "Trait Shop", 95)
local shopItemBox = createInputWithSelector(traitShopCard, Settings.ShopItem, UDim2.new(0, 15, 0, 35), 200, "ItemName", function() return {"CursedScroll", "CursedCrystal", "CasinoCrate"} end, "Items", function(val) Settings.ShopItem = val; saveSettings() end)
local buyTraitBtn = createBtn(traitShopCard, "Buy", UDim2.new(0, 225, 0, 35), UDim2.new(0, 70, 0, 28))
local shopStatus = createLabel(traitShopCard, "", UDim2.new(0, 15, 0, 68), UDim2.new(1, -30, 0, 20))

-- ============ ROLL TAB ============
local rollPage = Tabs["Roll"]
local rollCard = createCard(rollPage, "Auto-Roll Trait", 240)
local uuidBox = createInputWithSelector(rollCard, Settings.RollUUID, UDim2.new(0, 15, 0, 48), 330, "UUID", function() 
    local list = {} 
    if CachedData and CachedData.Towers then for uuid, t in pairs(CachedData.Towers) do if t.Name ~= "BasicSorcerer" then table.insert(list, t.Name.." | "..uuid) end end end 
    return list 
end, "UUID", function(val)
    local uuidOnly = val:match("|%s*([%w%-]+)$") or val
    uuidBox.Text = uuidOnly
    Settings.RollUUID = uuidOnly
    saveSettings()
end)
local targetBox = createInputWithSelector(rollCard, Settings.RollTarget, UDim2.new(0, 15, 0, 100), 200, "Mythic", function() return {"Haste3","Efficiency","Power","Divine","Mythic"} end, "Trait", function(val) Settings.RollTarget = val; saveSettings() end)
local roll1Btn = createBtn(rollCard, "Roll x1", UDim2.new(0, 15, 0, 140), UDim2.new(0, 80, 0, 28))
local rollLoopBtn = createBtn(rollCard, "LOOP: OFF", UDim2.new(0, 105, 0, 140), UDim2.new(0, 110, 0, 28))
rollLoopBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)

-- ============ CODES TAB ============
local codesPage = Tabs["Codes"]
local codesCard = createCard(codesPage, "Коды", 150)
local codesCountLabel = createLabel(codesCard, "Нажми 'Активировать'", UDim2.new(0, 15, 0, 30), UDim2.new(1, -30, 0, 16))
local redeemAllBtn = createBtn(codesCard, "Активировать все", UDim2.new(0, 15, 0, 52), UDim2.new(0, 180, 0, 28))
redeemAllBtn.BackgroundColor3 = Color3.fromRGB(40, 150, 60)

-- ============ EQUIP TAB ============
local equipPage = Tabs["Equip"]
local equipCard = createCard(equipPage, "Auto-Equip", 120)
local autoEquipBtn = createBtn(equipCard, "Авто-надеть лучшее", UDim2.new(0, 15, 0, 35), UDim2.new(0, 180, 0, 28))
autoEquipBtn.BackgroundColor3 = Color3.fromRGB(40, 150, 60)
local equipStatus = createLabel(equipCard, "", UDim2.new(0, 15, 0, 68), UDim2.new(1, -30, 0, 16))

-- ============ WEBHOOK TAB ============
local webhookPage = Tabs["Webhook"]
local whCard = createCard(webhookPage, "Discord Webhook", 135)
local whBox = Instance.new("TextBox")
whBox.Size = UDim2.new(1, -30, 0, 28)
whBox.Position = UDim2.new(0, 15, 0, 35)
whBox.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
whBox.Text = Settings.WebhookURL
whBox.PlaceholderText = "https://discord.com/api/webhooks/..."
whBox.TextColor3 = Color3.fromRGB(255, 255, 255)
whBox.Parent = whCard
Instance.new("UICorner", whBox).CornerRadius = UDim.new(0, 6)
whBox.FocusLost:Connect(function() Settings.WebhookURL = whBox.Text; saveSettings() end)
local whBtn = createBtn(whCard, Settings.WebhookEnabled and "ВКЛ" or "ВЫКЛ", UDim2.new(0, 15, 0, 75), UDim2.new(0, 100, 0, 28))
whBtn.BackgroundColor3 = Settings.WebhookEnabled and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
whBtn.MouseButton1Click:Connect(function()
    Settings.WebhookEnabled = not Settings.WebhookEnabled
    whBtn.Text = Settings.WebhookEnabled and "ВКЛ" or "ВЫКЛ"
    whBtn.BackgroundColor3 = Settings.WebhookEnabled and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    saveSettings()
end)

-- ============ SETTINGS TAB ============
local settingsPage = Tabs["Settings"]
local antiAfkCard = createCard(settingsPage, "Anti-AFK", 70)
local antiAfkBtn = createBtn(antiAfkCard, Settings.AntiAFK and "ВКЛ" or "ВЫКЛ", UDim2.new(0, 15, 0, 35), UDim2.new(0, 100, 0, 28))
antiAfkBtn.BackgroundColor3 = Settings.AntiAFK and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
antiAfkBtn.MouseButton1Click:Connect(function()
    Settings.AntiAFK = not Settings.AntiAFK
    antiAfkBtn.Text = Settings.AntiAFK and "ВКЛ" or "ВЫКЛ"
    antiAfkBtn.BackgroundColor3 = Settings.AntiAFK and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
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
                    if cur < max and cur > highest then highest, best = cur, portal end
                end
            end
        end
    end
    return best, highest
end

local function isInLobby()
    return (Workspace:FindFirstChild("DisasterEntry") or Workspace:FindFirstChild("PinataTeleporters") or Workspace:FindFirstChild("CullingEntry")) ~= nil
end

-- ============ НОВАЯ ФУНКЦИЯ ВХОДА (ЭМУЛЯЦИЯ УДЕРЖАНИЯ) ============
local function enterPortal(portal)
    local targetPart = portal:FindFirstChildWhichIsA("BasePart")
    local prompt = portal:FindFirstChildWhichIsA("ProximityPrompt", true)
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    
    if not (targetPart and prompt and hrp) then return false end

    -- 1. Телепорт к порталу и ожидание приземления
    teleportTo(targetPart.Position)
    task.wait(0.4)

    -- 2. Пытаемся зажать кнопку (до 3 попыток)
    for i = 1, 3 do
        -- Эмуляция зажатия E
        pcall(function()
            prompt:InputHoldBegin()
            task.wait(prompt.HoldDuration or 1.5) -- Ждем столько, сколько просит игра
            prompt:InputHoldEnd()
        end)

        -- Дополнительно жмем fireproximityprompt (на всякий случай)
        if fireproximityprompt then
            pcall(fireproximityprompt, prompt)
        end

        -- 3. Проверяем, открылось ли окно портала
        task.wait(0.3)
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        local ptGui = pg and pg:FindFirstChild("PinataTeleport")
        if ptGui and ptGui.Enabled then
            return true -- Успех!
        end
        
        task.wait(0.5) -- Пауза перед новой попыткой
    end
    
    return false -- Не удалось зайти
end

-- ============ ANTI-AFK ============
task.spawn(function()
    while task.wait(60) do
        if Settings.AntiAFK then
            pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end)
        end
    end
end)

-- ============ MATCH END ============
local MatchEnded = false
local function forceClick(btn)
    if not btn then return end
    if getconnections then
        local conns = getconnections(btn.MouseButton1Click)
        for _, c in ipairs(conns) do pcall(c.Fire) end
    end
    pcall(function() btn:Click() end)
end

local function handleMatchEnd()
    if MatchEnded then return end
    MatchEnded = true
    task.spawn(function()
        local gameGui = LocalPlayer.PlayerGui:FindFirstChild("GameGui")
        local endScreen = gameGui and gameGui:FindFirstChild("EndScreen")
        if not endScreen then MatchEnded = false; return end
        task.wait(3)
        if Settings.AutoPlayState and not Settings.AutoLeaveState then
            local replayBtn = endScreen:FindFirstChild("Replay")
            if replayBtn then forceClick(replayBtn); task.wait(5); MatchEnded = false; return end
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
                if entry then local part = entry:FindFirstChildWhichIsA("BasePart"); if part then teleportTo(part.Position) end end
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

-- ============ SMART PINIATA ============
local pinataRejoinCooldown = 0
local pinataLastState = ""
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
    if string.find(timerLabel.Text, "Next") or string.find(timerLabel.Text, "in:") then return false end
    if string.find(timerLabel.Text, "Open") then return true end
    return false
end

local function doPinataRejoin()
    local mode = Settings.PinataRejoinMode or "Teleport (новый сервер)"
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local ptGui = pg and pg:FindFirstChild("PinataTeleport")
    if ptGui and ptGui.Enabled then
        local leaveBtn = ptGui:FindFirstChild("Leave", true)
        if leaveBtn then pcall(function() firesignal(leaveBtn.MouseButton1Click) end) else if R.Leave then pcall(function() R.Leave:FireServer() end) end end
        task.wait(2.5)
    end
    task.wait(1.5)
    local best, bestCount = getBestPortal()
    if best and bestCount > 0 then
        if enterPortal(best) then return true end
    end
    if mode == "Teleport (новый сервер)" then
        if R.Leave then pcall(function() R.Leave:FireServer() end) end
        task.wait(3)
        pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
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
    if pcLbl then local curStr = pcLbl.Text:match("(%d+)%s*/"); if curStr then currentCount = tonumber(curStr) end end
    if currentCount >= 3 then return false end
    
    local best, bestCount = getBestPortal()
    if best and bestCount > currentCount and bestCount > 0 then
        local leaveBtn = ptGui:FindFirstChild("Leave", true)
        if leaveBtn then pcall(function() firesignal(leaveBtn.MouseButton1Click) end) else if R.Leave then pcall(function() R.Leave:FireServer() end) end end
        task.wait(1)
        if enterPortal(best) then return true end
    end
    return false
end

task.spawn(function()
    while task.wait(1) do
        if not pinataAutoState then
            if pinataLastState ~= "off" then pinataStatus.Text = "Авто-пеньята выключена"; pinataLastState = "off" end
            pinataRushStartTime = nil; portalSearchStartTime = nil
            continue
        end
        if not isInLobby() then
            if pinataLastState ~= "in_match" then pinataStatus.Text = "В матче (ожидание лобби)"; pinataLastState = "in_match" end
            pinataRushStartTime = nil; portalSearchStartTime = nil
            continue
        end
        if not isPinataActive() then
            local timerLabel = getPinataTimerGui()
            pinataStatus.Text = timerLabel and timerLabel.Text or "Жду информацию о пеньяте..."
            pinataLastState = "wait_event"
            pinataRushStartTime = nil; portalSearchStartTime = nil
            continue
        end
        
        if not pinataRushStartTime then pinataRushStartTime = tick() end
        local timeSinceEventStart = tick() - pinataRushStartTime
        local now = tick()
        local minP = tonumber(Settings.PinataMinPlayers) or 15
        local pcount = #Players:GetPlayers()
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        local ptGui = pg and pg:FindFirstChild("PinataTeleport")
        local inPortal = ptGui and ptGui.Enabled

        if inPortal then
            if tryPortalHop() then task.wait(2); continue
            else
                local currentCount = 0
                local pcLbl = ptGui:FindFirstChild("PlayerCount", true)
                if pcLbl then local curStr = pcLbl.Text:match("(%d+)%s*/"); if curStr then currentCount = tonumber(curStr) end end
                if autoRejoinState and currentCount < 3 and now > pinataRejoinCooldown then
                    pinataRejoinCooldown = now + 30
                    doPinataRejoin()
                    task.wait(10)
                    continue
                else
                    local progressBar = ptGui:FindFirstChild("ProgressBar", true)
                    local timerLbl = progressBar and progressBar:FindFirstChild("Title")
                    pinataStatus.Text = "В портале, ожидание: " .. (timerLbl and timerLbl.Text or "...")
                    pinataLastState = "in_portal_wait"
                    pinataRushStartTime = nil; portalSearchStartTime = nil
                    continue
                end
            end
        end

        local tpFolder = Workspace:FindFirstChild("PinataTeleporters")
        if not tpFolder or #tpFolder:GetChildren() == 0 then
            if pinataLastState ~= "wait_portals" then pinataStatus.Text = "Событие активно, жду порталы..."; pinataLastState = "wait_portals" end
            continue
        end

        local bestPortal, bestCount = getBestPortal()
        if not bestPortal or bestCount == 0 then
            portalSearchStartTime = nil
            if timeSinceEventStart < 30 then
                pinataStatus.Text = ("Порталы пусты. Ждем (%d сек)"):format(math.ceil(30 - timeSinceEventStart))
                task.wait(1); continue
            elseif timeSinceEventStart >= 45 then
                if autoRejoinState and Settings.PinataRejoinMode ~= "Wait (ничего не делать)" then
                    pinataRejoinCooldown = tick() + 30
                    doPinataRejoin()
                    task.wait(10); continue
                else
                    pinataStatus.Text = "Порталы пусты, авто-реджойн выкл."; task.wait(1); continue
                end
            else
                pinataStatus.Text = ("Нет игроков. Реджойн через %d сек"):format(math.ceil(45 - timeSinceEventStart))
                task.wait(1); continue
            end
        end

        if bestCount > 0 then
            if bestCount >= 5 or timeSinceEventStart >= 25 then portalSearchStartTime = nil
            else
                if not portalSearchStartTime then portalSearchStartTime = tick() end
                if tick() - portalSearchStartTime < 8 then
                    pinataStatus.Text = ("Ждем заполнения (%d/8) - %d игр."):format(tick() - portalSearchStartTime, bestCount)
                    task.wait(1); continue
                end
            end
            
            pinataStatus.Text = ("Попытка входа (%d игр.)..."):format(bestCount)
            pinataLastState = "entering"
            if enterPortal(bestPortal) then
                pinataStatus.Text = "Успешно зашли в портал!"
                showToast("Пеньята", "Успешный вход!", Color3.fromRGB(100, 255, 100))
                task.wait(2)
            else
                pinataStatus.Text = "Не удалось зайти, пробуем еще..."
                task.wait(1)
            end
            pinataLastState = ""; pinataRushStartTime = nil; portalSearchStartTime = nil
        end
    end
end)

-- ============ ОСТАЛЬНЫЕ ФУНКЦИИ ============
local function claimAll()
    if not CachedData then refreshData() end
    if not CachedData then return 0 end
    local fired = 0
    if R.ClaimGift then for i = 1, 20 do pcall(function() R.ClaimGift:InvokeServer(i) end); task.wait(0.05) end end
    if R.ClaimDaily then pcall(function() R.ClaimDaily:FireServer() end) end
    if R.ClaimBattlepass and type(CachedData.Battlepass) == "table" then
        for season, sdata in pairs(CachedData.Battlepass) do
            if type(sdata) == "table" and type(sdata.Normal) == "table" then
                for lvl, claimed in ipairs(sdata.Normal) do
                    if not claimed then pcall(function() R.ClaimBattlepass:FireServer(season, "Normal", lvl) end); task.wait(0.05) end
                end
            end
        end
    end
    if R.ClaimQuest then
        for _, cat in ipairs({"Daily","Weekly","Anniversary","Hakari","Sukuna"}) do
            pcall(function() R.ClaimQuest:FireServer(cat, "AllQuests") end); task.wait(0.1)
        end
    end
end

claimBtn.MouseButton1Click:Connect(function()
    claimBtn.Text = "Работаю..."
    task.spawn(function()
        refreshData()
        claimAll()
        claimBtn.Text = "Забрать всё"
        showToast("Награды", "Собрано всё", Color3.fromRGB(100, 255, 100))
    end)
end)

task.spawn(function()
    while task.wait(300) do
        if Settings.AutoClaim and isInLobby() then task.spawn(function() refreshData(); claimAll() end) end
    end
end)

buyTraitBtn.MouseButton1Click:Connect(function() if R.BuyTraitItem then pcall(function() R.BuyTraitItem:FireServer(Settings.ShopItem) end) end; shopStatus.Text = "Куплено" end)

local rollActive = false
local function doRoll() if R.RollTrait and Settings.RollUUID ~= "" then pcall(function() R.RollTrait:InvokeServer(Settings.RollUUID) end) end end
roll1Btn.MouseButton1Click:Connect(function() doRoll() end)
rollLoopBtn.MouseButton1Click:Connect(function()
    rollActive = not rollActive
    rollLoopBtn.Text = rollActive and "LOOP: ON" or "LOOP: OFF"
    rollLoopBtn.BackgroundColor3 = rollActive and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    if rollActive then
        task.spawn(function() while rollActive do doRoll(); task.wait(Settings.RollDelay) end end)
    end
end)
if R.UpdateTrait then
    R.UpdateTrait.OnClientEvent:Connect(function(...)
        local text = "" for _, a in ipairs({...}) do text = text .. " " .. tostring(a) end
        if rollActive and Settings.RollTarget ~= "" and string.find(string.lower(text), string.lower(Settings.RollTarget)) then
            rollActive = false
            rollLoopBtn.Text = "LOOP: OFF"
            rollLoopBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
            showToast("Ролл", "Выпал: " .. Settings.RollTarget, Color3.fromRGB(255, 215, 0))
        end
    end)
end

redeemAllBtn.MouseButton1Click:Connect(function()
    task.spawn(function()
        if not CachedData then refreshData() end
        if not CachedData or not CachedData.Codes then return end
        for code, redeemed in pairs(CachedData.Codes) do
            if redeemed == false then pcall(function() R.RedeemCode:InvokeServer(code) end); task.wait(0.4) end
        end
        showToast("Коды", "Все коды активированы", Color3.fromRGB(100, 255, 100))
    end)
end)

autoEquipBtn.MouseButton1Click:Connect(function()
    task.spawn(function()
        if not refreshData() then return end
        local list = {}
        local TOWER_PRIORITY = {"Sukuna", "Gojo", "Megumi", "Toji", "Mahito", "Yuta", "RedScarfSorcererAwk"}
        for uuid, t in pairs(CachedData.Towers) do
            if t.Name ~= "BasicSorcerer" then
                local rank = 99
                for i, p in ipairs(TOWER_PRIORITY) do if string.find(t.Name, p) then rank = i break end end
                table.insert(list, {UUID=uuid, Equipped=t.Equipped, Rank=rank})
            end
        end
        table.sort(list, function(a,b) return a.Rank < b.Rank end)
        for _, t in ipairs(list) do if t.Equipped and R.UnequipTower then pcall(function() R.UnequipTower:FireServer(t.UUID) end); task.wait(0.1) end end
        for i = 1, math.min(5, #list) do if R.EquipTower then pcall(function() R.EquipTower:FireServer(list[i].UUID) end); task.wait(0.1) end end
        equipStatus.Text = "Надето"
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
