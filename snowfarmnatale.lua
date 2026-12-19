local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local ContentProvider = game:GetService("ContentProvider")

local LocalPlayer = Players.LocalPlayer

-- ==========================================
-- ESTADO & CONFIGURAÇÃO
-- ==========================================
local farmingEnabled = false
local matchActive = false
local roundFinished = false
local noclipActive = false
local holdPosition = nil
local spinAngle = 0
local travelDir = Vector3.new(0, 0, -1) -- direção do movimento (nariz da "bala")

local tweenSpeed = 22   -- velocidade normal (studs/s)
local fleeSpeed = 22   -- velocidade ao fugir do assassino
local spinSpeed = 30    -- rad/s do giro em torno do próprio eixo
local mapMargin = 60    -- tolerância (studs) para considerar que está dentro do mapa
local dangerRadius = 11
local collectedCount = 0
local collectionLimit = 50
local skipTarget = false
local coinIgnoreUntil = {}
local lastCachedRoofPos = nil
local noCoinSince = nil   -- desde quando não há moeda válida
local idleParked = false  -- já estacionou no teto por falta de moedas
local lastDebugPrint = 0
local lastRoofTime = 0
local DEBUG = true        -- imprime diagnóstico no console (F9)

local function getSafeGuiParent()
	if gethui then
		local ok, res = pcall(gethui)
		if ok and res then return res end
	end
	local okCore = pcall(function()
		local _ = CoreGui.Name
	end)
	if okCore then
		return CoreGui
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local parentGui = getSafeGuiParent()
local oldGui = parentGui:FindFirstChild("SnowFarmV1Glass")
if oldGui then oldGui:Destroy() end

local Theme = {
	GlassBase = Color3.fromRGB(250, 252, 250),
	GlassCard = Color3.fromRGB(255, 255, 255),
	GlassControl = Color3.fromRGB(226, 236, 230),
	TextPrimary = Color3.fromRGB(24, 32, 28),
	TextSecondary = Color3.fromRGB(98, 112, 104),
	Accent = Color3.fromRGB(200, 32, 56),   -- vermelho natalino
	Blue = Color3.fromRGB(52, 130, 210),    -- azul gelo
	Green = Color3.fromRGB(24, 150, 72),    -- verde pinheiro
	Red = Color3.fromRGB(205, 38, 46),
	RedSoft = Color3.fromRGB(255, 228, 230),
	Gold = Color3.fromRGB(232, 178, 48)     -- dourado
}

local function tween(obj, info, props)
	local t = TweenService:Create(obj, info, props)
	t:Play()
	return t
end

-- ==========================================
-- ASSETS (cole aqui seus rbxassetid se quiser trocar)
-- ==========================================
local Assets = {
	-- Sons de clique: tenta em ordem e usa o primeiro que carregar.
	-- Os rbxasset:// são arquivos do próprio cliente do Roblox. Para usar um som seu,
	-- descomente a linha abaixo e troque pelo ID (precisa ser um áudio público).
	ClickSounds = {
		-- "rbxassetid://SEU_ID_AQUI",
		"rbxasset://sounds/switch.wav",
		"rbxasset://sounds/button.wav",
		"rbxasset://sounds/clickfast.wav",
		"rbxasset://sounds/electronicpingshort.wav",
	},
	-- Ícone do cabeçalho (opcional). Vazio = usa o emoji 🎄
	-- Ex.: Icon = "rbxassetid://SEU_ID_AQUI"
	Icon = "",
	-- Textura das faíscas douradas (arquivo do cliente)
	Sparkle = "rbxasset://textures/particles/sparkles_main.dds",
}

local function disableNoclipAndRestore()
	local wasActive = noclipActive or holdPosition ~= nil
	noclipActive = false
	holdPosition = nil
	-- Se o noclip não estava ativo não mexe no personagem (evita travadinhas no lobby)
	if not wasActive then return end
	local char = LocalPlayer.Character
	if not char then return end

	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp then
		hrp.Anchored = false
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		-- Deixa o personagem em pé novamente ao parar
		hrp.CFrame = CFrame.new(hrp.Position)
	end

	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.PlatformStand = false
	end

	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") then
			if part.Name == "HumanoidRootPart" or part.Name == "Torso" or part.Name == "UpperTorso" or part.Name == "LowerTorso" or part.Name == "Head" then
				part.CanCollide = true
			end
		end
	end
end

-- ==========================================
-- UI LIQUID GLASS ANIMADA (SNOWFARM V1)
-- ==========================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SnowFarmV1Glass"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = parentGui

-- Sons de clique
local clickSounds = {}
for _, id in ipairs(Assets.ClickSounds) do
	local s = Instance.new("Sound")
	s.Name = "SnowFarmClick"
	s.SoundId = id
	s.Volume = 0.7
	s.Parent = ScreenGui
	table.insert(clickSounds, s)
end
task.spawn(function()
	pcall(function()
		ContentProvider:PreloadAsync(clickSounds)
	end)
end)

local function playClick()
	for _, s in ipairs(clickSounds) do
		if s.IsLoaded and s.TimeLength > 0 then
			s.PlaybackSpeed = 0.95 + math.random() * 0.15
			s.TimePosition = 0
			s:Play()
			return
		end
	end
end

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 290, 0, 212)
MainFrame.Position = UDim2.new(0.5, -145, 0.18, 0)
MainFrame.BackgroundColor3 = Theme.GlassBase
MainFrame.BackgroundTransparency = 0.14
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 26)

local GlassBgGrad = Instance.new("UIGradient")
GlassBgGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(240, 250, 244)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 236, 238))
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
	ColorSequenceKeypoint.new(0, Color3.fromRGB(220, 50, 70)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(40, 165, 95)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(240, 190, 70))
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
MainScale.Scale = 1
MainScale.Parent = MainFrame

-- Pílula Flutuante (Minimizado)
local MiniPill = Instance.new("TextButton")
MiniPill.Size = UDim2.new(0, 196, 0, 40)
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
PillLabel.Text = "OFF • 0/50"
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
PillExpandIcon.TextColor3 = Theme.Accent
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
IconBadge.BackgroundColor3 = Theme.Green
IconBadge.BackgroundTransparency = 0.1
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
IconSymbol.Text = "🎄"
IconSymbol.TextColor3 = Color3.fromRGB(255, 255, 255)
IconSymbol.Font = Enum.Font.GothamBold
IconSymbol.TextSize = 18
IconSymbol.Parent = IconBadge

-- Ícone por imagem (opcional, via Assets.Icon). Se não carregar, fica o emoji.
if Assets.Icon ~= "" then
	local IconImage = Instance.new("ImageLabel")
	IconImage.AnchorPoint = Vector2.new(0.5, 0.5)
	IconImage.Position = UDim2.new(0.5, 0, 0.5, 0)
	IconImage.Size = UDim2.new(0, 24, 0, 24)
	IconImage.BackgroundTransparency = 1
	IconImage.Image = Assets.Icon
	IconImage.Parent = IconBadge
	task.spawn(function()
		local t0 = tick()
		while tick() - t0 < 3 and not IconImage.IsLoaded do
			task.wait(0.1)
		end
		if IconImage.IsLoaded then
			IconSymbol.Visible = false
		else
			IconImage:Destroy()
		end
	end)
end

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -135, 0, 18)
TitleLabel.Position = UDim2.new(0, 60, 0, 11)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = "SnowFarm V1"
TitleLabel.TextColor3 = Theme.TextPrimary
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = 15
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Parent = Header

local SubTitleLabel = Instance.new("TextLabel")
SubTitleLabel.Size = UDim2.new(1, -135, 0, 14)
SubTitleLabel.Position = UDim2.new(0, 60, 0, 30)
SubTitleLabel.BackgroundTransparency = 1
SubTitleLabel.Text = "🎅 maded by yoaredevs"
SubTitleLabel.TextColor3 = Theme.TextSecondary
SubTitleLabel.Font = Enum.Font.GothamMedium
SubTitleLabel.TextSize = 11
SubTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
SubTitleLabel.Parent = Header

local function createCircleBtn(kind, offsetX, hoverColor)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 28, 0, 28)
	btn.Position = UDim2.new(1, offsetX, 0.5, -14)
	btn.BackgroundColor3 = Theme.GlassCard
	btn.BackgroundTransparency = 0.25
	btn.Text = ""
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

	-- Ícone desenhado com frames (não depende de fonte, então nunca vira "caixinha")
	local glyphs = {}
	local function bar(w, h, rot)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.new(0.5, 0, 0.5, 0)
		f.Size = UDim2.new(0, w, 0, h)
		f.Rotation = rot
		f.BackgroundColor3 = Theme.TextSecondary
		f.BorderSizePixel = 0
		f.Parent = btn
		Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
		table.insert(glyphs, f)
	end
	if kind == "close" then
		bar(13, 2, 45)
		bar(13, 2, -45)
	else
		bar(11, 2, 0)
	end

	local hovered = false
	local function setHover(on)
		hovered = on
		local info = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		tween(btn, info, {
			BackgroundColor3 = on and hoverColor or Theme.GlassCard,
			BackgroundTransparency = on and 0.05 or 0.25,
			Rotation = (on and kind == "close") and 90 or 0
		})
		tween(sc, info, {Scale = on and 1.1 or 1})
		for _, g in ipairs(glyphs) do
			tween(g, info, {BackgroundColor3 = on and Color3.fromRGB(255, 255, 255) or Theme.TextSecondary})
		end
	end

	btn.MouseEnter:Connect(function() setHover(true) end)
	btn.MouseLeave:Connect(function() setHover(false) end)
	btn.MouseButton1Down:Connect(function()
		playClick()
		tween(sc, TweenInfo.new(0.08), {Scale = 0.88})
	end)
	btn.MouseButton1Up:Connect(function()
		tween(sc, TweenInfo.new(0.14, Enum.EasingStyle.Back), {Scale = hovered and 1.1 or 1})
	end)
	return btn
end

local MinBtn = createCircleBtn("min", -76, Theme.Gold)
local CloseBtn = createCircleBtn("close", -42, Theme.Red)

-- Card de Progresso
local BagCard = Instance.new("Frame")
BagCard.Size = UDim2.new(1, -32, 0, 64)
BagCard.Position = UDim2.new(0, 16, 0, 62)
BagCard.BackgroundColor3 = Theme.GlassCard
BagCard.BackgroundTransparency = 0.28
BagCard.BorderSizePixel = 0
BagCard.Parent = MainFrame
Instance.new("UICorner", BagCard).CornerRadius = UDim.new(0, 16)

local BagStroke = Instance.new("UIStroke")
BagStroke.Color = Color3.fromRGB(255, 255, 255)
BagStroke.Thickness = 1
BagStroke.Transparency = 0.25
BagStroke.Parent = BagCard

local StatusDot = Instance.new("Frame")
StatusDot.Size = UDim2.new(0, 8, 0, 8)
StatusDot.Position = UDim2.new(0, 12, 0, 15)
StatusDot.BackgroundColor3 = Theme.TextSecondary
StatusDot.BorderSizePixel = 0
StatusDot.Parent = BagCard
Instance.new("UICorner", StatusDot).CornerRadius = UDim.new(1, 0)

-- Anel que pulsa em volta da bolinha quando o farm está ligado
local StatusRing = Instance.new("Frame")
StatusRing.AnchorPoint = Vector2.new(0.5, 0.5)
StatusRing.Position = UDim2.new(0, 16, 0, 19)
StatusRing.Size = UDim2.new(0, 8, 0, 8)
StatusRing.BackgroundTransparency = 1
StatusRing.Visible = false
StatusRing.Parent = BagCard
Instance.new("UICorner", StatusRing).CornerRadius = UDim.new(1, 0)

local StatusRingStroke = Instance.new("UIStroke")
StatusRingStroke.Thickness = 1.5
StatusRingStroke.Color = Theme.Green
StatusRingStroke.Parent = StatusRing

local StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(1, -100, 0, 18)
StatusLabel.Position = UDim2.new(0, 26, 0, 10)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Text = "Ultra Noclip • OFF"
StatusLabel.TextColor3 = Theme.TextPrimary
StatusLabel.Font = Enum.Font.GothamSemibold
StatusLabel.TextSize = 12
StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
StatusLabel.TextTruncate = Enum.TextTruncate.AtEnd
StatusLabel.Parent = BagCard

local BagCountLabel = Instance.new("TextLabel")
BagCountLabel.Size = UDim2.new(0, 72, 0, 20)
BagCountLabel.Position = UDim2.new(1, -84, 0, 9)
BagCountLabel.BackgroundTransparency = 1
BagCountLabel.Text = "0 / 50"
BagCountLabel.TextColor3 = Theme.Accent
BagCountLabel.Font = Enum.Font.GothamBold
BagCountLabel.TextSize = 13
BagCountLabel.TextXAlignment = Enum.TextXAlignment.Right
BagCountLabel.Parent = BagCard

local CountScale = Instance.new("UIScale")
CountScale.Scale = 1
CountScale.Parent = BagCountLabel

local ProgressTrack = Instance.new("Frame")
ProgressTrack.Size = UDim2.new(1, -24, 0, 7)
ProgressTrack.Position = UDim2.new(0, 12, 0, 42)
ProgressTrack.BackgroundColor3 = Theme.GlassControl
ProgressTrack.BackgroundTransparency = 0.25
ProgressTrack.BorderSizePixel = 0
ProgressTrack.Parent = BagCard
Instance.new("UICorner", ProgressTrack).CornerRadius = UDim.new(1, 0)

local ProgressFill = Instance.new("Frame")
ProgressFill.Size = UDim2.new(0, 0, 1, 0)
ProgressFill.BackgroundColor3 = Theme.Accent
ProgressFill.BorderSizePixel = 0
ProgressFill.Parent = ProgressTrack
Instance.new("UICorner", ProgressFill).CornerRadius = UDim.new(1, 0)
ProgressFill.ClipsDescendants = true

-- Brilho que corre pela barra
local Shimmer = Instance.new("Frame")
Shimmer.Size = UDim2.new(0, 60, 1, 0)
Shimmer.Position = UDim2.new(-0.5, 0, 0, 0)
Shimmer.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
Shimmer.BackgroundTransparency = 0.35
Shimmer.BorderSizePixel = 0
Shimmer.Parent = ProgressFill

local ShimmerGrad = Instance.new("UIGradient")
ShimmerGrad.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.5, 0),
	NumberSequenceKeypoint.new(1, 1)
})
ShimmerGrad.Parent = Shimmer

-- Botão Único ON / OFF
local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(1, -32, 0, 46)
ToggleBtn.Position = UDim2.new(0, 16, 1, -62)
ToggleBtn.BackgroundColor3 = Theme.Red
ToggleBtn.Text = "OFF"
ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextSize = 15
ToggleBtn.AutoButtonColor = false
ToggleBtn.ClipsDescendants = true
ToggleBtn.Parent = MainFrame
Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(1, 0)

local BtnStroke = Instance.new("UIStroke")
BtnStroke.Color = Color3.fromRGB(255, 255, 255)
BtnStroke.Thickness = 1.2
BtnStroke.Transparency = 0.4
BtnStroke.Parent = ToggleBtn

local BtnGrad = Instance.new("UIGradient")
BtnGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(238, 240, 248)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(218, 222, 235))
})
BtnGrad.Rotation = 90
BtnGrad.Parent = ToggleBtn

local ToggleScale = Instance.new("UIScale")
ToggleScale.Scale = 1
ToggleScale.Parent = ToggleBtn

-- Flash branco no clique (respeita o formato de pílula)
local ToggleFlash = Instance.new("Frame")
ToggleFlash.Size = UDim2.new(1, 0, 1, 0)
ToggleFlash.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
ToggleFlash.BackgroundTransparency = 1
ToggleFlash.BorderSizePixel = 0
ToggleFlash.ZIndex = 2
ToggleFlash.Parent = ToggleBtn
Instance.new("UICorner", ToggleFlash).CornerRadius = UDim.new(1, 0)

ToggleBtn.MouseEnter:Connect(function()
	tween(ToggleScale, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {Scale = 1.03})
end)
ToggleBtn.MouseLeave:Connect(function()
	tween(ToggleScale, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {Scale = 1})
end)

-- ==========================================
-- ANIMAÇÃO LIQUID GLASS + NOCLIP DEITADO GIRANDO
-- ==========================================
-- ==========================================
-- NEVE, LUZES E FAÍSCAS
-- ==========================================
local rng = Random.new()

-- Neve em camadas: perto = maior, mais rápida e mais visível; longe = menor e mais lenta
local snowflakes = {}
for _ = 1, 24 do
	local depth = rng:NextNumber(0, 1)
	local size = math.floor(2 + depth * 4 + 0.5)
	local flake = Instance.new("Frame")
	flake.Size = UDim2.new(0, size, 0, size)
	flake.BackgroundColor3 = Color3.fromRGB(176, 205, 238)
	flake.BackgroundTransparency = 0.62 - depth * 0.38
	flake.BorderSizePixel = 0
	flake.ZIndex = 0
	flake.Parent = MainFrame
	Instance.new("UICorner", flake).CornerRadius = UDim.new(1, 0)
	table.insert(snowflakes, {
		frame = flake,
		x = rng:NextNumber(0, 1),
		y = rng:NextNumber(0, 1),
		speed = 0.06 + depth * 0.16,
		phase = rng:NextNumber(0, math.pi * 2),
		sway = 3 + depth * 8,
	})
end

-- Fio + pisca-pisca de Natal no topo (cada luz tem um brilho que pulsa)
local LightWire = Instance.new("Frame")
LightWire.Size = UDim2.new(0.8, 0, 0, 1)
LightWire.Position = UDim2.new(0.1, 0, 0, 7)
LightWire.BackgroundColor3 = Color3.fromRGB(40, 90, 60)
LightWire.BackgroundTransparency = 0.55
LightWire.BorderSizePixel = 0
LightWire.ZIndex = 2
LightWire.Parent = MainFrame

local xmasLights = {}
local lightColors = {Theme.Accent, Theme.Green, Theme.Gold, Theme.Blue}
local LIGHT_COUNT = 10
for i = 1, LIGHT_COUNT do
	local dot = Instance.new("Frame")
	dot.Size = UDim2.new(0, 6, 0, 6)
	dot.Position = UDim2.new(0.1 + 0.8 * (i - 1) / (LIGHT_COUNT - 1), -3, 0, (i % 2 == 0) and 8 or 5)
	dot.BackgroundColor3 = lightColors[((i - 1) % #lightColors) + 1]
	dot.BorderSizePixel = 0
	dot.ZIndex = 3
	dot.Parent = MainFrame
	Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

	local glow = Instance.new("UIStroke")
	glow.Color = dot.BackgroundColor3
	glow.Thickness = 2.5
	glow.Transparency = 0.7
	glow.Parent = dot

	table.insert(xmasLights, {dot = dot, glow = glow})
end

-- Faíscas douradas (usam Assets.Sparkle; se a imagem não carregar, ficam escondidas)
local sparkles = {}
local sparkleOk = true
for _ = 1, 6 do
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Image = Assets.Sparkle
	img.ImageColor3 = Theme.Gold
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Size = UDim2.new(0, 0, 0, 0)
	img.ImageTransparency = 1
	img.ZIndex = 0
	img.Parent = MainFrame
	table.insert(sparkles, {
		img = img,
		offset = rng:NextNumber(0, 1),
		period = rng:NextNumber(1.8, 3.2),
		cycle = -1,
		x = 0.5,
		y = 0.5,
	})
end
task.delay(3, function()
	if sparkles[1] and not sparkles[1].img.IsLoaded then
		sparkleOk = false
		for _, sp in ipairs(sparkles) do
			sp.img.Visible = false
		end
	end
end)

local animTime = 0
local renderConn = RunService.RenderStepped:Connect(function(dt)
	animTime += dt
	RimGrad.Rotation = (animTime * 28) % 360
	local sweep = ((animTime * 0.45) % 2.4) - 1.2
	SheenGrad.Offset = Vector2.new(sweep, 0)

	if not MainFrame.Visible then return end

	-- neve
	for _, s in ipairs(snowflakes) do
		s.y += s.speed * dt
		if s.y > 1.05 then
			s.y = -0.05
			s.x = rng:NextNumber(0, 1)
		end
		s.frame.Position = UDim2.new(s.x, math.sin(animTime * 1.2 + s.phase) * s.sway, s.y, 0)
	end

	-- luzes piscando
	for i, l in ipairs(xmasLights) do
		local k = 0.5 + 0.5 * math.sin(animTime * 3 + i * 1.3)
		l.dot.BackgroundTransparency = 0.05 + (1 - k) * 0.6
		l.glow.Transparency = 0.45 + (1 - k) * 0.5
	end

	-- ícone do cabeçalho flutuando
	IconBadge.Position = UDim2.new(0, 16, 0.5, -18 + math.sin(animTime * 2) * 1.5)
	IconBadge.Rotation = math.sin(animTime * 1.6) * 5

	-- anel pulsante no status quando ligado
	if farmingEnabled then
		local t = (animTime * 0.9) % 1
		local sz = 8 + 14 * t
		StatusRing.Visible = true
		StatusRing.Size = UDim2.new(0, sz, 0, sz)
		StatusRingStroke.Transparency = t
		StatusRingStroke.Color = StatusDot.BackgroundColor3
	else
		StatusRing.Visible = false
	end

	-- brilho correndo na barra de progresso
	Shimmer.Position = UDim2.new(((animTime * 0.8) % 1.6) - 0.5, 0, 0, 0)

	-- faíscas
	if sparkleOk then
		for _, sp in ipairs(sparkles) do
			local p = animTime / sp.period + sp.offset
			local cycle = math.floor(p)
			if cycle ~= sp.cycle then
				sp.cycle = cycle
				sp.x = rng:NextNumber(0.08, 0.92)
				sp.y = rng:NextNumber(0.1, 0.92)
			end
			local f = p - cycle
			local s = math.sin(math.pi * f)
			local size = 6 + 14 * s
			sp.img.Position = UDim2.new(sp.x, 0, sp.y, 0)
			sp.img.Size = UDim2.new(0, size, 0, size)
			sp.img.ImageTransparency = 1 - s * 0.85
			sp.img.Rotation = f * 120
		end
	end
end)

local noclipConn = RunService.Stepped:Connect(function()
	if farmingEnabled and noclipActive then
		local char = LocalPlayer.Character
		if char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.PlatformStand = true
			end
			for _, part in ipairs(char:GetDescendants()) do
				if part:IsA("BasePart") and part.CanCollide then
					part.CanCollide = false
				end
			end
		end
	end
end)

-- Estilo "bala": o corpo fica deitado com a cabeça apontando na direção do movimento
-- e gira em torno do próprio eixo (parafuso), sem cair no void e sem ancorar
local antiFallConn = RunService.Heartbeat:Connect(function(dt)
	if farmingEnabled and noclipActive and holdPosition then
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			spinAngle = (spinAngle + (dt * spinSpeed)) % (math.pi * 2)
			hrp.Anchored = false
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero

			local dir = travelDir
			local up = (math.abs(dir.Y) > 0.98) and Vector3.new(0, 0, 1) or Vector3.new(0, 1, 0)
			hrp.CFrame = CFrame.lookAt(holdPosition, holdPosition + dir, up)
				* CFrame.Angles(math.rad(-90), 0, 0) -- cabeça aponta para a frente
				* CFrame.Angles(0, spinAngle, 0)     -- giro no eixo do corpo
		end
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

MiniPill.MouseButton1Down:Connect(playClick)

-- Intro: a janela "pousa" de cima com efeito Back e os cards entram em sequência
local function playIntro()
	local finalPos = MainFrame.Position
	MainFrame.Position = finalPos - UDim2.new(0, 0, 0, 30)
	MainFrame.BackgroundTransparency = 1
	MainScale.Scale = 0.8
	tween(MainFrame, TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Position = finalPos,
		BackgroundTransparency = 0.14
	})
	tween(MainScale, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})

	for i, item in ipairs({BagCard, ToggleBtn}) do
		local p = item.Position
		local finalT = item.BackgroundTransparency
		item.Position = p + UDim2.new(0, 0, 0, 18)
		item.BackgroundTransparency = 1
		task.delay(0.12 * i, function()
			tween(item, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
				Position = p,
				BackgroundTransparency = finalT
			})
		end)
	end
end
playIntro()

MiniPill.MouseButton1Click:Connect(function()
	MainFrame.Position = MiniPill.Position
	MiniPill.Visible = false
	MainFrame.Visible = true
	MainScale.Scale = 0.85
	tween(MainScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})
end)

-- ==========================================
-- DETECÇÃO REAL DE MOEDAS, TETO E MURDERER
-- ==========================================
local function updateUI(statusText, dotColor, isDanger)
	StatusLabel.Text = statusText
	local countText = string.format("%d / %d", collectedCount, collectionLimit)
	if BagCountLabel.Text ~= countText then
		BagCountLabel.Text = countText
		CountScale.Scale = 1.28 -- "pop" quando o número muda
		tween(CountScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})
	end
	PillLabel.Text = string.format("%s • %d/%d", farmingEnabled and "ON" or "OFF", collectedCount, collectionLimit)

	BagCard.BackgroundColor3 = isDanger and Theme.RedSoft or Theme.GlassCard
	BagCard.BackgroundTransparency = isDanger and 0.12 or 0.28
	StatusLabel.TextColor3 = isDanger and Theme.Red or Theme.TextPrimary

	local ratio = math.clamp(collectionLimit > 0 and (collectedCount / collectionLimit) or 0, 0, 1)
	tween(ProgressFill, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(ratio, 0, 1, 0),
		BackgroundColor3 = (ratio >= 1) and Theme.Green or Theme.Accent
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

-- Retorna o motivo da rejeição (string) ou nil se a moeda é válida.
-- OBS: a parte "Coin_Server" é normalmente invisível (Transparency = 1) no MM2,
-- o visual fica em "CoinVisual". Por isso NÃO checamos a transparência dela.
local function coinRejectReason(coin)
	if not coin or coin.Parent == nil or not coin:IsA("BasePart") then
		return "invalida"
	end
	if coin:FindFirstChildOfClass("TouchTransmitter") == nil then
		return "sem_touch"
	end

	local visual = coin:FindFirstChild("CoinVisual")
	if visual and visual:IsA("BasePart") and visual.Transparency >= 1 then
		return "visual_oculto"
	end

	local ignoreUntil = coinIgnoreUntil[coin]
	if ignoreUntil and tick() < ignoreUntil then
		return "ignorada"
	end

	return nil
end

local function isCoinValid(coin)
	return coinRejectReason(coin) == nil
end

-- Limites do mapa em cache (GetBoundingBox é caro; recalcula a cada 5s ou ao trocar de mapa)
local boundsMap, boundsCF, boundsSize, boundsTime = nil, nil, nil, 0
local function getMapBounds(activeMap)
	if boundsMap ~= activeMap or tick() - boundsTime > 5 then
		boundsMap = activeMap
		boundsCF, boundsSize = activeMap:GetBoundingBox()
		boundsTime = tick()
	end
	return boundsCF, boundsSize
end

-- true se o personagem está dentro (ou logo acima) do mapa da partida;
-- false no lobby, spectando ou fora do mapa.
local function isInsideMap(hrp, activeMap)
	if not activeMap or not hrp then return false end
	local cf, size = getMapBounds(activeMap)
	local rel = cf:PointToObjectSpace(hrp.Position)
	return math.abs(rel.X) <= size.X * 0.5 + mapMargin
		and math.abs(rel.Y) <= size.Y * 0.5 + mapMargin + 40
		and math.abs(rel.Z) <= size.Z * 0.5 + mapMargin
end

local function getActiveCoins()
	local list = {}
	local _, container = getActiveMapAndContainer()
	if container then
		for _, obj in ipairs(container:GetChildren()) do
			if isCoinValid(obj) then
				table.insert(list, obj)
			end
		end
	end
	return list
end

-- Diagnóstico: mostra no console por que as moedas estão sendo rejeitadas
local function debugCoins()
	if not DEBUG or tick() - lastDebugPrint < 3 then return end
	lastDebugPrint = tick()

	local _, container = getActiveMapAndContainer()
	if not container then
		print("[SnowFarm] CoinContainer não encontrado")
		return
	end

	local counts, total = {}, 0
	for _, obj in ipairs(container:GetChildren()) do
		total += 1
		local r = coinRejectReason(obj) or "valida"
		counts[r] = (counts[r] or 0) + 1
	end

	local parts = {}
	for k, v in pairs(counts) do
		table.insert(parts, k .. "=" .. v)
	end
	print(string.format("[SnowFarm] CoinContainer: %d filhos | %s", total, table.concat(parts, ", ")))
end

local function touchCoinPhysically(char, hrp, coin)
	if not isCoinValid(coin) then return end
	if (hrp.Position - coin.Position).Magnitude > 9 then return end

	if firetouchinterest then
		pcall(function()
			firetouchinterest(hrp, coin, 0)
			firetouchinterest(hrp, coin, 1)
		end)
		local head = char:FindFirstChild("Head")
		if head then
			pcall(function()
				firetouchinterest(head, coin, 0)
				firetouchinterest(head, coin, 1)
			end)
		end
	end
end

local function collectNearbyCoins(char, hrp)
	for _, coin in ipairs(getActiveCoins()) do
		if (hrp.Position - coin.Position).Magnitude <= 9 then
			touchCoinPhysically(char, hrp, coin)
		end
	end
end

local function computeTopOfMapPosition(activeMap)
	if not activeMap then return lastCachedRoofPos end

	local cf, size = getMapBounds(activeMap)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = {activeMap}

	local offsets = {
		Vector3.new(0, 0, 0),
		Vector3.new(12, 0, 12),
		Vector3.new(-12, 0, -12),
		Vector3.new(12, 0, -12),
		Vector3.new(-12, 0, 12)
	}

	for _, off in ipairs(offsets) do
		local rayOrigin = Vector3.new(cf.Position.X + off.X, cf.Position.Y + (size.Y * 0.5) + 40, cf.Position.Z + off.Z)
		local hit = workspace:Raycast(rayOrigin, Vector3.new(0, -(size.Y + 80), 0), params)
		if hit and hit.Instance and hit.Instance.CanCollide then
			local safeRoof = hit.Position + Vector3.new(0, 3.5, 0)
			lastCachedRoofPos = safeRoof
			return safeRoof
		end
	end

	local bestPart = nil
	local highestY = -math.huge
	for _, part in ipairs(activeMap:GetDescendants()) do
		if part:IsA("BasePart") and part.CanCollide and part.Size.X >= 6 and part.Size.Z >= 6 then
			local topY = part.Position.Y + (part.Size.Y * 0.5)
			if topY > highestY then
				highestY = topY
				bestPart = part
			end
		end
	end

	if bestPart then
		local safeRoof = Vector3.new(bestPart.Position.X, highestY + 3.5, bestPart.Position.Z)
		lastCachedRoofPos = safeRoof
		return safeRoof
	end

	return lastCachedRoofPos
end

local function finishAndParkAboveMap(char, hrp, hum, reasonText)
	disableNoclipAndRestore()
	local activeMap = getActiveMapAndContainer()
	local topPos = computeTopOfMapPosition(activeMap)

	if topPos and hrp and hrp.Parent then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = CFrame.new(topPos)
		if hum then
			hum:MoveTo(topPos)
		end
	end

	updateUI(reasonText, Theme.Green, false)
end

local function getSmartCoin(hrp, murdererHrp)
	local coins = getActiveCoins()
	local bestCoin = nil
	local bestScore = math.huge

	for _, coin in ipairs(coins) do
		local distMe = (hrp.Position - coin.Position).Magnitude
		local distMurd = murdererHrp and (murdererHrp.Position - coin.Position).Magnitude or 999

		if distMurd > dangerRadius + 4 then
			local clusterBonus = 0
			for _, other in ipairs(coins) do
				if other ~= coin and (coin.Position - other.Position).Magnitude <= 20 then
					clusterBonus += 4.0
				end
			end

			local dangerPenalty = (distMurd < 28) and ((28 - distMurd) * 1.4) or 0
			local score = distMe - math.min(clusterBonus, 16) + dangerPenalty
			if score < bestScore then
				bestScore = score
				bestCoin = coin
			end
		end
	end
	return bestCoin, #coins
end

local function moveDirectNoclip(char, hrp, hum, destPos, speed, stopOnDanger, targetCoin)
	noclipActive = true
	local startPos = hrp.Position
	local totalDist = (destPos - startPos).Magnitude

	if totalDist > 0.5 then
		travelDir = (destPos - startPos).Unit
		local duration = math.clamp(totalDist / speed, 0.05, 4.0)
		local startTime = tick()

		while true do
			if not farmingEnabled or not matchActive or hum.Health <= 0 then
				disableNoclipAndRestore()
				return false
			end
			if targetCoin and (skipTarget or not isCoinValid(targetCoin)) then
				return true
			end
			if stopOnDanger then
				local mHrp = getMurdererHRP()
				if mHrp and (hrp.Position - mHrp.Position).Magnitude <= dangerRadius then
					return false
				end
			end

			local alpha = math.clamp((tick() - startTime) / duration, 0, 1)
			holdPosition = startPos:Lerp(destPos, alpha)
			collectNearbyCoins(char, hrp)
			if targetCoin then touchCoinPhysically(char, hrp, targetCoin) end

			if alpha >= 1 then break end
			task.wait(0.02)
		end
	end

	if targetCoin and isCoinValid(targetCoin) then
		holdPosition = targetCoin.Position + Vector3.new(0, 0.4, 0)
		local waitStart = tick()
		while tick() - waitStart < 0.25 do
			if not farmingEnabled or not matchActive or skipTarget or not isCoinValid(targetCoin) then
				break
			end
			touchCoinPhysically(char, hrp, targetCoin)
			task.wait(0.02)
		end

		-- Se a moeda continua válida depois da tentativa, ignora por um tempo
		-- (mais tempo se o servidor já confirmou uma coleta)
		if isCoinValid(targetCoin) then
			coinIgnoreUntil[targetCoin] = tick() + (skipTarget and 45 or 12)
		end
	end

	return true
end

local function fleeAndCollect(char, hrp, hum, mHrp)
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

	if bestCoin then
		moveDirectNoclip(char, hrp, hum, bestCoin.Position + Vector3.new(0, 0.4, 0), fleeSpeed, false, bestCoin)
	else
		local activeMap = getActiveMapAndContainer()
		local topPos = computeTopOfMapPosition(activeMap)
		if topPos then
			moveDirectNoclip(char, hrp, hum, topPos, fleeSpeed, false, nil)
		end
	end
end

-- ==========================================
-- CONEXÃO ASSÍNCRONA DAS REMOTES DO JOGO
-- ==========================================
local activeConnections = {}

task.spawn(function()
	local remFolder = ReplicatedStorage:WaitForChild("Remotes", 15)
	local gameplayFolder = remFolder and remFolder:WaitForChild("Gameplay", 15)
	if not gameplayFolder then return end

	local coinsStarted = gameplayFolder:FindFirstChild("CoinsStarted")
	if coinsStarted and coinsStarted:IsA("RemoteEvent") then
		table.insert(activeConnections, coinsStarted.OnClientEvent:Connect(function(data)
			matchActive = true
			roundFinished = false
			lastCachedRoofPos = nil
			noCoinSince = nil
			idleParked = false
			table.clear(coinIgnoreUntil)

			if type(data) == "table" and data.SnowToken then
				collectedCount = data.SnowToken.CollectedAmount or 0
				collectionLimit = data.SnowToken.CollectionLimit or 50
			else
				collectedCount = 0
				collectionLimit = 50
			end

			updateUI(farmingEnabled and "Partida iniciada!" or "Partida pronta • OFF", farmingEnabled and Theme.Green or Theme.TextSecondary, false)
		end))
	end

	local coinCollected = gameplayFolder:FindFirstChild("CoinCollected")
	if coinCollected and coinCollected:IsA("RemoteEvent") then
		table.insert(activeConnections, coinCollected.OnClientEvent:Connect(function(coinType, current, limit)
			if not matchActive then return end
			if coinType == "SnowToken" then
				collectedCount = (type(current) == "number") and current or (collectedCount + 1)
				collectionLimit = (type(limit) == "number") and limit or collectionLimit
				skipTarget = true

				if collectedCount >= collectionLimit then
					roundFinished = true
					local char = LocalPlayer.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					local hum = char and char:FindFirstChildOfClass("Humanoid")
					if char and hrp and hum then
						finishAndParkAboveMap(char, hrp, hum, "Mochila cheia • Acima do mapa")
					end
				else
					updateUI(farmingEnabled and "Coletando moedas..." or "Ultra Noclip • OFF", farmingEnabled and Theme.Green or Theme.TextSecondary, false)
				end
			end
		end))
	end

	for _, remoteName in ipairs({"RoundEnd", "CoinsEnd", "Victory", "GameOver"}) do
		local rem = gameplayFolder:FindFirstChild(remoteName)
		if rem and rem:IsA("RemoteEvent") then
			table.insert(activeConnections, rem.OnClientEvent:Connect(function()
				matchActive = false
				roundFinished = true
				local char = LocalPlayer.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if char and hrp and hum then
					finishAndParkAboveMap(char, hrp, hum, "Partida encerrada • Acima do mapa")
				else
					disableNoclipAndRestore()
				end
			end))
		end
	end
end)

-- ==========================================
-- LOOP PRINCIPAL
-- ==========================================
task.spawn(function()
	while ScreenGui and ScreenGui.Parent do
		local activeMap, container = getActiveMapAndContainer()

		if activeMap and container then
			if not matchActive and not roundFinished then
				matchActive = true
				collectedCount = 0
				table.clear(coinIgnoreUntil)
			end
			-- recalcula o teto só de vez em quando (raycasts a cada frame pesam)
			if not lastCachedRoofPos or tick() - lastRoofTime > 3 then
				lastRoofTime = tick()
				computeTopOfMapPosition(activeMap)
			end
		else
			if matchActive or noclipActive or roundFinished then
				matchActive = false
				roundFinished = false
				collectedCount = 0
				noCoinSince = nil
				idleParked = false
				table.clear(coinIgnoreUntil)
				disableNoclipAndRestore()
				if farmingEnabled then
					updateUI("Aguardando partida iniciar...", Theme.Blue, false)
				end
			end
		end

		if farmingEnabled then
			local char = LocalPlayer.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")

			if hrp and hum and hum.Health > 0 then
				if not matchActive then
					disableNoclipAndRestore()
					updateUI("Aguardando partida iniciar...", Theme.Blue, false)
					task.wait(0.35)
				elseif not isInsideMap(hrp, activeMap) then
					-- Vivo, mas fora do mapa: morreu e voltou pro lobby, ou ainda não foi teleportado
					disableNoclipAndRestore()
					noCoinSince = nil
					idleParked = false
					updateUI("Fora da partida • Lobby", Theme.Blue, false)
					task.wait(0.3)
				elseif roundFinished or collectedCount >= collectionLimit then
					disableNoclipAndRestore()
					updateUI("Parado acima do mapa", Theme.Green, false)
					task.wait(0.35)
				else
					collectNearbyCoins(char, hrp)

					local mHrp = getMurdererHRP()
					local distMurderer = mHrp and (hrp.Position - mHrp.Position).Magnitude or 999

					if distMurderer <= dangerRadius then
						updateUI("🎅 Fuga Noclip (" .. math.floor(distMurderer) .. "m)!", Theme.Red, true)
						fleeAndCollect(char, hrp, hum, mHrp)
					else
						local coin, totalInMap = getSmartCoin(hrp, mHrp)
						if coin then
							noCoinSince = nil
							idleParked = false
							skipTarget = false
							updateUI("🎁 Coletando • " .. totalInMap .. " restantes", Theme.Accent, false)
							moveDirectNoclip(char, hrp, hum, coin.Position + Vector3.new(0, 0.4, 0), tweenSpeed, true, coin)
						else
							-- Sem moeda válida AGORA. Não encerra a rodada: as moedas podem
							-- ainda estar carregando, ou estar longe do assassino / em cooldown.
							noCoinSince = noCoinSince or tick()
							debugCoins()
							if tick() - noCoinSince >= 3 then
								if not idleParked then
									idleParked = true
									finishAndParkAboveMap(char, hrp, hum, "Sem moedas • Aguardando acima do mapa")
								end
							else
								updateUI("Procurando moedas...", Theme.Blue, false)
							end
							task.wait(0.3)
						end
					end
				end
			else
				disableNoclipAndRestore()
				updateUI("Morreu • Aguardando respawn", Theme.TextSecondary, false)
				task.wait(0.45)
			end
		else
			task.wait(0.25)
		end
		task.wait(0.02)
	end
end)

-- Botão Único ON / OFF
ToggleBtn.MouseButton1Click:Connect(function()
	playClick()
	ToggleFlash.BackgroundTransparency = 0.45
	tween(ToggleFlash, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 1})
	tween(ToggleScale, TweenInfo.new(0.08), {Scale = 0.95})
	task.delay(0.08, function()
		if ToggleScale then tween(ToggleScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), {Scale = 1}) end
	end)

	farmingEnabled = not farmingEnabled
	if farmingEnabled then
		tween(ToggleBtn, TweenInfo.new(0.2), {BackgroundColor3 = Theme.Green})
		ToggleBtn.Text = "ON"
		updateUI(matchActive and "Ultra Noclip • ON" or "Aguardando partida iniciar...", Theme.Green, false)
	else
		disableNoclipAndRestore()
		tween(ToggleBtn, TweenInfo.new(0.2), {BackgroundColor3 = Theme.Red})
		ToggleBtn.Text = "OFF"
		updateUI("Ultra Noclip • OFF", Theme.TextSecondary, false)
	end
end)

-- Fechar e limpar conexões
CloseBtn.MouseButton1Click:Connect(function()
	farmingEnabled = false
	disableNoclipAndRestore()
	renderConn:Disconnect()
	noclipConn:Disconnect()
	antiFallConn:Disconnect()
	for _, c in ipairs(activeConnections) do
		pcall(function() c:Disconnect() end)
	end
	-- sai encolhendo e sumindo; destrói depois que o som de clique termina
	tween(MainScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Scale = 0})
	tween(MainFrame, TweenInfo.new(0.25), {BackgroundTransparency = 1})
	task.delay(0.45, function()
		ScreenGui:Destroy()
	end)
end)
