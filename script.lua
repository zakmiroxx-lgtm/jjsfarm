--[[
    Potato Jujutsu Farm v3
    - Крестик закрывает меню
    - Плавающая кнопка открывает обратно (можно двигать)
    - Тогглы реально останавливаются
    - Кнопка ВЫКЛ ВСЁ
    - Крутки: несколько способов FireServer + клики по кнопкам
]]

local Players    = game:GetService("Players")
local RS         = game:GetService("ReplicatedStorage")
local UIS        = game:GetService("UserInputService")
local VIM        = game:GetService("VirtualInputManager")
local StarterGui = game:GetService("StarterGui")
local CoreGui    = game:GetService("CoreGui")
local GuiService = game:GetService("GuiService")

local LP   = Players.LocalPlayer
local Char = LP.Character or LP.CharacterAdded:Wait()
local HRP  = Char:WaitForChild("HumanoidRootPart")
local Hum  = Char:WaitForChild("Humanoid")

-- ===================== STATE =====================
local Alive = true
local Config = {
    AutoRollCubes   = false,
    AutoRollCasino  = false,
    AutoBuyRoll     = false,
    AutoPlace       = false,
    AutoOpen        = false,
    AutoEquipBest   = false,
    AutoRemoveWeak  = false,
    AutoUpgradePads = false,
    AutoSell        = false,
    AutoCollect     = false,
    AutoUpgradeConv = false,
    SpeedBoost      = false,
    InfJump         = false,
    AntiAFK         = true,
    StopOnCube      = "",
    StopOnMutation  = "",
    RollDelay       = 0.45,
    PlaceDelay      = 0.50,
    SellDelay       = 0.75,
    UpgradeDelay    = 0.95,
    SpeedValue      = 48,
}

local function notify(t)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "Potato Farm",
            Text = tostring(t),
            Duration = 3
        })
    end)
    print("[Potato]", t)
end

local function safeFire(remote, ...)
    if not remote or not Alive then return end
    pcall(function(...)
        if remote:IsA("RemoteEvent") then
            remote:FireServer(...)
        elseif remote:IsA("RemoteFunction") then
            remote:InvokeServer(...)
        end
    end, ...)
end

local function findRemotes(keywords)
    local list = {}
    for _, v in ipairs(RS:GetDescendants()) do
        if v:IsA("RemoteEvent") or v:IsA("RemoteFunction") then
            local n = v.Name:lower()
            for _, kw in ipairs(keywords) do
                if n:find(kw) then
                    table.insert(list, v)
                    break
                end
            end
        end
    end
    return list
end

local Remotes = {
    Roll    = findRemotes({"roll", "buyroll", "hatch", "spin", "gacha", "cube", "purchase", "buy"}),
    Casino  = findRemotes({"casino", "gamble", "premium", "special", "lucky", "gold"}),
    Place   = findRemotes({"place", "equip", "deploy", "pad", "setunit", "summon"}),
    Sell    = findRemotes({"sell", "sellall", "cashout", "sellenergy", "convert"}),
    Upgrade = findRemotes({"upgrade", "levelup", "conveyor", "upgradepad", "level"}),
    Collect = findRemotes({"collect", "claim", "carry", "energy", "pickup", "gather"}),
}

-- клик по GUI кнопкам (fallback когда ремоуты не находятся)
local function clickButtons(keywords)
    local pg = LP:FindFirstChild("PlayerGui")
    if not pg then return end
    for _, v in ipairs(pg:GetDescendants()) do
        if v:IsA("TextButton") or v:IsA("ImageButton") then
            local t = (v.Text or ""):lower()
            local n = v.Name:lower()
            for _, kw in ipairs(keywords) do
                if t:find(kw) or n:find(kw) then
                    pcall(function()
                        firesignal(v.MouseButton1Click)
                        if v.Activated then firesignal(v.Activated) end
                    end)
                    break
                end
            end
        end
    end
end

local function firePrompts(keywords)
    for _, v in ipairs(workspace:GetDescendants()) do
        if v:IsA("ProximityPrompt") or v:IsA("ClickDetector") then
            local n = (v.Name .. (v.Parent and v.Parent.Name or "")):lower()
            for _, kw in ipairs(keywords) do
                if n:find(kw) then
                    pcall(function()
                        if v:IsA("ProximityPrompt") then
                            fireproximityprompt(v)
                        else
                            fireclickdetector(v)
                        end
                    end)
                    break
                end
            end
        end
    end
end

-- ===================== ACTIONS =====================
local function shouldStop()
    local sc = Config.StopOnCube:lower()
    local sm = Config.StopOnMutation:lower()
    if sc == "" and sm == "" then return false end
    local function check(str)
        str = tostring(str):lower()
        if sc ~= "" and str:find(sc) then return true end
        if sm ~= "" and str:find(sm) then return true end
        return false
    end
    for _, o in ipairs(LP.Backpack:GetChildren()) do
        if check(o.Name) then return true end
    end
    if Char then
        for _, o in ipairs(Char:GetChildren()) do
            if check(o.Name) then return true end
        end
    end
    local pg = LP:FindFirstChild("PlayerGui")
    if pg then
        for _, v in ipairs(pg:GetDescendants()) do
            if (v:IsA("TextLabel") or v:IsA("TextButton")) and check(v.Text) then
                return true
            end
        end
    end
    return false
end

local function doRollCubes()
    if not Alive then return end
    if shouldStop() then
        Config.AutoRollCubes = false
        notify("СТОП: нужный куб/мутация")
        return
    end
    -- ремоуты
    for _, r in ipairs(Remotes.Roll) do
        safeFire(r)
        safeFire(r, 1)
        safeFire(r, "Roll")
        safeFire(r, "Buy")
        safeFire(r, "Cube")
        safeFire(r, "Hatch")
        safeFire(r, true)
        safeFire(r, "Normal")
    end
    -- GUI кнопки
    clickButtons({"roll", "крутить", "купить", "buy", "hatch", "open", "spin", "gacha"})
    -- промпты
    firePrompts({"roll", "cube", "hatch", "buy", "spin"})
end

local function doRollCasino()
    if not Alive then return end
    if shouldStop() then
        Config.AutoRollCasino = false
        notify("СТОП: нужный куб/мутация")
        return
    end
    for _, r in ipairs(Remotes.Casino) do
        safeFire(r)
        safeFire(r, 1)
        safeFire(r, "Casino")
        safeFire(r, "Gamble")
        safeFire(r, "Premium")
        safeFire(r, "Special")
        safeFire(r, true)
    end
    for _, r in ipairs(Remotes.Roll) do
        safeFire(r, "Casino")
        safeFire(r, "Premium")
        safeFire(r, "Special")
        safeFire(r, "Gold")
    end
    clickButtons({"casino", "premium", "special", "lucky", "gold", "казино"})
end

local function doPlace()
    if not Alive then return end
    for _, r in ipairs(Remotes.Place) do
        safeFire(r)
        safeFire(r, "Best")
        safeFire(r, true)
        safeFire(r, "Place")
        safeFire(r, "Equip")
    end
    clickButtons({"place", "equip", "best", "поставить", "экип"})
    firePrompts({"pad", "place", "slot", "open", "equip"})
end

local function doSell()
    if not Alive then return end
    for _, r in ipairs(Remotes.Sell) do
        safeFire(r)
        safeFire(r, "All")
        safeFire(r, true)
        safeFire(r, "Sell")
    end
    clickButtons({"sell", "продать", "sell all", "cashout"})
end

local function doUpgrade()
    if not Alive then return end
    for _, r in ipairs(Remotes.Upgrade) do
        safeFire(r)
        safeFire(r, "Conveyor")
        safeFire(r, "Pad")
        safeFire(r, 1)
        safeFire(r, "Upgrade")
    end
    clickButtons({"upgrade", "апгрейд", "level", "conveyor", "конвейер"})
end

local function doCollect()
    if not Alive then return end
    for _, r in ipairs(Remotes.Collect) do
        safeFire(r)
        safeFire(r, "Collect")
        safeFire(r, "Claim")
    end
    if HRP then
        for _, v in ipairs(workspace:GetDescendants()) do
            if v:IsA("BasePart") then
                local n = v.Name:lower()
                if (n:find("energy") or n:find("collect") or n:find("cash") or n:find("drop"))
                   and (HRP.Position - v.Position).Magnitude < 100 then
                    pcall(function()
                        HRP.CFrame = v.CFrame + Vector3.new(0, 3, 0)
                    end)
                    task.wait(0.1)
                end
            end
        end
    end
end

local function doEquipBest()
    if not Alive then return end
    for _, r in ipairs(Remotes.Place) do
        safeFire(r, "Best")
        safeFire(r, "EquipBest")
        safeFire(r, true, "Best")
    end
    clickButtons({"best", "equip best", "лучший"})
end

local function killAll()
    for k, v in pairs(Config) do
        if type(v) == "boolean" and k ~= "AntiAFK" then
            Config[k] = false
        end
    end
    notify("Всё выключено")
end

-- ===================== GUI =====================
local ScreenGui, MainFrame, OpenBtn, StatusLabel

local function destroyOld()
    for _, parent in ipairs({CoreGui, LP:FindFirstChild("PlayerGui")}) do
        if parent then
            local old = parent:FindFirstChild("PotatoJujutsuFarmV3")
            if old then old:Destroy() end
            local oldBtn = parent:FindFirstChild("PotatoOpenBtn")
            if oldBtn then oldBtn:Destroy() end
        end
    end
end

local function createOpenButton()
    local btnGui = Instance.new("ScreenGui")
    btnGui.Name = "PotatoOpenBtn"
    btnGui.ResetOnSpawn = false
    btnGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    pcall(function() btnGui.Parent = CoreGui end)
    if not btnGui.Parent then btnGui.Parent = LP:WaitForChild("PlayerGui") end

    local btn = Instance.new("TextButton")
    btn.Name = "Open"
    btn.Size = UDim2.new(0, 52, 0, 52)
    btn.Position = UDim2.new(0.92, 0, 0.35, 0)
    btn.BackgroundColor3 = Color3.fromRGB(255, 180, 40)
    btn.BorderSizePixel = 0
    btn.Text = "P"
    btn.TextColor3 = Color3.fromRGB(20, 20, 25)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 22
    btn.Active = true
    btn.Draggable = true
    btn.Parent = btnGui
    Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(40, 40, 50)
    stroke.Thickness = 2
    stroke.Parent = btn

    btn.MouseButton1Click:Connect(function()
        if MainFrame then
            MainFrame.Visible = not MainFrame.Visible
        end
    end)

    OpenBtn = btnGui
    return btnGui
end

local function createMainGUI()
    destroyOld()

    ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "PotatoJujutsuFarmV3"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    pcall(function() ScreenGui.Parent = CoreGui end)
    if not ScreenGui.Parent then ScreenGui.Parent = LP:WaitForChild("PlayerGui") end

    MainFrame = Instance.new("Frame")
    MainFrame.Name = "Main"
    MainFrame.Size = UDim2.new(0, 300, 0, 460)
    MainFrame.Position = UDim2.new(0.02, 0, 0.18, 0)
    MainFrame.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
    MainFrame.BorderSizePixel = 0
    MainFrame.Active = true
    MainFrame.Draggable = true
    MainFrame.Visible = true
    MainFrame.Parent = ScreenGui
    Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 12)

    -- Title bar
    local titleBar = Instance.new("Frame")
    titleBar.Size = UDim2.new(1, 0, 0, 36)
    titleBar.BackgroundColor3 = Color3.fromRGB(26, 26, 32)
    titleBar.BorderSizePixel = 0
    titleBar.Parent = MainFrame
    Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0, 12)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -40, 1, 0)
    title.Position = UDim2.new(0, 10, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "POTATO  |  JUJUTSU FARM v3"
    title.TextColor3 = Color3.fromRGB(255, 190, 70)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 14
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = titleBar

    -- Крестик
    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 32, 0, 32)
    closeBtn.Position = UDim2.new(1, -34, 0, 2)
    closeBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
    closeBtn.BorderSizePixel = 0
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.TextSize = 16
    closeBtn.Parent = titleBar
    Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 8)

    closeBtn.MouseButton1Click:Connect(function()
        MainFrame.Visible = false
        notify("Меню скрыто. Жми P справа чтобы открыть")
    end)

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -12, 1, -48)
    scroll.Position = UDim2.new(0, 6, 0, 42)
    scroll.BackgroundTransparency = 1
    scroll.ScrollBarThickness = 4
    scroll.CanvasSize = UDim2.new(0, 0, 0, 780)
    scroll.Parent = MainFrame

    local list = Instance.new("UIListLayout")
    list.Padding = UDim.new(0, 5)
    list.Parent = scroll

    local function section(text)
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1, -4, 0, 20)
        l.BackgroundTransparency = 1
        l.Text = text
        l.TextColor3 = Color3.fromRGB(255, 180, 60)
        l.Font = Enum.Font.GothamBold
        l.TextSize = 12
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.Parent = scroll
    end

    local toggleButtons = {}

    local function toggle(name, key, default)
        Config[key] = default
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -4, 0, 28)
        btn.BackgroundColor3 = default and Color3.fromRGB(35, 110, 55) or Color3.fromRGB(38, 38, 46)
        btn.BorderSizePixel = 0
        btn.Text = (default and "  [ВКЛ]  " or "  [ВЫКЛ] ") .. name
        btn.TextColor3 = Color3.fromRGB(235, 235, 240)
        btn.Font = Enum.Font.Gotham
        btn.TextSize = 12
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.Parent = scroll
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

        local function refresh()
            btn.BackgroundColor3 = Config[key] and Color3.fromRGB(35, 110, 55) or Color3.fromRGB(38, 38, 46)
            btn.Text = (Config[key] and "  [ВКЛ]  " or "  [ВЫКЛ] ") .. name
        end

        btn.MouseButton1Click:Connect(function()
            Config[key] = not Config[key]
            refresh()
        end)

        toggleButtons[key] = refresh
        return btn
    end

    local function textBox(placeholder, key)
        local box = Instance.new("TextBox")
        box.Size = UDim2.new(1, -4, 0, 26)
        box.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
        box.BorderSizePixel = 0
        box.PlaceholderText = placeholder
        box.Text = Config[key] or ""
        box.TextColor3 = Color3.fromRGB(230, 230, 235)
        box.PlaceholderColor3 = Color3.fromRGB(120, 120, 130)
        box.Font = Enum.Font.Gotham
        box.TextSize = 12
        box.ClearTextOnFocus = false
        box.Parent = scroll
        Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)
        box.FocusLost:Connect(function()
            Config[key] = box.Text
            notify("Фильтр: " .. key .. " = " .. box.Text)
        end)
    end

    section("── КРУТКИ ──")
    toggle("Авто-крутка кубов", "AutoRollCubes", false)
    toggle("Авто-крутка казика", "AutoRollCasino", false)
    toggle("Авто-покупка круток", "AutoBuyRoll", false)

    section("── СТОП КОГДА ВЫПАДЕТ ──")
    textBox("Имя куба (Cursed / Womb / ...)", "StopOnCube")
    textBox("Мутация (Diamond / Overflow)", "StopOnMutation")

    section("── ПЛОЩАДКА ──")
    toggle("Авто-установка", "AutoPlace", false)
    toggle("Авто-открытие", "AutoOpen", false)
    toggle("Авто-экип лучших", "AutoEquipBest", false)
    toggle("Убирать слабых", "AutoRemoveWeak", false)
    toggle("Апгрейд падов", "AutoUpgradePads", false)

    section("── ЭНЕРГИЯ / КОНВЕЙЕР ──")
    toggle("Авто-продажа", "AutoSell", false)
    toggle("Авто-сбор энергии", "AutoCollect", false)
    toggle("Апгрейд конвейера", "AutoUpgradeConv", false)

    section("── УТИЛИТЫ ──")
    toggle("Ускорение", "SpeedBoost", false)
    toggle("Беск. прыжок", "InfJump", false)
    toggle("Анти-АФК", "AntiAFK", true)

    -- ВЫКЛ ВСЁ
    local killBtn = Instance.new("TextButton")
    killBtn.Size = UDim2.new(1, -4, 0, 32)
    killBtn.BackgroundColor3 = Color3.fromRGB(160, 40, 40)
    killBtn.BorderSizePixel = 0
    killBtn.Text = "ВЫКЛ ВСЁ"
    killBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    killBtn.Font = Enum.Font.GothamBold
    killBtn.TextSize = 13
    killBtn.Parent = scroll
    Instance.new("UICorner", killBtn).CornerRadius = UDim.new(0, 6)
    killBtn.MouseButton1Click:Connect(function()
        killAll()
        for _, refresh in pairs(toggleButtons) do
            refresh()
        end
    end)

    StatusLabel = Instance.new("TextLabel")
    StatusLabel.Size = UDim2.new(1, -4, 0, 24)
    StatusLabel.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
    StatusLabel.BorderSizePixel = 0
    StatusLabel.Text = "статус: ждёт..."
    StatusLabel.TextColor3 = Color3.fromRGB(170, 170, 180)
    StatusLabel.Font = Enum.Font.Gotham
    StatusLabel.TextSize = 11
    StatusLabel.Parent = scroll
    Instance.new("UICorner", StatusLabel).CornerRadius = UDim.new(0, 6)

    createOpenButton()
    return ScreenGui
end

local function setStatus(t)
    if StatusLabel then StatusLabel.Text = "статус: " .. t end
end

createMainGUI()

-- ===================== LOOPS =====================
task.spawn(function()
    while Alive do
        task.wait(Config.RollDelay)
        if not Alive then break end
        if Config.AutoRollCubes or Config.AutoBuyRoll then
            setStatus("кручу кубы...")
            doRollCubes()
        end
        if Config.AutoRollCasino then
            setStatus("кручу казик...")
            doRollCasino()
        end
    end
end)

task.spawn(function()
    while Alive do
        task.wait(Config.PlaceDelay)
        if not Alive then break end
        if Config.AutoPlace or Config.AutoOpen then
            setStatus("ставлю / открываю...")
            doPlace()
        end
        if Config.AutoEquipBest then
            doEquipBest()
        end
    end
end)

task.spawn(function()
    while Alive do
        task.wait(Config.SellDelay)
        if not Alive then break end
        if Config.AutoSell then
            setStatus("продаю...")
            doSell()
        end
        if Config.AutoCollect then
            setStatus("собираю...")
            doCollect()
        end
    end
end)

task.spawn(function()
    while Alive do
        task.wait(Config.UpgradeDelay)
        if not Alive then break end
        if Config.AutoUpgradePads or Config.AutoUpgradeConv or Config.AutoRemoveWeak then
            setStatus("апгрейджу...")
            doUpgrade()
        end
    end
end)

task.spawn(function()
    while Alive do
        task.wait(0.4)
        if Config.SpeedBoost and Hum then
            Hum.WalkSpeed = Config.SpeedValue
        end
    end
end)

UIS.JumpRequest:Connect(function()
    if Alive and Config.InfJump and Hum then
        Hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

task.spawn(function()
    while Alive do
        task.wait(55)
        if Config.AntiAFK then
            pcall(function()
                VIM:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
                task.wait(0.08)
                VIM:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
            end)
        end
    end
end)

LP.CharacterAdded:Connect(function(c)
    Char = c
    HRP = c:WaitForChild("HumanoidRootPart")
    Hum = c:WaitForChild("Humanoid")
end)

notify("v3 загружен. Крестик скрывает, кнопка P открывает. ВЫКЛ ВСЁ гасит тогглы.")
print("Potato Jujutsu Farm v3 ready | absolute potato")
