local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PathfindingService = game:GetService("PathfindingService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Gameplay")
local CoinsStarted = Remotes:WaitForChild("CoinsStarted")
local CoinCollected = Remotes:WaitForChild("CoinCollected")

-- ==========================================
-- ESTADO E CONFIGURAÇÕES
-- ==========================================
local farmingEnabled = false
local avoidMurderer = true
local fleeUseInstaTP = true
local walkSpeed = 20
local dangerRadius = 10 -- Máximo de 10 studs do Murderer

local collectedCount = 0
local collectionLimit = 50
local skipTarget = false
local tempIgnore = {}
local sideFlip = 1
local lastFleeTick = 0

local parentGui = (gethui and gethui()) or CoreGui
local oldGui = parentGui:FindFirstChild("SnowTokenHubIOS")
if oldGui then oldGui:Destroy() end

-- Paleta iOS System Light
local Theme = {
	CardBg = Color3.fromRGB(255, 255, 255),
	GroupedBg = Color3.fromRGB(242, 242, 247),
	ControlBg = Color3.fromRGB(229, 229, 234),
	Stroke = Color3.fromRGB(224, 224, 230),
	TextPrimary = Color3.fromRGB(28, 28, 30),
	TextSecondary = Color3.fromRGB(110, 110, 115),
	Blue = Color3.fromRGB(0, 122, 255),
	BlueSoft = Color3.fromRGB(232, 242, 255),
	Green = Color3.fromRGB(52, 199, 89),
	Red = Color3.fromRGB(255, 59, 48),
	RedSoft = Color3.fromRGB(255, 235, 234)
}

local function tween(obj, info, props)
	local t = TweenService:Create(obj, info, props)
	t:Play()
	return t
end

-- ==========================================
-- UI CLEAN iOS
-- ==========================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SnowTokenHubIOS"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = parentGui

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 308, 0, 342)
MainFrame.Position = UDim2.new(0.5, -154, 0.18, 0)
MainFrame.BackgroundColor3 = Theme.CardBg
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 22)

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Theme.Stroke
MainStroke.Thickness = 1.2
MainStroke.Parent = MainFrame

local MainScale = Instance.new("UIScale")
MainScale.Scale = 0.92
MainScale.Parent = MainFrame
tween(MainScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})

-- Pílula Flutuante (Minimizado)
local MiniPill = Instance.new("TextButton")
MiniPill.Size = UDim2.new(0, 186, 0, 38)
MiniPill.Position = MainFrame.Position
MiniPill.BackgroundColor3 = Theme.CardBg
MiniPill.Text = ""
MiniPill.AutoButtonColor = false
MiniPill.Visible = false
MiniPill.Parent = ScreenGui
Instance.new("UICorner", MiniPill).CornerRadius = UDim.new(1, 0)

local PillStroke = Instance.new("UIStroke")
PillStroke.Color = Theme.Stroke
PillStroke.Thickness = 1.2
PillStroke.Parent = MiniPill

local PillDot = Instance.new("Frame")
PillDot.Size = UDim2.new(0, 8, 0, 8)
PillDot.Position = UDim2.new(0, 14, 0.5, -4)
PillDot.BackgroundColor3 = Theme.TextSecondary
PillDot.BorderSizePixel = 0
PillDot.Parent = MiniPill
Instance.new("UICorner", PillDot).CornerRadius = UDim.new(1, 0)

local PillLabel = Instance.new("TextLabel")
PillLabel.Size = UDim2.new(1, -52, 1, 0)
PillLabel.Position = UDim2.new(0, 28, 0, 0)
PillLabel.BackgroundTransparency = 1
PillLabel.Text = "SnowToken • 0/50"
PillLabel.TextColor3 = Theme.TextPrimary
PillLabel.Font = Enum.Font.GothamBold
PillLabel.TextSize = 12
PillLabel.TextXAlignment = Enum.TextXAlignment.Left
PillLabel.Parent = MiniPill

local PillExpandIcon = Instance.new("TextLabel")
PillExpandIcon.Size = UDim2.new(0, 22, 0, 22)
PillExpandIcon.Position = UDim2.new(1, -28, 0.5, -11)
PillExpandIcon.BackgroundColor3 = Theme.GroupedBg
PillExpandIcon.Text = "+"
PillExpandIcon.TextColor3 = Theme.Blue
PillExpandIcon.Font = Enum.Font.GothamBold
PillExpandIcon.TextSize = 14
PillExpandIcon.Parent = MiniPill
Instance.new("UICorner", PillExpandIcon).CornerRadius = UDim.new(1, 0)

-- Cabeçalho
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 54)
Header.BackgroundTransparency = 1
Header.Parent = MainFrame

local IconBadge = Instance.new("Frame")
IconBadge.Size = UDim2.new(0, 34, 0, 34)
IconBadge.Position = UDim2.new(0, 16, 0.5, -17)
IconBadge.BackgroundColor3 = Theme.BlueSoft
IconBadge.BorderSizePixel = 0
IconBadge.Parent = Header
Instance.new("UICorner", IconBadge).CornerRadius = UDim.new(0, 10)

local IconSymbol = Instance.new("TextLabel")
IconSymbol.Size = UDim2.new(1, 0, 1, 0)
IconSymbol.BackgroundTransparency = 1
IconSymbol.Text = "❄"
IconSymbol.TextColor3 = Theme.Blue
IconSymbol.Font = Enum.Font.GothamBold
IconSymbol.TextSize = 17
IconSymbol.Parent = IconBadge

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -130, 0, 18)
TitleLabel.Position = UDim2.new(0, 58, 0, 10)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = "SnowToken Smart"
TitleLabel.TextColor3 = Theme.TextPrimary
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = 14
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Parent = Header

local SubTitleLabel = Instance.new("TextLabel")
SubTitleLabel.Size = UDim2.new(1, -130, 0, 14)
SubTitleLabel.Position = UDim2.new(0, 58, 0, 28)
SubTitleLabel.BackgroundTransparency = 1
SubTitleLabel.Text = "Coleta Contínua • TP 10 studs"
SubTitleLabel.TextColor3 = Theme.TextSecondary
SubTitleLabel.Font = Enum.Font.GothamMedium
SubTitleLabel.TextSize = 11
SubTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
SubTitleLabel.Parent = Header

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 26, 0, 26)
MinBtn.Position = UDim2.new(1, -72, 0.5, -13)
MinBtn.BackgroundColor3 = Theme.GroupedBg
MinBtn.Text = "—"
MinBtn.TextColor3 = Theme.TextSecondary
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 11
MinBtn.AutoButtonColor = false
MinBtn.Parent = Header
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(1, 0)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 26, 0, 26)
CloseBtn.Position = UDim2.new(1, -40, 0.5, -13)
CloseBtn.BackgroundColor3 = Theme.GroupedBg
CloseBtn.Text = "✕"
CloseBtn.TextColor3 = Theme.TextSecondary
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 11
CloseBtn.AutoButtonColor = false
CloseBtn.Parent = Header
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(1, 0)

-- Card 1: Status e Mochila
local BagCard = Instance.new("Frame")
BagCard.Size = UDim2.new(1, -32, 0, 64)
BagCard.Position = UDim2.new(0, 16, 0, 56)
BagCard.BackgroundColor3 = Theme.GroupedBg
BagCard.BorderSizePixel = 0
BagCard.Parent = MainFrame
Instance.new("UICorner", BagCard).CornerRadius = UDim.new(0, 14)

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
BagCountLabel.TextColor3 = Theme.Blue
BagCountLabel.Font = Enum.Font.GothamBold
BagCountLabel.TextSize = 13
BagCountLabel.TextXAlignment = Enum.TextXAlignment.Right
BagCountLabel.Parent = BagCard

local ProgressTrack = Instance.new("Frame")
ProgressTrack.Size = UDim2.new(1, -24, 0, 7)
ProgressTrack.Position = UDim2.new(0, 12, 0, 41)
ProgressTrack.BackgroundColor3 = Theme.ControlBg
ProgressTrack.BorderSizePixel = 0
ProgressTrack.Parent = BagCard
Instance.new("UICorner", ProgressTrack).CornerRadius = UDim.new(1, 0)

local ProgressFill = Instance.new("Frame")
ProgressFill.Size = UDim2.new(0, 0, 1, 0)
ProgressFill.BackgroundColor3 = Theme.Blue
ProgressFill.BorderSizePixel = 0
ProgressFill.Parent = ProgressTrack
Instance.new("UICorner", ProgressFill).CornerRadius = UDim.new(1, 0)

-- Card 2: Fuga do Murderer + Seletor de Modo
local MurdererCard = Instance.new("Frame")
MurdererCard.Size = UDim2.new(1, -32, 0, 82)
MurdererCard.Position = UDim2.new(0, 16, 0, 128)
MurdererCard.BackgroundColor3 = Theme.GroupedBg
MurdererCard.BorderSizePixel = 0
MurdererCard.Parent = MainFrame
Instance.new("UICorner", MurdererCard).CornerRadius = UDim.new(0, 14)

local MurdererLabel = Instance.new("TextLabel")
MurdererLabel.Size = UDim2.new(1, -76, 0, 38)
MurdererLabel.Position = UDim2.new(0, 12, 0, 2)
MurdererLabel.BackgroundTransparency = 1
MurdererLabel.Text = "Evitar Murderer (< 10m)"
MurdererLabel.TextColor3 = Theme.TextPrimary
MurdererLabel.Font = Enum.Font.GothamSemibold
MurdererLabel.TextSize = 12
MurdererLabel.TextXAlignment = Enum.TextXAlignment.Left
MurdererLabel.Parent = MurdererCard

local SwitchTrack = Instance.new("TextButton")
SwitchTrack.Size = UDim2.new(0, 44, 0, 24)
SwitchTrack.Position = UDim2.new(1, -56, 0, 9)
SwitchTrack.BackgroundColor3 = Theme.Green
SwitchTrack.Text = ""
SwitchTrack.AutoButtonColor = false
SwitchTrack.Parent = MurdererCard
Instance.new("UICorner", SwitchTrack).CornerRadius = UDim.new(1, 0)

local SwitchThumb = Instance.new("Frame")
SwitchThumb.Size = UDim2.new(0, 20, 0, 20)
SwitchThumb.Position = UDim2.new(1, -22, 0.5, -10)
SwitchThumb.BackgroundColor3 = Theme.CardBg
SwitchThumb.BorderSizePixel = 0
SwitchThumb.Parent = SwitchTrack
Instance.new("UICorner", SwitchThumb).CornerRadius = UDim.new(1, 0)

-- Segmented Control iOS (Tipo de Fuga)
local SegBg = Instance.new("Frame")
SegBg.Size = UDim2.new(1, -24, 0, 28)
SegBg.Position = UDim2.new(0, 12, 0, 44)
SegBg.BackgroundColor3 = Theme.ControlBg
SegBg.BorderSizePixel = 0
SegBg.Parent = MurdererCard
Instance.new("UICorner", SegBg).CornerRadius = UDim.new(0, 8)

local SegIndicator = Instance.new("Frame")
SegIndicator.Size = UDim2.new(0.5, -3, 1, -4)
SegIndicator.Position = UDim2.new(0.5, 1, 0, 2)
SegIndicator.BackgroundColor3 = Theme.CardBg
SegIndicator.BorderSizePixel = 0
SegIndicator.Parent = SegBg
Instance.new("UICorner", SegIndicator).CornerRadius = UDim.new(0, 6)

local RunModeBtn = Instance.new("TextButton")
RunModeBtn.Size = UDim2.new(0.5, 0, 1, 0)
RunModeBtn.Position = UDim2.new(0, 0, 0, 0)
RunModeBtn.BackgroundTransparency = 1
RunModeBtn.Text = "Correr"
RunModeBtn.TextColor3 = Theme.TextSecondary
RunModeBtn.Font = Enum.Font.GothamSemibold
RunModeBtn.TextSize = 11
RunModeBtn.Parent = SegBg

local TpModeBtn = Instance.new("TextButton")
TpModeBtn.Size = UDim2.new(0.5, 0, 1, 0)
TpModeBtn.Position = UDim2.new(0.5, 0, 0, 0)
TpModeBtn.BackgroundTransparency = 1
TpModeBtn.Text = "TP Coletando"
TpModeBtn.TextColor3 = Theme.TextPrimary
TpModeBtn.Font = Enum.Font.GothamBold
TpModeBtn.TextSize = 11
TpModeBtn.Parent = SegBg

RunModeBtn.MouseButton1Click:Connect(function()
	fleeUseInstaTP = false
	tween(SegIndicator, TweenInfo.new(0.18, Enum.EasingStyle.Quad), {Position = UDim2.new(0, 2, 0, 2)})
	RunModeBtn.TextColor3 = Theme.TextPrimary
	RunModeBtn.Font = Enum.Font.GothamBold
	TpModeBtn.TextColor3 = Theme.TextSecondary
	TpModeBtn.Font = Enum.Font.GothamSemibold
end)

TpModeBtn.MouseButton1Click:Connect(function()
	fleeUseInstaTP = true
	tween(SegIndicator, TweenInfo.new(0.18, Enum.EasingStyle.Quad), {Position = UDim2.new(0.5, 1, 0, 2)})
	TpModeBtn.TextColor3 = Theme.TextPrimary
	TpModeBtn.Font = Enum.Font.GothamBold
	RunModeBtn.TextColor3 = Theme.TextSecondary
	RunModeBtn.Font = Enum.Font.GothamSemibold
end)

SwitchTrack.MouseButton1Click:Connect(function()
	avoidMurderer = not avoidMurderer
	if avoidMurderer then
		tween(SwitchTrack, TweenInfo.new(0.18), {BackgroundColor3 = Theme.Green})
		tween(SwitchThumb, TweenInfo.new(0.18, Enum.EasingStyle.Quad), {Position = UDim2.new(1, -22, 0.5, -10)})
	else
		tween(SwitchTrack, TweenInfo.new(0.18), {BackgroundColor3 = Theme.ControlBg})
		tween(SwitchThumb, TweenInfo.new(0.18, Enum.EasingStyle.Quad), {Position = UDim2.new(0, 2, 0.5, -10)})
	end
end)

-- Card 3: Slider Velocidade
local SpeedCard = Instance.new("Frame")
SpeedCard.Size = UDim2.new(1, -32, 0, 56)
SpeedCard.Position = UDim2.new(0, 16, 0, 218)
SpeedCard.BackgroundColor3 = Theme.GroupedBg
SpeedCard.BorderSizePixel = 0
SpeedCard.Parent = MainFrame
Instance.new("UICorner", SpeedCard).CornerRadius = UDim.new(0, 14)

local SpeedTitle = Instance.new("TextLabel")
SpeedTitle.Size = UDim2.new(0.6, 0, 0, 18)
SpeedTitle.Position = UDim2.new(0, 12, 0, 7)
SpeedTitle.BackgroundTransparency = 1
SpeedTitle.Text = "Velocidade Coleta"
SpeedTitle.TextColor3 = Theme.TextSecondary
SpeedTitle.Font = Enum.Font.GothamMedium
SpeedTitle.TextSize = 11
SpeedTitle.TextXAlignment = Enum.TextXAlignment.Left
SpeedTitle.Parent = SpeedCard

local SpeedPill = Instance.new("TextLabel")
SpeedPill.Size = UDim2.new(0, 54, 0, 18)
SpeedPill.Position = UDim2.new(1, -66, 0, 7)
SpeedPill.BackgroundColor3 = Theme.CardBg
SpeedPill.Text = "20 st/s"
SpeedPill.TextColor3 = Theme.TextPrimary
SpeedPill.Font = Enum.Font.GothamBold
SpeedPill.TextSize = 10
SpeedPill.Parent = SpeedCard
Instance.new("UICorner", SpeedPill).CornerRadius = UDim.new(1, 0)

local SliderHitbox = Instance.new("TextButton")
SliderHitbox.Size = UDim2.new(1, -24, 0, 24)
SliderHitbox.Position = UDim2.new(0, 12, 0, 27)
SliderHitbox.BackgroundTransparency = 1
SliderHitbox.Text = ""
SliderHitbox.Parent = SpeedCard

local SliderTrack = Instance.new("Frame")
SliderTrack.Size = UDim2.new(1, 0, 0, 5)
SliderTrack.Position = UDim2.new(0, 0, 0.5, -2.5)
SliderTrack.BackgroundColor3 = Theme.ControlBg
SliderTrack.BorderSizePixel = 0
SliderTrack.Parent = SliderHitbox
Instance.new("UICorner", SliderTrack).CornerRadius = UDim.new(1, 0)

local SliderFill = Instance.new("Frame")
SliderFill.Size = UDim2.new((walkSpeed - 16) / (23 - 16), 0, 1, 0)
SliderFill.BackgroundColor3 = Theme.Blue
SliderFill.BorderSizePixel = 0
SliderFill.Parent = SliderTrack
Instance.new("UICorner", SliderFill).CornerRadius = UDim.new(1, 0)

local Knob = Instance.new("Frame")
Knob.Size = UDim2.new(0, 18, 0, 18)
Knob.AnchorPoint = Vector2.new(0.5, 0.5)
Knob.Position = UDim2.new(1, 0, 0.5, 0)
Knob.BackgroundColor3 = Theme.CardBg
Knob.BorderSizePixel = 0
Knob.Parent = SliderFill
Instance.new("UICorner", Knob).CornerRadius = UDim.new(1, 0)

local KnobStroke = Instance.new("UIStroke")
KnobStroke.Color = Color3.fromRGB(210, 210, 218)
KnobStroke.Thickness = 1
KnobStroke.Parent = Knob

-- Botão Principal
local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(1, -32, 0, 40)
ToggleBtn.Position = UDim2.new(0, 16, 1, -54)
ToggleBtn.BackgroundColor3 = Theme.Blue
ToggleBtn.Text = "Iniciar Auto Farm"
ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextSize = 13
ToggleBtn.AutoButtonColor = false
ToggleBtn.Parent = MainFrame
Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(1, 0)

local ToggleScale = Instance.new("UIScale")
ToggleScale.Scale = 1
ToggleScale.Parent = ToggleBtn

-- ==========================================
-- CONTROLES DE UI
-- ==========================================
local sliding = false
local function updateSlider(inputX)
	local rel = math.clamp((inputX - SliderTrack.AbsolutePosition.X) / SliderTrack.AbsoluteSize.X, 0, 1)
	walkSpeed = math.floor(16 + rel * (23 - 16))
	SliderFill.Size = UDim2.new(rel, 0, 1, 0)
	SpeedPill.Text = tostring(walkSpeed) .. " st/s"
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
-- RADAR DO MURDERER & INSTA TP COLETANDO
-- ==========================================
local function updateUI(statusText, dotColor, isDanger)
	StatusLabel.Text = statusText
	BagCountLabel.Text = string.format("%d / %d", collectedCount, collectionLimit)
	PillLabel.Text = string.format("SnowToken • %d/%d", collectedCount, collectionLimit)

	BagCard.BackgroundColor3 = isDanger and Theme.RedSoft or Theme.GroupedBg
	StatusLabel.TextColor3 = isDanger and Theme.Red or Theme.TextPrimary

	local ratio = math.clamp(collectionLimit > 0 and (collectedCount / collectionLimit) or 0, 0, 1)
	tween(ProgressFill, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(ratio, 0, 1, 0),
		BackgroundColor3 = (ratio >= 1) and Theme.Green or Theme.Blue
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

-- Localiza o mapa ativo da partida (ignora completamente o Lobby)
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

local function getActiveCoins()
	local list = {}
	local _, container = getActiveMapAndContainer()
	if not container then return list end

	for _, obj in ipairs(container:GetChildren()) do
		if obj.Name == "Coin_Server" and obj:IsA("BasePart") and obj:FindFirstChildOfClass("TouchTransmitter") then
			table.insert(list, obj)
		end
	end
	return list
end

local function tryTouch(hrp, coin)
	if firetouchinterest and coin and coin.Parent and (hrp.Position - coin.Position).Magnitude <= 10 then
		pcall(function()
			firetouchinterest(hrp, coin, 0)
			firetouchinterest(hrp, coin, 1)
		end)
	end
end

-- Coleta automaticamente qualquer moeda dentro de 10 studs (no TP ou no caminho)
local function collectNearbyCoins(hrp)
	local coins = getActiveCoins()
	for _, coin in ipairs(coins) do
		if (hrp.Position - coin.Position).Magnitude <= 10 then
			tryTouch(hrp, coin)
		end
	end
end

-- Pega a moeda (ou spawn do mapa) mais distante do Murderer (> 10 studs)
local function getFarthestSafeTarget(char, hrp, mHrp)
	local activeMap, _ = getActiveMapAndContainer()
	local coins = getActiveCoins()
	local bestCoin = nil
	local maxCoinDist = -1

	-- 1. Prioriza teleportar direto na moeda mais longe do Murderer
	for _, c in ipairs(coins) do
		local d = (c.Position - mHrp.Position).Magnitude
		if d > dangerRadius and d > maxCoinDist then
			maxCoinDist = d
			bestCoin = c
		end
	end

	if bestCoin then
		return bestCoin.Position + Vector3.new(0, 1.5, 0), bestCoin
	end

	-- 2. Fallback: spawns internos do mapa ativo (nunca Lobby)
	local bestPos = nil
	local maxDist = -1
	if activeMap then
		local mapSpawns = activeMap:FindFirstChild("Spawns")
		if mapSpawns then
			for _, sp in ipairs(mapSpawns:GetChildren()) do
				if sp:IsA("BasePart") then
					local d = (sp.Position - mHrp.Position).Magnitude
					if d > maxDist then
						maxDist = d
						bestPos = sp.Position
					end
				end
			end
		end
	end

	if bestPos then
		return getFloorPosition(char, bestPos) + Vector3.new(0, 3.0, 0), nil
	end

	local awayDir = (hrp.Position - mHrp.Position).Unit
	return getFloorPosition(char, hrp.Position + awayDir * 45) + Vector3.new(0, 3.0, 0), nil
end

-- TP Direto em cima da moeda distante e já coleta na chegada
local function instaTPFleeAndCollect(char, hrp, hum, mHrp)
	local destPos, targetCoin = getFarthestSafeTarget(char, hrp, mHrp)
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.CFrame = CFrame.new(destPos)
	hum:MoveTo(destPos)

	if targetCoin then
		tryTouch(hrp, targetCoin)
	end
	collectNearbyCoins(hrp)
	lastFleeTick = tick()
end

-- Sensor Raycast duplo para caminhada normal
local function checkObstacleAndReact(char, hrp, hum)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {char}

	local look = hrp.CFrame.LookVector
	local lowOrigin = hrp.Position - Vector3.new(0, 1.3, 0)
	local highOrigin = hrp.Position + Vector3.new(0, 1.4, 0)

	local lowHit = workspace:Raycast(lowOrigin, look * 3.4, params)
	local highHit = workspace:Raycast(highOrigin, look * 3.4, params)

	if lowHit and lowHit.Instance and lowHit.Instance.CanCollide then
		if not highHit then
			hum.Jump = true
			return "jumped"
		else
			sideFlip = -sideFlip
			local sidePos = hrp.Position + (hrp.CFrame.RightVector * (4 * sideFlip)) - (look * 1.5)
			hum:MoveTo(sidePos)
			task.wait(0.25)
			return "sidestepped"
		end
	end
	return "clear"
end

-- ==========================================
-- EVENTOS & COLETA
-- ==========================================
local connStarted = CoinsStarted.OnClientEvent:Connect(function(data)
	if type(data) == "table" and data.SnowToken then
		collectedCount = data.SnowToken.CollectedAmount or 0
		collectionLimit = data.SnowToken.CollectionLimit or 50
		table.clear(tempIgnore)
		updateUI(farmingEnabled and "Partida iniciada!" or "Partida pronta", farmingEnabled and Theme.Green or Theme.Blue, false)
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
			updateUI(farmingEnabled and "Coletando moedas..." or "Pausado", farmingEnabled and Theme.Green or Theme.TextSecondary, false)
		end
	end
end)

local function getBestCoin(hrp, murdererHrp)
	local coins = getActiveCoins()
	local bestCoin = nil
	local bestScore = math.huge
	local now = tick()

	for _, coin in ipairs(coins) do
		local ignoreUntil = tempIgnore[coin]
		if not ignoreUntil or now > ignoreUntil then
			local distMe = (hrp.Position - coin.Position).Magnitude
			local distMurd = murdererHrp and (murdererHrp.Position - coin.Position).Magnitude or 999

			if not (avoidMurderer and distMurd <= dangerRadius) then
				local score = distMe - math.min(distMurd, 60) * 0.45
				if score < bestScore then
					bestScore = score
					bestCoin = coin
				end
			end
		end
	end
	return bestCoin, #coins
end

local function navigateToTarget(char, hrp, hum, coin)
	skipTarget = false
	local targetPos = getFloorPosition(char, coin.Position)

	local path = PathfindingService:CreatePath({
		AgentRadius = 1.6,
		AgentHeight = 5.0,
		AgentCanJump = true,
		AgentCanClimb = true,
		WaypointSpacing = 3.2
	})

	local ok = pcall(function()
		path:ComputeAsync(hrp.Position, targetPos)
	end)

	if not ok or path.Status ~= Enum.PathStatus.Success then
		tempIgnore[coin] = tick() + 12
		return
	end

	local waypoints = path:GetWaypoints()
	for i = 2, #waypoints do
		if not farmingEnabled or skipTarget or not coin.Parent or not coin:FindFirstChildOfClass("TouchTransmitter") then
			return
		end
		if hum.Health <= 0 then return end

		if avoidMurderer then
			local mHrp = getMurdererHRP()
			if mHrp and (hrp.Position - mHrp.Position).Magnitude <= dangerRadius then
				return -- Aborta caminhada na hora para teleportar coletando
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

		while (Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - Vector3.new(wp.Position.X, 0, wp.Position.Z)).Magnitude > 2.6 do
			if not farmingEnabled or skipTarget or not coin.Parent or not coin:FindFirstChildOfClass("TouchTransmitter") then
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

			if tick() - stuckTimer >= 0.25 then
				local movedDist = (hrp.Position - lastCheckPos).Magnitude
				lastCheckPos = hrp.Position
				stuckTimer = tick()

				if movedDist < 0.7 then
					local reaction = checkObstacleAndReact(char, hrp, hum)
					if reaction == "sidestepped" then
						return
					end
				end
			end

			if tick() - wpStart > 2.8 then
				tempIgnore[coin] = tick() + 10
				return
			end

			task.wait(0.05)
		end
	end

	tryTouch(hrp, coin)
	collectNearbyCoins(hrp)
end

-- ==========================================
-- LOOP PRINCIPAL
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
					if fleeUseInstaTP and (tick() - lastFleeTick > 0.35) then
						updateUI("⚡ TP Coletando (" .. math.floor(distMurderer) .. "m)!", Theme.Red, true)
						instaTPFleeAndCollect(char, hrp, hum, mHrp)
					elseif not fleeUseInstaTP then
						updateUI("⚠ Correndo (" .. math.floor(distMurderer) .. "m)!", Theme.Red, true)
						local awayDir = (hrp.Position - mHrp.Position).Unit
						hum.WalkSpeed = 24
						hum:MoveTo(getFloorPosition(char, hrp.Position + awayDir * 25))
						checkObstacleAndReact(char, hrp, hum)
						collectNearbyCoins(hrp)
					end
				elseif collectedCount >= collectionLimit then
					updateUI("Mochila cheia (50/50)", Theme.Green, false)
					task.wait(0.5)
				else
					local coin, totalInMap = getBestCoin(hrp, mHrp)
					if coin then
						updateUI("Coletando (" .. totalInMap .. " no mapa)", Theme.Green, false)
						navigateToTarget(char, hrp, hum, coin)
					else
						if next(tempIgnore) ~= nil then
							table.clear(tempIgnore)
						end
						updateUI("Aguardando moedas...", Theme.Blue, false)
						task.wait(0.35)
					end
				end
			else
				updateUI("Aguardando spawn...", Theme.TextSecondary, false)
				task.wait(0.5)
			end
		else
			task.wait(0.25)
		end
		task.wait(0.03)
	end
end)

-- Botão Ligar / Desligar
ToggleBtn.MouseButton1Click:Connect(function()
	tween(ToggleScale, TweenInfo.new(0.08), {Scale = 0.96})
	task.delay(0.08, function()
		if ToggleScale then tween(ToggleScale, TweenInfo.new(0.14), {Scale = 1}) end
	end)

	farmingEnabled = not farmingEnabled
	if farmingEnabled then
		table.clear(tempIgnore)
		tween(ToggleBtn, TweenInfo.new(0.2), {BackgroundColor3 = Theme.Red})
		ToggleBtn.Text = "Parar Auto Farm"
		updateUI("Procurando moedas...", Theme.Green, false)
	else
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and char:FindFirstChild("HumanoidRootPart") then
			hum.WalkSpeed = 16
			hum:MoveTo(char.HumanoidRootPart.Position)
		end
		tween(ToggleBtn, TweenInfo.new(0.2), {BackgroundColor3 = Theme.Blue})
		ToggleBtn.Text = "Iniciar Auto Farm"
		updateUI("Pausado", Theme.TextSecondary, false)
	end
end)

-- Fechar
CloseBtn.MouseButton1Click:Connect(function()
	farmingEnabled = false
	connStarted:Disconnect()
	connCollected:Disconnect()
	ScreenGui:Destroy()
end)
