-- Potato Jujutsu Farm v1 | standalone | no key
-- Lua / Roblox executor (Delta, Codex, Fluxus, Wave, KRNL, etc.)
-- Features: Auto Roll, Auto Buy Roll, Auto Place, Auto Open, Auto Sell,
--           Auto Equip Best, Auto Upgrade Placed, Auto Remove Weak,
--           Auto Conveyor Upgrade, Auto Collect/Carry Energy, Speed, Inf Jump, Anti-AFK

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local VIM = game:GetService("VirtualInputManager")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")

local LP = Players.LocalPlayer
local Char = LP.Character or LP.CharacterAdded:Wait()
local HRP = Char:WaitForChild("HumanoidRootPart")
local Hum = Char:WaitForChild("Humanoid")

-- ===================== STATE =====================
local Flags = {
    AutoRoll = false,
    AutoBuyRoll = false,
    AutoPlace = false,
    AutoOpen = false,
    AutoSell = false,
    AutoEquipBest = false,
    AutoUpgradePlaced = false,
    AutoRemoveWeak = false,
    AutoUpgradeConveyor = false,
    AutoCarry = false,
    Speed = false,
    InfJump = false,
    AntiAFK = true,
}

local Settings = {
    RollDelay = 0.35,
    PlaceDelay = 0.4,
    SellDelay = 0.6,
    UpgradeDelay = 0.8,
    SpeedValue = 45,
    KeepCashAbove = 0,
    RemoveBelowLevel = 0,
}

-- ===================== UTILS =====================
local function notify(msg)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "Potato Farm",
            Text = tostring(msg),
            Duration = 3
        })
    end)
    print("[Potato]", msg)
end

local function safeFire(remote, ...)
    if not remote then return end
    local ok, err = pcall(function(...)
        if remote:IsA("RemoteEvent") then
            remote:FireServer(...)
        elseif remote:IsA("RemoteFunction") then
            remote:InvokeServer(...)
        end
    end, ...)
    return ok
end

local function findRemotes(root, keywords)
    local found = {}
    local function scan(obj)
        for _, v in ipairs(obj:GetDescendants()) do
            if v:IsA("RemoteEvent") or v:IsA("RemoteFunction") then
                local n = v.Name:lower()
                for _, kw in ipairs(keywords) do
                    if n:find(kw) then
                        table.insert(found, v)
                        break
                    end
                end
            end
        end
    end
    scan(root)
    return found
end

-- Common remote name patterns for this genre of tycoon/farm games
local RollRemotes   = findRemotes(RS, {"roll", "buyroll", "buy_cube", "hatch", "spin", "gacha", "open_cube", "purchasecube"})
local PlaceRemotes  = findRemotes(RS, {"place", "equip", "deploy", "pad", "setunit", "placeunit"})
local SellRemotes   = findRemotes(RS, {"sell", "sellall", "sell_unit", "sellenergy", "cashout"})
local UpgradeRemotes= findRemotes(RS, {"upgrade", "levelup", "upgradepad", "upgradeunit", "conveyor"})
local CollectRemotes= findRemotes(RS, {"collect", "claim", "carry", "energy", "pickup"})
local IndexRemotes  = findRemotes(RS, {"index", "claimindex", "reward", "daily"})

notify("Remotes scanned | Roll:"..#RollRemotes.." Place:"..#PlaceRemotes.." Sell:"..#SellRemotes)

-- ===================== CORE LOOPS =====================
local function doRoll()
    for _, r in ipairs(RollRemotes) do
        safeFire(r)
        safeFire(r, 1)
        safeFire(r, "Roll")
        safeFire(r, "Buy")
    end
end

local function doPlace()
    for _, r in ipairs(PlaceRemotes) do
        safeFire(r)
        safeFire(r, "Best")
        safeFire(r, true)
    end
    -- also try clicking free pads via proximity / click detectors
    for _, v in ipairs(workspace:GetDescendants()) do
        if v:IsA("ClickDetector") or v:IsA("ProximityPrompt") then
            local n = v.Name:lower() .. (v.Parent and v.Parent.Name:lower() or "")
            if n:find("pad") or n:find("place") or n:find("slot") then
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
    for _, r in ipairs(SellRemotes) do
        safeFire(r)
        safeFire(r, "All")
        safeFire(r, true)
    end
end

local function doUpgrade()
    for _, r in ipairs(UpgradeRemotes) do
        safeFire(r)
        safeFire(r, "Conveyor")
        safeFire(r, "Pad")
        safeFire(r, 1)
    end
end

local function doCollect()
    for _, r in ipairs(CollectRemotes) do
        safeFire(r)
    end
    -- walk to energy drops / collection points
    for _, v in ipairs(workspace:GetDescendants()) do
        if v:IsA("BasePart") and (v.Name:lower():find("energy") or v.Name:lower():find("collect") or v.Name:lower():find("cash")) then
            if (HRP.Position - v.Position).Magnitude < 80 then
                HRP.CFrame = v.CFrame + Vector3.new(0, 3, 0)
                task.wait(0.15)
            end
        end
    end
end

local function doEquipBest()
    for _, r in ipairs(PlaceRemotes) do
        safeFire(r, "Best")
        safeFire(r, "EquipBest")
        safeFire(r, true, "Best")
    end
end

-- ===================== GUI =====================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "PotatoJujutsuFarm"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() ScreenGui.Parent = game:GetService("CoreGui") end)
if not ScreenGui.Parent then ScreenGui.Parent = LP:WaitForChild("PlayerGui") end

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 280, 0, 420)
Main.Position = UDim2.new(0.02, 0, 0.2, 0)
Main.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.Parent = ScreenGui

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 10)
UICorner.Parent = Main

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 36)
Title.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
Title.BorderSizePixel = 0
Title.Text = "POTATO  |  JUJUTSU FARM"
Title.TextColor3 = Color3.fromRGB(255, 200, 80)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 14
Title.Parent = Main

local TitleCorner = Instance.new("UICorner")
TitleCorner.CornerRadius = UDim.new(0, 10)
TitleCorner.Parent = Title

local Scroll = Instance.new("ScrollingFrame")
Scroll.Size = UDim2.new(1, -12, 1, -48)
Scroll.Position = UDim2.new(0, 6, 0, 42)
Scroll.BackgroundTransparency = 1
Scroll.ScrollBarThickness = 4
Scroll.CanvasSize = UDim2.new(0, 0, 0, 520)
Scroll.Parent = Main

local List = Instance.new("UIListLayout")
List.Padding = UDim.new(0, 6)
List.Parent = Scroll

local function makeToggle(name, flagKey, default)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -4, 0, 32)
    btn.BackgroundColor3 = default and Color3.fromRGB(40, 120, 60) or Color3.fromRGB(40, 40, 48)
    btn.BorderSizePixel = 0
    btn.Text = (default and "[ON]  " or "[OFF] ") .. name
    btn.TextColor3 = Color3.fromRGB(240, 240, 240)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 13
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.Parent = Scroll

    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 6)
    c.Parent = btn

    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 10)
    pad.Parent = btn

    Flags[flagKey] = default
    btn.MouseButton1Click:Connect(function()
        Flags[flagKey] = not Flags[flagKey]
        btn.BackgroundColor3 = Flags[flagKey] and Color3.fromRGB(40, 120, 60) or Color3.fromRGB(40, 40, 48)
        btn.Text = (Flags[flagKey] and "[ON]  " or "[OFF] ") .. name
    end)
    return btn
end

makeToggle("Auto Roll", "AutoRoll", false)
makeToggle("Auto Buy Roll", "AutoBuyRoll", false)
makeToggle("Auto Place", "AutoPlace", false)
makeToggle("Auto Open / Hatch", "AutoOpen", false)
makeToggle("Auto Sell", "AutoSell", false)
makeToggle("Auto Equip Best", "AutoEquipBest", false)
makeToggle("Auto Upgrade Placed", "AutoUpgradePlaced", false)
makeToggle("Auto Remove Weak", "AutoRemoveWeak", false)
makeToggle("Auto Upgrade Conveyor", "AutoUpgradeConveyor", false)
makeToggle("Auto Carry / Collect", "AutoCarry", false)
makeToggle("Speed Boost", "Speed", false)
makeToggle("Infinite Jump", "InfJump", false)
makeToggle("Anti AFK", "AntiAFK", true)

local Status = Instance.new("TextLabel")
Status.Size = UDim2.new(1, -4, 0, 28)
Status.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
Status.BorderSizePixel = 0
Status.Text = "status: idle"
Status.TextColor3 = Color3.fromRGB(180, 180, 190)
Status.Font = Enum.Font.Gotham
Status.TextSize = 12
Status.Parent = Scroll
Instance.new("UICorner", Status).CornerRadius = UDim.new(0, 6)

-- ===================== MAIN LOOPS =====================
task.spawn(function()
    while task.wait(Settings.RollDelay) do
        if Flags.AutoRoll or Flags.AutoBuyRoll then
            Status.Text = "status: rolling..."
            doRoll()
        end
    end
end)

task.spawn(function()
    while task.wait(Settings.PlaceDelay) do
        if Flags.AutoPlace or Flags.AutoOpen then
            Status.Text = "status: placing / opening..."
            doPlace()
        end
        if Flags.AutoEquipBest then
            doEquipBest()
        end
    end
end)

task.spawn(function()
    while task.wait(Settings.SellDelay) do
        if Flags.AutoSell then
            Status.Text = "status: selling..."
            doSell()
        end
        if Flags.AutoCarry then
            doCollect()
        end
    end
end)

task.spawn(function()
    while task.wait(Settings.UpgradeDelay) do
        if Flags.AutoUpgradePlaced or Flags.AutoUpgradeConveyor or Flags.AutoRemoveWeak then
            Status.Text = "status: upgrading..."
            doUpgrade()
        end
    end
end)

-- Speed
task.spawn(function()
    while task.wait(0.5) do
        if Flags.Speed and Hum then
            Hum.WalkSpeed = Settings.SpeedValue
        end
    end
end)

-- Inf Jump
UIS.JumpRequest:Connect(function()
    if Flags.InfJump and Hum then
        Hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

-- Anti AFK
task.spawn(function()
    while task.wait(60) do
        if Flags.AntiAFK then
            pcall(function()
                VIM:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
                task.wait(0.1)
                VIM:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
            end)
        end
    end
end)

-- Character respawn support
LP.CharacterAdded:Connect(function(c)
    Char = c
    HRP = c:WaitForChild("HumanoidRootPart")
    Hum = c:WaitForChild("Humanoid")
end)

notify("Potato Farm loaded. Toggle what you need.")
print("Potato Jujutsu Farm ready | absolute potato")
