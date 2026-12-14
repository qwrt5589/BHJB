-- ============================================================
-- PUNCHEVENT 循环控制器 · 无差别攻击 + 外链背景图（加载器同款方案）
-- ============================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local LP = Players.LocalPlayer
local PUNCHEVENT = ReplicatedStorage:WaitForChild("MainEvents"):WaitForChild("PUNCHEVENT")

-- ---------- 配置 ----------
local CONFIG = {
    Arg1      = 1,
    Arg3      = 502.23201513290405,
    Arg4      = 1,

    Interval   = 0.12,
    BurstCount = 1,

    AOE_Radius        = 18,
    AOE_CheckInterval = 0.12,

    RefreshInterval = 1,

    BackgroundURL               = "https://raw.githubusercontent.com/qwrt5589/eododo/bc3b713225ea3946ab269b7fab23d076942fa733/image_download_1790408392982.png",
    BackgroundImageTransparency = 0.12,
    BackgroundOverlayTransparency = 0.55,
}

-- ---------- 状态 ----------
local selectedPlayer = nil
local isOn = false
local aoeOn = false
local loopRunning = false
local aoeRunning = false
local loopToken = 0
local aoeToken = 0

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

-- ============================================================
-- 外链图片加载（加载器同款：HttpGet + writefile + getcustomasset）
-- ============================================================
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
-- UI
-- ============================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "PunchEventController"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() ScreenGui.Parent = getMount() end)
if not ScreenGui.Parent then
    ScreenGui.Parent = LP:WaitForChild("PlayerGui")
end

local win = Instance.new("Frame")
win.Size = UDim2.new(0, 560, 0, 470)
win.Position = UDim2.new(0.5, -280, 0.5, -235)
win.BackgroundColor3 = bg
win.BackgroundTransparency = 1
win.BorderSizePixel = 0
win.Active = true
win.Parent = ScreenGui
corner(win, 14)
stroke(win, border, 1)

-- 背景图占位
local bgImage = Instance.new("ImageLabel")
bgImage.Name = "BackgroundImage"
bgImage.Size = UDim2.new(1, 0, 1, 0)
bgImage.Position = UDim2.new(0, 0, 0, 0)
bgImage.BackgroundTransparency = 1
bgImage.Image = ""
bgImage.ScaleType = Enum.ScaleType.Crop
bgImage.ImageTransparency = CONFIG.BackgroundImageTransparency
bgImage.ZIndex = 0
bgImage.Parent = win
corner(bgImage, 14)

-- 半透明遮罩
local bgOverlay = Instance.new("Frame")
bgOverlay.Size = UDim2.new(1, 0, 1, 0)
bgOverlay.BackgroundColor3 = bg
bgOverlay.BackgroundTransparency = CONFIG.BackgroundOverlayTransparency
bgOverlay.BorderSizePixel = 0
bgOverlay.ZIndex = 1
bgOverlay.Parent = win
corner(bgOverlay, 14)

-- 异步加载背景图
task.spawn(function()
    local assetUrl = getExternalImage(CONFIG.BackgroundURL)
    if assetUrl then
        bgImage.Image = assetUrl
        print("[背景图] 已加载: " .. tostring(assetUrl))
    else
        warn("[背景图] 加载失败")
    end
end)

-- ---------- 顶栏 ----------
local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -120, 0, 30)
title.Position = UDim2.new(0, 16, 0, 12)
title.BackgroundTransparency = 1
title.Text = "PUNCHEVENT 控制器"
title.TextColor3 = text
title.TextSize = 15
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 2
title.Parent = win

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 28, 0, 28)
minBtn.Position = UDim2.new(1, -70, 0, 12)
minBtn.BackgroundColor3 = card
minBtn.BorderSizePixel = 0
minBtn.Text = "-"
minBtn.TextColor3 = textDim
minBtn.TextSize = 16
minBtn.Font = Enum.Font.GothamBold
minBtn.AutoButtonColor = false
minBtn.ZIndex = 2
minBtn.Parent = win
corner(minBtn, 8)
stroke(minBtn, border, 1, 0.5)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 28, 0, 28)
closeBtn.Position = UDim2.new(1, -38, 0, 12)
closeBtn.BackgroundColor3 = card
closeBtn.BorderSizePixel = 0
closeBtn.Text = "×"
closeBtn.TextColor3 = textDim
closeBtn.TextSize = 16
closeBtn.Font = Enum.Font.GothamBold
closeBtn.AutoButtonColor = false
closeBtn.ZIndex = 2
closeBtn.Parent = win
corner(closeBtn, 8)
stroke(closeBtn, border, 1, 0.5)
closeBtn.MouseButton1Click:Connect(function()
    ScreenGui.Enabled = false
end)

-- ---------- 主体 ----------
local body = Instance.new("Frame")
body.Size = UDim2.new(1, 0, 1, -52)
body.Position = UDim2.new(0, 0, 0, 52)
body.BackgroundTransparency = 1
body.ZIndex = 2
body.Parent = win

local hint = Instance.new("TextLabel")
hint.Size = UDim2.new(1, -32, 0, 28)
hint.Position = UDim2.new(0, 16, 0, 0)
hint.BackgroundTransparency = 1
hint.Text = "选择目标玩家或开启无差别攻击（附近有玩家就打）"
hint.TextColor3 = textDim
hint.TextSize = 12
hint.Font = Enum.Font.Gotham
hint.TextXAlignment = Enum.TextXAlignment.Left
hint.TextYAlignment = Enum.TextYAlignment.Top
hint.ZIndex = 2
hint.Parent = body

-- 玩家网格
local gridHolder = Instance.new("Frame")
gridHolder.Size = UDim2.new(1, -32, 0, 190)
gridHolder.Position = UDim2.new(0, 16, 0, 32)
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
grid.CellSize = UDim2.new(0, 164, 0, 44)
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

-- 定向开关
local toggleRow = Instance.new("Frame")
toggleRow.Size = UDim2.new(1, -32, 0, 52)
toggleRow.Position = UDim2.new(0, 16, 0, 234)
toggleRow.BackgroundColor3 = card
toggleRow.BackgroundTransparency = 0.2
toggleRow.BorderSizePixel = 0
toggleRow.ZIndex = 2
toggleRow.Parent = body
corner(toggleRow, 10)
stroke(toggleRow, border, 1, 0.5)

local toggleLabel = Instance.new("TextLabel")
toggleLabel.Size = UDim2.new(0, 180, 1, 0)
toggleLabel.Position = UDim2.new(0, 14, 0, 0)
toggleLabel.BackgroundTransparency = 1
toggleLabel.Text = "定向循环开关"
toggleLabel.TextColor3 = text
toggleLabel.TextSize = 14
toggleLabel.Font = Enum.Font.GothamBold
toggleLabel.TextXAlignment = Enum.TextXAlignment.Left
toggleLabel.ZIndex = 3
toggleLabel.Parent = toggleRow

local ToggleBG = Instance.new("Frame")
ToggleBG.Size = UDim2.new(0, 56, 0, 30)
ToggleBG.Position = UDim2.new(1, -70, 0.5, -15)
ToggleBG.BackgroundColor3 = red
ToggleBG.BorderSizePixel = 0
ToggleBG.ZIndex = 3
ToggleBG.Parent = toggleRow
corner(ToggleBG, 15)

local ToggleKnob = Instance.new("Frame")
ToggleKnob.Size = UDim2.new(0, 24, 0, 24)
ToggleKnob.Position = UDim2.new(0, 3, 0.5, -12)
ToggleKnob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
ToggleKnob.BorderSizePixel = 0
ToggleKnob.ZIndex = 4
ToggleKnob.Parent = ToggleBG
corner(ToggleKnob, 12)

local ToggleButton = Instance.new("TextButton")
ToggleButton.Size = UDim2.new(1, 0, 1, 0)
ToggleButton.BackgroundTransparency = 1
ToggleButton.Text = ""
ToggleButton.ZIndex = 5
ToggleButton.Parent = ToggleBG

-- 无差别开关
local aoeRow = Instance.new("Frame")
aoeRow.Size = UDim2.new(1, -32, 0, 52)
aoeRow.Position = UDim2.new(0, 16, 0, 294)
aoeRow.BackgroundColor3 = card
aoeRow.BackgroundTransparency = 0.2
aoeRow.BorderSizePixel = 0
aoeRow.ZIndex = 2
aoeRow.Parent = body
corner(aoeRow, 10)
stroke(aoeRow, border, 1, 0.5)

local aoeLabel = Instance.new("TextLabel")
aoeLabel.Size = UDim2.new(0, 220, 1, 0)
aoeLabel.Position = UDim2.new(0, 14, 0, 0)
aoeLabel.BackgroundTransparency = 1
aoeLabel.Text = "无差别攻击（附近有人就打）"
aoeLabel.TextColor3 = text
aoeLabel.TextSize = 14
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

-- 圆形最小化悬浮球
local orb = Instance.new("Frame")
orb.Size = UDim2.new(0, 56, 0, 56)
orb.Position = UDim2.new(0.5, 220, 0.5, -200)
orb.BackgroundColor3 = bg
orb.BorderSizePixel = 0
orb.Visible = false
orb.Active = true
orb.Parent = ScreenGui
corner(orb, 28)
stroke(orb, border, 1.2)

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
        item.Size = UDim2.new(0, 164, 0, 44)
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
        nameLbl.Size = UDim2.new(1, -12, 0, 20)
        nameLbl.Position = UDim2.new(0, 8, 0, 4)
        nameLbl.BackgroundTransparency = 1
        nameLbl.Text = p.Name
        nameLbl.TextColor3 = text
        nameLbl.TextSize = 12
        nameLbl.Font = Enum.Font.GothamBold
        nameLbl.TextXAlignment = Enum.TextXAlignment.Left
        nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
        nameLbl.ZIndex = 4
        nameLbl.Parent = item

        local dispLbl = Instance.new("TextLabel")
        dispLbl.Size = UDim2.new(1, -12, 0, 16)
        dispLbl.Position = UDim2.new(0, 8, 0, 22)
        dispLbl.BackgroundTransparency = 1
        dispLbl.Text = "@" .. p.DisplayName
        dispLbl.TextColor3 = textDim
        dispLbl.TextSize = 10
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
            if isOn then setToggle(false) end
        end)

        if selectedPlayer == p then setSelected(true) end
    end

    if #players == 0 then
        local empty = Instance.new("TextLabel")
        empty.Size = UDim2.new(1, -12, 0, 44)
        empty.BackgroundTransparency = 1
        empty.Text = "暂无其他玩家"
        empty.TextColor3 = textDim
        empty.TextSize = 12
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
-- 定向循环
-- ============================================================
local function startLoop()
    if loopRunning then return end
    loopRunning = true
    local myToken = loopToken

    task.spawn(function()
        while loopRunning and loopToken == myToken do
            if not isOn then break end
            if not selectedPlayer or not selectedPlayer.Parent then
                setToggle(false)
                break
            end
            if selectedPlayer.Character then
                for _ = 1, CONFIG.BurstCount do
                    if not loopRunning or loopToken ~= myToken or not isOn then break end
                    firePunch(selectedPlayer)
                end
            else
                task.wait(0.05)
            end
            task.wait(CONFIG.Interval)
        end
        if loopToken == myToken then loopRunning = false end
    end)
end

local function stopLoop()
    loopRunning = false
    loopToken = loopToken + 1
end

function setToggle(state)
    isOn = state
    if isOn then
        TweenService:Create(ToggleBG, TweenInfo.new(0.18), { BackgroundColor3 = green }):Play()
        TweenService:Create(ToggleKnob, TweenInfo.new(0.18), { Position = UDim2.new(1, -27, 0.5, -12) }):Play()
        startLoop()
    else
        TweenService:Create(ToggleBG, TweenInfo.new(0.18), { BackgroundColor3 = red }):Play()
        TweenService:Create(ToggleKnob, TweenInfo.new(0.18), { Position = UDim2.new(0, 3, 0.5, -12) }):Play()
        stopLoop()
    end
end

ToggleButton.MouseButton1Click:Connect(function()
    if not selectedPlayer then return end
    if not selectedPlayer.Parent then
        selectedPlayer = nil
        return
    end
    setToggle(not isOn)
end)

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
-- 定时刷新
-- ============================================================
task.spawn(function()
    renderGrid()
    while task.wait(CONFIG.RefreshInterval) do
        if win.Visible then renderGrid() end
        if selectedPlayer and not selectedPlayer.Parent then
            selectedPlayer = nil
            setToggle(false)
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