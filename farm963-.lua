local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Gameplay")
local CoinsStarted = Remotes:WaitForChild("CoinsStarted")
local CoinCollected = Remotes:WaitForChild("CoinCollected")

-- ==========================================
-- ESTADO & CONFIGURAÇÃO
-- ==========================================
local farmingEnabled = false
local matchActive = false
local roundFinished = false
local noclipActive = false

local tweenSpeed = 29
local dangerRadius = 10
local collectedCount = 0
local collectionLimit = 50
local skipTarget = false
local activeTween = nil
local lastCachedRoofPos = nil

local parentGui = (gethui and gethui()) or CoreGui
local oldGui = parentGui:FindFirstChild("SnowFarmV1Glass")
if oldGui then oldGui:Destroy() end

local Theme = {
	GlassBase = Color3.fromRGB(248, 250, 255),
	GlassCard = Color3.fromRGB(255, 255, 255),
	GlassControl = Color3.fromRGB(228, 232, 240),
	TextPrimary = Color3.fromRGB(22, 24, 30),
	TextSecondary = Color3.fromRGB(98, 104, 118),
	Accent = Color3.fromRGB(255, 45, 85),
	Blue = Color3.fromRGB(0, 122, 255),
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

-- Restaura colisão e física normal para nunca cair no void
local function disableNoclipAndRestore()
	noclipActive = false
	cancelActiveMoveTween()
	local char = LocalPlayer.Character
	if not char then return end

	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp then
		hrp.Anchored = false
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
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
	ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 175, 200)),
	ColorSequenceKeypoint.new(0.65, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(185, 215, 255))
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
IconBadge.BackgroundColor3 = Theme.Accent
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
IconSymbol.Text = "❄"
IconSymbol.TextColor3 = Color3.fromRGB(255, 255, 255)
IconSymbol.Font = Enum.Font.GothamBold
IconSymbol.TextSize = 18
IconSymbol.Parent = IconBadge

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
SubTitleLabel.Text = "maded by yoaredevs"
SubTitleLabel.TextColor3 = Theme.TextSecondary
SubTitleLabel.Font = Enum.Font.GothamMedium
SubTitleLabel.TextSize = 11
SubTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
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

-- ==========================================
-- ANIMAÇÃO LIQUID GLASS + NOCLIP SEGURO
-- ==========================================
local animTime = 0
local renderConn = RunService.RenderStepped:Connect(function(dt)
	animTime += dt
	RimGrad.Rotation = (animTime * 28) % 360
	local sweep = ((animTime * 0.45) % 2.4) - 1.2
	SheenGrad.Offset = Vector2.new(sweep, 0)
end)

-- Noclip só aplica quando noclipActive = true (durante o tween da partida)
local noclipConn = RunService.Stepped:Connect(function()
	if farmingEnabled and noclipActive then
		local char = LocalPlayer.Character
		if char then
			for _, part in ipairs(char:GetDescendants()) do
				if part:IsA("BasePart") and part.CanCollide then
					part.CanCollide = false
				end
			end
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

MiniPill.MouseButton1Click:Connect(function()
	MainFrame.Position = MiniPill.Position
	MiniPill.Visible = false
	MainFrame.Visible = true
	MainScale.Scale = 0.85
	tween(MainScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})
end)

-- ==========================================
-- DETECÇÃO DE MAPA, TETO SEGURO E MOEDAS
-- ==========================================
local function updateUI(statusText, dotColor, isDanger)
	StatusLabel.Text = statusText
	BagCountLabel.Text = string.format("%d / %d", collectedCount, collectionLimit)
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

local function isCoinValid(coin)
	return coin
		and coin.Parent ~= nil
		and coin.Name == "Coin_Server"
		and coin:IsA("BasePart")
		and coin:FindFirstChildOfClass("TouchTransmitter") ~= nil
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

-- Calcula uma posição sólida acima do teto do mapa ativo (nunca no vazio/void)
local function computeTopOfMapPosition(activeMap, char)
	if not activeMap then return lastCachedRoofPos end

	local cf, size = activeMap:GetBoundingBox()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = {activeMap}

	-- Testa o centro e pontos ao redor no topo da BoundingBox do mapa para achar teto sólido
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

	-- Fallback: maior parte sólida horizontal do mapa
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

-- Desativa Noclip, teleporta acima do mapa e fica parado
local function finishAndParkAboveMap(char, hrp, hum, reasonText)
	disableNoclipAndRestore()
	local activeMap = getActiveMapAndContainer()
	local topPos = computeTopOfMapPosition(activeMap, char)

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

-- Tween Noclip com Anchored = true durante o movimento (impossível cair no void)
local function tweenDirectNoclip(hrp, hum, destPos, speed, stopOnDanger, targetCoin)
	local dist = (hrp.Position - destPos).Magnitude
	if dist <= 0.6 then
		collectNearbyCoins(hrp)
		if targetCoin then tryTouch(hrp, targetCoin) end
		return true
	end

	noclipActive = true
	hrp.Anchored = true
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero

	local duration = math.clamp(dist / speed, 0.05, 4.0)
	local flatLook = Vector3.new(destPos.X, hrp.Position.Y, destPos.Z)
	local goalCF = (flatLook - hrp.Position).Magnitude > 0.1
		and CFrame.lookAt(destPos, flatLook)
		or CFrame.new(destPos)

	cancelActiveMoveTween()
	activeTween = TweenService:Create(hrp, TweenInfo.new(duration, Enum.EasingStyle.Linear), {CFrame = goalCF})
	activeTween:Play()

	local startTick = tick()
	while tick() - startTick < duration do
		if not farmingEnabled or not matchActive or hum.Health <= 0 then
			disableNoclipAndRestore()
			return false
		end
		if targetCoin and (skipTarget or not isCoinValid(targetCoin)) then
			cancelActiveMoveTween()
			break
		end
		if stopOnDanger then
			local mHrp = getMurdererHRP()
			if mHrp and (hrp.Position - mHrp.Position).Magnitude <= dangerRadius then
				cancelActiveMoveTween()
				break
			end
		end

		collectNearbyCoins(hrp)
		if targetCoin then tryTouch(hrp, targetCoin) end
		task.wait(0.025)
	end

	cancelActiveMoveTween()
	collectNearbyCoins(hrp)
	if targetCoin then tryTouch(hrp, targetCoin) end
	return true
end

local function tweenFleeAndCollect(char, hrp, hum, mHrp)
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
		tweenDirectNoclip(hrp, hum, bestCoin.Position + Vector3.new(0, 1.2, 0), 31, false, bestCoin)
	else
		local activeMap = getActiveMapAndContainer()
		local topPos = computeTopOfMapPosition(activeMap, char)
		if topPos then
			tweenDirectNoclip(hrp, hum, topPos, 31, false, nil)
		end
	end
end

-- ==========================================
-- EVENTOS DE PARTIDA (INÍCIO / COLETA / FIM)
-- ==========================================
local connStarted = CoinsStarted.OnClientEvent:Connect(function(data)
	matchActive = true
	roundFinished = false
	lastCachedRoofPos = nil

	if type(data) == "table" and data.SnowToken then
		collectedCount = data.SnowToken.CollectedAmount or 0
		collectionLimit = data.SnowToken.CollectionLimit or 50
	else
		collectedCount = 0
		collectionLimit = 50
	end

	updateUI(farmingEnabled and "Partida iniciada!" or "Partida pronta • OFF", farmingEnabled and Theme.Green or Theme.TextSecondary, false)
end)

local connCollected = CoinCollected.OnClientEvent:Connect(function(coinType, current, limit)
	if not matchActive then return end
	if coinType == "SnowToken" then
		collectedCount = current or (collectedCount + 1)
		collectionLimit = limit or collectionLimit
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
end)

-- Detecta encerramento da rodada pelo servidor (se o Remote existir)
for _, remoteName in ipairs({"RoundEnd", "CoinsEnd", "Victory", "GameOver"}) do
	local rem = Remotes:FindFirstChild(remoteName)
	if rem and rem:IsA("RemoteEvent") then
		rem.OnClientEvent:Connect(function()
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
		end)
	end
end

-- ==========================================
-- LOOP PRINCIPAL
-- ==========================================
task.spawn(function()
	while ScreenGui and ScreenGui.Parent do
		local activeMap, container = getActiveMapAndContainer()

		-- Sincroniza estado da partida com o mapa ativo
		if activeMap and container then
			if not matchActive and not roundFinished then
				matchActive = true
				collectedCount = 0
			end
			computeTopOfMapPosition(activeMap, LocalPlayer.Character)
		else
			-- Voltou ao Lobby / partida acabou: garante Noclip desligado e zera contagem para a próxima
			if matchActive or noclipActive or roundFinished then
				matchActive = false
				roundFinished = false
				collectedCount = 0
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
				elseif roundFinished or collectedCount >= collectionLimit then
					-- Já acabou a coleta ou partida: fica parado acima do mapa com Noclip OFF
					disableNoclipAndRestore()
					updateUI("Parado acima do mapa", Theme.Green, false)
					task.wait(0.35)
				else
					collectNearbyCoins(hrp)

					local mHrp = getMurdererHRP()
					local distMurderer = mHrp and (hrp.Position - mHrp.Position).Magnitude or 999

					if distMurderer <= dangerRadius then
						updateUI("⚡ Fuga Noclip (" .. math.floor(distMurderer) .. "m)!", Theme.Red, true)
						tweenFleeAndCollect(char, hrp, hum, mHrp)
					else
						local coin, totalInMap = getSmartCoin(hrp, mHrp)
						if coin then
							skipTarget = false
							updateUI("⚡ Coletando • " .. totalInMap .. " restantes", Theme.Accent, false)
							tweenDirectNoclip(hrp, hum, coin.Position + Vector3.
