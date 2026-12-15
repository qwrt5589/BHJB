-- ============================================================
-- PUNCHEVENT 无差别攻击 + 背后锁定 / 脚下 5 米（互斥）
-- ============================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local LP = Players.LocalPlayer
local PUNCHEVENT = ReplicatedStorage:WaitForChild("MainEvents"):WaitForChild("PUNCHEVENT")

-- ---------- 配置 ----------
local CONFIG = {
    Arg1      = 1,
    Arg3      = 502.23201513290405,
    Arg4      = 1,

    AOE_Radius        = 18,
    AOE_CheckInterval = 0.12,

    BehindOffset      = 3,     -- 背后多少 studs
    UnderOffset       = 5,     -- 脚下多少 studs

    BackgroundURL               = "https://raw.githubusercontent.com/qwrt5589/eododo/bc3b713225ea3946ab269b7fab23d076942fa733/image_download_1790408392982.png",
    BackgroundImageTransparency = 0.15,
    BackgroundOverlayTransparency = 0.55,
}

-- ---------- 状态 ----------
local aoeOn = false
local aoeRunning = false
local aoeToken = 0

local selectedPlayer = nil
local tpMode = nil          -- nil | "behind" | "under"
local tpConn = nil

-- ============================================================
-- 配色
-- ============================================================
local bg      = Color3.fromRGB(250, 250, 252)
local card    = Color3.fromRGB(238, 240, 244)
local field   = Color3.fromRGB(244, 245, 248)
local text    = Color3.fromRGB(34, 36, 42)
local textDim = Color3.fromRGB(130, 134, 142)
local border  = Color3.fromRGB(210, 213, 220)
local green   = Color3.fromRGB(76, 190, 120)
local red     = Color3.fromRGB(220, 90, 100)
local blue    = Color3.fromRGB(70, 130, 220)

local function corner(o, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 8)
    c.Parent = o
end

local function stroke(o, col, thick, trans)
    local s = Instance.new("UIStroke")
    s.Color = col or border
    s.Thickness = thick or 1
    s.Transparency = trans or 0
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = o
end

local function getMount()
    if gethui then
        local ok, h = pcall(gethui)
        if ok and h then return h end
    end
    return game:GetService("CoreGui")
end

local function getExternalImage(url)
    if not url then return nil end
    if url:match("^rbxasset") then return url end
    local ok, result = pcall(function()
        if type(getcustomasset) == "function" and type(writefile) == "function" then
            local hash = tostring(#url) .. tostring(os.time())
            local fileName = "LuminuxCache_" .. hash .. ".png"
            local okReq, body = pcall(function()
                return game:HttpGet(url, true)
            end)
            if okReq and body then
                pcall(function()
                    if type(isfolder) == "function" and type(makefolder) == "function" then
                        if not isfolder("LuminuxCache") then makefolder("LuminuxCache") end
                        fileName = "LuminuxCache/" .. fileName
                    end
                    writefile(fileName, body)
                end)
                local okAsset, asset = pcall(function()
                    return getcustomasset(fileName)
                end)
                if okAsset and asset then return asset end
            end
        end
        return url
    end)
    if ok and result then return result end
    return url
end

-- ============================================================
-- UI（460 × 410）
-- ============================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "PunchEventController"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.IgnoreGuiInset = true
pcall(function() ScreenGui.Parent = getMount() end)
if not ScreenGui.Parent then
    ScreenGui.Parent = LP:WaitForChild("PlayerGui")
end

local win = Instance.new("Frame")
win.Size = UDim2.new(0, 460, 0, 410)
win.Position = UDim2.new(0.5, -230, 0.5, -205)
win.BackgroundColor3 = bg
win.BackgroundTransparency = 1
win.BorderSizePixel = 0
win.Active = true
win.Parent = ScreenGui
corner(win, 14)
stroke(win, border, 1)

local winScale = Instance.new("UIScale")
winScale.Parent = win

local function updateScale()
    local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
    local sx = (vp.X - 40) / 460
    local sy = (vp.Y - 40) / 410
    winScale.Scale = math.clamp(math.min(sx, sy), 0.35, 1.1)
end
updateScale()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)

local bgImage = Instance.new("ImageLabel")
bgImage.Size = UDim2.new(1, 0, 1, 0)
bgImage.BackgroundTransparency = 1
bgImage.Image = ""
bgImage.ScaleType = Enum.ScaleType.Crop
bgImage.ImageTransparency = CONFIG.BackgroundImageTransparency
bgImage.ZIndex = 0
bgImage.Parent = win
corner(bgImage, 14)

local bgOverlay = Instance.new("Frame")
bgOverlay.Size = UDim2.new(1, 0, 1, 0)
bgOverlay.BackgroundColor3 = bg
bgOverlay.BackgroundTransparency = CONFIG.BackgroundOverlayTransparency
bgOverlay.BorderSizePixel = 0
bgOverlay.ZIndex = 1
bgOverlay.Parent = win
corner(bgOverlay, 14)

task.spawn(function()
    local assetUrl = getExternalImage(CONFIG.BackgroundURL)
    if assetUrl then
        bgImage.Image = assetUrl
        print("[背景图] 已加载: " .. tostring(assetUrl))
    end
end)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -100, 0, 28)
title.Position = UDim2.new(0, 14, 0, 10)
title.BackgroundTransparency = 1
title.Text = "PUNCHEVENT 控制器"
title.TextColor3 = text
title.TextSize = 14
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 2
title.Parent = win

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 26, 0, 26)
minBtn.Position = UDim2.new(1, -64, 0, 10)
minBtn.BackgroundColor3 = card
minBtn.BorderSizePixel = 0
minBtn.Text = "-"
minBtn.TextColor3 = textDim
minBtn.TextSize = 15
minBtn.Font = Enum.Font.GothamBold
minBtn.AutoButtonColor = false
minBtn.ZIndex = 2
minBtn.Parent = win
corner(minBtn, 7)
stroke(minBtn, border, 1, 0.5)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 26, 0, 26)
closeBtn.Position = UDim2.new(1, -34, 0, 10)
closeBtn.BackgroundColor3 = card
closeBtn.BorderSizePixel = 0
closeBtn.Text = "×"
closeBtn.TextColor3 = textDim
closeBtn.TextSize = 15
closeBtn.Font = Enum.Font.GothamBold
closeBtn.AutoButtonColor = false
closeBtn.ZIndex = 2
closeBtn.Parent = win
corner(closeBtn, 7)
stroke(closeBtn, border, 1, 0.5)
closeBtn.MouseButton1Click:Connect(function()
    ScreenGui.Enabled = false
end)

local body = Instance.new("Frame")
body.Size = UDim2.new(1, 0, 1, -46)
body.Position = UDim2.new(0, 0, 0, 46)
body.BackgroundTransparency = 1
body.ZIndex = 2
body.Parent = win

-- 玩家网格
local gridHolder = Instance.new("Frame")
gridHolder.Size = UDim2.new(1, -28, 0, 150)
gridHolder.Position = UDim2.new(0, 14, 0, 0)
gridHolder.BackgroundColor3 = field
gridHolder.BackgroundTransparency = 0.25
gridHolder.BorderSizePixel = 0
gridHolder.ZIndex = 2
gridHolder.Parent = body
corner(gridHolder, 10)
stroke(gridHolder, border, 1, 0.5)

local gridScroll = Instance.new("ScrollingFrame")
gridScroll.Size = UDim2.new(1, 0, 1, 0)
gridScroll.BackgroundTransparency = 1
gridScroll.BorderSizePixel = 0
gridScroll.ScrollBarThickness = 4
gridScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
gridScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
gridScroll.ZIndex = 3
gridScroll.Parent = gridHolder

local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0, 136, 0, 40)
grid.CellPadding = UDim2.new(0, 6, 0, 6)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.HorizontalAlignment = Enum.HorizontalAlignment.Left
grid.Parent = gridScroll

local gridPad = Instance.new("UIPadding")
gridPad.PaddingLeft = UDim.new(0, 6)
gridPad.PaddingRight = UDim.new(0, 6)
gridPad.PaddingTop = UDim.new(0, 6)
gridPad.PaddingBottom = UDim.new(0, 6)
gridPad.Parent = gridScroll

-- 无差别开关行
local aoeRow = Instance.new("Frame")
aoeRow.Size = UDim2.new(1, -28, 0, 56)
aoeRow.Position = UDim2.new(0, 14, 0, 160)
aoeRow.BackgroundColor3 = card
aoeRow.BackgroundTransparency = 0.2
aoeRow.BorderSizePixel = 0
aoeRow.ZIndex = 2
aoeRow.Parent = body
corner(aoeRow, 10)
stroke(aoeRow, border, 1, 0.5)

local aoeLabel = Instance.new("TextLabel")
aoeLabel.Size = UDim2.new(1, -110, 1, 0)
aoeLabel.Position = UDim2.new(0, 14, 0, 0)
aoeLabel.BackgroundTransparency = 1
aoeLabel.Text = "无差别攻击（附近有人就打）"
aoeLabel.TextColor3 = text
aoeLabel.TextSize = 13
aoeLabel.Font = Enum.Font.GothamBold
aoeLabel.TextXAlignment = Enum.TextXAlignment.Left
aoeLabel.ZIndex = 3
aoeLabel.Parent = aoeRow

local AoeBG = Instance.new("Frame")
AoeBG.Size = UDim2.new(0, 56, 0, 30)
AoeBG.Position = UDim2.new(1, -70, 0.5, -15)
AoeBG.BackgroundColor3 = red
AoeBG.BorderSizePixel = 0
AoeBG.ZIndex = 3
AoeBG.Parent = aoeRow
corner(AoeBG, 15)

local AoeKnob = Instance.new("Frame")
AoeKnob.Size = UDim2.new(0, 24, 0, 24)
AoeKnob.Position = UDim2.new(0, 3, 0.5, -12)
AoeKnob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
AoeKnob.BorderSizePixel = 0
AoeKnob.ZIndex = 4
AoeKnob.Parent = AoeBG
corner(AoeKnob, 12)

local AoeButton = Instance.new("TextButton")
AoeButton.Size = UDim2.new(1, 0, 1, 0)
AoeButton.BackgroundTransparency = 1
AoeButton.Text = ""
AoeButton.ZIndex = 5
AoeButton.Parent = AoeBG

-- 背后锁定行
local behindRow = Instance.new("Frame")
behindRow.Size = UDim2.new(1, -28, 0, 56)
behindRow.Position = UDim2.new(0, 14, 0, 222)
behindRow.BackgroundColor3 = card
behindRow.BackgroundTransparency = 0.2
behindRow.BorderSizePixel = 0
behindRow.ZIndex = 2
behindRow.Parent = body
corner(behindRow, 10)
stroke(behindRow, border, 1, 0.5)

local behindLabel = Instance.new("TextLabel")
behindLabel.Size = UDim2.new(1, -110, 0, 22)
behindLabel.Position = UDim2.new(0, 14, 0, 6)
behindLabel.BackgroundTransparency = 1
behindLabel.Text = "锁定传送到目标背后"
behindLabel.TextColor3 = text
behindLabel.TextSize = 13
behindLabel.Font = Enum.Font.GothamBold
behindLabel.TextXAlignment = Enum.TextXAlignment.Left
behindLabel.ZIndex = 3
behindLabel.Parent = behindRow

local behindSub = Instance.new("TextLabel")
behindSub.Size = UDim2.new(1, -110, 0, 16)
behindSub.Position = UDim2.new(0, 14, 0, 30)
behindSub.BackgroundTransparency = 1
behindSub.Text = "目标背后 3 studs"
behindSub.TextColor3 = textDim
behindSub.TextSize = 10
behindSub.Font = Enum.Font.Gotham
behindSub.TextXAlignment = Enum.TextXAlignment.Left
behindSub.ZIndex = 3
behindSub.Parent = behindRow

local BehindBG = Instance.new("Frame")
BehindBG.Size = UDim2.new(0, 56, 0, 30)
BehindBG.Position = UDim2.new(1, -70, 0.5, -15)
BehindBG.BackgroundColor3 = red
BehindBG.BorderSizePixel = 0
BehindBG.ZIndex = 3
BehindBG.Parent = behindRow
corner(BehindBG, 15)

local BehindKnob = Instance.new("Frame")
BehindKnob.Size = UDim2.new(0, 24, 0, 24)
BehindKnob.Position = UDim2.new(0, 3, 0.5, -12)
BehindKnob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
BehindKnob.BorderSizePixel = 0
BehindKnob.ZIndex = 4
BehindKnob.Parent = BehindBG
corner(BehindKnob, 12)

local BehindButton = Instance.new("TextButton")
BehindButton.Size = UDim2.new(1, 0, 1, 0)
BehindButton.BackgroundTransparency = 1
BehindButton.Text = ""
BehindButton.ZIndex = 5
BehindButton.Parent = BehindBG

-- 脚下 5 米行
local underRow = Instance.new("Frame")
underRow.Size = UDim2.new(1, -28, 0, 56)
underRow.Position = UDim2.new(0, 14, 0, 284)
underRow.BackgroundColor3 = card
underRow.BackgroundTransparency = 0.2
underRow.BorderSizePixel = 0
underRow.ZIndex = 2
underRow.Parent = body
corner(underRow, 10)
stroke(underRow, border, 1, 0.5)

local underLabel = Instance.new("TextLabel")
underLabel.Size = UDim2.new(1, -110, 0, 22)
underLabel.Position = UDim2.new(0, 14, 0, 6)
underLabel.BackgroundTransparency = 1
underLabel.Text = "传送到目标脚下"
underLabel.TextColor3 = text
underLabel.TextSize = 13
underLabel.Font = Enum.Font.GothamBold
underLabel.TextXAlignment = Enum.TextXAlignment.Left
underLabel.ZIndex = 3
underLabel.Parent = underRow

local underSub = Instance.new("TextLabel")
underSub.Size = UDim2.new(1, -110, 0, 16)
underSub.Position = UDim2.new(0, 14, 0, 30)
underSub.BackgroundTransparency = 1
underSub.Text = "目标脚下 5 studs"
underSub.TextColor3 = textDim
underSub.TextSize = 10
underSub.Font = Enum.Font.Gotham
underSub.TextXAlignment = Enum.TextXAlignment.Left
underSub.ZIndex = 3
underSub.Parent = underRow

local UnderBG = Instance.new("Frame")
UnderBG.Size = UDim2.new(0, 56, 0, 30)
UnderBG.Position = UDim2.new(1, -70, 0.5, -15)
UnderBG.BackgroundColor3 = red
UnderBG.BorderSizePixel = 0
UnderBG.ZIndex = 3
UnderBG.Parent = underRow
corner(UnderBG, 15)

local UnderKnob = Instance.new("Frame")
UnderKnob.Size = UDim2.new(0, 24, 0, 24)
UnderKnob.Position = UDim2.new(0, 3, 0.5, -12)
UnderKnob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
UnderKnob.BorderSizePixel = 0
UnderKnob.ZIndex = 4
UnderKnob.Parent = UnderBG
corner(UnderKnob, 12)

local UnderButton = Instance.new("TextButton")
UnderButton.Size = UDim2.new(1, 0, 1, 0)
UnderButton.BackgroundTransparency = 1
UnderButton.Text = ""
UnderButton.ZIndex = 5
UnderButton.Parent = UnderBG

-- 目标提示
local targetLabel = Instance.new("TextLabel")
targetLabel.Size = UDim2.new(1, -28, 0, 20)
targetLabel.Position = UDim2.new(0, 14, 0, 344)
targetLabel.BackgroundTransparency = 1
targetLabel.Text = "目标：未选择"
targetLabel.TextColor3 = textDim
targetLabel.TextSize = 11
targetLabel.Font = Enum.Font.Gotham
targetLabel.TextXAlignment = Enum.TextXAlignment.Left
targetLabel.ZIndex = 2
targetLabel.Parent = body

-- 圆形最小化悬浮球
local orb = Instance.new("Frame")
orb.Size = UDim2.new(0, 56, 0, 56)
orb.Position = UDim2.new(0.5, 180, 0.5, -180)
orb.BackgroundColor3 = bg
orb.BorderSizePixel = 0
orb.Visible = false
orb.Active = true
orb.Parent = ScreenGui
corner(orb, 28)
stroke(orb, border, 1.2)

local orbScale = Instance.new("UIScale")
orbScale.Parent = orb
local function updateOrbScale()
    local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
    orbScale.Scale = math.clamp(math.min(vp.X, vp.Y) / 900, 0.5, 1)
end
updateOrbScale()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateOrbScale)

local orbPlus = Instance.new("TextButton")
orbPlus.Size = UDim2.new(1, 0, 1, 0)
orbPlus.BackgroundTransparency = 1
orbPlus.Text = "+"
orbPlus.TextColor3 = text
orbPlus.TextSize = 26
orbPlus.Font = Enum.Font.GothamBold
orbPlus.AutoButtonColor = false
orbPlus.Parent = orb

orbPlus.MouseButton1Click:Connect(function()
    orb.Visible = false
    win.Visible = true
end)

do
    local dragging, dragStart, startPos
    orb.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = orb.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    orb.InputChanged:Connect(function(input)
        if (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch)
            and dragging then
            local d = input.Position - dragStart
            orb.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
end

minBtn.MouseButton1Click:Connect(function()
    win.Visible = false
    orb.Visible = true
end)

-- ============================================================
-- 玩家网格
-- ============================================================
local function getOtherPlayers()
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then table.insert(list, p) end
    end
    table.sort(list, function(a, b)
        return a.Name:lower() < b.Name:lower()
    end)
    return list
end

local function renderGrid()
    for _, child in ipairs(gridScroll:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end

    local players = getOtherPlayers()
    for i, p in ipairs(players) do
        local item = Instance.new("TextButton")
        item.LayoutOrder = i
        item.Size = UDim2.new(0, 136, 0, 40)
        item.BackgroundColor3 = card
        item.BackgroundTransparency = 0.2
        item.BorderSizePixel = 0
        item.Text = ""
        item.AutoButtonColor = false
        item.ZIndex = 3
        item.Parent = gridScroll
        corner(item, 8)
        stroke(item, border, 1, 0.5)

        local nameLbl = Instance.new("TextLabel")
        nameLbl.Size = UDim2.new(1, -10, 0, 18)
        nameLbl.Position = UDim2.new(0, 6, 0, 3)
        nameLbl.BackgroundTransparency = 1
        nameLbl.Text = p.Name
        nameLbl.TextColor3 = text
        nameLbl.TextSize = 11
        nameLbl.Font = Enum.Font.GothamBold
        nameLbl.TextXAlignment = Enum.TextXAlignment.Left
        nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
        nameLbl.ZIndex = 4
        nameLbl.Parent = item

        local dispLbl = Instance.new("TextLabel")
        dispLbl.Size = UDim2.new(1, -10, 0, 14)
        dispLbl.Position = UDim2.new(0, 6, 0, 20)
        dispLbl.BackgroundTransparency = 1
        dispLbl.Text = "@" .. p.DisplayName
        dispLbl.TextColor3 = textDim
        dispLbl.TextSize = 9
        dispLbl.Font = Enum.Font.Gotham
        dispLbl.TextXAlignment = Enum.TextXAlignment.Left
        dispLbl.TextTruncate = Enum.TextTruncate.AtEnd
        dispLbl.ZIndex = 4
        dispLbl.Parent = item

        local function setSelected(sel)
            if sel then
                item.BackgroundColor3 = Color3.fromRGB(226, 238, 255)
                stroke(item, blue, 1.4, 0)
            else
                item.BackgroundColor3 = card
                stroke(item, border, 1, 0.5)
            end
        end

        item.MouseEnter:Connect(function()
            if selectedPlayer ~= p then
                item.BackgroundColor3 = Color3.fromRGB(248, 249, 252)
            end
        end)
        item.MouseLeave:Connect(function()
            if selectedPlayer ~= p then
                item.BackgroundColor3 = card
            end
        end)

        item.MouseButton1Click:Connect(function()
            for _, other in ipairs(gridScroll:GetChildren()) do
                if other:IsA("TextButton") and other ~= item then
                    other.BackgroundColor3 = card
                    local s = other:FindFirstChildOfClass("UIStroke")
                    if s then s.Color = border; s.Transparency = 0.5 end
                end
            end
            setSelected(true)
            selectedPlayer = p
            targetLabel.Text = "目标：" .. p.Name
            stopAllTeleport()
        end)

        if selectedPlayer == p then setSelected(true) end
    end

    if #players == 0 then
        local empty = Instance.new("TextLabel")
        empty.Size = UDim2.new(1, -10, 0, 40)
        empty.BackgroundTransparency = 1
        empty.Text = "暂无其他玩家"
        empty.TextColor3 = textDim
        empty.TextSize = 11
        empty.Font = Enum.Font.Gotham
        empty.ZIndex = 4
        empty.Parent = gridScroll
    end
end

-- ============================================================
-- 触发
-- ============================================================
local function firePunch(player)
    if not player or not player.Parent then return end
    local char = player.Character
    if not char then return end
    local args = {
        [1] = CONFIG.Arg1,
        [2] = char,
        [3] = CONFIG.Arg3,
        [4] = CONFIG.Arg4,
    }
    pcall(function()
        PUNCHEVENT:FireServer(unpack(args))
    end)
end

-- ============================================================
-- 无差别攻击
-- ============================================================
local function getMyRoot()
    local char = LP.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function getNearbyPlayers(radius)
    local result = {}
    local myRoot = getMyRoot()
    if not myRoot then return result end
    local myPos = myRoot.Position

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if root and (root.Position - myPos).Magnitude <= radius then
                table.insert(result, p)
            end
        end
    end
    return result
end

local function startAoeLoop()
    if aoeRunning then return end
    aoeRunning = true
    local myToken = aoeToken

    task.spawn(function()
        while aoeRunning and aoeToken == myToken do
            if not aoeOn then break end

            local nearby = getNearbyPlayers(CONFIG.AOE_Radius)
            if #nearby > 0 then
                local myRoot = getMyRoot()
                if myRoot then
                    table.sort(nearby, function(a, b)
                        local ra = a.Character and a.Character:FindFirstChild("HumanoidRootPart")
                        local rb = b.Character and b.Character:FindFirstChild("HumanoidRootPart")
                        if not ra or not rb then return false end
                        return (ra.Position - myRoot.Position).Magnitude
                            < (rb.Position - myRoot.Position).Magnitude
                    end)
                end
                firePunch(nearby[1])
            end

            task.wait(CONFIG.AOE_CheckInterval)
        end
        if aoeToken == myToken then aoeRunning = false end
    end)
end

local function stopAoeLoop()
    aoeRunning = false
    aoeToken = aoeToken + 1
end

function setAoe(state)
    aoeOn = state
    if aoeOn then
        TweenService:Create(AoeBG, TweenInfo.new(0.18), { BackgroundColor3 = green }):Play()
        TweenService:Create(AoeKnob, TweenInfo.new(0.18), { Position = UDim2.new(1, -27, 0.5, -12) }):Play()
        startAoeLoop()
    else
        TweenService:Create(AoeBG, TweenInfo.new(0.18), { BackgroundColor3 = red }):Play()
        TweenService:Create(AoeKnob, TweenInfo.new(0.18), { Position = UDim2.new(0, 3, 0.5, -12) }):Play()
        stopAoeLoop()
    end
end

AoeButton.MouseButton1Click:Connect(function()
    setAoe(not aoeOn)
end)

-- ============================================================
-- 传送（两种模式互斥）
-- ============================================================
local function setToggleVisual(bgObj, knobObj, on)
    if on then
        TweenService:Create(bgObj, TweenInfo.new(0.18), { BackgroundColor3 = green }):Play()
        TweenService:Create(knobObj, TweenInfo.new(0.18), { Position = UDim2.new(1, -27, 0.5, -12) }):Play()
    else
        TweenService:Create(bgObj, TweenInfo.new(0.18), { BackgroundColor3 = red }):Play()
        TweenService:Create(knobObj, TweenInfo.new(0.18), { Position = UDim2.new(0, 3, 0.5, -12) }):Play()
    end
end

local function applyTeleport()
    if not selectedPlayer or not selectedPlayer.Parent then return end
    local myChar = LP.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local tChar = selectedPlayer.Character
    local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
    if not myRoot or not tRoot then return end

    if tpMode == "behind" then
        local behind = tRoot.CFrame.LookVector * -1
        local pos = tRoot.Position + behind * CONFIG.BehindOffset
        pcall(function()
            myRoot.CFrame = CFrame.new(pos, tRoot.Position)
        end)
    elseif tpMode == "under" then
        local pos = tRoot.Position + Vector3.new(0, -CONFIG.UnderOffset, 0)
        pcall(function()
            myRoot.CFrame = CFrame.new(pos)
        end)
    end
end

local function ensureTpConn()
    if tpConn then return end
    tpConn = RunService.Heartbeat:Connect(function()
        if not tpMode then return end
        if not selectedPlayer or not selectedPlayer.Parent then
            stopAllTeleport()
            return
        end
        applyTeleport()
    end)
end

local function stopTpConn()
    if tpConn then
        tpConn:Disconnect()
        tpConn = nil
    end
end

function stopAllTeleport()
    tpMode = nil
    stopTpConn()
    setToggleVisual(BehindBG, BehindKnob, false)
    setToggleVisual(UnderBG, UnderKnob, false)
end

function setTpMode(mode)
    if not selectedPlayer or not selectedPlayer.Parent then
        stopAllTeleport()
        return
    end

    if tpMode == mode then
        -- 再点一次 = 关闭
        stopAllTeleport()
        return
    end

    -- 互斥：先关另一个
    tpMode = mode
    setToggleVisual(BehindBG, BehindKnob, mode == "behind")
    setToggleVisual(UnderBG, UnderKnob, mode == "under")
    ensureTpConn()
end

BehindButton.MouseButton1Click:Connect(function()
    if not selectedPlayer then return end
    setTpMode("behind")
end)

UnderButton.MouseButton1Click:Connect(function()
    if not selectedPlayer then return end
    setTpMode("under")
end)

-- ============================================================
-- 定时刷新
-- ============================================================
task.spawn(function()
    renderGrid()
    while task.wait(1) do
        if win.Visible then renderGrid() end
        if selectedPlayer and not selectedPlayer.Parent then
            selectedPlayer = nil
            targetLabel.Text = "目标：未选择"
            stopAllTeleport()
        end
    end
end)

-- ============================================================
-- 拖动 / 入场
-- ============================================================
do
    local dragging, dragStart, startPos
    title.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = win.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    title.InputChanged:Connect(function(input)
        if (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch)
            and dragging then
            local d = input.Position - dragStart
            win.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
end

local targetPos = win.Position
win.Position = UDim2.new(targetPos.X.Scale, targetPos.X.Offset, targetPos.Y.Scale, targetPos.Y.Offset + 30)
win.BackgroundTransparency = 1
TweenService:Create(win, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
    Position = targetPos,
}):Play()