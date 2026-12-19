local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PathfindingService = game:GetService("PathfindingService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Gameplay")
local CoinsStarted = Remotes:WaitForChild("CoinsStarted")
local CoinCollected = Remotes:WaitForChild("CoinCollected")

-- ==========================================
-- ESTADO & CONFIGURAÇÕES DOS MODOS
-- ==========================================
local farmingEnabled = false
local avoidMurderer = true
local farmMode = "Pro" -- "Normal" | "Pro" | "Ultra"
local walkSpeed = 22
local dangerRadius = 10

-- Insta collect anti-kick
local instaCollect = false
local instaStep = 7          -- studs por frame (quanto menor, menos risco)
local instaBudget = 1.6      -- segundos por passagem
local instaBusy = false

local collectedCount = 0
local collectionLimit = 50
local skipTarget = false
local tempIgnore = {}
local sideFlip = 1
local activeTween = nil

local ModeConfigs = {
	Normal = {
		Speed = 18,
		TweenSpeed = 25,
		Desc = "Caminhada natural • Varredura por sala",
		Accent = Color3.fromRGB(0, 122, 255)
	},
	Pro = {
		Speed = 22,
		TweenSpeed = 27,
		Desc = "IA Proximidade • Escadas & Tween Fuga",
		Accent = Color3.fromRGB(88, 86, 214)
	},
	Ultra = {
		Speed = 23,
		TweenSpeed = 28,
		Desc = "Tweening contínuo • Rota anti-kick",
		Accent = Color3.fromRGB(255, 45, 85)
	}
}

local parentGui = (gethui and gethui()) or CoreGui
local oldGui = parentGui:FindFirstChild("SnowTokenLiquidGlass")
if oldGui then oldGui:Destroy() end

-- Paleta Liquid Glass iOS
local Theme = {
	GlassBase = Color3.fromRGB(248, 250, 255),
	GlassCard = Color3.fromRGB(255, 255, 255),
	GlassControl = Color3.fromRGB(228, 232, 240),
	TextPrimary = Color3.fromRGB(22, 24, 30),
	TextSecondary = Color3.fromRGB(98, 104, 118),
	Blue = Color3.fromRGB(0, 122, 255),
	Purple = Color3.fromRGB(88, 86, 214),
	Pink = Color3.fromRGB(255, 45, 85),
	Green = Color3.fromRGB(48, 209, 88),
	Red = Color3.fromRGB(255, 59, 48),
	RedSoft = Color3.fromRGB(255, 230, 232)
}

local function tween(obj, info, props)
	local t = TweenService:Create(obj, info, props)
	t:Play()
	return t
end

local function cancelActiveMoveTween()
	if activeTween then
		pcall(function()
			activeTween:Cancel()
		end)
		activeTween = nil
	end
end

-- ==========================================
-- CONSTRUÇÃO DA UI LIQUID GLASS
-- ==========================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SnowTokenLiquidGlass"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = parentGui

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 318, 0, 436)
MainFrame.Position = UDim2.new(0.5, -159, 0.16, 0)
MainFrame.BackgroundColor3 = Theme.GlassBase
MainFrame.BackgroundTransparency = 0.14
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 26)

local GlassBgGrad = Instance.new("UIGradient")
GlassBgGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(242, 246, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(232, 239, 252))
})
GlassBgGrad.Rotation = 135
GlassBgGrad.Parent = MainFrame

local GlassRim = Instance.new("UIStroke")
GlassRim.Color = Color3.fromRGB(255, 255, 255)
GlassRim.Thickness = 1.6
GlassRim.Transparency = 0.15
GlassRim.Parent = MainFrame

local RimGrad = Instance.new("UIGradient")
RimGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(0.35, Color3.fromRGB(165, 205, 255)),
	ColorSequenceKeypoint.new(0.65, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 220, 255))
})
RimGrad.Rotation = 45
RimGrad.Parent = GlassRim

local SheenLayer = Instance.new("Frame")
SheenLayer.Size = UDim2.new(1, 0, 1, 0)
SheenLayer.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
SheenLayer.BackgroundTransparency = 0.78
SheenLayer.BorderSizePixel = 0
SheenLayer.ZIndex = 0
SheenLayer.Parent = MainFrame
Instance.new("UICorner", SheenLayer).CornerRadius = UDim.new(0, 26)

local SheenGrad = Instance.new("UIGradient")
SheenGrad.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.42, 0.92),
	NumberSequenceKeypoint.new(0.5, 0.35),
	NumberSequenceKeypoint.new(0.58, 0.92),
	NumberSequenceKeypoint.new(1, 1)
})
SheenGrad.Rotation = 25
SheenGrad.Offset = Vector2.new(-1, 0)
SheenGrad.Parent = SheenLayer

local MainScale = Instance.new("UIScale")
MainScale.Scale = 0.92
MainScale.Parent = MainFrame
tween(MainScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})

-- Pílula Flutuante Liquid Glass (Minimizado)
local MiniPill = Instance.new("TextButton")
MiniPill.Size = UDim2.new(0, 198, 0, 40)
MiniPill.Position = MainFrame.Position
MiniPill.BackgroundColor3 = Theme.GlassBase
MiniPill.BackgroundTransparency = 0.14
MiniPill.Text = ""
MiniPill.AutoButtonColor = false
MiniPill.Visible = false
MiniPill.Parent = ScreenGui
Instance.new("UICorner", MiniPill).CornerRadius = UDim.new(1, 0)

local PillStroke = Instance.new("UIStroke")
PillStroke.Color = Color3.fromRGB(255, 255, 255)
PillStroke.Thickness = 1.5
PillStroke.Parent = MiniPill

local PillDot = Instance.new("Frame")
PillDot.Size = UDim2.new(0, 9, 0, 9)
PillDot.Position = UDim2.new(0, 14, 0.5, -4.5)
PillDot.BackgroundColor3 = Theme.TextSecondary
PillDot.BorderSizePixel = 0
PillDot.Parent = MiniPill
Instance.new("UICorner", PillDot).CornerRadius = UDim.new(1, 0)

local PillLabel = Instance.new("TextLabel")
PillLabel.Size = UDim2.new(1, -54, 1, 0)
PillLabel.Position = UDim2.new(0, 30, 0, 0)
PillLabel.BackgroundTransparency = 1
PillLabel.Text = "Pro • 0/50"
PillLabel.TextColor3 = Theme.TextPrimary
PillLabel.Font = Enum.Font.GothamBold
PillLabel.TextSize = 12
PillLabel.TextXAlignment = Enum.TextXAlignment.Left
PillLabel.Parent = MiniPill

local PillExpandIcon = Instance.new("TextLabel")
PillExpandIcon.Size = UDim2.new(0, 24, 0, 24)
PillExpandIcon.Position = UDim2.new(1, -30, 0.5, -12)
PillExpandIcon.BackgroundColor3 = Theme.GlassCard
PillExpandIcon.BackgroundTransparency = 0.25
PillExpandIcon.Text = "+"
PillExpandIcon.TextColor3 = Theme.Blue
PillExpandIcon.Font = Enum.Font.GothamBold
PillExpandIcon.TextSize = 15
PillExpandIcon.Parent = MiniPill
Instance.new("UICorner", PillExpandIcon).CornerRadius = UDim.new(1, 0)

-- Cabeçalho
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 56)
Header.BackgroundTransparency = 1
Header.Parent = MainFrame

local IconBadge = Instance.new("Frame")
IconBadge.Size = UDim2.new(0, 36, 0, 36)
IconBadge.Position = UDim2.new(0, 16, 0.5, -18)
IconBadge.BackgroundColor3 = Theme.Purple
IconBadge.BackgroundTransparency = 0.12
IconBadge.BorderSizePixel = 0
IconBadge.Parent = Header
Instance.new("UICorner", IconBadge).CornerRadius = UDim.new(0, 12)

local IconStroke = Instance.new("UIStroke")
IconStroke.Color = Color3.fromRGB(255, 255, 255)
IconStroke.Thickness = 1
IconStroke.Transparency = 0.35
IconStroke.Parent = IconBadge

local IconSymbol = Instance.new("TextLabel")
IconSymbol.Size = UDim2.new(1, 0, 1, 0)
IconSymbol.BackgroundTransparency = 1
IconSymbol.Text = "❄"
IconSymbol.TextColor3 = Color3.fromRGB(255, 255, 255)
IconSymbol.Font = Enum.Font.GothamBold
IconSymbol.TextSize = 18
IconSymbol.Parent = IconBadge

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -135, 0, 18)
TitleLabel.Position = UDim2.new(0, 60, 0, 11)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = "SnowToken Glass"
TitleLabel.TextColor3 = Theme.TextPrimary
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = 14
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Parent = Header

local SubTitleLabel = Instance.new("TextLabel")
SubTitleLabel.Size = UDim2.new(1, -135, 0, 14)
SubTitleLabel.Position = UDim2.new(0, 60, 0, 30)
SubTitleLabel.BackgroundTransparency = 1
SubTitleLabel.Text = ModeConfigs.Pro.Desc
SubTitleLabel.TextColor3 = Theme.TextSecondary
SubTitleLabel.Font = Enum.Font.GothamMedium
SubTitleLabel.TextSize = 10
SubTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
SubTitleLabel.TextTruncate = Enum.TextTruncate.AtEnd
SubTitleLabel.Parent = Header

local function createCircleBtn(text, offsetX)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 28, 0, 28)
	btn.Position = UDim2.new(1, offsetX, 0.5, -14)
	btn.BackgroundColor3 = Theme.GlassCard
	btn.BackgroundTransparency = 0.25
	btn.Text = text
	btn.TextColor3 = Theme.TextSecondary
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 11
	btn.AutoButtonColor = false
	btn.Parent = Header
	Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)

	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(255, 255, 255)
	s.Thickness = 1
	s.Transparency = 0.3
	s.Parent = btn

	local sc = Instance.new("UIScale")
	sc.Scale = 1
	sc.Parent = btn

	btn.MouseButton1Down:Connect(function()
		tween(sc, TweenInfo.new(0.08), {Scale = 0.88})
	end)
	btn.MouseButton1Up:Connect(function()
		tween(sc, TweenInfo.new(0.14, Enum.EasingStyle.Back), {Scale = 1})
	end)
	return btn
end

local MinBtn = createCircleBtn("—", -76)
local CloseBtn = createCircleBtn("✕", -42)

local function createGlassCard(posY, height)
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, -32, 0, height)
	card.Position = UDim2.new(0, 16, 0, posY)
	card.BackgroundColor3 = Theme.GlassCard
	card.BackgroundTransparency = 0.28
	card.BorderSizePixel = 0
	card.Parent = MainFrame
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 16)

	local st = Instance.new("UIStroke")
	st.Color = Color3.fromRGB(255, 255, 255)
	st.Thickness = 1
	st.Transparency = 0.25
	st.Parent = card
	return card
end

-- ==========================================
-- CARD 1: STATUS E PROGRESSO DA MOCHILA
-- ==========================================
local BagCard = createGlassCard(58, 64)

local StatusDot = Instance.new("Frame")
StatusDot.Size = UDim2.new(0, 8, 0, 8)
StatusDot.Position = UDim2.new(0, 12, 0, 15)
StatusDot.BackgroundColor3 = Theme.TextSecondary
StatusDot.BorderSizePixel = 0
StatusDot.Parent = BagCard
Instance.new("UICorner", StatusDot).CornerRadius = UDim.new(1, 0)

local StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(1, -105, 0, 18)
StatusLabel.Position = UDim2.new(0, 26, 0, 10)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Text = "Pronto para iniciar"
StatusLabel.TextColor3 = Theme.TextPrimary
StatusLabel.Font = Enum.Font.GothamSemibold
StatusLabel.TextSize = 12
StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
StatusLabel.TextTruncate = Enum.TextTruncate.AtEnd
StatusLabel.Parent = BagCard

local BagCountLabel = Instance.new("TextLabel")
BagCountLabel.Size = UDim2.new(0, 75, 0, 20)
BagCountLabel.Position = UDim2.new(1, -87, 0, 9)
BagCountLabel.BackgroundTransparency = 1
BagCountLabel.Text = "0 / 50"
BagCountLabel.TextColor3 = Theme.Purple
BagCountLabel.Font = Enum.Font.GothamBold
BagCountLabel.TextSize = 13
BagCountLabel.TextXAlignment = Enum.TextXAlignment.Right
BagCountLabel.Parent = BagCard

local ProgressTrack = Instance.new("Frame")
ProgressTrack.Size = UDim2.new(1, -24, 0, 7)
ProgressTrack.Position = UDim2.new(0, 12, 0, 41)
ProgressTrack.BackgroundColor3 = Theme.GlassControl
ProgressTrack.BackgroundTransparency = 0.25
ProgressTrack.BorderSizePixel = 0
ProgressTrack.Parent = BagCard
Instance.new("UICorner", ProgressTrack).CornerRadius = UDim.new(1, 0)

local ProgressFill = Instance.new("Frame")
ProgressFill.Size = UDim2.new(0, 0, 1, 0)
ProgressFill.BackgroundColor3 = Theme.Purple
ProgressFill.BorderSizePixel = 0
ProgressFill.Parent = ProgressTrack
Instance.new("UICorner", ProgressFill).CornerRadius = UDim.new(1, 0)

-- ==========================================
-- CARD 2: SELETOR DE MODO (NORMAL | PRO PLAYER | ULTRA)
-- ==========================================
local ModeCard = createGlassCard(130, 68)

local ModeHeader = Instance.new("TextLabel")
ModeHeader.Size = UDim2.new(1, -24, 0, 16)
ModeHeader.Position = UDim2.new(0, 12, 0, 7)
ModeHeader.BackgroundTransparency = 1
ModeHeader.Text = "Modo de Operação"
ModeHeader.TextColor3 = Theme.TextSecondary
ModeHeader.Font = Enum.Font.GothamMedium
ModeHeader.TextSize = 11
ModeHeader.TextXAlignment = Enum.TextXAlignment.Left
ModeHeader.Parent = ModeCard

local SegContainer = Instance.new("Frame")
SegContainer.Size = UDim2.new(1, -20, 0, 32)
SegContainer.Position = UDim2.new(0, 10, 0, 28)
SegContainer.BackgroundColor3 = Theme.GlassControl
SegContainer.BackgroundTransparency = 0.35
SegContainer.BorderSizePixel = 0
SegContainer.Parent = ModeCard
Instance.new("UICorner", SegContainer).CornerRadius = UDim.new(0, 11)

local SegPill = Instance.new("Frame")
SegPill.Size = UDim2.new(1/3, -4, 1, -4)
SegPill.Position = UDim2.new(1/3, 2, 0, 2)
SegPill.BackgroundColor3 = Theme.GlassCard
SegPill.BackgroundTransparency = 0.05
SegPill.BorderSizePixel = 0
SegPill.Parent = SegContainer
Instance.new("UICorner", SegPill).CornerRadius = UDim.new(0, 9)

local SegPillStroke = Instance.new("UIStroke")
SegPillStroke.Color = Color3.fromRGB(255, 255, 255)
SegPillStroke.Thickness = 1
SegPillStroke.Parent = SegPill

local modeButtons = {}
local modeOrder = {
	{id = "Normal", label = "Normal", idx = 0},
	{id = "Pro", label = "Pro Player", idx = 1},
	{id = "Ultra", label = "Ultra ⚡", idx = 2}
}

-- ==========================================
-- CARD 3: RADAR MURDERER (10 STUDS - TWEEN FUGA)
-- ==========================================
local RadarCard = createGlassCard(206, 42)

local RadarLabel = Instance.new("TextLabel")
RadarLabel.Size = UDim2.new(1, -76, 1, 0)
RadarLabel.Position = UDim2.new(0, 12, 0, 0)
RadarLabel.BackgroundTransparency = 1
RadarLabel.Text = "Tween Fuga Murderer (≤ 10m)"
RadarLabel.TextColor3 = Theme.TextPrimary
RadarLabel.Font = Enum.Font.GothamSemibold
RadarLabel.TextSize = 12
RadarLabel.TextXAlignment = Enum.TextXAlignment.Left
RadarLabel.Parent = RadarCard

local SwitchTrack = Instance.new("TextButton")
SwitchTrack.Size = UDim2.new(0, 46, 0, 26)
SwitchTrack.Position = UDim2.new(1, -58, 0.5, -13)
SwitchTrack.BackgroundColor3 = Theme.Green
SwitchTrack.Text = ""
SwitchTrack.AutoButtonColor = false
SwitchTrack.Parent = RadarCard
Instance.new("UICorner", SwitchTrack).CornerRadius = UDim.new(1, 0)

local SwitchThumb = Instance.new("Frame")
SwitchThumb.Size = UDim2.new(0, 22, 0, 22)
SwitchThumb.Position = UDim2.new(1, -24, 0.5, -11)
SwitchThumb.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
SwitchThumb.BorderSizePixel = 0
SwitchThumb.Parent = SwitchTrack
Instance.new("UICorner", SwitchThumb).CornerRadius = UDim.new(1, 0)

SwitchTrack.MouseButton1Click:Connect(function()
	avoidMurderer = not avoidMurderer
	if avoidMurderer then
		tween(SwitchTrack, TweenInfo.new(0.2), {BackgroundColor3 = Theme.Green})
		tween(SwitchThumb, TweenInfo.new(0.2, Enum.EasingStyle.Back), {Position = UDim2.new(1, -24, 0.5, -11)})
	else
		tween(SwitchTrack, TweenInfo.new(0.2), {BackgroundColor3 = Theme.GlassControl})
		tween(SwitchThumb, TweenInfo.new(0.2, Enum.EasingStyle.Back), {Position = UDim2.new(0, 2, 0.5, -11)})
	end
end)

-- ==========================================
-- CARD 4: SLIDER DE VELOCIDADE
-- ==========================================
local SpeedCard = createGlassCard(256, 54)

local SpeedTitle = Instance.new("TextLabel")
SpeedTitle.Size = UDim2.new(0.6, 0, 0, 18)
SpeedTitle.Position = UDim2.new(0, 12, 0, 6)
SpeedTitle.BackgroundTransparency = 1
SpeedTitle.Text = "Velocidade Movimento"
SpeedTitle.TextColor3 = Theme.TextSecondary
SpeedTitle.Font = Enum.Font.GothamMedium
SpeedTitle.TextSize = 11
SpeedTitle.TextXAlignment = Enum.TextXAlignment.Left
SpeedTitle.Parent = SpeedCard

local SpeedPill = Instance.new("TextLabel")
SpeedPill.Size = UDim2.new(0, 56, 0, 18)
SpeedPill.Position = UDim2.new(1, -68, 0, 6)
SpeedPill.BackgroundColor3 = Theme.GlassCard
SpeedPill.BackgroundTransparency = 0.1
SpeedPill.Text = "22 st/s"
SpeedPill.TextColor3 = Theme.TextPrimary
SpeedPill.Font = Enum.Font.GothamBold
SpeedPill.TextSize = 10
SpeedPill.Parent = SpeedCard
Instance.new("UICorner", SpeedPill).CornerRadius = UDim.new(1, 0)

local SliderHitbox = Instance.new("TextButton")
SliderHitbox.Size = UDim2.new(1, -24, 0, 24)
SliderHitbox.Position = UDim2.new(0, 12, 0, 26)
SliderHitbox.BackgroundTransparency = 1
SliderHitbox.Text = ""
SliderHitbox.Parent = SpeedCard

local SliderTrack = Instance.new("Frame")
SliderTrack.Size = UDim2.new(1, 0, 0, 5)
SliderTrack.Position = UDim2.new(0, 0, 0.5, -2.5)
SliderTrack.BackgroundColor3 = Theme.GlassControl
SliderTrack.BackgroundTransparency = 0.2
SliderTrack.BorderSizePixel = 0
SliderTrack.Parent = SliderHitbox
Instance.new("UICorner", SliderTrack).CornerRadius = UDim.new(1, 0)

local SliderFill = Instance.new("Frame")
SliderFill.Size = UDim2.new((walkSpeed - 16) / (23 - 16), 0, 1, 0)
SliderFill.BackgroundColor3 = Theme.Purple
SliderFill.BorderSizePixel = 0
SliderFill.Parent = SliderTrack
Instance.new("UICorner", SliderFill).CornerRadius = UDim.new(1, 0)

local Knob = Instance.new("Frame")
Knob.Size = UDim2.new(0, 18, 0, 18)
Knob.AnchorPoint = Vector2.new(0.5, 0.5)
Knob.Position = UDim2.new(1, 0, 0.5, 0)
Knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
Knob.BorderSizePixel = 0
Knob.Parent = SliderFill
Instance.new("UICorner", Knob).CornerRadius = UDim.new(1, 0)

local KnobStroke = Instance.new("UIStroke")
KnobStroke.Color = Color3.fromRGB(205, 210, 220)
KnobStroke.Thickness = 1
KnobStroke.Parent = Knob

-- ==========================================
-- CARD 5: INSTA COLLECT ANTI-KICK
-- ==========================================
local InstaCard = createGlassCard(310, 60)

local InstaLabel = Instance.new("TextLabel")
InstaLabel.Size = UDim2.new(1, -76, 0, 18)
InstaLabel.Position = UDim2.new(0, 12, 0, 7)
InstaLabel.BackgroundTransparency = 1
InstaLabel.Text = "Insta Collect (anti-kick)"
InstaLabel.TextColor3 = Theme.TextPrimary
InstaLabel.Font = Enum.Font.GothamSemibold
InstaLabel.TextSize = 12
InstaLabel.TextXAlignment = Enum.TextXAlignment.Left
InstaLabel.Parent = InstaCard

local InstaTrack = Instance.new("TextButton")
InstaTrack.Size = UDim2.new(0, 46, 0, 26)
InstaTrack.Position = UDim2.new(1, -58, 0, 5)
InstaTrack.BackgroundColor3 = Theme.GlassControl
InstaTrack.Text = ""
InstaTrack.AutoButtonColor = false
InstaTrack.Parent = InstaCard
Instance.new("UICorner", InstaTrack).CornerRadius = UDim.new(1, 0)

local InstaThumb = Instance.new("Frame")
InstaThumb.Size = UDim2.new(0, 22, 0, 22)
InstaThumb.Position = UDim2.new(0, 2, 0.5, -11)
InstaThumb.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
InstaThumb.BorderSizePixel = 0
InstaThumb.Parent = InstaTrack
Instance.new("UICorner", InstaThumb).CornerRadius = UDim.new(1, 0)

InstaTrack.MouseButton1Click:Connect(function()
	instaCollect = not instaCollect
	if instaCollect then
		tween(InstaTrack, TweenInfo.new(0.2), {BackgroundColor3 = Theme.Pink})
		tween(InstaThumb, TweenInfo.new(0.2, Enum.EasingStyle.Back), {Position = UDim2.new(1, -24, 0.5, -11)})
	else
		tween(InstaTrack, TweenInfo.new(0.2), {BackgroundColor3 = Theme.GlassControl})
		tween(InstaThumb, TweenInfo.new(0.2, Enum.EasingStyle.Back), {Position = UDim2.new(0, 2, 0.5, -11)})
	end
end)

local StepHitbox = Instance.new("TextButton")
StepHitbox.Size = UDim2.new(1, -24, 0, 22)
StepHitbox.Position = UDim2.new(0, 12, 0, 32)
StepHitbox.BackgroundTransparency = 1
StepHitbox.Text = ""
StepHitbox.Parent = InstaCard

local StepTrack = Instance.new("Frame")
StepTrack.Size = UDim2.new(1, 0, 0, 5)
StepTrack.Position = UDim2.new(0, 0, 0.5, -2.5)
StepTrack.BackgroundColor3 = Theme.GlassControl
StepTrack.BackgroundTransparency = 0.2
StepTrack.BorderSizePixel = 0
StepTrack.Parent = StepHitbox
Instance.new("UICorner", StepTrack).CornerRadius = UDim.new(1, 0)

local StepFill = Instance.new("Frame")
StepFill.Size = UDim2.new((instaStep - 3) / 17, 0, 1, 0)
StepFill.BackgroundColor3 = Theme.Pink
StepFill.BorderSizePixel = 0
StepFill.Parent = StepTrack
Instance.new("UICorner", StepFill).CornerRadius = UDim.new(1, 0)

local StepKnob = Instance.new("Frame")
StepKnob.Size = UDim2.new(0, 14, 0, 14)
StepKnob.AnchorPoint = Vector2.new(0.5, 0.5)
StepKnob.Position = UDim2.new(1, 0, 0.5, 0)
StepKnob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
StepKnob.BorderSizePixel = 0
StepKnob.Parent = StepFill
Instance.new("UICorner", StepKnob).CornerRadius = UDim.new(1, 0)

local StepKnobStroke = Instance.new("UIStroke")
StepKnobStroke.Color = Color3.fromRGB(205, 210, 220)
StepKnobStroke.Thickness = 1
StepKnobStroke.Parent = StepKnob

local stepSliding = false
local function updateStepSlider(inputX)
	local rel = math.clamp((inputX - StepTrack.AbsolutePosition.X) / math.max(StepTrack.AbsoluteSize.X, 1), 0, 1)
	instaStep = math.floor(3 + rel * 17)
	StepFill.Size = UDim2.new(rel, 0, 1, 0)
end

StepHitbox.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		stepSliding = true
		updateStepSlider(input.Position.X)
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if stepSliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		updateStepSlider(input.Position.X)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if stepSliding and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
		stepSliding = false
	end
end)

-- ==========================================
-- BOTÃO PRINCIPAL LIQUID CAPSULE
-- ==========================================
local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(1, -32, 0, 42)
ToggleBtn.Position = UDim2.new(0, 16, 1, -56)
ToggleBtn.BackgroundColor3 = Theme.Purple
ToggleBtn.Text = "Iniciar Auto Farm"
ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextSize = 13
ToggleBtn.AutoButtonColor = false
ToggleBtn.ClipsDescendants = true
ToggleBtn.Parent = MainFrame
Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(1, 0)

local BtnStroke = Instance.new("UIStroke")
BtnStroke.Color = Color3.fromRGB(255, 255, 255)
BtnStroke.Thickness = 1.2
BtnStroke.Transparency = 0.45
BtnStroke.Parent = ToggleBtn

local BtnGrad = Instance.new("UIGradient")
BtnGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(235, 235, 245)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(215, 215, 230))
})
BtnGrad.Rotation = 90
BtnGrad.Parent = ToggleBtn

local ToggleScale = Instance.new("UIScale")
ToggleScale.Scale = 1
ToggleScale.Parent = ToggleBtn

-- ==========================================
-- TROCA DE MODO (NORMAL / PRO PLAYER / ULTRA)
-- ==========================================
local function applyMode(modeId, idx)
	farmMode = modeId
	local cfg = ModeConfigs[modeId]
	walkSpeed = cfg.Speed
	cancelActiveMoveTween()

	local rel = math.clamp((walkSpeed - 16) / (23 - 16), 0, 1)
	tween(SliderFill, TweenInfo.new(0.22), {Size = UDim2.new(rel, 0, 1, 0), BackgroundColor3 = cfg.Accent})
	SpeedPill.Text = (modeId == "Ultra") and "Tween 28" or (tostring(walkSpeed) .. " st/s")
	SubTitleLabel.Text = cfg.Desc

	tween(SegPill, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(idx / 3, 2, 0, 2)
	})

	tween(IconBadge, TweenInfo.new(0.22), {BackgroundColor3 = cfg.Accent})
	BagCountLabel.TextColor3 = cfg.Accent
	ProgressFill.BackgroundColor3 = cfg.Accent
	if not farmingEnabled then
		tween(ToggleBtn, TweenInfo.new(0.22), {BackgroundColor3 = cfg.Accent})
	end

	for id, btn in pairs(modeButtons) do
		if id == modeId then
			btn.TextColor3 = cfg.Accent
			btn.Font = Enum.Font.GothamBold
		else
			btn.TextColor3 = Theme.TextSecondary
			btn.Font = Enum.Font.GothamSemibold
		end
	end
end

for _, m in ipairs(modeOrder) do
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1/3, 0, 1, 0)
	b.Position = UDim2.new(m.idx / 3, 0, 0, 0)
	b.BackgroundTransparency = 1
	b.Text = m.label
	b.TextColor3 = (m.id == "Pro") and ModeConfigs.Pro.Accent or Theme.TextSecondary
	b.Font = (m.id == "Pro") and Enum.Font.GothamBold or Enum.Font.GothamSemibold
	b.TextSize = 11
	b.Parent = SegContainer
	modeButtons[m.id] = b

	b.MouseButton1Click:Connect(function()
		applyMode(m.id, m.idx)
	end)
end

-- ==========================================
-- ANIMAÇÃO CONTÍNUA LIQUID GLASS
-- ==========================================
local animTime = 0
local renderConn = RunService.RenderStepped:Connect(function(dt)
	animTime += dt
	RimGrad.Rotation = (animTime * 28) % 360
	local sweep = ((animTime * 0.45) % 2.4) - 1.2
	SheenGrad.Offset = Vector2.new(sweep, 0)
end)

-- ==========================================
-- INTERAÇÕES: SLIDER, MINIMIZAR & ARRASTE
-- ==========================================
local sliding = false
local function updateSlider(inputX)
	local rel = math.clamp((inputX - SliderTrack.AbsolutePosition.X) / SliderTrack.AbsoluteSize.X, 0, 1)
	walkSpeed = math.floor(16 + rel * (23 - 16))
	SliderFill.Size = UDim2.new(rel, 0, 1, 0)
	if farmMode ~= "Ultra" then
		SpeedPill.Text = tostring(walkSpeed) .. " st/s"
	end
end

SliderHitbox.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		sliding = true
		tween(Knob, TweenInfo.new(0.12), {Size = UDim2.new(0, 22, 0, 22)})
		updateSlider(input.Position.X)
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		updateSlider(input.Position.X)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if sliding and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
		sliding = false
		tween(Knob, TweenInfo.new(0.15), {Size = UDim2.new(0, 18, 0, 18)})
	end
end)

local function makeDraggable(dragHandle, targetFrame)
	local dragging, dragInput, dragStart, startPos
	dragHandle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = targetFrame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	dragHandle.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input == dragInput and dragging then
			local delta = input.Position - dragStart
			local newPos = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			MainFrame.Position = newPos
			MiniPill.Position = newPos
		end
	end)
end

makeDraggable(Header, MainFrame)
makeDraggable(MiniPill, MiniPill)

MinBtn.MouseButton1Click:Connect(function()
	MiniPill.Position = MainFrame.Position
	tween(MainScale, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.85})
	task.delay(0.14, function()
		MainFrame.Visible = false
		MiniPill.Visible = true
	end)
end)

MiniPill.MouseButton1Click:Connect(function()
	MainFrame.Position = MiniPill.Position
	MiniPill.Visible = false
	MainFrame.Visible = true
	MainScale.Scale = 0.85
	tween(MainScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})
end)

-- ==========================================
-- INTELIGÊNCIA DE MOEDAS, RADAR & TWEEN SEGURO
-- ==========================================
local function updateUI(statusText, dotColor, isDanger)
	StatusLabel.Text = statusText
	BagCountLabel.Text = string.format("%d / %d", collectedCount, collectionLimit)
	PillLabel.Text = string.format("%s • %d/%d", farmMode, collectedCount, collectionLimit)

	BagCard.BackgroundColor3 = isDanger and Theme.RedSoft or Theme.GlassCard
	BagCard.BackgroundTransparency = isDanger and 0.12 or 0.28
	StatusLabel.TextColor3 = isDanger and Theme.Red or Theme.TextPrimary

	local ratio = math.clamp(collectionLimit > 0 and (collectedCount / collectionLimit) or 0, 0, 1)
	tween(ProgressFill, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(ratio, 0, 1, 0),
		BackgroundColor3 = (ratio >= 1) and Theme.Green or ModeConfigs[farmMode].Accent
	})

	if dotColor then
		StatusDot.BackgroundColor3 = dotColor
		PillDot.BackgroundColor3 = dotColor
	end
end

local function getMurdererHRP()
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			local mHrp = plr.Character:FindFirstChild("HumanoidRootPart")
			local mHum = plr.Character:FindFirstChildOfClass("Humanoid")
			if mHrp and mHum and mHum.Health > 0 then
				local hasKnife = plr.Character:FindFirstChild("Knife")
					or (plr:FindFirstChild("Backpack") and plr.Backpack:FindFirstChild("Knife"))
				if hasKnife then
					return mHrp
				end
			end
		end
	end
	return nil
end

local function getFloorPosition(char, pos)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {char}

	local hit = workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -14, 0), params)
	return hit and hit.Position or pos
end

-- Localiza apenas o mapa ativo da rodada (ignora Lobby)
local function getActiveMapAndContainer()
	for _, child in ipairs(workspace:GetChildren()) do
		if child.Name ~= "Lobby" then
			local container = child:FindFirstChild("CoinContainer")
			if container then
				return child, container
			end
		end
	end
	return nil, nil
end

local function isCoinValid(coin)
	return coin
		and coin.Parent ~= nil
		and coin.Name == "Coin_Server"
		and coin:IsA("BasePart")
		and coin.Transparency < 0.9
		and coin:FindFirstChildOfClass("TouchTransmitter") ~= nil
end

local function getActiveCoins()
	local list = {}
	local _, container = getActiveMapAndContainer()
	if not container then return list end

	for _, obj in ipairs(container:GetChildren()) do
		if isCoinValid(obj) then
			table.insert(list, obj)
		end
	end
	return list
end

local function tryTouch(hrp, coin)
	if firetouchinterest and isCoinValid(coin) and (hrp.Position - coin.Position).Magnitude <= 10.5 then
		pcall(function()
			firetouchinterest(hrp, coin, 0)
			firetouchinterest(hrp, coin, 1)
		end)
	end
end

local function collectNearbyCoins(hrp)
	local coins = getActiveCoins()
	for _, coin in ipairs(coins) do
		if (hrp.Position - coin.Position).Magnitude <= 10.5 then
			tryTouch(hrp, coin)
		end
	end
end

-- IA aprimorada: prioriza moedas realmente próximas, mesmo andar e agrupadas (clusters)
local function getSmartCoin(hrp, murdererHrp)
	local coins = getActiveCoins()
	local bestCoin = nil
	local bestScore = math.huge
	local bestDist = math.huge
	local now = tick()

	for _, coin in ipairs(coins) do
		local ignoreUntil = tempIgnore[coin]
		if not ignoreUntil or now > ignoreUntil then
			local horizDist = (Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - Vector3.new(coin.Position.X, 0, coin.Position.Z)).Magnitude
			local vertDist = math.abs(hrp.Position.Y - coin.Position.Y)
			local distMe = horizDist + (vertDist * 1.45) -- Prioriza limpar o andar atual primeiro

			local distMurd = murdererHrp and (murdererHrp.Position - coin.Position).Magnitude or 999
			if not (avoidMurderer and distMurd <= dangerRadius + 4) then
				-- Conta quantas moedas existem perto dessa (bônus para varrer salas inteiras)
				local clusterBonus = 0
				for _, other in ipairs(coins) do
					if other ~= coin and (coin.Position - other.Position).Magnitude <= 22 then
						clusterBonus += 4.5
					end
				end

				-- Penaliza apenas se o Murderer estiver realmente perto da moeda (< 32 studs)
				local dangerPenalty = (avoidMurderer and distMurd < 32) and ((32 - distMurd) * 1.5) or 0

				local score = distMe - math.min(clusterBonus, 18) + dangerPenalty
				if score < bestScore then
					bestScore = score
					bestCoin = coin
					bestDist = distMe
				end
			end
		end
	end
	return bestCoin, #coins, bestDist
end

-- Sensor inteligente para escadas, rampas e paredes
local function checkObstacleAndReact(char, hrp, hum, wpPos)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {char}

	local look = hrp.CFrame.LookVector
	local lowOrigin = hrp.Position - Vector3.new(0, 1.4, 0)
	local highOrigin = hrp.Position + Vector3.new(0, 1.5, 0)

	local lowHit = workspace:Raycast(lowOrigin, look * 3.2, params)
	local highHit = workspace:Raycast(highOrigin, look * 3.2, params)

	if lowHit and lowHit.Instance and lowHit.Instance.CanCollide then
		if lowHit.Normal.Y >= 0.45 then
			return "climbing_ramp"
		end

		if not highHit then
			hum.Jump = true
			return "jumped"
		else
			sideFlip = -sideFlip
			local sidePos = hrp.Position + (hrp.CFrame.RightVector * (3.8 * sideFlip)) - (look * 1.2)
			hum:MoveTo(sidePos)
			task.wait(0.22)
			return "sidestepped"
		end
	end

	if wpPos and (wpPos.Y - hrp.Position.Y) > 2.4 and hum:GetState() ~= Enum.HumanoidStateType.Climbing then
		hum.Jump = true
		return "stair_hop"
	end

	return "clear"
end

-- ==========================================
-- TWEENING GUIADO POR ROTA (ANTI-KICK)
-- ==========================================
local function tweenAlongSafePath(char, hrp, hum, destPos, tweenSpeed, stopOnDanger, targetCoin)
	local path = PathfindingService:CreatePath({
		AgentRadius = 1.4,
		AgentHeight = 5.0,
		AgentCanJump = true,
		AgentCanClimb = true,
		WaypointSpacing = 3.5
	})

	local ok = pcall(function()
		path:ComputeAsync(hrp.Position, destPos)
	end)

	if not ok or path.Status ~= Enum.PathStatus.Success then
		if targetCoin then
			tempIgnore[targetCoin] = tick() + 10
		end
		return false
	end

	local waypoints = path:GetWaypoints()
	for i = 2, #waypoints do
		if not farmingEnabled or hum.Health <= 0 then
			cancelActiveMoveTween()
			return false
		end
		if targetCoin and (skipTarget or not isCoinValid(targetCoin)) then
			cancelActiveMoveTween()
			return true
		end
		if stopOnDanger and avoidMurderer then
			local mHrp = getMurdererHRP()
			if mHrp and (hrp.Position - mHrp.Position).Magnitude <= dangerRadius then
				cancelActiveMoveTween()
				return false
			end
		end

		-- Eleva +3.1 studs acima do piso do waypoint para nunca enterrar no chão
		local wpPos = waypoints[i].Position + Vector3.new(0, 3.1, 0)
		local segDist = (hrp.Position - wpPos).Magnitude
		if segDist > 0.4 then
			local duration = math.clamp(segDist / tweenSpeed, 0.04, 1.5)
			hrp.AssemblyLinearVelocity = Vector3.zero

			local lookTarget = Vector3.new(wpPos.X, hrp.Position.Y, wpPos.Z)
			local goalCF = (lookTarget - hrp.Position).Magnitude > 0.1
				and CFrame.lookAt(wpPos, lookTarget)
				or CFrame.new(wpPos)

			cancelActiveMoveTween()
			activeTween = TweenService:Create(hrp, TweenInfo.new(duration, Enum.EasingStyle.Linear), {CFrame = goalCF})
			activeTween:Play()

			local segStart = tick()
			while tick() - segStart < duration do
				if not farmingEnabled or hum.Health <= 0 then
					cancelActiveMoveTween()
					return false
				end
				if targetCoin and (skipTarget or not isCoinValid(targetCoin)) then
					cancelActiveMoveTween()
					return true
				end
				if stopOnDanger and avoidMurderer then
					local mHrp = getMurdererHRP()
					if mHrp and (hrp.Position - mHrp.Position).Magnitude <= dangerRadius then
						cancelActiveMoveTween()
						return false
					end
				end

				hrp.AssemblyLinearVelocity = Vector3.zero
				collectNearbyCoins(hrp)
				if targetCoin then tryTouch(hrp, targetCoin) end
				task.wait(0.03)
			end
			cancelActiveMoveTween()
		end
	end

	collectNearbyCoins(hrp)
	if targetCoin then tryTouch(hrp, targetCoin) end
	return true
end

-- Fuga com Tweening seguro para a moeda mais distante no mapa ativo
local function tweenFleeAndCollect(char, hrp, hum, mHrp)
	local activeMap, _ = getActiveMapAndContainer()
	local coins = getActiveCoins()
	local bestCoin = nil
	local maxDist = -1

	for _, c in ipairs(coins) do
		local d = (c.Position - mHrp.Position).Magnitude
		if d > dangerRadius + 8 and d > maxDist then
			maxDist = d
			bestCoin = c
		end
	end

	local destFloor = nil
	if bestCoin then
		destFloor = getFloorPosition(char, bestCoin.Position)
	elseif activeMap then
		local mapSpawns = activeMap:FindFirstChild("Spawns")
		if mapSpawns then
			for _, sp in ipairs(mapSpawns:GetChildren()) do
				if sp:IsA("BasePart") then
					local d = (sp.Position - mHrp.Position).Magnitude
					if d > maxDist then
						maxDist = d
						destFloor = getFloorPosition(char, sp.Position)
					end
				end
			end
		end
	end

	if destFloor then
		tweenAlongSafePath(char, hrp, hum, destFloor, 29, false, bestCoin)
	end
end

-- ==========================================
-- INSTA COLLECT ANTI-KICK
--
-- Teleporte puro (CFrame de moeda em moeda) é o que gera o kick de
-- "invalid position": cada salto é um delta grande e o servidor recusa.
-- Aqui o HRP é ancorado e anda em passos pequenos (instaStep por frame),
-- então o deslocamento por tick do servidor fica dentro do aceitável.
-- O chão é sempre reamostrado por raycast antes de cada destino.
-- ==========================================
local function instaCollectPass(char, hrp, hum)
	if instaBusy then return end
	instaBusy = true

	local savedWalkSpeed = hum.WalkSpeed
	local savedAnchored = hrp.Anchored
	local deadline = os.clock() + instaBudget
	local lastCoin, lastCount = nil, 0

	hrp.Anchored = true
	hum.WalkSpeed = 0

	while farmingEnabled and instaCollect and os.clock() < deadline do
		if hum.Health <= 0 then break end
		if collectedCount >= collectionLimit then break end

		local mHrp = avoidMurderer and getMurdererHRP() or nil
		if mHrp and (hrp.Position - mHrp.Position).Magnitude <= dangerRadius then
			break
		end

		local coin = getSmartCoin(hrp, mHrp)
		if not coin then break end

		if coin == lastCoin then
			lastCount += 1
			if lastCount > 4 then
				tempIgnore[coin] = tick() + 6
				lastCoin, lastCount = nil, 0
				continue
			end
		else
			lastCoin, lastCount = coin, 0
		end

		local goal = getFloorPosition(char, coin.Position) + Vector3.new(0, 3.0, 0)
		if (goal - hrp.Position).Magnitude > 220 then
			tempIgnore[coin] = tick() + 6
			continue
		end

		local safety = 0
		while farmingEnabled and instaCollect and safety < 260 do
			safety += 1
			local delta = goal - hrp.Position
			local remaining = delta.Magnitude
			if remaining <= 0.6 then break end

			local step = math.min(instaStep, remaining)
			local nextPos = hrp.Position + delta.Unit * step
			local flat = Vector3.new(goal.X - nextPos.X, 0, goal.Z - nextPos.Z)
			local look = flat.Magnitude > 0.15 and (nextPos + flat.Unit) or nextPos
			hrp.CFrame = CFrame.lookAt(nextPos, look)

			collectNearbyCoins(hrp)
			tryTouch(hrp, coin)

			if hum.Health <= 0 or not isCoinValid(coin) then break end
			RunService.Heartbeat:Wait()
		end

		-- settle: dois frames parado para o toque registar antes de seguir
		collectNearbyCoins(hrp)
		tryTouch(hrp, coin)
		RunService.Heartbeat:Wait()
		RunService.Heartbeat:Wait()

		if isCoinValid(coin) then
			tempIgnore[coin] = tick() + 6
		end
	end

	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	hrp.Anchored = savedAnchored
	hum.WalkSpeed = savedWalkSpeed
	instaBusy = false
end

-- ==========================================
-- EVENTOS & CAMINHADA COM RE-ALVO DINÂMICO
-- ==========================================
local connStarted = CoinsStarted.OnClientEvent:Connect(function(data)
	if type(data) == "table" and data.SnowToken then
		collectedCount = data.SnowToken.CollectedAmount or 0
		collectionLimit = data.SnowToken.CollectionLimit or 50
		table.clear(tempIgnore)
		updateUI(farmingEnabled and "Partida iniciada!" or "Partida pronta", farmingEnabled and Theme.Green or ModeConfigs[farmMode].Accent, false)
	end
end)

local connCollected = CoinCollected.OnClientEvent:Connect(function(coinType, current, limit)
	if coinType == "SnowToken" then
		collectedCount = current or (collectedCount + 1)
		collectionLimit = limit or collectionLimit
		skipTarget = true
		if collectedCount >= collectionLimit then
			updateUI("Mochila cheia!", Theme.Green, false)
		else
			updateUI(farmingEnabled and ("Coletando (" .. farmMode .. ")") or "Pausado", farmingEnabled and Theme.Green or Theme.TextSecondary, false)
		end
	end
end)

local function navigateToTarget(char, hrp, hum, coin)
	skipTarget = false
	local targetPos = getFloorPosition(char, coin.Position)

	local path = PathfindingService:CreatePath({
		AgentRadius = 1.3,
		AgentHeight = 5.0,
		AgentCanJump = true,
		AgentCanClimb = true,
		WaypointSpacing = 2.6
	})

	local ok = pcall(function()
		path:ComputeAsync(hrp.Position, targetPos)
	end)

	if not ok or path.Status ~= Enum.PathStatus.Success then
		tempIgnore[coin] = tick() + 10
		return
	end

	local waypoints = path:GetWaypoints()
	local retargetCheckTick = tick()

	for i = 2, #waypoints do
		if not farmingEnabled or skipTarget or farmMode == "Ultra" or not isCoinValid(coin) then
			return
		end
		if hum.Health <= 0 then return end

		if avoidMurderer then
			local mHrp = getMurdererHRP()
			if mHrp and (hrp.Position - mHrp.Position).Magnitude <= dangerRadius then
				return
			end
		end

		hum.WalkSpeed = walkSpeed
		local wp = waypoints[i]
		if wp.Action == Enum.PathWaypointAction.Jump then
			hum.Jump = true
		end

		local wpStart = tick()
		local lastCheckPos = hrp.Position
		local stuckTimer = tick()

		while ((Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - Vector3.new(wp.Position.X, 0, wp.Position.Z)).Magnitude > 2.5)
			or (math.abs(hrp.Position.Y - wp.Position.Y) > 4.2) do

			if not farmingEnabled or skipTarget or farmMode == "Ultra" or not isCoinValid(coin) then
				return
			end
			if hum.Health <= 0 then return end

			if avoidMurderer then
				local mHrp = getMurdererHRP()
				if mHrp and (hrp.Position - mHrp.Position).Magnitude <= dangerRadius then
					return
				end
			end

			hum:MoveTo(wp.Position)
			tryTouch(hrp, coin)
			collectNearbyCoins(hrp)

			-- Reavalia a cada 0.4s se surgiu uma moeda bem mais perto no caminho
			if tick() - retargetCheckTick >= 0.4 then
				retargetCheckTick = tick()
				local currentDist = (hrp.Position - coin.Position).Magnitude
				if currentDist > 16 then
					local closerCoin, _, closerDist = getSmartCoin(hrp, avoidMurderer and getMurdererHRP() or nil)
					if closerCoin and closerCoin ~= coin and closerDist < math.min(14, currentDist * 0.55) then
						return -- Troca imediatamente para a moeda mais próxima
					end
				end
			end

			if tick() - stuckTimer >= 0.22 then
				local movedDist = (hrp.Position - lastCheckPos).Magnitude
				lastCheckPos = hrp.Position
				stuckTimer = tick()

				if movedDist < 0.65 then
					local reaction = checkObstacleAndReact(char, hrp, hum, wp.Position)
					if reaction == "sidestepped" then
						return
					end
				end
			end

			if tick() - wpStart > 3.2 then
				tempIgnore[coin] = tick() + 8
				return
			end

			task.wait(0.04)
		end
	end

	tryTouch(hrp, coin)
	collectNearbyCoins(hrp)
end

-- ==========================================
-- LOOP PRINCIPAL (NORMAL / PRO / ULTRA / INSTA)
-- ==========================================
task.spawn(function()
	while ScreenGui and ScreenGui.Parent do
		if farmingEnabled then
			local char = LocalPlayer.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")

			if hrp and hum and hum.Health > 0 then
				collectNearbyCoins(hrp)

				local mHrp = avoidMurderer and getMurdererHRP() or nil
				local distMurderer = mHrp and (hrp.Position - mHrp.Position).Magnitude or 999
				local inDanger = avoidMurderer and (distMurderer <= dangerRadius)

				if inDanger then
					updateUI("⚡ Tween Fuga (" .. math.floor(distMurderer) .. "m)!", Theme.Red, true)
					tweenFleeAndCollect(char, hrp, hum, mHrp)
				elseif collectedCount >= collectionLimit then
					updateUI("Mochila cheia (50/50)", Theme.Green, false)
					task.wait(0.45)
				elseif instaCollect then
					updateUI("⚡ Insta Collect (passo " .. instaStep .. ")", Theme.Pink, false)
					instaCollectPass(char, hrp, hum)
				else
					local coin, totalInMap = getSmartCoin(hrp, mHrp)
					if coin then
						if farmMode == "Ultra" then
							-- MODO ULTRA: Tweening guiado por rota de moeda em moeda (sem atravessar parede)
							skipTarget = false
							updateUI("⚡ Ultra Tween (" .. totalInMap .. " moedas)", Theme.Pink, false)
							local destFloor = getFloorPosition(char, coin.Position)
							tweenAlongSafePath(char, hrp, hum, destFloor, ModeConfigs.Ultra.TweenSpeed, true, coin)
						else
							-- MODOS NORMAL & PRO PLAYER: Caminhada inteligente + Escadas
							updateUI(farmMode .. " • " .. totalInMap .. " moedas", Theme.Green, false)
							navigateToTarget(char, hrp, hum, coin)
						end
					else
						if next(tempIgnore) ~= nil then
							table.clear(tempIgnore)
						end
						updateUI("Aguardando moedas...", ModeConfigs[farmMode].Accent, false)
						task.wait(0.3)
					end
				end
			else
				updateUI("Aguardando spawn...", Theme.TextSecondary, false)
				task.wait(0.45)
			end
		else
			task.wait(0.2)
		end
		task.wait(0.03)
	end
end)

-- Botão Ligar / Desligar
ToggleBtn.MouseButton1Click:Connect(function()
	tween(ToggleScale, TweenInfo.new(0.08), {Scale = 0.95})
	task.delay(0.08, function()
		if ToggleScale then tween(ToggleScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), {Scale = 1}) end
	end)

	farmingEnabled = not farmingEnabled
	if farmingEnabled then
		table.clear(tempIgnore)
		tween(ToggleBtn, TweenInfo.new(0.2), {BackgroundColor3 = Theme.Red})
		ToggleBtn.Text = "Parar Auto Farm"
		updateUI("Iniciando " .. farmMode .. "...", Theme.Green, false)
	else
		cancelActiveMoveTween()
		local char = LocalPlayer.Character
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			r.AssemblyLinearVelocity = Vector3.zero
			r.AssemblyAngularVelocity = Vector3.zero
			r.Anchored = false
		end
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and r then
			hum.WalkSpeed = 16
			hum:MoveTo(r.Position)
		end
		tween(ToggleBtn, TweenInfo.new(0.2), {BackgroundColor3 = ModeConfigs[farmMode].Accent})
		ToggleBtn.Text = "Iniciar Auto Farm"
		updateUI("Pausado", Theme.TextSecondary, false)
	end
end)

-- Fechar e limpar conexões
CloseBtn.MouseButton1Click:Connect(function()
	farmingEnabled = false
	instaCollect = false
	cancelActiveMoveTween()
	local ch = LocalPlayer.Character
	local r = ch and ch:FindFirstChild("HumanoidRootPart")
	if r then
		r.AssemblyLinearVelocity = Vector3.zero
		r.AssemblyAngularVelocity = Vector3.zero
		r.Anchored = false
	end
	renderConn:Disconnect()
	connStarted:Disconnect()
	connCollected:Disconnect()
	ScreenGui:Destroy()
end)
