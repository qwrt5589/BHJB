-- ============================================================
-- PUNCHEVENT 控制器 · 4:3 + 动画替换 + 粒子 + 超光速攻击（互斥）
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

    AOE_Radius          = 88,
    AOE_CheckInterval   = 0.12,   -- 普通无差别
    HyperCheckInterval  = 0.01,   -- 超光速

    BehindOffset        = 3,
    UnderOffset         = 5,

    ReplaceFromAnim = "rbxassetid://133403933376453",
    ReplaceToAnim   = "rbxassetid://98995734200931",

    BackgroundURL               = "https://raw.githubusercontent.com/qwrt5589/eododo/bc3b713225ea3946ab269b7fab23d076942fa733/image_download_1790408392982.png",
    BackgroundImageTransparency = 0.15,
    BackgroundOverlayTransparency = 0.55,
}

-- ---------- 状态 ----------
local aoeOn = false
local aoeRunning = false
local aoeToken = 0

local hyperOn = false
local hyperRunning = false
local hyperToken = 0

local selectedPlayer = nil
local tpMode = nil
local tpConn = nil

local animReplaceOn = false
local animReplaceConn = nil

local particleOn = false
local particleInstances = {}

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
local purple  = Color3.fromRGB(150, 90, 220)
local divider = Color3.fromRGB(220, 223, 230)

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
-- UI（480 × 470）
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
win.Size = UDim2.new(0, 480, 0, 470)
win.Position = UDim2.new(0.5, -240, 0.5, -235)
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
    local sx = (vp.X - 40) / 480
    local sy = (vp.Y - 40) / 470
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

-- 左栏
local leftPanel = Instance.new("Frame")
leftPanel.Size = UDim2.new(0, 224, 1, -14)
leftPanel.Position = UDim2.new(0, 14, 0, 4)
leftPanel.BackgroundColor3 = field
leftPanel.BackgroundTransparency = 0.25
leftPanel.BorderSizePixel = 0
leftPanel.ZIndex = 2
leftPanel.Parent = body
corner(leftPanel, 10)
stroke(leftPanel, border, 1, 0.5)

local leftTitle = Instance.new("TextLabel")
leftTitle.Size = UDim2.new(1, -20, 0, 22)
leftTitle.Position = UDim2.new(0, 10, 0, 6)
leftTitle.BackgroundTransparency = 1
leftTitle.Text = "玩家列表"
leftTitle.TextColor3 = text
leftTitle.TextSize = 12
leftTitle.Font = Enum.Font.GothamBold
leftTitle.TextXAlignment = Enum.TextXAlignment.Left
leftTitle.ZIndex = 3
leftTitle.Parent = leftPanel

local gridScroll = Instance.new("ScrollingFrame")
gridScroll.Size = UDim2.new(1, -12, 1, -34)
gridScroll.Position = UDim2.new(0, 6, 0, 30)
gridScroll.BackgroundTransparency = 1
gridScroll.BorderSizePixel = 0
gridScroll.ScrollBarThickness = 4
gridScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
gridScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
gridScroll.ZIndex = 3
gridScroll.Parent = leftPanel

local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0, 100, 0, 40)
grid.CellPadding = UDim2.new(0, 6, 0, 6)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.HorizontalAlignment = Enum.HorizontalAlignment.Left
grid.Parent = gridScroll

local gridPad = Instance.new("UIPadding")
gridPad.PaddingLeft = UDim.new(0, 2)
gridPad.PaddingRight = UDim.new(0, 2)
gridPad.PaddingTop = UDim.new(0, 2)
gridPad.PaddingBottom = UDim.new(0, 2)
gridPad.Parent = gridScroll

local dividerLine = Instance.new("Frame")
dividerLine.Size = UDim2.new(0, 1, 1, -14)
dividerLine.Position = UDim2.new(0, 246, 0, 4)
dividerLine.BackgroundColor3 = divider
dividerLine.BorderSizePixel = 0
dividerLine.ZIndex = 2
dividerLine.Parent = body

-- 右栏
local rightPanel = Instance.new("Frame")
rightPanel.Size = UDim2.new(0, 220, 1, -14)
rightPanel.Position = UDim2.new(0, 254, 0, 4)
rightPanel.BackgroundColor3 = field
rightPanel.BackgroundTransparency = 0.25
rightPanel.BorderSizePixel = 0
rightPanel.ZIndex = 2
rightPanel.Parent = body
corner(rightPanel, 10)
stroke(rightPanel, border, 1, 0.5)

local rightTitle = Instance.new("TextLabel")
rightTitle.Size = UDim2.new(1, -20, 0, 22)
rightTitle.Position = UDim2.new(0, 10, 0, 6)
rightTitle.BackgroundTransparency = 1
rightTitle.Text = "功能区"
rightTitle.TextColor3 = text
rightTitle.TextSize = 12
rightTitle.Font = Enum.Font.GothamBold
rightTitle.TextXAlignment = Enum.TextXAlignment.Left
rightTitle.ZIndex = 3
rightTitle.Parent = rightPanel

local function makeToggleRow(parent, y, labelText, subText)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -20, 0, 54)
    row.Position = UDim2.new(0, 10, 0, y)
    row.BackgroundColor3 = card
    row.BackgroundTransparency = 0.2
    row.BorderSizePixel = 0
    row.ZIndex = 3
    row.Parent = parent
    corner(row, 10)
    stroke(row, border, 1, 0.5)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -80, 0, 20)
    lbl.Position = UDim2.new(0, 10, 0, 6)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.TextColor3 = text
    lbl.TextSize = 12
    lbl.Font = Enum.Font.GothamBold
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 4
    lbl.Parent = row

    local sub = Instance.new("TextLabel")
    sub.Size = UDim2.new(1, -80, 0, 14)
    sub.Position = UDim2.new(0, 10, 0, 28)
    sub.BackgroundTransparency = 1
    sub.Text = subText or ""
    sub.TextColor3 = textDim
    sub.TextSize = 9
    sub.Font = Enum.Font.Gotham
    sub.TextXAlignment = Enum.TextXAlignment.Left
    sub.ZIndex = 4
    sub.Parent = row

    local bgFrame = Instance.new("Frame")
    bgFrame.Size = UDim2.new(0, 46, 0, 26)
    bgFrame.Position = UDim2.new(1, -56, 0.5, -13)
    bgFrame.BackgroundColor3 = red
    bgFrame.BorderSizePixel = 0
    bgFrame.ZIndex = 4
    bgFrame.Parent = row
    corner(bgFrame, 13)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 20, 0, 20)
    knob.Position = UDim2.new(0, 3, 0.5, -10)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.BorderSizePixel = 0
    knob.ZIndex = 5
    knob.Parent = bgFrame
    corner(knob, 10)

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.ZIndex = 6
    btn.Parent = bgFrame

    return { Row = row, BG = bgFrame, Knob = knob, Button = btn }
end

local aoeUI     = makeToggleRow(rightPanel, 32,  "无差别攻击",   "半径 88 · 0.12s")
local hyperUI   = makeToggleRow(rightPanel, 94,  "超光速循环攻击", "半径 88 · 0.01s")
local behindUI  = makeToggleRow(rightPanel, 156, "背后锁定",     "目标背后 3 studs")
local underUI   = makeToggleRow(rightPanel, 218, "脚下传送",     "目标脚下 5 studs")
local animUI    = makeToggleRow(rightPanel, 280, "戈乔老版动画替换",   "需要先装备上新版戈乔冲刺动画")
local particleUI= makeToggleRow(rightPanel, 342, "付费红色粒子附着",     "双臂红色粒子")

local targetLabel = Instance.new("TextLabel")
targetLabel.Size = UDim2.new(1, -20, 0, 18)
targetLabel.Position = UDim2.new(0, 10, 0, 398)
targetLabel.BackgroundTransparency = 1
targetLabel.Text = "目标：未选择"
targetLabel.TextColor3 = textDim
targetLabel.TextSize = 10
targetLabel.Font = Enum.Font.Gotham
targetLabel.TextXAlignment = Enum.TextXAlignment.Left
targetLabel.ZIndex = 3
targetLabel.Parent = rightPanel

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
        item.Size = UDim2.new(0, 100, 0, 40)
        item.BackgroundColor3 = card
        item.BackgroundTransparency = 0.2
        item.BorderSizePixel = 0
        item.Text = ""
        item.AutoButtonColor = false
        item.ZIndex = 4
        item.Parent = gridScroll
        corner(item, 8)
        stroke(item, border, 1, 0.5)

        local nameLbl = Instance.new("TextLabel")
        nameLbl.Size = UDim2.new(1, -8, 0, 18)
        nameLbl.Position = UDim2.new(0, 4, 0, 3)
        nameLbl.BackgroundTransparency = 1
        nameLbl.Text = p.Name
        nameLbl.TextColor3 = text
        nameLbl.TextSize = 10
        nameLbl.Font = Enum.Font.GothamBold
        nameLbl.TextXAlignment = Enum.TextXAlignment.Left
        nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
        nameLbl.ZIndex = 5
        nameLbl.Parent = item

        local dispLbl = Instance.new("TextLabel")
        dispLbl.Size = UDim2.new(1, -8, 0, 14)
        dispLbl.Position = UDim2.new(0, 4, 0, 20)
        dispLbl.BackgroundTransparency = 1
        dispLbl.Text = "@" .. p.DisplayName
        dispLbl.TextColor3 = textDim
        dispLbl.TextSize = 8
        dispLbl.Font = Enum.Font.Gotham
        dispLbl.TextXAlignment = Enum.TextXAlignment.Left
        dispLbl.TextTruncate = Enum.TextTruncate.AtEnd
        dispLbl.ZIndex = 5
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
        empty.Size = UDim2.new(1, -8, 0, 40)
        empty.BackgroundTransparency = 1
        empty.Text = "暂无玩家"
        empty.TextColor3 = textDim
        empty.TextSize = 10
        empty.Font = Enum.Font.Gotham
        empty.ZIndex = 5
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
-- 攻击通用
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

local function sortByDistance(list, myRoot)
    if not myRoot then return end
    table.sort(list, function(a, b)
        local ra = a.Character and a.Character:FindFirstChild("HumanoidRootPart")
        local rb = b.Character and b.Character:FindFirstChild("HumanoidRootPart")
        if not ra or not rb then return false end
        return (ra.Position - myRoot.Position).Magnitude
            < (rb.Position - myRoot.Position).Magnitude
    end)
end

-- ============================================================
-- 普通无差别攻击
-- ============================================================
local function startAoeLoop()
    if aoeRunning then return end
    aoeRunning = true
    local myToken = aoeToken

    task.spawn(function()
        while aoeRunning and aoeToken == myToken do
            if not aoeOn then break end

            local nearby = getNearbyPlayers(CONFIG.AOE_Radius)
            if #nearby > 0 then
                sortByDistance(nearby, getMyRoot())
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

local function setToggleVisual(bgObj, knobObj, on)
    if on then
        TweenService:Create(bgObj, TweenInfo.new(0.18), { BackgroundColor3 = green }):Play()
        TweenService:Create(knobObj, TweenInfo.new(0.18), { Position = UDim2.new(1, -23, 0.5, -10) }):Play()
    else
        TweenService:Create(bgObj, TweenInfo.new(0.18), { BackgroundColor3 = red }):Play()
        TweenService:Create(knobObj, TweenInfo.new(0.18), { Position = UDim2.new(0, 3, 0.5, -10) }):Play()
    end
end

function setAoe(state)
    aoeOn = state
    if aoeOn then
        -- 互斥：关超光速
        if hyperOn then setHyper(false) end
        setToggleVisual(aoeUI.BG, aoeUI.Knob, true)
        startAoeLoop()
    else
        setToggleVisual(aoeUI.BG, aoeUI.Knob, false)
        stopAoeLoop()
    end
end

aoeUI.Button.MouseButton1Click:Connect(function()
    setAoe(not aoeOn)
end)

-- ============================================================
-- 超光速循环攻击（0.01s，互斥）
-- ============================================================
local function startHyperLoop()
    if hyperRunning then return end
    hyperRunning = true
    local myToken = hyperToken

    task.spawn(function()
        while hyperRunning and hyperToken == myToken do
            if not hyperOn then break end

            local nearby = getNearbyPlayers(CONFIG.AOE_Radius)
            if #nearby > 0 then
                sortByDistance(nearby, getMyRoot())
                firePunch(nearby[1])
            end

            -- 0.01s，task.wait 最小粒度受帧率影响，但已是极限
            task.wait(CONFIG.HyperCheckInterval)
        end
        if hyperToken == myToken then hyperRunning = false end
    end)
end

local function stopHyperLoop()
    hyperRunning = false
    hyperToken = hyperToken + 1
end

function setHyper(state)
    hyperOn = state
    if hyperOn then
        -- 互斥：关普通
        if aoeOn then setAoe(false) end
        TweenService:Create(hyperUI.BG, TweenInfo.new(0.18), { BackgroundColor3 = purple }):Play()
        TweenService:Create(hyperUI.Knob, TweenInfo.new(0.18), { Position = UDim2.new(1, -23, 0.5, -10) }):Play()
        startHyperLoop()
    else
        setToggleVisual(hyperUI.BG, hyperUI.Knob, false)
        stopHyperLoop()
    end
end

hyperUI.Button.MouseButton1Click:Connect(function()
    setHyper(not hyperOn)
end)

-- ============================================================
-- 传送（互斥）
-- ============================================================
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
    setToggleVisual(behindUI.BG, behindUI.Knob, false)
    setToggleVisual(underUI.BG, underUI.Knob, false)
end

function setTpMode(mode)
    if not selectedPlayer or not selectedPlayer.Parent then
        stopAllTeleport()
        return
    end
    if tpMode == mode then
        stopAllTeleport()
        return
    end
    tpMode = mode
    setToggleVisual(behindUI.BG, behindUI.Knob, mode == "behind")
    setToggleVisual(underUI.BG, underUI.Knob, mode == "under")
    ensureTpConn()
end

behindUI.Button.MouseButton1Click:Connect(function()
    if not selectedPlayer then return end
    setTpMode("behind")
end)

underUI.Button.MouseButton1Click:Connect(function()
    if not selectedPlayer then return end
    setTpMode("under")
end)

-- ============================================================
-- 动画替换
-- ============================================================
local function setupAnimReplaceForChar(char)
    local hum = char:WaitForChild("Humanoid", 10)
    if not hum then return end
    local animator = hum:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = hum
    end

    local replaceAnim = Instance.new("Animation")
    replaceAnim.AnimationId = CONFIG.ReplaceToAnim

    local replacing = false
    local conn = animator.AnimationPlayed:Connect(function(track)
        if not animReplaceOn then return end
        local id = track.Animation and track.Animation.AnimationId or ""
        if id ~= CONFIG.ReplaceFromAnim then return end
        if replacing then return end

        replacing = true
        pcall(function()
            track:Stop(0)
            local newTrack = animator:LoadAnimation(replaceAnim)
            newTrack.Priority = Enum.AnimationPriority.Action4
            newTrack.Looped = false
            newTrack:Play(0)
            task.delay(newTrack.Length > 0 and newTrack.Length or 0.5, function()
                replacing = false
            end)
        end)
    end)

    return conn
end

local function startAnimReplace()
    if animReplaceConn then return end
    if LP.Character then
        animReplaceConn = setupAnimReplaceForChar(LP.Character)
    end
end

local function stopAnimReplace()
    if animReplaceConn then
        animReplaceConn:Disconnect()
        animReplaceConn = nil
    end
end

function setAnimReplace(state)
    animReplaceOn = state
    if animReplaceOn then
        setToggleVisual(animUI.BG, animUI.Knob, true)
        startAnimReplace()
    else
        setToggleVisual(animUI.BG, animUI.Knob, false)
        stopAnimReplace()
    end
end

animUI.Button.MouseButton1Click:Connect(function()
    setAnimReplace(not animReplaceOn)
end)

LP.CharacterAdded:Connect(function(char)
    if animReplaceOn then
        stopAnimReplace()
        animReplaceConn = setupAnimReplaceForChar(char)
    end
end)

-- ============================================================
-- 粒子附着
-- ============================================================
local function makeParticle(name, parent)
    local pe = Instance.new("ParticleEmitter")
    pe.Name = name
    pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
    pe.WindAffectsDrag = false
    pe.Drag = 16
    pe.ZOffset = 0
    pe.TimeScale = 0.4
    pe.LightInfluence = 0
    pe.Orientation = Enum.ParticleOrientation.VelocityParallel
    pe.Squash = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(1, 1),
    })
    pe.Lifetime = NumberRange.new(1.5, 1.5)
    pe.Speed = NumberRange.new(7, 8)
    pe.Brightness = 5
    pe.LockedToPart = true
    pe.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(0.1, 0.292),
        NumberSequenceKeypoint.new(0.2, 0.374),
        NumberSequenceKeypoint.new(0.3, 0.422),
        NumberSequenceKeypoint.new(0.4, 0.453),
        NumberSequenceKeypoint.new(0.5, 0.474),
        NumberSequenceKeypoint.new(0.6, 0.486),
        NumberSequenceKeypoint.new(0.7, 0.494),
        NumberSequenceKeypoint.new(0.8, 0.498),
        NumberSequenceKeypoint.new(0.9, 0.5),
        NumberSequenceKeypoint.new(1, 0.5),
    })
    pe.Enabled = true
    pe.Acceleration = Vector3.new(0, 0, 0)
    pe.VelocityInheritance = 0
    pe.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
        ColorSequenceKeypoint.new(0.16, Color3.fromRGB(85, 0, 0)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
    })
    pe.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
    pe.Rate = 10
    pe.EmissionDirection = Enum.NormalId.Top
    pe.Rotation = NumberRange.new(-90, -90)
    pe.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(1, 0),
    })
    pe.LightEmission = 1
    pe.Texture = "rbxassetid://18188973374"
    pe.Shape = Enum.ParticleEmitterShape.Box
    pe.SpreadAngle = Vector2.new(360, 360)
    pe.Parent = parent
    return pe
end

local function getLimb(char, limbName)
    return char and char:FindFirstChild(limbName, true)
end

local function attachParticlesToChar(char)
    if not char then return end
    local rightArm = getLimb(char, "RightUpperArm")
    local leftArm = getLimb(char, "LeftLowerArm")
    if rightArm then
        local pe = makeParticle("RightUpperArm", rightArm)
        table.insert(particleInstances, pe)
    end
    if leftArm then
        local pe = makeParticle("LeftLowerArm", leftArm)
        table.insert(particleInstances, pe)
    end
end

local function clearParticles()
    for _, pe in ipairs(particleInstances) do
        pcall(function() pe:Destroy() end)
    end
    particleInstances = {}
end

local function startParticles()
    clearParticles()
    if LP.Character then
        attachParticlesToChar(LP.Character)
    end
end

local function stopParticles()
    clearParticles()
end

function setParticles(state)
    particleOn = state
    if particleOn then
        setToggleVisual(particleUI.BG, particleUI.Knob, true)
        startParticles()
    else
        setToggleVisual(particleUI.BG, particleUI.Knob, false)
        stopParticles()
    end
end

particleUI.Button.MouseButton1Click:Connect(function()
    setParticles(not particleOn)
end)

LP.CharacterAdded:Connect(function(char)
    if particleOn then
        clearParticles()
        task.wait(0.3)
        attachParticlesToChar(char)
    end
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