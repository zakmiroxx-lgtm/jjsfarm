--[[
    Potato Jujutsu Farm v2
    Понятный GUI, разные типы круток, стоп по нужному кубу/мутации
    Работает в любом executor (Delta, Codex, Fluxus, Wave, KRNL...)
]]

local Players         = game:GetService("Players")
local RS              = game:GetService("ReplicatedStorage")
local UIS             = game:GetService("UserInputService")
local VIM             = game:GetService("VirtualInputManager")
local StarterGui      = game:GetService("StarterGui")
local RunService      = game:GetService("RunService")

local LP   = Players.LocalPlayer
local Char = LP.Character or LP.CharacterAdded:Wait()
local HRP  = Char:WaitForChild("HumanoidRootPart")
local Hum  = Char:WaitForChild("Humanoid")

-- ===================== НАСТРОЙКИ =====================
local Config = {
    -- Крутки
    AutoRollCubes     = false,   -- обычные кубы
    AutoRollCasino    = false,   -- казик / дорогие крутки
    AutoBuyRoll       = false,   -- покупать крутки автоматически

    -- Фильтры остановки
    StopOnCube        = "",      -- имя куба (частичное совпадение), пусто = не стопать
    StopOnMutation    = "",      -- мутация (Diamond, Overflow и т.д.)
    StopOnRarity      = "",      -- редкость если есть

    -- Площадка
    AutoPlace         = false,
    AutoOpen          = false,
    AutoEquipBest     = false,
    AutoRemoveWeak    = false,
    AutoUpgradePads   = false,

    -- Конвейер / энергия
    AutoSell          = false,
    AutoCollect       = false,
    AutoUpgradeConv   = false,

    -- Утилиты
    SpeedBoost        = false,
    InfJump           = false,
    AntiAFK           = true,

    -- Задержки (секунды)
    RollDelay         = 0.40,
    PlaceDelay        = 0.45,
    SellDelay         = 0.70,
    UpgradeDelay      = 0.90,
    SpeedValue        = 48,
}

-- Популярные названия кубов/мутаций (можно дописывать)
local KnownCubes = {
    "Cursed Womb", "Cursed Cube", "Sealed Cube", "Mahito", "Sukuna",
    "Domain", "Finger", "Honored", "Grade", "Special", "Rare", "Epic", "Legendary"
}
local KnownMutations = {
    "Normal", "Diamond", "Overflow", "Golden", "Rainbow", "Shiny", "Cursed", "Blood"
}

-- ===================== УТИЛИТЫ =====================
local function notify(text)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "Potato Farm",
            Text = tostring(text),
            Duration = 3.5
        })
    end)
    print("[Potato]", text)
end

local function safeFire(remote, ...)
    if not remote then return false end
    local ok = pcall(function(...)
        if remote:IsA("RemoteEvent") then
            remote:FireServer(...)
        elseif remote:IsA("RemoteFunction") then
            remote:InvokeServer(...)
        end
    end, ...)
    return ok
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

-- Сканируем ремоуты один раз
local Remotes = {
    Roll     = findRemotes({"roll", "buyroll", "hatch", "spin", "gacha", "cube", "purchase"}),
    Casino   = findRemotes({"casino", "gamble", "premium", "specialroll", "lucky"}),
    Place    = findRemotes({"place", "equip", "deploy", "pad", "setunit"}),
    Sell     = findRemotes({"sell", "sellall", "cashout", "sellenergy"}),
    Upgrade  = findRemotes({"upgrade", "levelup", "conveyor", "upgradepad"}),
    Collect  = findRemotes({"collect", "claim", "carry", "energy", "pickup"}),
}

notify(string.format("Ремоуты: Roll=%d Casino=%d Place=%d Sell=%d",
    #Remotes.Roll, #Remotes.Casino, #Remotes.Place, #Remotes.Sell))

-- ===================== ПРОВЕРКА СТОПА =====================
local function shouldStop()
    -- Простая проверка по инвентарю / последнему полученному (если игра пишет в чат или Value)
    local stopCube = Config.StopOnCube:lower()
    local stopMut  = Config.StopOnMutation:lower()
    if stopCube == "" and stopMut == "" then return false end

    -- Ищем в Backpack / Character / PlayerGui возможные индикаторы
    local function checkName(str)
        str = str:lower()
        if stopCube ~= "" and str:find(stopCube) then return true end
        if stopMut  ~= "" and str:find(stopMut)  then return true end
        return false
    end

    for _, obj in ipairs(LP.Backpack:GetChildren()) do
        if checkName(obj.Name) then return true end
    end
    if Char then
        for _, obj in ipairs(Char:GetChildren()) do
            if checkName(obj.Name) then return true end
        end
    end
    -- PlayerGui иногда показывает последний дроп
    local pg = LP:FindFirstChild("PlayerGui")
    if pg then
        for _, v in ipairs(pg:GetDescendants()) do
            if v:IsA("TextLabel") or v:IsA("TextButton") then
                if checkName(v.Text or "") then return true end
            end
        end
    end
    return false
end

-- ===================== ДЕЙСТВИЯ =====================
local function doRollCubes()
    if shouldStop() then
        Config.AutoRollCubes = false
        notify("СТОП: найден нужный куб/мутация")
        return
    end
    for _, r in ipairs(Remotes.Roll) do
        safeFire(r)
        safeFire(r, 1)
        safeFire(r, "Roll")
        safeFire(r, "Buy")
        safeFire(r, "Cube")
    end
end

local function doRollCasino()
    if shouldStop() then
        Config.AutoRollCasino = false
        notify("СТОП: найден нужный куб/мутация")
        return
    end
    for _, r in ipairs(Remotes.Casino) do
        safeFire(r)
        safeFire(r, 1)
        safeFire(r, "Casino")
        safeFire(r, "Gamble")
        safeFire(r, "Premium")
    end
    -- иногда казик сидит в тех же ремоутах
    for _, r in ipairs(Remotes.Roll) do
        safeFire(r, "Casino")
        safeFire(r, "Special")
        safeFire(r, "Premium")
    end
end

local function doPlace()
    for _, r in ipairs(Remotes.Place) do
        safeFire(r)
        safeFire(r, "Best")
        safeFire(r, true)
        safeFire(r, "Place")
    end
    -- кликаем пады
    for _, v in ipairs(workspace:GetDescendants()) do
        if v:IsA("ProximityPrompt") or v:IsA("ClickDetector") then
            local n = (v.Name .. (v.Parent and v.Parent.Name or "")):lower()
            if n:find("pad") or n:find("place") or n:find("slot") or n:find("open") then
                pcall(function()
                    if v:IsA("ProximityPrompt") then
                        fireproximityprompt(v)
                    else
                        fireclickdetector(v)
                    end
                end)
            end
        end
    end
end

local function doSell()
    for _, r in ipairs(Remotes.Sell) do
        safeFire(r)
        safeFire(r, "All")
        safeFire(r, true)
        safeFire(r, "Sell")
    end
end

local function doUpgrade()
    for _, r in ipairs(Remotes.Upgrade) do
        safeFire(r)
        safeFire(r, "Conveyor")
        safeFire(r, "Pad")
        safeFire(r, 1)
        safeFire(r, "Upgrade")
    end
end

local function doCollect()
    for _, r in ipairs(Remotes.Collect) do
        safeFire(r)
        safeFire(r, "Collect")
        safeFire(r, "Claim")
    end
    for _, v in ipairs(workspace:GetDescendants()) do
        if v:IsA("BasePart") then
            local n = v.Name:lower()
            if (n:find("energy") or n:find("collect") or n:find("cash") or n:find("drop")) 
               and (HRP.Position - v.Position).Magnitude < 90 then
                HRP.CFrame = v.CFrame + Vector3.new(0, 3, 0)
                task.wait(0.12)
            end
        end
    end
end

local function doEquipBest()
    for _, r in ipairs(Remotes.Place) do
        safeFire(r, "Best")
        safeFire(r, "EquipBest")
        safeFire(r, true, "Best")
    end
end

-- ===================== GUI =====================
local function createGUI()
    local old = game:GetService("CoreGui"):FindFirstChild("PotatoJujutsuFarmV2")
        or LP.PlayerGui:FindFirstChild("PotatoJujutsuFarmV2")
    if old then old:Destroy() end

    local gui = Instance.new("ScreenGui")
    gui.Name = "PotatoJujutsuFarmV2"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    pcall(function() gui.Parent = game:GetService("CoreGui") end)
    if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

    local main = Instance.new("Frame")
    main.Size = UDim2.new(0, 310, 0, 480)
    main.Position = UDim2.new(0.015, 0, 0.18, 0)
    main.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
    main.BorderSizePixel = 0
    main.Active = true
    main.Draggable = true
    main.Parent = gui
    Instance.new("UICorner", main).CornerRadius = UDim.new(0, 12)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 38)
    title.BackgroundColor3 = Color3.fromRGB(26, 26, 32)
    title.BorderSizePixel = 0
    title.Text = "POTATO  |  JUJUTSU FARM v2"
    title.TextColor3 = Color3.fromRGB(255, 190, 70)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 15
    title.Parent = main
    Instance.new("UICorner", title).CornerRadius = UDim.new(0, 12)

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -14, 1, -50)
    scroll.Position = UDim2.new(0, 7, 0, 44)
    scroll.BackgroundTransparency = 1
    scroll.ScrollBarThickness = 5
    scroll.CanvasSize = UDim2.new(0, 0, 0, 820)
    scroll.Parent = main

    local list = Instance.new("UIListLayout")
    list.Padding = UDim.new(0, 6)
    list.Parent = scroll

    local function section(text)
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1, -4, 0, 22)
        l.BackgroundTransparency = 1
        l.Text = text
        l.TextColor3 = Color3.fromRGB(255, 180, 60)
        l.Font = Enum.Font.GothamBold
        l.TextSize = 13
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.Parent = scroll
        return l
    end

    local function toggle(name, key, default)
        Config[key] = default
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -4, 0, 30)
        btn.BackgroundColor3 = default and Color3.fromRGB(35, 110, 55) or Color3.fromRGB(38, 38, 46)
        btn.BorderSizePixel = 0
        btn.Text = (default and "  [ВКЛ]  " or "  [ВЫКЛ] ") .. name
        btn.TextColor3 = Color3.fromRGB(235, 235, 240)
        btn.Font = Enum.Font.Gotham
        btn.TextSize = 13
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.Parent = scroll
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

        btn.MouseButton1Click:Connect(function()
            Config[key] = not Config[key]
            btn.BackgroundColor3 = Config[key] and Color3.fromRGB(35, 110, 55) or Color3.fromRGB(38, 38, 46)
            btn.Text = (Config[key] and "  [ВКЛ]  " or "  [ВЫКЛ] ") .. name
        end)
        return btn
    end

    local function textBox(placeholder, key)
        local box = Instance.new("TextBox")
        box.Size = UDim2.new(1, -4, 0, 28)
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
            notify("Фильтр обновлён: " .. key .. " = " .. box.Text)
        end)
        return box
    end

    -- Секции
    section("── КРУТКИ ──")
    toggle("Авто-крутка кубов", "AutoRollCubes", false)
    toggle("Авто-крутка казика", "AutoRollCasino", false)
    toggle("Авто-покупка круток", "AutoBuyRoll", false)

    section("── СТОП КОГДА ВЫПАДЕТ ──")
    textBox("Имя куба (например Cursed Womb)", "StopOnCube")
    textBox("Мутация (Diamond / Overflow / ...)", "StopOnMutation")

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

    local status = Instance.new("TextLabel")
    status.Name = "StatusLabel"
    status.Size = UDim2.new(1, -4, 0, 26)
    status.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
    status.BorderSizePixel = 0
    status.Text = "статус: ждёт..."
    status.TextColor3 = Color3.fromRGB(170, 170, 180)
    status.Font = Enum.Font.Gotham
    status.TextSize = 12
    status.Parent = scroll
    Instance.new("UICorner", status).CornerRadius = UDim.new(0, 6)

    return gui, status
end

local gui, statusLabel = createGUI()

local function setStatus(t)
    if statusLabel then statusLabel.Text = "статус: " .. t end
end

-- ===================== ЦИКЛЫ =====================
task.spawn(function()
    while task.wait(Config.RollDelay) do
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
    while task.wait(Config.PlaceDelay) do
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
    while task.wait(Config.SellDelay) do
        if Config.AutoSell then
            setStatus("продаю...")
            doSell()
        end
        if Config.AutoCollect then
            setStatus("собираю энергию...")
            doCollect()
        end
    end
end)

task.spawn(function()
    while task.wait(Config.UpgradeDelay) do
        if Config.AutoUpgradePads or Config.AutoUpgradeConv or Config.AutoRemoveWeak then
            setStatus("апгрейджу...")
            doUpgrade()
        end
    end
end)

task.spawn(function()
    while task.wait(0.4) do
        if Config.SpeedBoost and Hum then
            Hum.WalkSpeed = Config.SpeedValue
        end
    end
end)

UIS.JumpRequest:Connect(function()
    if Config.InfJump and Hum then
        Hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

task.spawn(function()
    while task.wait(55) do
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

notify("Potato Farm v2 загружен. Включай нужные тогглы.")
print("Potato Jujutsu Farm v2 ready | absolute potato")
