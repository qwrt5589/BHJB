local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local MarketplaceService = game:GetService("MarketplaceService")

local lp = Players.LocalPlayer
if not lp then
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    lp = Players.LocalPlayer
end

-- ═══════════════════════════════════════════════════════════
--  Aurum 主题：赤金 / 暖金 / 浅金（深色底衬金）
-- ═══════════════════════════════════════════════════════════
local Theme = {
    gold = {
        ruby    = Color3.fromRGB(196, 92, 42),    -- 赤金（红铜金）
        deep    = Color3.fromRGB(184, 134, 48),   -- 暗金
        warm    = Color3.fromRGB(226, 174, 82),   -- 暖金
        bright  = Color3.fromRGB(250, 214, 132),  -- 亮金
        pale    = Color3.fromRGB(255, 238, 190),  -- 浅金
        glow    = Color3.fromRGB(255, 205, 120),
        ember   = Color3.fromRGB(150, 66, 32),    -- 赤金暗部
    },
    bg = {
        void    = Color3.fromRGB(14, 10, 7),      -- 墨黑底
        card    = Color3.fromRGB(26, 19, 13),
        cardTop = Color3.fromRGB(38, 28, 18),
        panel   = Color3.fromRGB(22, 16, 11),
        track   = Color3.fromRGB(52, 38, 24),
        glass   = Color3.fromRGB(40, 29, 18),
    },
    text = {
        white   = Color3.fromRGB(255, 244, 214),  -- 浅金白
        silver  = Color3.fromRGB(214, 186, 138),  -- 暖灰金
        muted   = Color3.fromRGB(156, 128, 92),
        bright  = Color3.fromRGB(255, 216, 140),
    },
}

-- 所有图片统一使用这个 Roblox 官方资源
local GOLD_ASSET_ID = "79359895239513"
local GOLD_IMAGE = "rbxassetid://" .. GOLD_ASSET_ID

local LOADER_ASSETS = {
    Logo      = GOLD_IMAGE,  -- 左侧圆形头像
    BannerArt = GOLD_IMAGE,  -- 卡片顶部横幅
    Backdrop  = GOLD_IMAGE,  -- 外面铺满屏幕的大背景
    GameCard  = GOLD_IMAGE,  -- 右侧游戏信息卡背景
}

local BOOT_SEQUENCE = {
    { Status = "初始化核心...",     Badge = "1 / 5", Percent = 20,  HoldTime = 0.8 },
    { Status = "加载游戏数据...",   Badge = "2 / 5", Percent = 40,  HoldTime = 0.9 },
    { Status = "解析服务器环境...", Badge = "3 / 5", Percent = 70,  HoldTime = 1.1 },
    { Status = "预加载界面资源...", Badge = "4 / 5", Percent = 90,  HoldTime = 0.8 },
    { Status = "准备就绪",          Badge = "5 / 5", Percent = 100, HoldTime = 1.0 },
}

-- ═══════════════════════════════════════════════════════════
--  资源处理（已是 rbxassetid，直接返回）
-- ═══════════════════════════════════════════════════════════
local function resolveAsset(url)
    if not url then return "" end
    return url
end

local function resolveAssets()
    local resolved = {}
    for k, v in pairs(LOADER_ASSETS) do resolved[k] = resolveAsset(v) end
    return resolved
end

local function getGameInfo()
    local placeId = game.PlaceId
    local gameName = "Unknown Experience"
    local ok, info = pcall(function() return MarketplaceService:GetProductInfo(placeId) end)
    if ok and info and info.Name then gameName = info.Name end
    local gameIcon = string.format("rbxthumb://type=Asset&id=%s&w=150&h=150", tostring(placeId))
    return gameName, gameIcon
end

-- ═══════════════════════════════════════════════════════════
--  UI 辅助
-- ═══════════════════════════════════════════════════════════
local function getLoaderGuiContainer()
    local ok, target = pcall(function()
        if type(gethui) == "function" then return gethui() end
        return CoreGui
    end)
    if ok and target then return target end
    return lp:WaitForChild("PlayerGui")
end

local function setLoaderFont(label, weight)
    local ok = pcall(function()
        if weight == "Bold" then label.FontFace = Font.fromEnum(Enum.Font.BuilderSansBold)
        elseif weight == "ExtraBold" then label.FontFace = Font.fromEnum(Enum.Font.BuilderSansExtraBold)
        elseif weight == "Mono" then label.FontFace = Font.fromEnum(Enum.Font.RobotoMono)
        else label.FontFace = Font.fromEnum(Enum.Font.BuilderSans) end
    end)
    if not ok then
        if weight == "Bold" or weight == "ExtraBold" then label.Font = Enum.Font.GothamBold
        elseif weight == "Mono" then label.Font = Enum.Font.Code
        else label.Font = Enum.Font.GothamMedium end
    end
end

local function newCorner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = radius
    c.Parent = parent
    return c
end

local function newStroke(parent, color, thickness, transparency)
    local s = Instance.new("UIStroke")
    s.Color = color
    s.Thickness = thickness
    s.Transparency = transparency or 0
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = parent
    return s
end

local function createVectorArc(parent, sizePx, thickness, color, zIndex)
    local ring = Instance.new("Frame")
    ring.AnchorPoint = Vector2.new(0.5, 0.5)
    ring.Position = UDim2.fromScale(0.5, 0.5)
    ring.Size = UDim2.fromOffset(sizePx, sizePx)
    ring.BackgroundTransparency = 1
    ring.ZIndex = zIndex
    ring.Parent = parent
    newCorner(ring, UDim.new(1, 0))
    local stroke = newStroke(ring, color, thickness, 0.1)
    local grad = Instance.new("UIGradient")
    grad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(0.25, 0.1),
        NumberSequenceKeypoint.new(0.55, 1),
        NumberSequenceKeypoint.new(1, 1),
    })
    grad.Parent = stroke
    return ring, stroke, grad
end

-- ═══════════════════════════════════════════════════════════
--  创建加载 UI
-- ═══════════════════════════════════════════════════════════
local function createLoaderUI()
    local parentGui = getLoaderGuiContainer()
    local old = parentGui:FindFirstChild("Aurum_LoaderGui")
    if old then pcall(old.Destroy, old) end
    local oldBlur = Lighting:FindFirstChild("Aurum_DepthBlur")
    if oldBlur then pcall(oldBlur.Destroy, oldBlur) end

    local blurEffect = Instance.new("BlurEffect")
    blurEffect.Name = "Aurum_DepthBlur"
    blurEffect.Size = 0
    blurEffect.Parent = Lighting

    local camera = Workspace.CurrentCamera
    local initialFov = camera and camera.FieldOfView or 70

    pcall(function()
        TweenService:Create(blurEffect, TweenInfo.new(0.6, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = 16 }):Play()
        if camera then
            TweenService:Create(camera, TweenInfo.new(0.7, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
                { FieldOfView = math.clamp(initialFov - 4, 45, 110) }):Play()
        end
    end)

    local assets = resolveAssets()
    local gameName, gameIconUrl = getGameInfo()

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "Aurum_LoaderGui"
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.DisplayOrder = 999999
    screenGui.IgnoreGuiInset = true
    screenGui.ResetOnSpawn = false
    screenGui.Parent = parentGui

    -- ═══ 外面铺满屏幕的大背景 ═══
    local backdrop = Instance.new("Frame")
    backdrop.Size = UDim2.fromScale(1, 1)
    backdrop.BackgroundColor3 = Theme.bg.void
    backdrop.BackgroundTransparency = 0.02
    backdrop.BorderSizePixel = 0
    backdrop.ClipsDescendants = true
    backdrop.ZIndex = 1
    backdrop.Parent = screenGui

    local bgImage = Instance.new("ImageLabel")
    bgImage.Size = UDim2.fromScale(1.15, 1.15)
    bgImage.Position = UDim2.fromScale(-0.075, -0.075)
    bgImage.BackgroundTransparency = 1
    bgImage.Image = assets.Backdrop
    bgImage.ImageColor3 = Color3.fromRGB(150, 112, 62)   -- 压暗成金褐调
    bgImage.ImageTransparency = 0.45
    bgImage.ScaleType = Enum.ScaleType.Crop
    bgImage.ZIndex = 1
    bgImage.Parent = backdrop

    -- 墨黑渐变叠加，保证深色底衬金
    local bgOverlay = Instance.new("Frame")
    bgOverlay.Size = UDim2.fromScale(1, 1)
    bgOverlay.BackgroundTransparency = 1
    bgOverlay.BorderSizePixel = 0
    bgOverlay.ZIndex = 2
    bgOverlay.Parent = backdrop
    local bgGrad = Instance.new("UIGradient", bgOverlay)
    bgGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(10, 7, 5)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(20, 14, 9)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 6, 4)),
    })
    bgGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.1),
        NumberSequenceKeypoint.new(0.5, 0.4),
        NumberSequenceKeypoint.new(1, 0.05),
    })

    -- 金色光晕
    local auraA = Instance.new("Frame")
    auraA.AnchorPoint = Vector2.new(0.5, 0.5)
    auraA.Size = UDim2.fromOffset(560, 560)
    auraA.Position = UDim2.fromScale(0.12, 0.18)
    auraA.BackgroundColor3 = Theme.gold.warm
    auraA.BackgroundTransparency = 0.8
    auraA.BorderSizePixel = 0
    auraA.ZIndex = 2
    auraA.Parent = backdrop
    newCorner(auraA, UDim.new(1, 0))

    local auraB = Instance.new("Frame")
    auraB.AnchorPoint = Vector2.new(0.5, 0.5)
    auraB.Size = UDim2.fromOffset(480, 480)
    auraB.Position = UDim2.fromScale(0.9, 0.85)
    auraB.BackgroundColor3 = Theme.gold.ruby
    auraB.BackgroundTransparency = 0.82
    auraB.BorderSizePixel = 0
    auraB.ZIndex = 2
    auraB.Parent = backdrop
    newCorner(auraB, UDim.new(1, 0))

    -- 金色尘埃粒子
    local particleContainer = Instance.new("Frame")
    particleContainer.Size = UDim2.fromScale(1, 1)
    particleContainer.BackgroundTransparency = 1
    particleContainer.ZIndex = 3
    particleContainer.Parent = backdrop

    local particles = {}
    for i = 1, 38 do
        local d = math.random(2, 5)
        local mote = Instance.new("Frame")
        mote.AnchorPoint = Vector2.new(0.5, 0.5)
        mote.Size = UDim2.fromOffset(d, d)
        mote.Position = UDim2.fromScale(math.random(5, 95) / 100, math.random(5, 100) / 100)
        mote.BackgroundColor3 = (i % 3 == 0) and Theme.gold.pale or Theme.gold.warm
        mote.BackgroundTransparency = math.random(20, 50) / 100
        mote.BorderSizePixel = 0
        mote.ZIndex = 3
        mote.Parent = particleContainer
        newCorner(mote, UDim.new(1, 0))
        table.insert(particles, {
            Instance = mote,
            BaseX = mote.Position.X.Scale,
            PosY = mote.Position.Y.Scale,
            SpeedY = math.random(10, 28) / 1000,
            AmpX = math.random(8, 22) / 1000,
            Freq = math.random(10, 20) / 10,
            Phase = math.random() * math.pi * 2,
        })
    end

    -- 主卡片容器
    local rigHolder = Instance.new("Frame")
    rigHolder.AnchorPoint = Vector2.new(0.5, 0.5)
    rigHolder.Position = UDim2.fromScale(0.5, 0.5)
    rigHolder.Size = UDim2.fromOffset(660, 400)
    rigHolder.BackgroundTransparency = 1
    rigHolder.ZIndex = 5
    rigHolder.Parent = backdrop

    local rigScale = Instance.new("UIScale", rigHolder)
    rigScale.Scale = 0.88
    pcall(function()
        TweenService:Create(rigScale, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
    end)

    -- 主卡片（深色毛玻璃）
    local mainCard = Instance.new("Frame")
    mainCard.AnchorPoint = Vector2.new(0.5, 0.5)
    mainCard.Position = UDim2.fromScale(0.5, 0.5)
    mainCard.Size = UDim2.fromOffset(660, 400)
    mainCard.BackgroundColor3 = Theme.bg.glass
    mainCard.BackgroundTransparency = 0.12
    mainCard.BorderSizePixel = 0
    mainCard.ClipsDescendants = true
    mainCard.ZIndex = 6
    mainCard.Parent = rigHolder
    newCorner(mainCard, UDim.new(0, 24))

    local glassBlur = Instance.new("ImageLabel")
    glassBlur.Size = UDim2.fromScale(1, 1)
    glassBlur.BackgroundTransparency = 1
    glassBlur.Image = "rbxassetid://269259115"
    glassBlur.ImageColor3 = Color3.fromRGB(120, 92, 52)
    glassBlur.ImageTransparency = 0.6
    glassBlur.ScaleType = Enum.ScaleType.Crop
    glassBlur.ZIndex = 6
    glassBlur.Parent = mainCard
    newCorner(glassBlur, UDim.new(0, 24))

    local gloss = Instance.new("Frame")
    gloss.Size = UDim2.new(1, 0, 0.5, 0)
    gloss.BackgroundColor3 = Color3.fromRGB(255, 226, 160)
    gloss.BackgroundTransparency = 0.78
    gloss.BorderSizePixel = 0
    gloss.ZIndex = 7
    gloss.Parent = mainCard
    newCorner(gloss, UDim.new(0, 24))
    local gg = Instance.new("UIGradient", gloss)
    gg.Rotation = 90
    gg.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.25),
        NumberSequenceKeypoint.new(1, 1),
    })

    -- 金色渐变描边
    local cardStroke = newStroke(mainCard, Theme.gold.warm, 1.5, 0.35)
    local strokeGradient = Instance.new("UIGradient", cardStroke)
    strokeGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.gold.ruby),
        ColorSequenceKeypoint.new(0.35, Theme.gold.bright),
        ColorSequenceKeypoint.new(0.65, Theme.gold.pale),
        ColorSequenceKeypoint.new(1, Theme.gold.deep),
    })

    -- 卡片内深色填充
    local surfaceBg = Instance.new("Frame")
    surfaceBg.Size = UDim2.fromScale(1, 1)
    surfaceBg.BackgroundTransparency = 1
    surfaceBg.BorderSizePixel = 0
    surfaceBg.ZIndex = 6
    surfaceBg.Parent = mainCard
    newCorner(surfaceBg, UDim.new(0, 24))
    local surfaceGrad = Instance.new("UIGradient", surfaceBg)
    surfaceGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(42, 31, 19)),
        ColorSequenceKeypoint.new(0.55, Color3.fromRGB(28, 20, 13)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(18, 13, 9)),
    })
    surfaceGrad.Rotation = 135

    -- ═══ 顶部横幅 ═══
    local bannerClip = Instance.new("Frame")
    bannerClip.Size = UDim2.new(1, 0, 0, 160)
    bannerClip.BackgroundTransparency = 1
    bannerClip.ClipsDescendants = true
    bannerClip.ZIndex = 7
    bannerClip.Parent = mainCard
    newCorner(bannerClip, UDim.new(0, 24))

    local bannerArt = Instance.new("ImageLabel")
    bannerArt.Size = UDim2.new(1, 0, 1, 0)
    bannerArt.BackgroundTransparency = 1
    bannerArt.Image = assets.BannerArt
    bannerArt.ImageColor3 = Color3.fromRGB(180, 138, 78)   -- 金褐色调
    bannerArt.ImageTransparency = 0.25
    bannerArt.ScaleType = Enum.ScaleType.Crop
    bannerArt.ZIndex = 7
    bannerArt.Parent = bannerClip
    newCorner(bannerArt, UDim.new(0, 24))

    local bannerMask = Instance.new("UIGradient", bannerArt)
    bannerMask.Rotation = 90
    bannerMask.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.05),
        NumberSequenceKeypoint.new(0.65, 0.4),
        NumberSequenceKeypoint.new(1, 1),
    })

    -- 扫过横幅的金色光带
    local scanBeam = Instance.new("Frame")
    scanBeam.Size = UDim2.new(0.5, 0, 1, 0)
    scanBeam.Position = UDim2.fromScale(-0.6, 0)
    scanBeam.BackgroundTransparency = 1
    scanBeam.BorderSizePixel = 0
    scanBeam.Rotation = 12
    scanBeam.ZIndex = 8
    scanBeam.Parent = bannerClip
    local sbGrad = Instance.new("UIGradient")
    sbGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.gold.pale),
        ColorSequenceKeypoint.new(1, Theme.gold.pale),
    })
    sbGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.5, 0.55),
        NumberSequenceKeypoint.new(1, 1),
    })
    sbGrad.Parent = scanBeam

    -- 顶部信息栏
    local headerBar = Instance.new("Frame")
    headerBar.Size = UDim2.new(1, -60, 0, 28)
    headerBar.Position = UDim2.fromOffset(30, 20)
    headerBar.BackgroundTransparency = 1
    headerBar.ZIndex = 10
    headerBar.Parent = mainCard

    local stageBadge = Instance.new("Frame")
    stageBadge.Size = UDim2.fromOffset(74, 26)
    stageBadge.BackgroundColor3 = Theme.bg.cardTop
    stageBadge.BackgroundTransparency = 0.15
    stageBadge.BorderSizePixel = 0
    stageBadge.ZIndex = 10
    stageBadge.Parent = headerBar
    newCorner(stageBadge, UDim.new(0, 9))
    newStroke(stageBadge, Theme.gold.warm, 1, 0.35)

    local badgeText = Instance.new("TextLabel")
    badgeText.Size = UDim2.fromScale(1, 1)
    badgeText.BackgroundTransparency = 1
    badgeText.Text = "1 / 5"
    badgeText.TextColor3 = Theme.gold.bright
    badgeText.TextSize = 12
    badgeText.ZIndex = 11
    setLoaderFont(badgeText, "Bold")
    badgeText.Parent = stageBadge

    local fpsReadout = Instance.new("TextLabel")
    fpsReadout.AnchorPoint = Vector2.new(1, 0.5)
    fpsReadout.Position = UDim2.fromScale(1, 0.5)
    fpsReadout.Size = UDim2.fromOffset(110, 20)
    fpsReadout.BackgroundTransparency = 1
    fpsReadout.Text = "60 FPS"
    fpsReadout.TextColor3 = Theme.text.silver
    fpsReadout.TextSize = 11
    fpsReadout.TextXAlignment = Enum.TextXAlignment.Right
    fpsReadout.ZIndex = 11
    setLoaderFont(fpsReadout, "Mono")
    fpsReadout.Parent = headerBar

    -- 主内容区
    local heroSection = Instance.new("Frame")
    heroSection.Size = UDim2.new(1, -60, 0, 120)
    heroSection.Position = UDim2.fromOffset(30, 58)
    heroSection.BackgroundTransparency = 1
    heroSection.ZIndex = 10
    heroSection.Parent = mainCard

    -- ═══ 左侧 Logo ═══
    local reactorPod = Instance.new("Frame")
    reactorPod.AnchorPoint = Vector2.new(0, 0.5)
    reactorPod.Position = UDim2.new(0, 0, 0.5, 0)
    reactorPod.Size = UDim2.fromOffset(92, 92)
    reactorPod.BackgroundColor3 = Theme.bg.cardTop
    reactorPod.BackgroundTransparency = 0.05
    reactorPod.BorderSizePixel = 0
    reactorPod.ZIndex = 10
    reactorPod.Parent = heroSection
    newCorner(reactorPod, UDim.new(1, 0))
    local pbs = newStroke(reactorPod, Theme.gold.warm, 1.25, 0.3)

    local podGlow = Instance.new("Frame")
    podGlow.AnchorPoint = Vector2.new(0.5, 0.5)
    podGlow.Position = UDim2.fromScale(0.5, 0.5)
    podGlow.Size = UDim2.fromScale(1, 1)
    podGlow.BackgroundColor3 = Theme.gold.glow
    podGlow.BackgroundTransparency = 0.72
    podGlow.BorderSizePixel = 0
    podGlow.ZIndex = 9
    podGlow.Parent = reactorPod
    newCorner(podGlow, UDim.new(1, 0))

    local sonarRing = Instance.new("Frame")
    sonarRing.AnchorPoint = Vector2.new(0.5, 0.5)
    sonarRing.Position = UDim2.fromScale(0.5, 0.5)
    sonarRing.Size = UDim2.fromScale(1, 1)
    sonarRing.BackgroundTransparency = 1
    sonarRing.ZIndex = 11
    sonarRing.Parent = reactorPod
    newCorner(sonarRing, UDim.new(1, 0))
    local sonarStroke = newStroke(sonarRing, Theme.gold.bright, 1.5, 0.3)

    local outerArc = createVectorArc(reactorPod, 100, 2, Theme.gold.ruby, 12)
    local innerArc = createVectorArc(reactorPod, 82, 1.5, Theme.gold.pale, 12)

    local avatarImg = Instance.new("ImageLabel")
    avatarImg.AnchorPoint = Vector2.new(0.5, 0.5)
    avatarImg.Position = UDim2.fromScale(0.5, 0.5)
    avatarImg.Size = UDim2.fromOffset(62, 62)
    avatarImg.BackgroundTransparency = 1
    avatarImg.Image = assets.Logo
    avatarImg.ImageColor3 = Color3.fromRGB(255, 226, 160)
    avatarImg.ScaleType = Enum.ScaleType.Crop
    avatarImg.ZIndex = 13
    avatarImg.Parent = reactorPod
    newCorner(avatarImg, UDim.new(1, 0))
    local avatarGlow = newStroke(avatarImg, Theme.gold.bright, 2, 0.25)

    -- 标题
    local mainTitle = Instance.new("TextLabel")
    mainTitle.Position = UDim2.fromOffset(112, 4)
    mainTitle.Size = UDim2.fromOffset(300, 40)
    mainTitle.BackgroundTransparency = 1
    mainTitle.Text = "aurum hub"
    mainTitle.TextColor3 = Theme.text.white
    mainTitle.TextSize = 36
    mainTitle.TextXAlignment = Enum.TextXAlignment.Left
    mainTitle.ZIndex = 11
    setLoaderFont(mainTitle, "ExtraBold")
    mainTitle.Parent = heroSection
    local titleGradient = Instance.new("UIGradient", mainTitle)
    titleGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.gold.pale),
        ColorSequenceKeypoint.new(0.45, Theme.gold.bright),
        ColorSequenceKeypoint.new(0.75, Theme.gold.warm),
        ColorSequenceKeypoint.new(1, Theme.gold.ruby),
    })

    local subHeadline = Instance.new("TextLabel")
    subHeadline.Position = UDim2.fromOffset(115, 48)
    subHeadline.Size = UDim2.fromOffset(280, 18)
    subHeadline.BackgroundTransparency = 1
    subHeadline.Text = "AURUM · 引擎加载中..."
    subHeadline.TextColor3 = Theme.gold.bright
    subHeadline.TextSize = 13
    subHeadline.TextXAlignment = Enum.TextXAlignment.Left
    subHeadline.ZIndex = 11
    setLoaderFont(subHeadline, "Bold")
    subHeadline.Parent = heroSection
    local subGrad = Instance.new("UIGradient", subHeadline)
    subGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.gold.pale),
        ColorSequenceKeypoint.new(1, Theme.gold.warm),
    })

    -- ═══ 右侧游戏信息卡 ═══
    local gameCard = Instance.new("Frame")
    gameCard.AnchorPoint = Vector2.new(1, 0.5)
    gameCard.Position = UDim2.new(1, 0, 0.5, 0)
    gameCard.Size = UDim2.fromOffset(200, 80)
    gameCard.BackgroundColor3 = Theme.bg.cardTop
    gameCard.BackgroundTransparency = 0.1
    gameCard.BorderSizePixel = 0
    gameCard.ZIndex = 11
    gameCard.Parent = heroSection
    newCorner(gameCard, UDim.new(0, 14))
    local gcStroke = newStroke(gameCard, Theme.gold.warm, 1.25, 0.4)

    -- 信息卡背景图
    local gameCardBg = Instance.new("ImageLabel")
    gameCardBg.Size = UDim2.fromScale(1, 1)
    gameCardBg.BackgroundTransparency = 1
    gameCardBg.Image = assets.GameCard
    gameCardBg.ImageColor3 = Color3.fromRGB(170, 130, 72)
    gameCardBg.ImageTransparency = 0.35
    gameCardBg.ScaleType = Enum.ScaleType.Crop
    gameCardBg.ZIndex = 11
    gameCardBg.Parent = gameCard
    newCorner(gameCardBg, UDim.new(0, 14))

    -- 深色遮罩，保证文字可读
    local gameCardOverlay = Instance.new("Frame")
    gameCardOverlay.Size = UDim2.fromScale(1, 1)
    gameCardOverlay.BackgroundColor3 = Theme.bg.panel
    gameCardOverlay.BackgroundTransparency = 0.35
    gameCardOverlay.BorderSizePixel = 0
    gameCardOverlay.ZIndex = 11
    gameCardOverlay.Parent = gameCard
    newCorner(gameCardOverlay, UDim.new(0, 14))

    local gameIcon = Instance.new("ImageLabel")
    gameIcon.Size = UDim2.fromOffset(52, 52)
    gameIcon.Position = UDim2.fromOffset(12, 14)
    gameIcon.BackgroundColor3 = Theme.bg.card
    gameIcon.BackgroundTransparency = 0.1
    gameIcon.Image = gameIconUrl
    gameIcon.ScaleType = Enum.ScaleType.Crop
    gameIcon.ZIndex = 12
    gameIcon.Parent = gameCard
    newCorner(gameIcon, UDim.new(0, 10))
    newStroke(gameIcon, Theme.gold.deep, 1, 0.4)

    local gameInfoLabel = Instance.new("TextLabel")
    gameInfoLabel.Position = UDim2.fromOffset(72, 12)
    gameInfoLabel.Size = UDim2.fromOffset(120, 14)
    gameInfoLabel.BackgroundTransparency = 1
    gameInfoLabel.Text = "当前游戏"
    gameInfoLabel.TextColor3 = Theme.text.muted
    gameInfoLabel.TextSize = 10
    gameInfoLabel.TextXAlignment = Enum.TextXAlignment.Left
    gameInfoLabel.ZIndex = 12
    setLoaderFont(gameInfoLabel, "Bold")
    gameInfoLabel.Parent = gameCard

    local gameNameLabel = Instance.new("TextLabel")
    gameNameLabel.Position = UDim2.fromOffset(72, 28)
    gameNameLabel.Size = UDim2.fromOffset(120, 38)
    gameNameLabel.BackgroundTransparency = 1
    gameNameLabel.Text = gameName
    gameNameLabel.TextColor3 = Theme.text.white
    gameNameLabel.TextSize = 13
    gameNameLabel.TextWrapped = true
    gameNameLabel.TextXAlignment = Enum.TextXAlignment.Left
    gameNameLabel.TextYAlignment = Enum.TextYAlignment.Top
    gameNameLabel.ZIndex = 12
    setLoaderFont(gameNameLabel, "Bold")
    gameNameLabel.Parent = gameCard

    -- 底部进度台
    local bottomDeck = Instance.new("Frame")
    bottomDeck.AnchorPoint = Vector2.new(0.5, 1)
    bottomDeck.Position = UDim2.new(0.5, 0, 1, -26)
    bottomDeck.Size = UDim2.fromOffset(600, 138)
    bottomDeck.BackgroundColor3 = Theme.bg.panel
    bottomDeck.BackgroundTransparency = 0.1
    bottomDeck.BorderSizePixel = 0
    bottomDeck.ZIndex = 10
    bottomDeck.Parent = mainCard
    newCorner(bottomDeck, UDim.new(0, 16))
    newStroke(bottomDeck, Theme.gold.deep, 1, 0.45)

    local nodesRow = Instance.new("Frame")
    nodesRow.Position = UDim2.fromOffset(20, 16)
    nodesRow.Size = UDim2.new(1, -40, 0, 6)
    nodesRow.BackgroundTransparency = 1
    nodesRow.ZIndex = 11
    nodesRow.Parent = bottomDeck

    local stageSegments = {}
    for i = 1, #BOOT_SEQUENCE do
        local seg = Instance.new("Frame")
        seg.Size = UDim2.new(1 / #BOOT_SEQUENCE, -6, 1, 0)
        seg.Position = UDim2.new((i - 1) / #BOOT_SEQUENCE, (i > 1) and 3 or 0, 0, 0)
        seg.BackgroundColor3 = Theme.bg.track
        seg.BorderSizePixel = 0
        seg.ZIndex = 11
        seg.Parent = nodesRow
        newCorner(seg, UDim.new(1, 0))
        local segS = newStroke(seg, Theme.gold.bright, 1, 1)
        table.insert(stageSegments, { Frame = seg, Stroke = segS })
    end

    local statusLabel = Instance.new("TextLabel")
    statusLabel.Position = UDim2.fromOffset(20, 34)
    statusLabel.Size = UDim2.fromOffset(400, 26)
    statusLabel.BackgroundTransparency = 1
    statusLabel.Text = "正在等待游戏响应..."
    statusLabel.TextColor3 = Theme.text.white
    statusLabel.TextSize = 16
    statusLabel.TextXAlignment = Enum.TextXAlignment.Left
    statusLabel.ZIndex = 11
    setLoaderFont(statusLabel, "Bold")
    statusLabel.Parent = bottomDeck

    local percentLabel = Instance.new("TextLabel")
    percentLabel.AnchorPoint = Vector2.new(1, 0)
    percentLabel.Position = UDim2.new(1, -20, 0, 26)
    percentLabel.Size = UDim2.fromOffset(110, 34)
    percentLabel.BackgroundTransparency = 1
    percentLabel.Text = "0%"
    percentLabel.TextColor3 = Theme.gold.bright
    percentLabel.TextSize = 30
    percentLabel.TextXAlignment = Enum.TextXAlignment.Right
    percentLabel.ZIndex = 11
    setLoaderFont(percentLabel, "ExtraBold")
    percentLabel.Parent = bottomDeck
    local pctGrad = Instance.new("UIGradient", percentLabel)
    pctGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.gold.pale),
        ColorSequenceKeypoint.new(0.5, Theme.gold.bright),
        ColorSequenceKeypoint.new(1, Theme.gold.warm),
    })

    local progressTrack = Instance.new("Frame")
    progressTrack.Position = UDim2.fromOffset(20, 78)
    progressTrack.Size = UDim2.new(1, -40, 0, 10)
    progressTrack.BackgroundColor3 = Theme.bg.track
    progressTrack.BorderSizePixel = 0
    progressTrack.ZIndex = 11
    progressTrack.Parent = bottomDeck
    newCorner(progressTrack, UDim.new(1, 0))
    newStroke(progressTrack, Theme.gold.deep, 1, 0.4)

    local progressFill = Instance.new("Frame")
    progressFill.Size = UDim2.fromScale(0, 1)
    progressFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    progressFill.BorderSizePixel = 0
    progressFill.ZIndex = 12
    progressFill.Parent = progressTrack
    newCorner(progressFill, UDim.new(1, 0))
    local fg = Instance.new("UIGradient", progressFill)
    fg.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.gold.ruby),
        ColorSequenceKeypoint.new(0.4, Theme.gold.warm),
        ColorSequenceKeypoint.new(0.75, Theme.gold.bright),
        ColorSequenceKeypoint.new(1, Theme.gold.pale),
    })

    -- 进度条流光
    local shine = Instance.new("Frame")
    shine.Size = UDim2.new(0.35, 0, 1, 0)
    shine.BackgroundTransparency = 1
    shine.ZIndex = 13
    shine.Parent = progressFill
    local shineGrad = Instance.new("UIGradient")
    shineGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255)),
    })
    shineGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.5, 0.3),
        NumberSequenceKeypoint.new(1, 1),
    })
    shineGrad.Parent = shine

    -- 进度条末端光点
    local vectorSpark = Instance.new("Frame")
    vectorSpark.AnchorPoint = Vector2.new(0.5, 0.5)
    vectorSpark.Position = UDim2.fromScale(1, 0.5)
    vectorSpark.Size = UDim2.fromOffset(14, 14)
    vectorSpark.BackgroundColor3 = Theme.gold.pale
    vectorSpark.BorderSizePixel = 0
    vectorSpark.ZIndex = 14
    vectorSpark.Parent = progressFill
    newCorner(vectorSpark, UDim.new(1, 0))
    local sparkHalo = newStroke(vectorSpark, Theme.gold.bright, 3, 0.15)

    local sparkTrail = Instance.new("Frame")
    sparkTrail.AnchorPoint = Vector2.new(1, 0.5)
    sparkTrail.Position = UDim2.fromScale(1, 0.5)
    sparkTrail.Size = UDim2.fromOffset(60, 10)
    sparkTrail.BackgroundTransparency = 1
    sparkTrail.ZIndex = 13
    sparkTrail.Parent = vectorSpark
    local trailGrad = Instance.new("UIGradient", sparkTrail)
    trailGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.gold.pale),
        ColorSequenceKeypoint.new(1, Theme.gold.ruby),
    })
    trailGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(1, 0.5),
    })

    local footerText = Instance.new("TextLabel")
    footerText.Position = UDim2.fromOffset(20, 104)
    footerText.Size = UDim2.new(1, -40, 0, 18)
    footerText.BackgroundTransparency = 1
    footerText.Text = "AURUM INTELLIGENCE · Volley Bomb Client"
    footerText.TextColor3 = Theme.text.silver
    footerText.TextTransparency = 0.35
    footerText.TextSize = 10
    footerText.TextXAlignment = Enum.TextXAlignment.Center
    footerText.ZIndex = 11
    setLoaderFont(footerText, "Bold")
    footerText.Parent = bottomDeck

    -- 动效
    local clockTime = 0
    local renderConn = RunService.RenderStepped:Connect(function(dt)
        clockTime = clockTime + dt
        outerArc.Rotation = (clockTime * 220) % 360
        innerArc.Rotation = -(clockTime * 160) % 360
        strokeGradient.Rotation = (clockTime * 30) % 360
        pbs.Transparency = 0.28 + math.sin(clockTime * 2) * 0.14
        avatarImg.Position = UDim2.new(0.5, 0, 0.5, math.sin(clockTime * 3.2) * 2.5)
        avatarGlow.Transparency = 0.2 + math.sin(clockTime * 4) * 0.1
        local wavePhase = (clockTime % 1.6) / 1.6
        sonarRing.Size = UDim2.fromScale(1 + wavePhase * 0.5, 1 + wavePhase * 0.5)
        sonarStroke.Transparency = 0.25 + wavePhase * 0.75
        sparkHalo.Thickness = 3 + math.sin(clockTime * 10) * 1.2
        shine.Position = UDim2.new(-0.4 + (clockTime * 0.6) % 1.4, 0, 0, 0)
        scanBeam.Position = UDim2.fromScale(-0.6 + (clockTime * 0.25) % 1.8, 0)
        podGlow.Size = UDim2.fromScale(1 + math.sin(clockTime * 2.5) * 0.04, 1 + math.sin(clockTime * 2.5) * 0.04)
        local fps = math.clamp(math.floor(1 / math.max(dt, 0.001)), 1, 999)
        fpsReadout.Text = string.format("%d FPS", fps)
        for _, p in ipairs(particles) do
            p.PosY = p.PosY - p.SpeedY * dt
            if p.PosY < -0.05 then p.PosY = 1.05 end
            p.Instance.Position = UDim2.fromScale(p.BaseX + math.sin(clockTime * p.Freq + p.Phase) * p.AmpX, p.PosY)
        end
        local vp = camera and camera.ViewportSize or Vector2.new(1920, 1080)
        local mPos = UserInputService:GetMouseLocation()
        local nx = math.clamp(mPos.X / math.max(vp.X, 1) - 0.5, -0.5, 0.5)
        local ny = math.clamp(mPos.Y / math.max(vp.Y, 1) - 0.5, -0.5, 0.5)
        rigHolder.Position = rigHolder.Position:Lerp(UDim2.new(0.5, -nx * 16, 0.5, -ny * 10), math.clamp(dt * 8, 0, 1))
    end)

    return {
        ScreenGui = screenGui, RigScale = rigScale, BlurEffect = blurEffect,
        Camera = camera, InitialFov = initialFov, BadgeText = badgeText,
        StatusLabel = statusLabel, PercentLabel = percentLabel, ProgressFill = progressFill,
        StageSegments = stageSegments, RenderConn = renderConn,
    }
end

-- ═══════════════════════════════════════════════════════════
--  进度控制 & 主流程
-- ═══════════════════════════════════════════════════════════
local function createProgressController(ui)
    local currentPct, targetPct = 0, 0
    local pctConn = RunService.RenderStepped:Connect(function(dt)
        currentPct = currentPct + (targetPct - currentPct) * math.clamp(dt * 5, 0, 1)
        if math.abs(targetPct - currentPct) < 0.1 then currentPct = targetPct end
        ui.PercentLabel.Text = string.format("%d%%", math.floor(currentPct + 0.5))
    end)

    local function setStage(index, overridePct)
        local info = BOOT_SEQUENCE[index]
        if not info then return end
        targetPct = overridePct or info.Percent
        ui.BadgeText.Text = info.Badge
        ui.StatusLabel.Text = info.Status
        for i, seg in ipairs(ui.StageSegments) do
            if i <= index then
                pcall(function()
                    TweenService:Create(seg.Frame, TweenInfo.new(0.4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
                        { BackgroundColor3 = Theme.gold.warm }):Play()
                    TweenService:Create(seg.Stroke, TweenInfo.new(0.4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
                        { Transparency = 0.15 }):Play()
                end)
            end
        end
        pcall(function()
            TweenService:Create(ui.ProgressFill, TweenInfo.new(0.9, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
                { Size = UDim2.fromScale(math.clamp(targetPct / 100, 0, 1), 1) }):Play()
        end)
    end

    return { SetStage = setStage, Disconnect = function() if pctConn.Connected then pctConn:Disconnect() end end }
end

local function preloadVisualAssets(onStep)
    local uris = { LOADER_ASSETS.Logo, LOADER_ASSETS.BannerArt, LOADER_ASSETS.GameCard, LOADER_ASSETS.Backdrop }
    local decals, loaded = {}, 0
    for i, id in ipairs(uris) do
        if id:match("^rbxasset") then
            local d = Instance.new("Decal")
            d.Name = "AssetStream_" .. i
            d.Texture = id
            table.insert(decals, d)
        end
    end
    local total = math.max(#decals, 1)
    pcall(function()
        ContentProvider:PreloadAsync(decals, function()
            loaded = loaded + 1
            if onStep then onStep(math.clamp(loaded / total, 0, 1)) end
            task.wait(0.2)
        end)
    end)
    if #decals == 0 and onStep then onStep(1) end
    for _, d in ipairs(decals) do pcall(d.Destroy, d) end
end

local function dissolveLoader(ui)
    task.wait(0.55)
    local info = TweenInfo.new(0.8, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    pcall(function()
        TweenService:Create(ui.RigScale, info, { Scale = 1.06 }):Play()
        TweenService:Create(ui.BlurEffect, info, { Size = 0 }):Play()
        if ui.Camera then TweenService:Create(ui.Camera, info, { FieldOfView = ui.InitialFov }):Play() end
    end)
    for _, inst in ipairs(ui.ScreenGui:GetDescendants()) do
        local goals = {}
        if inst:IsA("Frame") then goals.BackgroundTransparency = 1
        elseif inst:IsA("TextLabel") or inst:IsA("TextButton") then
            goals.BackgroundTransparency = 1; goals.TextTransparency = 1
        elseif inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
            goals.BackgroundTransparency = 1; goals.ImageTransparency = 1
        elseif inst:IsA("UIStroke") then goals.Transparency = 1 end
        if next(goals) ~= nil then pcall(function() TweenService:Create(inst, info, goals):Play() end) end
    end
    task.wait(0.9)
    if ui.RenderConn and ui.RenderConn.Connected then ui.RenderConn:Disconnect() end
    pcall(function() ui.BlurEffect:Destroy() end)
    pcall(function() ui.ScreenGui:Destroy() end)
end

local function startLoader()
    local ui = createLoaderUI()
    local ctrl = createProgressController(ui)

    ctrl.SetStage(1)
    if not game:IsLoaded() then game.Loaded:Wait() end
    task.wait(BOOT_SEQUENCE[1].HoldTime)

    ctrl.SetStage(2)
    local char = lp.Character or lp.CharacterAdded:Wait()
    pcall(function() char:WaitForChild("HumanoidRootPart", 8) end)
    task.wait(BOOT_SEQUENCE[2].HoldTime)

    ctrl.SetStage(3, 50)
    preloadVisualAssets(function(ratio) ctrl.SetStage(3, math.floor(50 + ratio * 20)) end)
    task.wait(BOOT_SEQUENCE[3].HoldTime)

    ctrl.SetStage(4)
    task.wait(BOOT_SEQUENCE[4].HoldTime)

    ctrl.SetStage(5)
    task.wait(BOOT_SEQUENCE[5].HoldTime)

    ctrl.Disconnect()
    dissolveLoader(ui)

    loadstring(game:HttpGet("https://raw.githubusercontent.com/qwrt5589/BHJB/f665c46d18c2d92969bc1b89567b8b94365e3f2e/vggolakakaka.lua"))()
end

task.spawn(startLoader)
