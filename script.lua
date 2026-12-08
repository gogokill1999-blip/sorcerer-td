-- ============================================================
-- Sorcerer TD | Premium Hub v8.3 (Loot Walking Update)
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
    RequestTower = getRemote("Functions", "RequestTower"),
    SpawnNewTower = getRemote("Functions", "SpawnNewTower"),
    UpgradeTower = getRemote("Functions", "UpgradeTower"),
    SellTower = getRemote("Functions", "SellTower"),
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
    AutoLeaveState = false, AutoPlayState = false,
    AntiAFK = true, AutoClaim = false,
    WebhookEnabled = false, WebhookURL = "",
    WebhookMatch = true, WebhookPortal = true,
    AutoUpgrade = false, AutoExitAFK = false, AutoCollectLoot = false,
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

-- ============ UI BASE & TOAST ============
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

-- ============ WEBHOOK SYSTEM ============
local lastWebhookSent = 0
local function buildPayload(title, desc, color)
    local timestamp = "2024-01-01T00:00:00Z"
    pcall(function() timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ") end)
    return HttpService:JSONEncode({
        username = "Sorcerer TD | Hub",
        embeds = {{ title = title, description = desc, color = color or 3447003, footer = { text = "v8.3 | " .. os.date("%H:%M:%S") }, timestamp = timestamp }}
    })
end

local function sendWebhook(title, desc, color)
    if not Settings.WebhookEnabled or Settings.WebhookURL == "" then return end
    task.spawn(function()
        local body = buildPayload(title, desc, color)
        local sent = false
        if not sent and syn and syn.request then
            local ok, res = pcall(function() return syn.request({Url = Settings.WebhookURL, Method = "POST", Headers = {["Content-Type"] = "application/json"}, Body = body}) end)
            if ok and res and (res.StatusCode == 200 or res.StatusCode == 204) then sent = true end
        end
        if not sent and type(request) == "function" then
            local ok, res = pcall(function() return request({Url = Settings.WebhookURL, Method = "POST", Headers = {["Content-Type"] = "application/json"}, Body = body}) end)
            if ok and res and (res.StatusCode == 200 or res.StatusCode == 204) then sent = true end
        end
        if not sent then pcall(function() HttpService:PostAsync(Settings.WebhookURL, body, Enum.HttpContentType.ApplicationJson) end) end
    end)
end

local function parseEndScreen(endScreen)
    local data = { stage = "Unknown", time = "0:00", waves = "0", coins = "0" }
    for _, v in ipairs(endScreen:GetDescendants()) do
        if v:IsA("TextLabel") then
            local txt = v.Text
            if string.find(txt, "Stage:") then
                local s = string.match(txt, "Stage:%s*(.+)")
                if s and s ~= "" then data.stage = s end
            elseif string.lower(v.Name):find("stage") then
                if txt ~= "" then data.stage = txt end
            end
            if string.find(txt, "%d+:%d+") then
                local t = string.match(txt, "(%d+:%d+)")
                if t then data.time = t end
            elseif string.lower(v.Name):find("time") then
                if txt ~= "" then data.time = txt end
            end
            if string.lower(v.Name):find("wave") or string.find(txt, "Wave") then
                local w = string.match(txt, "(%d+)")
                if w then data.waves = w end
            end
            if string.lower(v.Name):find("coin") or string.find(txt, "Coin") then
                local c = string.match(txt, "(%d+)")
                if c then data.coins = c end
            end
        end
    end
    return data
end

local function sendMatchWebhook(isVictory, endScreen)
    if not Settings.WebhookMatch then return end
    if tick() - lastWebhookSent < 15 then return end
    lastWebhookSent = tick()
    task.wait(2.5)
    local matchData = parseEndScreen(endScreen)
    local title = isVictory and "🏆 Sorcerer Tower Defense | Victory" or "💀 Sorcerer Tower Defense | Defeat"
    local color = isVictory and 65280 or 16711680
    local desc = string.format(
        "**Stage:** %s\n\n**Player Info**\n**Name:** %s\n\n**Clear Time**\t**Waves**\t**Matches**\n%s\t%s\t1\n\n**Match Rewards**\n**Coins:** +%s",
        matchData.stage, LocalPlayer.Name, matchData.time, matchData.waves, matchData.coins
    )
    sendWebhook(title, desc, color)
end

local function sendPortalWebhook(playerCount)
    if not Settings.WebhookPortal then return end
    sendWebhook("🌟 Piñata Rush", string.format("**Игрок:** %s\n**Действие:** Зашел в портал\n**Игроков в портале:** %d", LocalPlayer.Name, playerCount), 16776960)
end

-- ============ SERVER SEARCH ============
local function getFullServerJobId(minPlayers)
    local placeId = game.PlaceId
    local url = "https://games.roblox.com/v1/games/" .. placeId .. "/servers/Public?sortOrder=Asc&limit=100"
    local body = nil
    if syn and syn.request then
        local res = syn.request({Url = url, Method = "GET"})
        if res and res.Body then body = res.Body end
    elseif request then
        local res = request({Url = url, Method = "GET"})
        if res and res.Body then body = res.Body end
    end
    if not body then return nil end
    local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
    if not ok or not data or not data.data then return nil end
    local bestJobId, bestCount = nil, 0
    for _, server in ipairs(data.data) do
        local playing = server.playing or 0
        if playing >= minPlayers and playing > bestCount then
            bestCount = playing
            bestJobId = server.id
        end
    end
    return bestJobId, bestCount
end

local function teleportToFullServer(minPlayers, retryCount)
    retryCount = retryCount or 0
    if retryCount >= 3 then
        showToast("Сервер", "3 попытки не удались. Кидаю на рандом.", Color3.fromRGB(255, 100, 100))
        task.wait(1)
        pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
        return
    end
    showToast("Сервер", "Ищу сервер ("..(retryCount+1).."/3) с " .. minPlayers .. "+ игроков...", Color3.fromRGB(200, 150, 50))
    task.spawn(function()
        local jobId, count = getFullServerJobId(minPlayers)
        if jobId then
            showToast("Сервер", "Найден с " .. count .. " игроками! Захожу...", Color3.fromRGB(100, 255, 100))
            task.wait(1)
            pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, jobId, LocalPlayer) end)
            task.spawn(function()
                task.wait(10)
                if LocalPlayer.Parent and Workspace:FindFirstChild(LocalPlayer.Name) then
                    showToast("Сервер", "Телепорт не сработал. Повтор...", Color3.fromRGB(255, 150, 50))
                    teleportToFullServer(minPlayers, retryCount + 1)
                end
            end)
        else
            showToast("Сервер", "Не найден, кидаю на рандомный.", Color3.fromRGB(255, 100, 100))
            task.wait(1)
            pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
        end
    end)
end

-- ============ MAIN UI ============
local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 540, 0, 440)
MainFrame.Position = UDim2.new(Settings.PosX, Settings.PosXOffset, Settings.PosY, Settings.PosYOffset)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
MainFrame.BackgroundTransparency = 0.05
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)
Instance.new("UIStroke", MainFrame).Color = Color3.fromRGB(80, 70, 120)

local UIScale = Instance.new("UIScale")
UIScale.Parent = MainFrame

local function getResponsiveScale()
    local cam = workspace.CurrentCamera
    if not cam then return Settings.Scale or 1 end
    local vp = cam.ViewportSize
    if vp.X < 10 or vp.Y < 10 then return Settings.Scale or 1 end
    local fitW = (vp.X - 20) / 540
    local fitH = (vp.Y - 20) / 440
    return math.max(0.4, math.min(Settings.Scale or 1, fitW, fitH))
end

local function clampMainFrame()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    local abs = MainFrame.AbsolutePosition
    local sz = MainFrame.AbsoluteSize
    local nx, ny = abs.X, abs.Y
    if nx < 0 then nx = 0 elseif nx + sz.X > vp.X then nx = vp.X - sz.X end
    if ny < 0 then ny = 0 elseif ny + sz.Y > vp.Y then ny = vp.Y - sz.Y end
    if nx ~= abs.X or ny ~= abs.Y then
        local pos = MainFrame.Position
        MainFrame.Position = UDim2.new(pos.X.Scale, pos.X.Offset + (nx - abs.X), pos.Y.Scale, pos.Y.Offset + (ny - abs.Y))
        Settings.PosX = MainFrame.Position.X.Scale
        Settings.PosXOffset = MainFrame.Position.X.Offset
        Settings.PosY = MainFrame.Position.Y.Scale
        Settings.PosYOffset = MainFrame.Position.Y.Offset
        saveSettings()
    end
end

local function updateResponsive()
    if not UIScale then return end
    UIScale.Scale = getResponsiveScale()
    task.defer(clampMainFrame)
end

task.defer(updateResponsive)
task.spawn(function()
    while true do
        local cam = workspace.CurrentCamera
        if cam then
            cam:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsive)
            break
        end
        task.wait(0.5)
    end
end)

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
Title.Text = "Sorcerer Hub | v8.3"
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

-- ============ [NEW v8.3] LOOT HELPERS ============
local lootStatus = nil
local isCollectingLoot = false

local function getLootFolder()
    return Workspace:FindFirstChild("PiniataLoot")
        or Workspace:FindFirstChild("PinataLoot")
        or Workspace:FindFirstChild("PiñataLoot")
end

-- Обновленная функция с ходьбой пешком
local function collectAllLoot()
    local folder = getLootFolder()
    if not folder then return 0 end
    local char = LocalPlayer.Character
    if not char then return 0 end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not humanoid then return 0 end

    local count = 0
    while #folder:GetChildren() > 0 do
        -- 1. Находим ближайшую монету
        local closest, minDist = nil, math.huge
        for _, obj in ipairs(folder:GetChildren()) do
            local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
            if part then
                local d = (part.Position - hrp.Position).Magnitude
                if d < minDist then
                    minDist = d
                    closest = part
                end
            end
        end

        if not closest then break end

        -- 2. Идём к ней пешком
        humanoid:MoveTo(closest.Position)
        
        -- Ждем, пока дойдем или пока монета исчезнет
        local t0 = tick()
        while tick() - t0 < 5 do -- максимум 5 секунд на одну монету
            task.wait(0.1)
            if not closest:IsDescendantOf(folder) then
                count = count + 1
                break
            end
            if (closest.Position - hrp.Position).Magnitude < 3 then
                task.wait(0.2)
                if not closest:IsDescendantOf(folder) then
                    count = count + 1
                end
                break
            end
        end
        task.wait(0.1)
    end
    return count
end
_G.collectAllLoot = collectAllLoot

-- ============ TAB BUTTONS ============
addTabButton("Battle")
addTabButton("Farm")
addTabButton("Map")
addTabButton("Shop")
addTabButton("Roll")
addTabButton("Codes")
addTabButton("Equip")
addTabButton("Webhook")
addTabButton("Settings")

-- ============ BATTLE TAB ============
local battlePage = Tabs["Battle"]
local autoBattleCard = createCard(battlePage, "Авто-Бой (Установка и Прокачка)", 195)
createLabel(autoBattleCard, "Авто-Установка (ставит башни у пути):", UDim2.new(0, 15, 0, 30), UDim2.new(0, 250, 0, 16))
local placeBtn = createBtn(autoBattleCard, "Установить 5 башен", UDim2.new(0, 15, 0, 50), UDim2.new(0, 160, 0, 28))
placeBtn.BackgroundColor3 = Color3.fromRGB(40, 150, 60)

createLabel(autoBattleCard, "Авто-Прокачка (каждые 2 сек):", UDim2.new(0, 15, 0, 90), UDim2.new(0, 250, 0, 16))
local autoUpgState = Settings.AutoUpgrade
local autoUpgBtn = createBtn(autoBattleCard, autoUpgState and "ВКЛ" or "ВЫКЛ", UDim2.new(0, 15, 0, 110), UDim2.new(0, 100, 0, 28))
autoUpgBtn.BackgroundColor3 = autoUpgState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
autoUpgBtn.MouseButton1Click:Connect(function()
    autoUpgState = not autoUpgState
    Settings.AutoUpgrade = autoUpgState
    autoUpgBtn.Text = autoUpgState and "ВКЛ" or "ВЫКЛ"
    autoUpgBtn.BackgroundColor3 = autoUpgState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    saveSettings()
end)

local sellAllBtn = createBtn(autoBattleCard, "Продать все мои башни", UDim2.new(0, 15, 0, 150), UDim2.new(0, 200, 0, 28))
sellAllBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
local battleStatus = createLabel(autoBattleCard, "Готов к бою", UDim2.new(0, 15, 0, 185), UDim2.new(1, -30, 0, 16), Color3.fromRGB(180, 255, 180))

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

-- ============ [NEW v8.3] АВТО-ПОДБОР МОНЕТ ============
local lootCard = createCard(farmPage, "Авто-Подбор Монет (PiniataLoot)", 105)
local autoLootState = Settings.AutoCollectLoot
local autoLootBtn = createBtn(lootCard, autoLootState and "ВКЛ" or "ВЫКЛ", UDim2.new(0, 15, 0, 35), UDim2.new(0, 100, 0, 28))
autoLootBtn.BackgroundColor3 = autoLootState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
lootStatus = createLabel(lootCard, autoLootState and "Авто-подбор ВКЛ" or "Авто-подбор ВЫКЛ", UDim2.new(0, 15, 0, 70), UDim2.new(1, -30, 0, 20), Color3.fromRGB(180, 220, 255), 11)

autoLootBtn.MouseButton1Click:Connect(function()
    autoLootState = not autoLootState
    Settings.AutoCollectLoot = autoLootState
    autoLootBtn.Text = autoLootState and "ВКЛ" or "ВЫКЛ"
    autoLootBtn.BackgroundColor3 = autoLootState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    if lootStatus then lootStatus.Text = autoLootState and "Авто-подбор ВКЛ" or "Авто-подбор ВЫКЛ" end
    saveSettings()
    showToast("Монеты", autoLootState and "Авто-подбор включен" or "Авто-подбор выключен", autoLootState and Color3.fromRGB(40, 255, 60) or Color3.fromRGB(255, 50, 50))
end)

local collectNowBtn = createBtn(lootCard, "Собрать сейчас", UDim2.new(0, 125, 0, 35), UDim2.new(0, 130, 0, 28))
collectNowBtn.BackgroundColor3 = Color3.fromRGB(200, 150, 50)
collectNowBtn.MouseButton1Click:Connect(function()
    task.spawn(function()
        if isCollectingLoot then return end
        isCollectingLoot = true
        local n = collectAllLoot()
        if lootStatus then lootStatus.Text = n > 0 and ("Собрано: " .. n) or "Монет нет" end
        showToast("Монеты", n > 0 and ("Собрано: " .. n) or "В PiniataLoot пусто", n > 0 and Color3.fromRGB(100, 255, 100) or Color3.fromRGB(255, 150, 50))
        isCollectingLoot = false
    end)
end)

-- ============ [NEW v8.2] АВТО-ВЫХОД ИЗ АФК ============
local function clickExitButton(btn)
    if not btn then return false end
    pcall(function() btn:Click() end)
    if firesignal then
        pcall(firesignal, btn.MouseButton1Click)
        pcall(firesignal, btn.Activated)
    end
    if getconnections then
        local ok, conns = pcall(getconnections, btn.MouseButton1Click)
        if ok and conns then
            for _, c in ipairs(conns) do pcall(c.Fire) end
        end
    end
    return true
end

local function exitAFKZone()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return false end
    local sg = pg:FindFirstChild("ScreenGui")
    if not sg then return false end
    local did = false
    local f2 = sg:FindFirstChild("Frame2")
    if f2 and f2.Visible then
        local b = f2:FindFirstChild("Exit")
        if b then
            clickExitButton(b)
            did = true
            task.wait(0.35)
        end
    end
    local f1 = sg:FindFirstChild("Frame")
    if f1 and f1.Visible then
        local b = f1:FindFirstChild("Exit")
        if b then
            clickExitButton(b)
            did = true
        end
    end
    return did
end
_G.exitAFKZone = exitAFKZone

local afkExitCard = createCard(farmPage, "Авто-Выход из АФК-зоны", 105)
local autoExitAFKState = Settings.AutoExitAFK
local autoExitBtn = createBtn(afkExitCard, autoExitAFKState and "ВКЛ" or "ВЫКЛ", UDim2.new(0, 15, 0, 35), UDim2.new(0, 100, 0, 28))
autoExitBtn.BackgroundColor3 = autoExitAFKState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
local afkExitStatus = createLabel(afkExitCard, autoExitAFKState and "Авто-выход ВКЛ" or "Авто-выход ВЫКЛ", UDim2.new(0, 15, 0, 70), UDim2.new(1, -30, 0, 20), Color3.fromRGB(180, 220, 255), 11)

autoExitBtn.MouseButton1Click:Connect(function()
    autoExitAFKState = not autoExitAFKState
    Settings.AutoExitAFK = autoExitAFKState
    autoExitBtn.Text = autoExitAFKState and "ВКЛ" or "ВЫКЛ"
    autoExitBtn.BackgroundColor3 = autoExitAFKState and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    if afkExitStatus then afkExitStatus.Text = autoExitAFKState and "Авто-выход ВКЛ" or "Авто-выход ВЫКЛ" end
    saveSettings()
    showToast("АФК", autoExitAFKState and "Авто-выход включен" or "Авто-выход выключен", autoExitAFKState and Color3.fromRGB(40, 255, 60) or Color3.fromRGB(255, 50, 50))
end)

local exitNowBtn = createBtn(afkExitCard, "Выйти сейчас", UDim2.new(0, 125, 0, 35), UDim2.new(0, 120, 0, 28))
exitNowBtn.BackgroundColor3 = Color3.fromRGB(200, 150, 50)
exitNowBtn.MouseButton1Click:Connect(function()
    local ok = exitAFKZone()
    showToast("АФК", ok and "Вышел из АФК" or "Не в АФК-зоне", ok and Color3.fromRGB(100, 255, 100) or Color3.fromRGB(255, 150, 50))
end)

-- ============ FARM: CLAIM CARD ============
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
local serverCard = createCard(mapPage, "Поиск хорошего сервера", 105)
local srv15Btn = createBtn(serverCard, "15+", UDim2.new(0, 15, 0, 35), UDim2.new(0, 70, 0, 28))
local srv20Btn = createBtn(serverCard, "20+", UDim2.new(0, 95, 0, 35), UDim2.new(0, 70, 0, 28))
local srv25Btn = createBtn(serverCard, "25+", UDim2.new(0, 175, 0, 35), UDim2.new(0, 70, 0, 28))
srv15Btn.MouseButton1Click:Connect(function() teleportToFullServer(15) end)
srv20Btn.MouseButton1Click:Connect(function() teleportToFullServer(20) end)
srv25Btn.MouseButton1Click:Connect(function() teleportToFullServer(25) end)
createLabel(serverCard, "Ищет сервер через API, а не рандомный", UDim2.new(0, 15, 0, 70), UDim2.new(1, -30, 0, 16), Color3.fromRGB(150, 150, 190), 10)

local postMatchCard = createCard(mapPage, "После матча (Auto-Leave / Auto-Play)", 105)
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
createLabel(postMatchCard, "Авто-плей (рестарт / любая карта):", UDim2.new(0, 80, 0, 75), UDim2.new(0, 250, 0, 16))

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
local whCard = createCard(webhookPage, "Discord Webhook Settings", 195)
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
createLabel(whCard, "Главный переключатель Webhook", UDim2.new(0, 130, 0, 78), UDim2.new(0, 200, 0, 16))

local whTestBtn = createBtn(whCard, "Тест", UDim2.new(0, 15, 0, 115), UDim2.new(0, 80, 0, 28))
whTestBtn.BackgroundColor3 = Color3.fromRGB(200, 150, 50)
whTestBtn.MouseButton1Click:Connect(function()
    if Settings.WebhookURL == "" then
        showToast("Webhook", "Сначала вставь URL!", Color3.fromRGB(255, 50, 50))
        return
    end
    if not Settings.WebhookEnabled then
        showToast("Webhook", "Включи главный тумблер ВКЛ!", Color3.fromRGB(255, 200, 50))
        return
    end
    showToast("Webhook", "Отправляю... Смотри F9", Color3.fromRGB(100, 200, 255))
    sendWebhook("✅ Тест Webhook", "Если ты видишь это сообщение — всё работает!\n\n**Бот:** Sorcerer TD Hub\n**Версия:** v8.3", 3447003)
end)

local matchWhBtn = createBtn(whCard, Settings.WebhookMatch and "Match: ВКЛ" or "Match: ВЫКЛ", UDim2.new(0, 110, 0, 115), UDim2.new(0, 120, 0, 28))
matchWhBtn.BackgroundColor3 = Settings.WebhookMatch and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
matchWhBtn.MouseButton1Click:Connect(function()
    Settings.WebhookMatch = not Settings.WebhookMatch
    matchWhBtn.Text = Settings.WebhookMatch and "Match: ВКЛ" or "Match: ВЫКЛ"
    matchWhBtn.BackgroundColor3 = Settings.WebhookMatch and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    saveSettings()
end)

local portalWhBtn = createBtn(whCard, Settings.WebhookPortal and "Portal: ВКЛ" or "Portal: ВЫКЛ", UDim2.new(0, 240, 0, 115), UDim2.new(0, 120, 0, 28))
portalWhBtn.BackgroundColor3 = Settings.WebhookPortal and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
portalWhBtn.MouseButton1Click:Connect(function()
    Settings.WebhookPortal = not Settings.WebhookPortal
    portalWhBtn.Text = Settings.WebhookPortal and "Portal: ВКЛ" or "Portal: ВЫКЛ"
    portalWhBtn.BackgroundColor3 = Settings.WebhookPortal and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    saveSettings()
end)

local whInfo = createLabel(whCard, "Если не работает — смотри консоль F9", UDim2.new(0, 15, 0, 155), UDim2.new(1, -30, 0, 16), Color3.fromRGB(150, 150, 190), 10)

-- ============ SETTINGS TAB ============
local settingsPage = Tabs["Settings"]
local antiAfkCard = createCard(settingsPage, "Pro Anti-AFK (раз в 10 мин)", 70)
local antiAfkBtn = createBtn(antiAfkCard, Settings.AntiAFK and "ВКЛ" or "ВЫКЛ", UDim2.new(0, 15, 0, 35), UDim2.new(0, 100, 0, 28))
antiAfkBtn.BackgroundColor3 = Settings.AntiAFK and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
antiAfkBtn.MouseButton1Click:Connect(function()
    Settings.AntiAFK = not Settings.AntiAFK
    antiAfkBtn.Text = Settings.AntiAFK and "ВКЛ" or "ВЫКЛ"
    antiAfkBtn.BackgroundColor3 = Settings.AntiAFK and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(150, 50, 50)
    saveSettings()
end)
createLabel(antiAfkCard, "Эмуляция клавиш каждые 10 минут", UDim2.new(0, 130, 0, 40), UDim2.new(0, 250, 0, 16))

local scaleCard = createCard(settingsPage, "Масштаб", 80)
local scaleLabel = createLabel(scaleCard, tostring(math.floor(Settings.Scale * 100)) .. "%", UDim2.new(1, -70, 0, 35), UDim2.new(0, 50, 0, 20), Color3.fromRGB(200, 200, 255), 14)
local minusBtn = createBtn(scaleCard, "-", UDim2.new(0, 15, 0, 35), UDim2.new(0, 35, 0, 28))
local plusBtn = createBtn(scaleCard, "+", UDim2.new(0, 60, 0, 35), UDim2.new(0, 35, 0, 28))
local function updateScale()
    scaleLabel.Text = tostring(math.floor(Settings.Scale * 100)) .. "%"
    updateResponsive()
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

local function isInPortalWait()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local ptGui = pg and pg:FindFirstChild("PinataTeleport")
    if not ptGui or not ptGui.Enabled then return false end
    local mainFrame = ptGui:FindFirstChild("Frame")
    if mainFrame and mainFrame:IsA("GuiObject") and not mainFrame.Visible then return false end
    local progressBar = ptGui:FindFirstChild("ProgressBar", true)
    local timerLbl = progressBar and progressBar:FindFirstChild("Title")
    if timerLbl and timerLbl:IsA("TextLabel") then
        if timerLbl.Text == "" or not timerLbl.Visible then return false end
        return true
    end
    return false
end

local function enterPortal(portal)
    local targetPart = portal:FindFirstChildWhichIsA("BasePart")
    local prompt = portal:FindFirstChildWhichIsA("ProximityPrompt", true)
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not (targetPart and prompt and hrp) then return false end

    teleportTo(targetPart.Position)
    task.wait(0.4)

    pcall(function()
        prompt:InputHoldBegin()
        task.wait(prompt.HoldDuration or 1.5)
        prompt:InputHoldEnd()
    end)
    if fireproximityprompt then pcall(fireproximityprompt, prompt) end
    task.wait(0.3)

    if isInPortalWait() then
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        local ptGui = pg:FindFirstChild("PinataTeleport")
        local pcLbl = ptGui:FindFirstChild("PlayerCount", true)
        local count = 1
        if pcLbl then
            local curStr = pcLbl.Text:match("(%d+)%s*/")
            if curStr then count = tonumber(curStr) end
        end
        task.spawn(function() sendPortalWebhook(count) end)
        return true
    end
    return false
end

-- ============ AUTO-BATTLE LOGIC ============
local function getEquippedTowers()
    local eq = {}
    if CachedData and CachedData.Towers then
        for uuid, t in pairs(CachedData.Towers) do
            if t.Equipped then table.insert(eq, t) end
        end
    end
    return eq
end

local function getPathCFrames()
    local spots = {}
    local possiblePaths = {"Path", "Waypoints", "Route", "Map"}
    for _, pName in ipairs(possiblePaths) do
        local folder = Workspace:FindFirstChild(pName, true)
        if folder then
            for _, part in ipairs(folder:GetChildren()) do
                if part:IsA("BasePart") then
                    table.insert(spots, part.Position)
                end
            end
        end
    end
    if #spots == 0 then
        local base = Workspace:FindFirstChild("Base") or Workspace:FindFirstChild("End")
        if base then table.insert(spots, base.Position) end
    end
    return spots
end

placeBtn.MouseButton1Click:Connect(function()
    task.spawn(function()
        battleStatus.Text = "Ищу лучшую башню..."
        if not CachedData then refreshData() end
        local eq = getEquippedTowers()
        if #eq == 0 then
            battleStatus.Text = "Ошибка: Нет одетых башен!"
            return
        end

        local bestTower = eq[1]
        local TOWER_PRIORITY = {"Sukuna", "Gojo", "RedScarfSorcererAwk", "SorcererAgent"}
        for _, p in ipairs(TOWER_PRIORITY) do
            for _, t in ipairs(eq) do
                if string.find(t.Name, p) then bestTower = t break end
            end
        end

        battleStatus.Text = "Установка " .. bestTower.Name .. "..."
        local spots = getPathCFrames()
        if #spots == 0 then
            battleStatus.Text = "Не найден путь на карте!"
            return
        end

        local placedCount = 0
        for i, pos in ipairs(spots) do
            if placedCount >= 5 then break end
            local offset = Vector3.new(5, 0, 5)
            local spawnCFrame = CFrame.new(pos + offset)

            pcall(function()
                R.RequestTower:InvokeServer(bestTower.Name, bestTower.UUID)
                task.wait(0.1)
                R.SpawnNewTower:InvokeServer(bestTower.UUID, spawnCFrame)
            end)
            placedCount = placedCount + 1
            task.wait(0.2)
        end

        battleStatus.Text = ("Установлено %d башен!"):format(placedCount)
        showToast("Battle", "Установлено " .. placedCount .. " башен", Color3.fromRGB(100, 255, 100))
    end)
end)

sellAllBtn.MouseButton1Click:Connect(function()
    task.spawn(function()
        battleStatus.Text = "Ищу свои башни для продажи..."
        local sold = 0
        local towersFolder = Workspace:FindFirstChild("Towers") or Workspace:FindFirstChild("PlacedTowers")
        if towersFolder then
            for _, model in ipairs(towersFolder:GetChildren()) do
                if model:IsA("Model") then
                    pcall(function()
                        R.SellTower:InvokeServer(model)
                        sold = sold + 1
                    end)
                    task.wait(0.1)
                end
            end
        else
            for _, obj in ipairs(Workspace:GetChildren()) do
                if obj.Name:find("Tower") and obj:IsA("Model") then
                    pcall(function()
                        R.SellTower:InvokeServer(obj)
                        sold = sold + 1
                    end)
                    task.wait(0.1)
                end
            end
        end
        battleStatus.Text = ("Продано: %d"):format(sold)
    end)
end)

local function getCurrentCoins()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return 0 end
    for _, gui in ipairs(pg:GetChildren()) do
        if gui:IsA("ScreenGui") and gui.Enabled then
            for _, txt in ipairs(gui:GetDescendants()) do
                if txt:IsA("TextLabel") and txt.Visible then
                    if string.find(txt.Name, "Coin") or string.find(txt.Text, "%$") then
                        local num = string.match(txt.Text, "(%d+)")
                        if num then return tonumber(num) end
                    end
                end
            end
        end
    end
    return 0
end

task.spawn(function()
    while task.wait(2) do
        if Settings.AutoUpgrade then
            pcall(function()
                local coins = getCurrentCoins()
                if coins >= 100 then
                    local towersFolder = Workspace:FindFirstChild("Towers") or Workspace:FindFirstChild("PlacedTowers") or Workspace
                    local upgraded = false
                    for _, model in ipairs(towersFolder:GetChildren()) do
                        if model:IsA("Model") and model.Name ~= "BasicSorcerer" then
                            local ok = pcall(function() R.UpgradeTower:InvokeServer(model) end)
                            if ok then
                                upgraded = true
                                task.wait(0.5)
                                break
                            end
                        end
                    end
                    if upgraded then
                        battleStatus.Text = "Прокачал башню! (Баланс: " .. coins .. ")"
                    end
                else
                    battleStatus.Text = "Жду деньги на прокачку (" .. coins .. ")"
                end
            end)
        end
    end
end)

-- ============ ПЕНЬЯТА ============
local pinataRejoinCooldown = 0
local pinataLastState = ""

local function getPinataTimerGui()
    local info = Workspace:FindFirstChild("PinataInfo")
    if not info then return nil end
    local rushInfo = info:FindFirstChild("PinataRushInfo")
    if not rushInfo then return nil end
    local timer = rushInfo:FindFirstChild("Timer")
    if timer then
        local bbGui = timer:FindFirstChild("BillboardGui")
        if bbGui and bbGui:FindFirstChild("Title") then return bbGui.Title end
    end
    return nil
end

local function isPinataActive()
    local tpFolder = Workspace:FindFirstChild("PinataTeleporters")
    if tpFolder and #tpFolder:GetChildren() > 0 then return true end
    local timerLabel = getPinataTimerGui()
    if not timerLabel then return false end
    local text = string.lower(timerLabel.Text or "")
    if string.find(text, "next") or string.find(text, "in:") then return false end
    if string.find(text, "open") then return true end
    return false
end

local function doPinataRejoin()
    local mode = Settings.PinataRejoinMode or "Teleport (новый сервер)"
    local minP = tonumber(Settings.PinataMinPlayers) or 15
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local ptGui = pg and pg:FindFirstChild("PinataTeleport")

    if isInPortalWait() then
        local leaveBtn = ptGui:FindFirstChild("Leave", true)
        if leaveBtn then pcall(function() forceClick(leaveBtn) end) else if R.Leave then pcall(function() R.Leave:FireServer() end) end end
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
        teleportToFullServer(minP)
        return true
    end
    return false
end

local function tryPortalHop()
    if not isInPortalWait() then return false end
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local ptGui = pg:FindFirstChild("PinataTeleport")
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
        if leaveBtn then pcall(function() forceClick(leaveBtn) end) else if R.Leave then pcall(function() R.Leave:FireServer() end) end end
        task.wait(1)
        if enterPortal(best) then return true end
    end
    return false
end

task.spawn(function()
    while task.wait(1) do
        pcall(function()
            if not pinataAutoState then
                if pinataLastState ~= "off" then
                    pinataStatus.Text = "Выключено"
                    pinataLastState = "off"
                end
                return
            end
            local now = tick()
            local minP = tonumber(Settings.PinataMinPlayers) or 15
            local pcount = #Players:GetPlayers()

            if not isInLobby() then
                if pinataLastState ~= "in_match" then
                    pinataStatus.Text = "В матче (ожидание лобби)"
                    pinataLastState = "in_match"
                end
                return
            end
            if not isPinataActive() then
                local timerLabel = getPinataTimerGui()
                local txt = timerLabel and timerLabel.Text or "Жду ивент (нет порталов)"
                if pinataLastState ~= txt then
                    pinataStatus.Text = txt
                    pinataLastState = txt
                end
                return
            end
            local tpFolder = Workspace:FindFirstChild("PinataTeleporters")
            if not tpFolder or #tpFolder:GetChildren() == 0 then
                if pinataLastState ~= "wait_portals" then
                    pinataStatus.Text = "Ивент активен, жду порталы..."
                    pinataLastState = "wait_portals"
                end
                return
            end
            if isInPortalWait() then
                if tryPortalHop() then
                    pinataStatus.Text = "Прыжок в другой портал..."
                    task.wait(2)
                    return
                end
                local pg = LocalPlayer:FindFirstChild("PlayerGui")
                local ptGui = pg:FindFirstChild("PinataTeleport")
                local progressBar = ptGui:FindFirstChild("ProgressBar", true)
                local timerLbl = progressBar and progressBar:FindFirstChild("Title")
                local txt = timerLbl and timerLbl.Text or "..."
                pinataStatus.Text = "В портале: " .. txt
                pinataLastState = "in_portal"
                return
            end
            local bestPortal, bestCount = getBestPortal()
            if not bestPortal or bestCount == 0 then
                if pinataLastState ~= "wait_players" then
                    pinataStatus.Text = "Жду игроков в порталах..."
                    pinataLastState = "wait_players"
                end
                if autoRejoinState and pcount < minP and now > pinataRejoinCooldown then
                    pinataRejoinCooldown = now + 30
                    pinataStatus.Text = ("Реджойн (%d/%d игр.)..."):format(pcount, minP)
                    doPinataRejoin()
                    task.wait(10)
                end
                return
            end
            if pinataLastState ~= "entering" then
                pinataStatus.Text = ("Вход (%d игр.)..."):format(bestCount)
                pinataLastState = "entering"
            end
            if enterPortal(bestPortal) then
                showToast("Пеньята", "Успешный вход!", Color3.fromRGB(100, 255, 100))
                pinataStatus.Text = "Успешно зашли!"
            else
                pinataStatus.Text = "Ошибка входа, ищу портал заново..."
                task.wait(1)
            end
            pinataLastState = ""
        end)
    end
end)

-- ============ АНТИ-АФК / МАТЧ / КЛЕЙМ ============
local function forceClick(btn)
    if not btn then return end
    if firesignal then
        pcall(firesignal, btn.MouseButton1Click)
        pcall(firesignal, btn.Activated)
    end
    if getconnections then
        local conns = getconnections(btn.MouseButton1Click)
        for _, c in ipairs(conns) do pcall(c.Fire) end
    end
    pcall(function() btn:Click() end)
end

local MatchEnded = false
local function handleMatchEnd()
    if MatchEnded then return end
    MatchEnded = true

    task.spawn(function()
        local endScreen = nil
        for i = 1, 10 do
            local gameGui = LocalPlayer.PlayerGui:FindFirstChild("GameGui")
            endScreen = gameGui and gameGui:FindFirstChild("EndScreen")
            if endScreen and endScreen.Visible then break end
            task.wait(1)
        end

        if not endScreen or not endScreen.Visible then MatchEnded = false return end

        task.wait(1.5)
        local isVictory = false
        for _, v in ipairs(endScreen:GetDescendants()) do
            if v:IsA("TextLabel") and string.find(string.lower(v.Text), "victory") then isVictory = true break end
        end

        task.spawn(function() sendMatchWebhook(isVictory, endScreen) end)

        if Settings.AutoPlayState and not Settings.AutoLeaveState then
            local replayBtn = endScreen:FindFirstChild("Replay", true)
            if replayBtn then
                for i = 1, 5 do
                    forceClick(replayBtn)
                    task.wait(0.5)
                    if not endScreen.Visible then break end
                end
                task.wait(5)
                MatchEnded = false
                return
            end
        end

        if Settings.AutoLeaveState then
            local exitBtn = endScreen:FindFirstChild("Exit", true)
            if exitBtn then
                for i = 1, 5 do
                    forceClick(exitBtn)
                    task.wait(0.5)
                    if not endScreen.Visible then break end
                end
            else
                if R.Leave then pcall(function() R.Leave:FireServer() end) end
            end

            task.wait(5)
            if Settings.AutoPlayState then
                local mapEntry = Workspace:FindFirstChild("DisasterEntry") or Workspace:FindFirstChild("CullingEntry") or Workspace:FindFirstChild("EndlessGauntlet")
                if mapEntry then
                    local part = mapEntry:FindFirstChildWhichIsA("BasePart")
                    local prompt = mapEntry:FindFirstChildWhichIsA("ProximityPrompt", true)
                    if part then
                        teleportTo(part.Position)
                        task.wait(1)
                        if prompt then
                            pcall(function() prompt:InputHoldBegin(); task.wait(1.5); prompt:InputHoldEnd() end)
                            if fireproximityprompt then pcall(fireproximityprompt, prompt) end
                        end
                    end
                end
            end
        end
        task.wait(3)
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
        for i = 1, 20 do pcall(function() R.ClaimGift:InvokeServer(i) end); task.wait(0.05) end
    end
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

-- ============ [NEW v8.3] AUTO COLLECT LOOT LOOP ============
task.spawn(function()
    while task.wait(2) do
        pcall(function()
            if Settings.AutoCollectLoot and not isCollectingLoot then
                local folder = getLootFolder()
                if folder and #folder:GetChildren() > 0 then
                    isCollectingLoot = true
                    local n = collectAllLoot()
                    if n > 0 and lootStatus then
                        lootStatus.Text = "Авто-собрано: " .. n
                    end
                    isCollectingLoot = false
                end
            end
        end)
    end
end)

-- ============ [NEW v8.2] AUTO EXIT AFK LOOP ============
task.spawn(function()
    while task.wait(1) do
        pcall(function()
            if Settings.AutoExitAFK then
                local pg = LocalPlayer:FindFirstChild("PlayerGui")
                local sg = pg and pg:FindFirstChild("ScreenGui")
                if sg then
                    local f1 = sg:FindFirstChild("Frame")
                    local f2 = sg:FindFirstChild("Frame2")
                    local hasExit = (f1 and f1.Visible and f1:FindFirstChild("Exit"))
                                  or (f2 and f2.Visible and f2:FindFirstChild("Exit"))
                    if hasExit then
                        local did = exitAFKZone()
                        if did then
                            showToast("АФК", "Авто-выход сработал", Color3.fromRGB(100, 255, 100))
                            task.wait(2)
                        end
                    end
                end
            end
        end)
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
                        task.defer(clampMainFrame)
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
