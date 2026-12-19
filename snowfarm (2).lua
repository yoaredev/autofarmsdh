local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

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
local fleeSpeed = 22    -- velocidade ao fugir do assassino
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

-- ==========================================
-- AVISO INICIAL: TELA PRETA + "OLA!" COM O BONECO
-- ==========================================
local SHOW_INTRO = true     -- false = não mostra o aviso

-- Arquivos hospedados no GitHub (repositório público github.com/yoaredev/uploads).
-- A ordem das duas imagens não importa: o script identifica o boneco (mais alto que largo)
-- e o banner "Merry Christmas" (mais largo) pelo formato. Sem link/arquivo, o aviso roda sem eles.
local INTRO_IMAGES_BASE = "https://raw.githubusercontent.com/yoaredev/uploads/main/"
local INTRO_IMAGE_FILES = {
	"file_0000000073dc820ebdd32fad541ba72a.png",
	"file_00000000f580820eb8cccca5768b6133.png",
}
local INTRO_AUDIO_FILE = "🎅 Free Santa Sound Effect _ _Ho Ho Ho Merry Christmas_ 🎅(MP3_160K).mp3"
local INTRO_VOLUME = 0.8

-- Usado só se a imagem do boneco não carregar:
--   "avatar" = cópia do seu personagem em 3D | "" = nada | "rbxassetid://ID" = modelo seu
local INTRO_MODEL = "avatar"

local INTRO_SECONDS = 6          -- tempo da primeira parte ("OLA!" + mensagem)
local INTRO_FINAL_SECONDS = 5    -- tempo do "Merry Christmas" se não houver áudio
local INTRO_AUDIO_MAX = 12       -- corta o final no máximo nesse tempo, mesmo com áudio maior
-- O Roblox não tem o Comic Sans MS de verdade; o Cartoon (Comic Neue Angular) é o mais parecido.
local INTRO_FONT = Enum.Font.Cartoon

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

local introGui

-- codifica o nome do arquivo para a URL (espaços, emoji, parênteses...)
local function urlEncode(str)
	return (str:gsub("[^%w%-%._~]", function(c)
		return string.format("%%%02X", string.byte(c))
	end))
end

-- Baixa um arquivo (imagem ou áudio) do GitHub, salva na pasta SnowFarm do executor com um nome
-- simples e devolve (asset, bytes). Retorna nil se o executor não suportar ou o link falhar.
local function loadIntroFile(remoteName, localName)
	if INTRO_IMAGES_BASE == "" or INTRO_IMAGES_BASE:find("SEU_USUARIO", 1, true) then return nil end
	if not (writefile and getcustomasset and isfile) then return nil end

	local folder = "SnowFarm"
	local path = folder .. "/" .. localName
	local bytes
	local ok, asset = pcall(function()
		if makefolder and isfolder and not isfolder(folder) then
			makefolder(folder)
		end
		-- tenta baixar a versão mais recente; se falhar, usa a que já estiver salva
		local okGet, data = pcall(function()
			return game:HttpGet(INTRO_IMAGES_BASE .. urlEncode(remoteName))
		end)
		if okGet and type(data) == "string" and #data > 100 then
			writefile(path, data)
			bytes = data
		end
		if not isfile(path) then return nil end
		if not bytes and readfile then
			bytes = readfile(path)
		end
		return getcustomasset(path)
	end)
	if ok and asset then return asset, bytes end
	return nil
end

-- lê largura/altura de um PNG (cabeçalho IHDR)
local function pngSize(data)
	if type(data) ~= "string" or #data < 24 or data:sub(2, 4) ~= "PNG" then return nil end
	local function u32(i)
		local b1, b2, b3, b4 = data:byte(i, i + 3)
		return b1 * 16777216 + b2 * 65536 + b3 * 256 + b4
	end
	return u32(17), u32(21)
end

local function buildIntroModel()
	if INTRO_MODEL == "" then return nil end
	local model
	if INTRO_MODEL == "avatar" then
		local char = LocalPlayer.Character
		if not char then return nil end
		local ok, cl = pcall(function()
			local prev = char.Archivable
			char.Archivable = true
			local c = char:Clone()
			char.Archivable = prev
			return c
		end)
		if ok then model = cl end
	else
		local ok, objs = pcall(function()
			return game:GetObjects(INTRO_MODEL)
		end)
		if ok and objs and objs[1] then model = objs[1] end
	end
	if not model then return nil end
	if not model:IsA("Model") then
		model:Destroy()
		return nil
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BaseScript") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	return model
end

local function playIntro()
	local parent = getSafeGuiParent()
	local old = parent:FindFirstChild("SnowFarmIntro")
	if old then old:Destroy() end

	local gui = Instance.new("ScreenGui")
	gui.Name = "SnowFarmIntro"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 999999
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = parent
	introGui = gui

	local skipped = false

	-- fundo preto (também é o botão de pular)
	local bg = Instance.new("TextButton")
	bg.Size = UDim2.new(1, 0, 1, 0)
	bg.BackgroundColor3 = Color3.new(0, 0, 0)
	bg.BackgroundTransparency = 1
	bg.BorderSizePixel = 0
	bg.Text = ""
	bg.AutoButtonColor = false
	bg.Parent = gui
	bg.Activated:Connect(function()
		skipped = true
	end)

	local function tw(obj, t, props, style)
		TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
	end
	local function holdFor(t)
		local t0 = tick()
		while not skipped and tick() - t0 < t do
			task.wait(0.03)
		end
	end

	tw(bg, 0.5, {BackgroundTransparency = 0})

	-- o áudio baixa em paralelo enquanto a primeira parte roda
	local audioAsset
	local audioLoading = true
	task.spawn(function()
		local ext = INTRO_AUDIO_FILE:match("%.(%w+)$") or "mp3"
		audioAsset = loadIntroFile(INTRO_AUDIO_FILE, "intro_audio." .. ext)
		audioLoading = false
	end)

	-- baixa as imagens (em paralelo) enquanto a tela escurece
	local imgResults = {}
	local pending = #INTRO_IMAGE_FILES
	for i, name in ipairs(INTRO_IMAGE_FILES) do
		task.spawn(function()
			local asset, bytes = loadIntroFile(name, "intro_img" .. i .. ".png")
			imgResults[i] = { asset = asset, bytes = bytes }
			pending -= 1
		end)
	end
	local tLoad = tick()
	while pending > 0 and tick() - tLoad < 12 and not skipped do
		task.wait(0.05)
	end

	-- identifica qual é o boneco e qual é o banner pelo formato da imagem
	local charAsset, bannerAsset
	local charRatio, bannerRatio = 1213 / 1296, 1536 / 1024
	for i = 1, #INTRO_IMAGE_FILES do
		local r = imgResults[i]
		if r and r.asset then
			local w, h = pngSize(r.bytes)
			local ratio = (w and h and h > 0) and (w / h) or nil
			local isChar
			if ratio then
				isChar = ratio < 1.2
			else
				isChar = (i == 1)
			end
			if isChar and not charAsset then
				charAsset = r.asset
				charRatio = ratio or charRatio
			elseif not bannerAsset then
				bannerAsset = r.asset
				bannerRatio = ratio or bannerRatio
			end
		end
	end

	-- tudo que aparece fica num CanvasGroup para dar fade de uma vez
	local content = Instance.new("CanvasGroup")
	content.Size = UDim2.new(1, 0, 1, 0)
	content.BackgroundTransparency = 1
	content.GroupTransparency = 1
	content.Parent = bg

	local pop = Instance.new("UIScale")
	pop.Scale = 0.92
	pop.Parent = content

	local function aspect(parentObj, ratio)
		local ar = Instance.new("UIAspectRatioConstraint")
		ar.AspectRatio = ratio
		ar.AspectType = Enum.AspectType.FitWithinMaxSize
		ar.Parent = parentObj
	end

	-- lado esquerdo: imagem do boneco (ou, se não houver, o boneco 3D)
	local hasLeft = false
	local floater, model3d
	if charAsset then
		hasLeft = true
		local img = Instance.new("ImageLabel")
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.new(0.25, 0, 0.5, 0)
		img.Size = UDim2.new(0.36, 0, 0.8, 0)
		img.BackgroundTransparency = 1
		img.Image = charAsset
		img.ScaleType = Enum.ScaleType.Fit
		img.Parent = content
		aspect(img, charRatio)
		floater = img
	else
		model3d = buildIntroModel()
		if model3d then
			hasLeft = true
			local vf = Instance.new("ViewportFrame")
			vf.AnchorPoint = Vector2.new(0.5, 0.5)
			vf.Position = UDim2.new(0.25, 0, 0.5, 0)
			vf.Size = UDim2.new(0, 240, 0, 300)
			vf.BackgroundTransparency = 1
			vf.Parent = content

			model3d.Parent = vf
			model3d:PivotTo(CFrame.new(0, 0, 0))

			local cam = Instance.new("Camera")
			cam.FieldOfView = 35
			cam.Parent = vf
			vf.CurrentCamera = cam

			local bbCF, bbSize = model3d:GetBoundingBox()
			local target = bbCF.Position
			local dist = math.max(bbSize.Y, bbSize.X) * 1.9
			cam.CFrame = CFrame.lookAt(target + Vector3.new(0, bbSize.Y * 0.05, -dist), target)
		end
	end

	-- "Merry Christmas" do final (banner; se não houver imagem, vira texto)
	local finalPos = hasLeft and UDim2.new(0.68, 0, 0.5, 0) or UDim2.new(0.5, 0, 0.5, 0)
	local finalBanner, finalBannerScale, finalText
	if bannerAsset then
		finalBanner = Instance.new("ImageLabel")
		finalBanner.AnchorPoint = Vector2.new(0.5, 0.5)
		finalBanner.Position = finalPos
		finalBanner.Size = hasLeft and UDim2.new(0.5, 0, 0.7, 0) or UDim2.new(0.8, 0, 0.7, 0)
		finalBanner.BackgroundTransparency = 1
		finalBanner.Image = bannerAsset
		finalBanner.ScaleType = Enum.ScaleType.Fit
		finalBanner.ImageTransparency = 1
		finalBanner.Parent = content
		aspect(finalBanner, bannerRatio)
		finalBannerScale = Instance.new("UIScale")
		finalBannerScale.Scale = 0.6
		finalBannerScale.Parent = finalBanner
	else
		finalText = Instance.new("TextLabel")
		finalText.AnchorPoint = Vector2.new(0.5, 0.5)
		finalText.Position = finalPos
		finalText.Size = hasLeft and UDim2.new(0.5, 0, 0, 60) or UDim2.new(0.8, 0, 0, 60)
		finalText.BackgroundTransparency = 1
		finalText.Text = "Merry Christmas!"
		finalText.Font = INTRO_FONT
		finalText.TextSize = 44
		finalText.TextColor3 = Color3.fromRGB(235, 70, 85)
		finalText.TextTransparency = 1
		finalText.Parent = content
	end

	local spinConn
	local t0 = tick()
	if floater or model3d or finalBanner then
		spinConn = RunService.RenderStepped:Connect(function()
			if not gui.Parent then
				spinConn:Disconnect()
				return
			end
			local t = tick() - t0
			if floater then
				floater.Position = UDim2.new(0.25, 0, 0.5, math.sin(t * 2) * 6)
				floater.Rotation = math.sin(t * 1.5) * 2
			end
			if model3d then
				model3d:PivotTo(CFrame.new(0, 0, 0) * CFrame.Angles(0, math.sin(t * 1.6) * 0.6, 0))
			end
			if finalBanner then
				finalBanner.Rotation = math.sin(t * 2.2) * 2
			end
		end)
	end

	-- lado direito: banner + "OLA!" + mensagem
	local textBox = Instance.new("CanvasGroup")
	textBox.AnchorPoint = Vector2.new(0.5, 0.5)
	textBox.Position = hasLeft and UDim2.new(0.68, 0, 0.5, 0) or UDim2.new(0.5, 0, 0.5, 0)
	textBox.Size = hasLeft and UDim2.new(0.46, 0, 0, 0) or UDim2.new(0.7, 0, 0, 0)
	textBox.AutomaticSize = Enum.AutomaticSize.Y
	textBox.BackgroundTransparency = 1
	textBox.Parent = content

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Parent = textBox

	local function addText(text, size, color, order)
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(1, 0, 0, 0)
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.BackgroundTransparency = 1
		l.Text = text
		l.TextSize = size
		l.TextColor3 = color
		l.Font = INTRO_FONT
		l.TextWrapped = true
		l.TextXAlignment = Enum.TextXAlignment.Center
		l.LayoutOrder = order
		l.Parent = textBox
	end
	addText("OLA!", 38, Color3.fromRGB(240, 190, 70), 1)
	addText("Este script não tem webhooks, stealers nem nada que comprometa as suas facas e armas.", 18, Color3.fromRGB(255, 255, 255), 2)
	addText("Relaxe, o script já está rodando. Boa sorte!", 18, Color3.fromRGB(120, 220, 150), 3)

	local hint = Instance.new("TextLabel")
	hint.AnchorPoint = Vector2.new(0.5, 1)
	hint.Position = UDim2.new(0.5, 0, 1, -16)
	hint.Size = UDim2.new(0.9, 0, 0, 16)
	hint.BackgroundTransparency = 1
	hint.Font = INTRO_FONT
	hint.TextSize = 13
	hint.TextColor3 = Color3.fromRGB(130, 130, 130)
	hint.Text = "toque na tela para pular"
	hint.Parent = bg

	-- parte 1: "OLA!" + mensagem
	holdFor(0.3)
	tw(content, 0.6, {GroupTransparency = 0})
	tw(pop, 0.6, {Scale = 1}, Enum.EasingStyle.Back)
	holdFor(INTRO_SECONDS)

	-- parte 2 (final): some o texto, entra o "Merry Christmas" e toca o áudio
	local sound
	if not skipped then
		tw(textBox, 0.4, {GroupTransparency = 1})
		holdFor(0.45)
	end
	if not skipped then
		if finalBanner then
			tw(finalBanner, 0.5, {ImageTransparency = 0})
			tw(finalBannerScale, 0.7, {Scale = 1}, Enum.EasingStyle.Back)
		elseif finalText then
			tw(finalText, 0.5, {TextTransparency = 0})
		end

		-- espera o áudio terminar de baixar (até 3s) e de carregar (até 3s)
		local t1 = tick()
		while audioLoading and tick() - t1 < 3 and not skipped do
			task.wait(0.05)
		end
		if audioAsset and not skipped then
			sound = Instance.new("Sound")
			sound.Name = "SnowFarmIntroAudio"
			sound.SoundId = audioAsset
			sound.Volume = INTRO_VOLUME
			sound.Parent = game:GetService("SoundService")
			local t2 = tick()
			while not sound.IsLoaded and tick() - t2 < 3 and not skipped do
				task.wait(0.05)
			end
			if not skipped then sound:Play() end
		end

		local hold = INTRO_FINAL_SECONDS
		if sound and sound.TimeLength > 0 then
			hold = math.clamp(sound.TimeLength, 3, INTRO_AUDIO_MAX)
		end
		holdFor(hold)
	end

	-- saída: tudo some e o áudio abaixa
	if sound then tw(sound, 0.8, {Volume = 0}) end
	tw(content, 0.4, {GroupTransparency = 1})
	tw(hint, 0.4, {TextTransparency = 1})
	task.wait(0.4)
	tw(bg, 0.5, {BackgroundTransparency = 1})
	task.wait(0.55)

	if sound then sound:Destroy() end
	if spinConn then spinConn:Disconnect() end
	gui:Destroy()
	if introGui == gui then introGui = nil end
end

-- roda em paralelo: a UI e o farm carregam enquanto o aviso aparece
if SHOW_INTRO then
	task.spawn(function()
		local ok, err = pcall(playIntro)
		if not ok then
			warn("[SnowFarm] aviso inicial falhou: " .. tostring(err))
			if introGui then
				pcall(function() introGui:Destroy() end)
				introGui = nil
			end
		end
	end)
end

-- ==========================================
-- UI: MugiHub Gen 2 (github.com/ftgless/MugiGen2)
-- ==========================================
local UI_STYLE = "Sidebar"   -- Sidebar, Rail, Pills ou Tiles
local UI_THEME = "Crimson"   -- vermelho natalino
local UI_URL = "https://raw.githubusercontent.com/ftgless/Mugi/refs/heads/main/UI"

local Theme = {
	TextSecondary = Color3.fromRGB(98, 112, 104),
	Accent = Color3.fromRGB(200, 32, 56),
	Blue = Color3.fromRGB(52, 130, 210),
	Green = Color3.fromRGB(24, 150, 72),
	Red = Color3.fromRGB(205, 38, 46),
}

local env = (getgenv and getgenv()) or _G
if env.SnowFarmCleanup then
	pcall(env.SnowFarmCleanup) -- reexecutar não duplica a UI nem as conexões
end

local MugiHub
for attempt = 1, 3 do
	local ok, res = pcall(function()
		return loadstring(game:HttpGet(UI_URL))()
	end)
	if ok and type(res) == "table" and res.Library then
		MugiHub = res
		break
	end
	warn("[SnowFarm] falha ao carregar a UI (tentativa " .. attempt .. "/3): " .. tostring(res))
	task.wait(1.5)
end
if not MugiHub then
	warn("[SnowFarm] Não foi possível carregar a MugiHub UI. Confira sua internet/executor e tente de novo.")
	return
end

local alive = true
local Window
local statusLabel, countLabel, progressBar
local updateUI -- definida logo abaixo
local cleanup  -- definida no fim do script

local function notify(kind, text, delay)
	pcall(function()
		MugiHub.Library:SetNotification({ Type = kind, Content = text, Delay = delay or 3 })
	end)
end

local lastStatus, lastCount, lastPct
updateUI = function(statusText, dotColor, isDanger)
	if statusLabel and statusText ~= lastStatus then
		lastStatus = statusText
		pcall(statusLabel.Set, "Status: " .. tostring(statusText))
	end

	local countText = string.format("Mochila: %d / %d", collectedCount, collectionLimit)
	if countLabel and countText ~= lastCount then
		lastCount = countText
		pcall(countLabel.Set, countText)
	end

	local pct = math.floor(math.clamp(collectionLimit > 0 and (collectedCount / collectionLimit) or 0, 0, 1) * 100)
	if progressBar and pct ~= lastPct then
		lastPct = pct
		pcall(progressBar.Set, pct)
	end
end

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


-- ==========================================
-- MONTAGEM DA JANELA
-- ==========================================
local okWin, winOrErr = pcall(function()
	return MugiHub.Library:CreateWindow({
		Title = "SnowFarm V1",
		SizeUi = UDim2.fromOffset(520, 320),
		Keybind = Enum.KeyCode.RightControl,
		Icon = "hub",
		Theme = UI_THEME,
		Style = UI_STYLE,
	})
end)
if not okWin or not winOrErr then
	warn("[SnowFarm] erro ao criar a janela: " .. tostring(winOrErr))
	return
end
Window = winOrErr

-- Aba principal (a parte essencial: se algo abaixo falhar, o toggle continua existindo)
local okMain, errMain = pcall(function()
	local FarmTab = Window:AddTab({
		Name = "Farm",
		Icon = "hub",
		Color = Color3.fromRGB(200, 32, 56),
		Description = "Coleta automática de moedas",
	})

	local Control = FarmTab:AddSection("Auto Farm")

	Control:AddToggle({ "Auto Farm", false, function(on)
		farmingEnabled = on
		if on then
			updateUI(matchActive and "Auto Farm • ON" or "Aguardando partida iniciar...", Theme.Green, false)
			notify("success", "Auto Farm ligado", 2)
		else
			disableNoclipAndRestore()
			updateUI("Auto Farm • OFF", Theme.TextSecondary, false)
			notify("info", "Auto Farm desligado", 2)
		end
	end })

	statusLabel = Control:AddLabel("Status: Auto Farm • OFF")
	countLabel = Control:AddLabel(string.format("Mochila: %d / %d", collectedCount, collectionLimit))
	progressBar = Control:AddProgress({ "Progresso", 0 })
end)
if not okMain then
	warn("[SnowFarm] erro ao montar a aba Farm: " .. tostring(errMain))
end

-- Ajustes
pcall(function()
	local SettingsTab = Window:AddTab({
		Name = "Ajustes",
		Icon = "hub",
		Color = Color3.fromRGB(24, 150, 72),
		Description = "Velocidade, tema e controles",
	})

	local Tuning = SettingsTab:AddSection("Movimento")
	Tuning:AddSlider({ "Velocidade (studs/s)", 10, 30, 22, function(v)
		tweenSpeed = v
		fleeSpeed = v
	end })
	Tuning:AddParagraph({ "Dica", "Se levar kick, diminua a velocidade. 22 é o valor padrão." })

	local Misc = SettingsTab:AddSection("Script")
	Misc:AddButton({ "Descarregar script", function()
		cleanup()
	end, Hint = "fecha a UI e para tudo" })

	local Look = SettingsTab:AddSection("Aparência")
	Look:AddAppearance()
end)

updateUI("Auto Farm • OFF", Theme.TextSecondary, false)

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
			if farmingEnabled then notify("success", "Partida iniciada!", 2) end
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
						notify("success", "Mochila cheia!", 3)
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
	while alive do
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


-- ==========================================
-- LIMPEZA (botão "Descarregar" e reexecução)
-- ==========================================
cleanup = function()
	alive = false
	farmingEnabled = false
	disableNoclipAndRestore()
	pcall(function() noclipConn:Disconnect() end)
	pcall(function() antiFallConn:Disconnect() end)
	for _, c in ipairs(activeConnections) do
		pcall(function() c:Disconnect() end)
	end
	pcall(function() Window:Destroy() end)
	if introGui then
		pcall(function() introGui:Destroy() end)
		introGui = nil
	end
	if env.SnowFarmCleanup == cleanup then
		env.SnowFarmCleanup = nil
	end
end
env.SnowFarmCleanup = cleanup
