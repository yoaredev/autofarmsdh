local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local LocalizationService = game:GetService("LocalizationService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G
if env.SnowFarmCleanup then
	pcall(env.SnowFarmCleanup)
end

local function detectLang()
	local raw = ""
	pcall(function()
		raw = tostring(LocalizationService.RobloxLocaleId or "")
	end)
	if raw == "" then
		pcall(function()
			raw = tostring(LocalPlayer.LocaleId or "")
		end)
	end
	raw = raw:lower()
	if raw:find("^pt") then
		return "pt"
	elseif raw:find("^es") then
		return "es"
	end
	return "en"
end

local LANG_CODE = detectLang()
local STRINGS = {
	pt = {
		skip = "Pular",
		intro1 = "OLA!",
		intro2 = "Este script não tem webhooks, stealers nem nada que comprometa as suas facas e armas.",
		intro3 = "Relaxe, o script já está rodando. Boa sorte!",
		tabFarm = "Auto Farm",
		tabUtils = "Utilities",
		tabMisc = "Misc",
		statusPrefix = "Status: ",
		bagFmt = "Mochila: %d / %d",
		autoFarm = "Auto Farm",
		offState = "Auto Farm • OFF",
		onState = "Auto Farm • ON",
		waitMatch = "Aguardando partida iniciar...",
		matchStarted = "Partida iniciada!",
		matchReadyOff = "Partida pronta • OFF",
		bagFull = "Mochila cheia • Acima do mapa",
		collecting = "Coletando moedas...",
		roundEnded = "Partida encerrada • Acima do mapa",
		outsideLobby = "Fora da partida • Lobby",
		parkedTop = "Parado acima do mapa",
		fleeFmt = "Fuga Noclip (%dm)!",
		collectLeftFmt = "Coletando • %d restantes",
		noCoinsParked = "Sem moedas • Aguardando acima do mapa",
		searchingCoins = "Procurando moedas...",
		deadRespawn = "Morreu • Aguardando respawn",
		selectMapTitle = "Select Map (Auto Vote)",
		selectMapHint = "Toque em um mapa para votar repetidamente",
		votingMapFmt = "Votando: %s (Reset loop ativo)",
		stopVote = "Parar",
		mapEmpty = "Aguardando Lobby",
		speedTitle = "Velocidade (studs/s)",
		speedTip = "Dica: se levar kick, diminua a velocidade (padrão 22).",
		joinSmall = "Join Small Server",
		searchingServer = "Buscando servidor pequeno...",
		joiningServerFmt = "Entrando (%d jogadores)...",
		noServerFound = "Nenhum servidor menor encontrado",
		unloadText = "Descarregar script",
	},
	en = {
		skip = "Skip",
		intro1 = "HELLO!",
		intro2 = "This script has no webhooks, stealers, or anything that compromises your knives and guns.",
		intro3 = "Relax, the script is already running. Good luck!",
		tabFarm = "Auto Farm",
		tabUtils = "Utilities",
		tabMisc = "Misc",
		statusPrefix = "Status: ",
		bagFmt = "Bag: %d / %d",
		autoFarm = "Auto Farm",
		offState = "Auto Farm • OFF",
		onState = "Auto Farm • ON",
		waitMatch = "Waiting for match to start...",
		matchStarted = "Match started!",
		matchReadyOff = "Match ready • OFF",
		bagFull = "Bag full • Above map",
		collecting = "Collecting coins...",
		roundEnded = "Round ended • Above map",
		outsideLobby = "Outside match • Lobby",
		parkedTop = "Parked above map",
		fleeFmt = "Noclip Flee (%dm)!",
		collectLeftFmt = "Collecting • %d left",
		noCoinsParked = "No coins • Waiting above map",
		searchingCoins = "Searching for coins...",
		deadRespawn = "Died • Waiting for respawn",
		selectMapTitle = "Select Map (Auto Vote)",
		selectMapHint = "Tap a map card to spam-vote via reset",
		votingMapFmt = "Voting: %s (Reset loop active)",
		stopVote = "Stop",
		mapEmpty = "Waiting Lobby",
		speedTitle = "Speed (studs/s)",
		speedTip = "Tip: lower speed if kicked (default 22).",
		joinSmall = "Join Small Server",
		searchingServer = "Searching small server...",
		joiningServerFmt = "Joining (%d players)...",
		noServerFound = "No smaller server found",
		unloadText = "Unload script",
	},
	es = {
		skip = "Saltar",
		intro1 = "¡HOLA!",
		intro2 = "Este script no tiene webhooks, stealers ni nada que comprometa tus cuchillos y armas.",
		intro3 = "Relájate, el script ya está funcionando. ¡Buena suerte!",
		tabFarm = "Auto Farm",
		tabUtils = "Utilities",
		tabMisc = "Misc",
		statusPrefix = "Estado: ",
		bagFmt = "Mochila: %d / %d",
		autoFarm = "Auto Farm",
		offState = "Auto Farm • OFF",
		onState = "Auto Farm • ON",
		waitMatch = "Esperando inicio de partida...",
		matchStarted = "¡Partida iniciada!",
		matchReadyOff = "Partida lista • OFF",
		bagFull = "Mochila llena • Encima del mapa",
		collecting = "Recolectando monedas...",
		roundEnded = "Partida terminada • Encima del mapa",
		outsideLobby = "Fuera de partida • Lobby",
		parkedTop = "Detenido encima del mapa",
		fleeFmt = "¡Huida Noclip (%dm)!",
		collectLeftFmt = "Recolectando • %d restantes",
		noCoinsParked = "Sin monedas • Esperando arriba",
		searchingCoins = "Buscando monedas...",
		deadRespawn = "Muerto • Esperando respawn",
		selectMapTitle = "Select Map (Auto Vote)",
		selectMapHint = "Toca un mapa para votar repetidamente",
		votingMapFmt = "Votando: %s (Reset loop activo)",
		stopVote = "Parar",
		mapEmpty = "Esperando Lobby",
		speedTitle = "Velocidad (studs/s)",
		speedTip = "Consejo: baja la velocidad si te expulsan (22).",
		joinSmall = "Join Small Server",
		searchingServer = "Buscando servidor pequeño...",
		joiningServerFmt = "Entrando (%d jugadores)...",
		noServerFound = "No se encontró servidor menor",
		unloadText = "Descargar script",
	},
}
local T = STRINGS[LANG_CODE] or STRINGS.en

local farmingEnabled = false
local matchActive = false
local roundFinished = false
local noclipActive = false
local holdPosition = nil
local spinAngle = 0
local travelDir = Vector3.new(0, 0, -1)

local tweenSpeed = 22
local fleeSpeed = 22
local spinSpeed = 30
local mapMargin = 60
local dangerRadius = 11
local collectedCount = 0
local collectionLimit = 50
local skipTarget = false
local coinIgnoreUntil = {}
local lastCachedRoofPos = nil
local noCoinSince = nil
local idleParked = false
local lastDebugPrint = 0
local lastRoofTime = 0
local DEBUG = true

local selectedMapSlot = nil
local mapSlotsData = {
	{ index = 1, name = "Map 1", image = "", pad = nil },
	{ index = 2, name = "Map 2", image = "", pad = nil },
	{ index = 3, name = "Map 3", image = "", pad = nil },
}

local SHOW_INTRO = true
local INTRO_IMAGES_BASE = "https://raw.githubusercontent.com/yoaredev/uploads/main/"
local CHAR_IMAGE_FILE = "file_0000000073dc820ebdd32fad541ba72a.png"
local BANNER_IMAGE_FILE = "file_0000000058b4820e9256a08bbe65b344.png"
local INTRO_AUDIO_FILE = "🎅 Free Santa Sound Effect _ _Ho Ho Ho Merry Christmas_ 🎅(MP3_160K).mp3"
local INTRO_VOLUME = 0.85

local TYPE_SOUND_ID = "rbxassetid://9120386436"
local TYPE_SOUND_VOLUME = 0.25
local INTRO_MODEL = "avatar"

local CHAR_DELAY = 0.035
local PAUSE_BETWEEN_LINES = 0.75
local AFTER_ALL_TEXTS_WAIT = 2.5
local INTRO_FINAL_SECONDS = 5
local INTRO_AUDIO_MAX = 12

local FONT_MAIN = Enum.Font.Cartoon
local Palette = {
	Bg = Color3.fromRGB(10, 10, 13),
	Surface = Color3.fromRGB(17, 17, 22),
	SurfaceAlt = Color3.fromRGB(24, 24, 31),
	Track = Color3.fromRGB(36, 36, 46),
	White = Color3.fromRGB(255, 255, 255),
	VerifiedBlue = Color3.fromRGB(29, 155, 240),
}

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

local function urlEncode(str)
	return (str:gsub("[^%w%-%._~]", function(c)
		return string.format("%%%02X", string.byte(c))
	end))
end

local function loadRemoteFile(remoteName, localName)
	if INTRO_IMAGES_BASE == "" then return nil end
	if not (writefile and getcustomasset and isfile) then return nil end

	local folder = "SnowFarm"
	local path = folder .. "/" .. localName
	local bytes
	local ok, asset = pcall(function()
		if makefolder and isfolder and not isfolder(folder) then
			makefolder(folder)
		end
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

local function pngSize(data)
	if type(data) ~= "string" or #data < 24 or data:sub(2, 4) ~= "PNG" then return nil end
	local function u32(i)
		local b1, b2, b3, b4 = data:byte(i, i + 3)
		return b1 * 16777216 + b2 * 65536 + b3 * 256 + b4
	end
	return u32(17), u32(21)
end

local function tw(obj, t, props, style)
	local tweenObj = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tweenObj:Play()
	return tweenObj
end

local introGui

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

	local typeSound
	if TYPE_SOUND_ID and TYPE_SOUND_ID ~= "" then
		typeSound = Instance.new("Sound")
		typeSound.Name = "TypeClick"
		typeSound.SoundId = TYPE_SOUND_ID
		typeSound.Volume = TYPE_SOUND_VOLUME
		typeSound.Parent = gui
	end

	local function playKeyClick()
		if not typeSound then return end
		pcall(function()
			typeSound.PlaybackSpeed = math.random(96, 106) / 100
			typeSound:Play()
		end)
	end

	local bg = Instance.new("Frame")
	bg.Size = UDim2.new(1, 0, 1, 0)
	bg.BackgroundColor3 = Color3.new(0, 0, 0)
	bg.BackgroundTransparency = 1
	bg.BorderSizePixel = 0
	bg.Parent = gui

	local skipText = Instance.new("TextButton")
	skipText.Name = "SkipText"
	skipText.AnchorPoint = Vector2.new(1, 1)
	skipText.Position = UDim2.new(1, -24, 1, -20)
	skipText.Size = UDim2.new(0, 64, 0, 26)
	skipText.BackgroundTransparency = 1
	skipText.BorderSizePixel = 0
	skipText.Font = FONT_MAIN
	skipText.Text = T.skip
	skipText.TextSize = 18
	skipText.TextColor3 = Palette.White
	skipText.TextTransparency = 1
	skipText.TextXAlignment = Enum.TextXAlignment.Right
	skipText.AutoButtonColor = false
	skipText.ZIndex = 10
	skipText.Parent = bg

	skipText.Activated:Connect(function()
		skipped = true
	end)

	local function holdFor(t)
		local t0 = tick()
		while not skipped and tick() - t0 < t do
			task.wait(0.02)
		end
	end

	tw(bg, 0.45, {BackgroundTransparency = 0})
	tw(skipText, 0.45, {TextTransparency = 0})

	local audioAsset, charAsset, bannerAsset
	local charBytes, bannerBytes
	local pending = 3

	task.spawn(function()
		local ext = INTRO_AUDIO_FILE:match("%.(%w+)$") or "mp3"
		audioAsset = loadRemoteFile(INTRO_AUDIO_FILE, "intro_audio." .. ext)
		pending -= 1
	end)

	task.spawn(function()
		charAsset, charBytes = loadRemoteFile(CHAR_IMAGE_FILE, "intro_char.png")
		pending -= 1
	end)

	task.spawn(function()
		bannerAsset, bannerBytes = loadRemoteFile(BANNER_IMAGE_FILE, "intro_banner.png")
		pending -= 1
	end)

	local tLoad = tick()
	while pending > 0 and tick() - tLoad < 12 and not skipped do
		task.wait(0.05)
	end

	local charRatio, bannerRatio = 1213 / 1296, 1536 / 1024
	if charBytes then
		local w, h = pngSize(charBytes)
		if w and h and h > 0 then charRatio = w / h end
	end
	if bannerBytes then
		local w, h = pngSize(bannerBytes)
		if w and h and h > 0 then bannerRatio = w / h end
	end

	local function aspect(parentObj, ratio)
		local ar = Instance.new("UIAspectRatioConstraint")
		ar.AspectRatio = ratio
		ar.AspectType = Enum.AspectType.FitWithinMaxSize
		ar.Parent = parentObj
	end

	local part1 = Instance.new("CanvasGroup")
	part1.Size = UDim2.new(1, 0, 1, 0)
	part1.BackgroundTransparency = 1
	part1.GroupTransparency = 0
	part1.Parent = bg

	local hasLeft = false
	local charVisual, charScale
	if charAsset then
		hasLeft = true
		local img = Instance.new("ImageLabel")
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.new(0.18, 0, 0.5, 0)
		img.Size = UDim2.new(0.36, 0, 0.78, 0)
		img.BackgroundTransparency = 1
		img.Image = charAsset
		img.ImageTransparency = 1
		img.ScaleType = Enum.ScaleType.Fit
		img.Parent = part1
		aspect(img, charRatio)

		charScale = Instance.new("UIScale")
		charScale.Scale = 0.85
		charScale.Parent = img
		charVisual = img
	else
		local model3d = buildIntroModel()
		if model3d then
			hasLeft = true
			local vf = Instance.new("ViewportFrame")
			vf.AnchorPoint = Vector2.new(0.5, 0.5)
			vf.Position = UDim2.new(0.18, 0, 0.5, 0)
			vf.Size = UDim2.new(0, 240, 0, 300)
			vf.BackgroundTransparency = 1
			vf.ImageTransparency = 1
			vf.Parent = part1

			model3d.Parent = vf
			model3d:PivotTo(CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(15), 0))

			local cam = Instance.new("Camera")
			cam.FieldOfView = 35
			cam.Parent = vf
			vf.CurrentCamera = cam

			local bbCF, bbSize = model3d:GetBoundingBox()
			local target = bbCF.Position
			local dist = math.max(bbSize.Y, bbSize.X) * 1.9
			cam.CFrame = CFrame.lookAt(target + Vector3.new(0, bbSize.Y * 0.05, -dist), target)

			charScale = Instance.new("UIScale")
			charScale.Scale = 0.85
			charScale.Parent = vf
			charVisual = vf
		end
	end

	local textBox = Instance.new("Frame")
	textBox.AnchorPoint = Vector2.new(0.5, 0.5)
	textBox.Position = hasLeft and UDim2.new(0.66, 0, 0.5, 0) or UDim2.new(0.5, 0, 0.5, 0)
	textBox.Size = hasLeft and UDim2.new(0.48, 0, 0, 0) or UDim2.new(0.75, 0, 0, 0)
	textBox.AutomaticSize = Enum.AutomaticSize.Y
	textBox.BackgroundTransparency = 1
	textBox.Parent = part1

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 14)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Parent = textBox

	local messages = {
		{ text = T.intro1, size = 40 },
		{ text = T.intro2, size = 20 },
		{ text = T.intro3, size = 20 },
	}

	local textLabels = {}
	for i, msg in ipairs(messages) do
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(1, 0, 0, 0)
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.BackgroundTransparency = 1
		l.Text = msg.text
		l.MaxVisibleGraphemes = 0
		l.TextSize = msg.size
		l.TextColor3 = Palette.White
		l.Font = FONT_MAIN
		l.TextWrapped = true
		l.TextTransparency = 0
		l.TextXAlignment = Enum.TextXAlignment.Center
		l.LayoutOrder = i
		l.Parent = textBox

		textLabels[i] = { label = l, fullText = msg.text }
	end

	local finalBanner, finalBannerScale, finalText
	if bannerAsset then
		finalBanner = Instance.new("ImageLabel")
		finalBanner.AnchorPoint = Vector2.new(0.5, 0.5)
		finalBanner.Position = UDim2.new(0.5, 0, 0.5, 0)
		finalBanner.Size = UDim2.new(0.68, 0, 0.72, 0)
		finalBanner.BackgroundTransparency = 1
		finalBanner.Image = bannerAsset
		finalBanner.ScaleType = Enum.ScaleType.Fit
		finalBanner.ImageTransparency = 1
		finalBanner.Parent = bg
		aspect(finalBanner, bannerRatio)

		finalBannerScale = Instance.new("UIScale")
		finalBannerScale.Scale = 0.7
		finalBannerScale.Parent = finalBanner
	else
		finalText = Instance.new("TextLabel")
		finalText.AnchorPoint = Vector2.new(0.5, 0.5)
		finalText.Position = UDim2.new(0.5, 0, 0.5, 0)
		finalText.Size = UDim2.new(0.8, 0, 0, 70)
		finalText.BackgroundTransparency = 1
		finalText.Text = "Merry Christmas!"
		finalText.Font = FONT_MAIN
		finalText.TextSize = 48
		finalText.TextColor3 = Palette.White
		finalText.TextTransparency = 1
		finalText.Parent = bg
	end

	holdFor(0.25)
	if not skipped and charVisual then
		tw(charVisual, 0.65, {
			ImageTransparency = 0,
			Position = UDim2.new(0.24, 0, 0.5, 0),
		})
		if charScale then
			tw(charScale, 0.65, {Scale = 1}, Enum.EasingStyle.Back)
		end
		holdFor(0.55)
	end

	for i, item in ipairs(textLabels) do
		if skipped then break end
		local count = 0
		for first, last in utf8.graphemes(item.fullText) do
			if skipped then break end
			count += 1
			item.label.MaxVisibleGraphemes = count
			local ch = item.fullText:sub(first, last)
			if ch ~= " " then
				playKeyClick()
			end
			local extra = (ch == "." or ch == "!" or ch == ",") and 0.14 or 0
			holdFor(CHAR_DELAY + extra)
		end
		if i < #textLabels and not skipped then
			holdFor(PAUSE_BETWEEN_LINES)
		end
	end

	holdFor(AFTER_ALL_TEXTS_WAIT)

	local sound
	if not skipped then
		tw(part1, 0.45, {GroupTransparency = 1})
		holdFor(0.5)
	end

	if not skipped then
		if finalBanner then
			tw(finalBanner, 0.5, {ImageTransparency = 0})
			tw(finalBannerScale, 0.65, {Scale = 1}, Enum.EasingStyle.Back)
		elseif finalText then
			tw(finalText, 0.5, {TextTransparency = 0})
		end

		if audioAsset and not skipped then
			sound = Instance.new("Sound")
			sound.Name = "SnowFarmIntroAudio"
			sound.SoundId = audioAsset
			sound.Volume = INTRO_VOLUME
			sound.Parent = SoundService
			local t2 = tick()
			while not sound.IsLoaded and tick() - t2 < 3 and not skipped do
				task.wait(0.05)
			end
			if not skipped then
				sound:Play()
			end
		end

		local hold = INTRO_FINAL_SECONDS
		if sound and sound.TimeLength > 0 then
			hold = math.clamp(sound.TimeLength, 3, INTRO_AUDIO_MAX)
		end
		holdFor(hold)
	end

	if sound then tw(sound, 0.6, {Volume = 0}) end
	tw(part1, 0.35, {GroupTransparency = 1})
	if finalBanner then tw(finalBanner, 0.35, {ImageTransparency = 1}) end
	if finalText then tw(finalText, 0.35, {TextTransparency = 1}) end
	tw(skipText, 0.35, {TextTransparency = 1})
	task.wait(0.35)

	tw(bg, 0.45, {BackgroundTransparency = 1})
	task.wait(0.5)

	if sound then sound:Destroy() end
	gui:Destroy()
	if introGui == gui then introGui = nil end
end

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

local alive = true
local cleanup

local parentGui = getSafeGuiParent()
local oldMain = parentGui:FindFirstChild("SnowFarmBlackUI")
if oldMain then oldMain:Destroy() end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SnowFarmBlackUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = parentGui

local LucideLib = nil
local pendingIcons = {}

local function setLucideIcon(imgLabel, iconName, sizePx, customColor)
	imgLabel.BackgroundTransparency = 1
	imgLabel.ImageColor3 = customColor or Palette.White
	if LucideLib then
		local ok, asset = pcall(LucideLib.GetAsset, iconName, sizePx or 48)
		if ok and asset then
			imgLabel.Image = asset.Url
			imgLabel.ImageRectSize = asset.ImageRectSize
			imgLabel.ImageRectOffset = asset.ImageRectOffset
			return
		end
	end
	table.insert(pendingIcons, { img = imgLabel, name = iconName, size = sizePx or 48 })
end

task.spawn(function()
	local url = "https://github.com/latte-soft/lucide-roblox/releases/latest/download/lucide-roblox.luau"
	local ok, res = pcall(function()
		return loadstring(game:HttpGet(url))()
	end)
	if ok and type(res) == "table" and type(res.GetAsset) == "function" then
		LucideLib = res
		for _, item in ipairs(pendingIcons) do
			if item.img and item.img.Parent then
				local okIcon, asset = pcall(LucideLib.GetAsset, item.name, item.size)
				if okIcon and asset then
					item.img.Image = asset.Url
					item.img.ImageRectSize = asset.ImageRectSize
					item.img.ImageRectOffset = asset.ImageRectOffset
				end
			end
		end
		table.clear(pendingIcons)
	end
end)

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 426, 0, 292)
MainFrame.Position = UDim2.new(0.5, -213, 0.2, 0)
MainFrame.BackgroundColor3 = Palette.Bg
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 14)

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Palette.White
MainStroke.Thickness = 1.3
MainStroke.Transparency = 0.28
MainStroke.Parent = MainFrame

local BorderGrad = Instance.new("UIGradient")
BorderGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(0.45, Color3.fromRGB(70, 70, 82)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 70, 82)),
})
BorderGrad.Parent = MainStroke

local MainScale = Instance.new("UIScale")
MainScale.Scale = 0.9
MainScale.Parent = MainFrame
tw(MainScale, 0.35, {Scale = 1}, Enum.EasingStyle.Back)

local MiniPill = Instance.new("TextButton")
MiniPill.Name = "MiniPill"
MiniPill.Size = UDim2.new(0, 188, 0, 38)
MiniPill.Position = MainFrame.Position
MiniPill.BackgroundColor3 = Palette.Bg
MiniPill.Text = ""
MiniPill.AutoButtonColor = false
MiniPill.Visible = false
MiniPill.Parent = ScreenGui
Instance.new("UICorner", MiniPill).CornerRadius = UDim.new(1, 0)

local PillStroke = Instance.new("UIStroke")
PillStroke.Color = Palette.White
PillStroke.Thickness = 1.2
PillStroke.Transparency = 0.3
PillStroke.Parent = MiniPill

local PillIcon = Instance.new("ImageLabel")
PillIcon.Size = UDim2.new(0, 16, 0, 16)
PillIcon.Position = UDim2.new(0, 12, 0.5, -8)
PillIcon.Parent = MiniPill
setLucideIcon(PillIcon, "snowflake", 48)

local PillLabel = Instance.new("TextLabel")
PillLabel.Size = UDim2.new(1, -60, 1, 0)
PillLabel.Position = UDim2.new(0, 34, 0, 0)
PillLabel.BackgroundTransparency = 1
PillLabel.Font = FONT_MAIN
PillLabel.Text = "OFF • 0/50"
PillLabel.TextSize = 14
PillLabel.TextColor3 = Palette.White
PillLabel.TextXAlignment = Enum.TextXAlignment.Left
PillLabel.Parent = MiniPill

local PillExpandIcon = Instance.new("ImageLabel")
PillExpandIcon.Size = UDim2.new(0, 15, 0, 15)
PillExpandIcon.Position = UDim2.new(1, -26, 0.5, -7.5)
PillExpandIcon.Parent = MiniPill
setLucideIcon(PillExpandIcon, "maximize-2", 48)

local Header = Instance.new("Frame")
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 56)
Header.BackgroundColor3 = Palette.Surface
Header.BorderSizePixel = 0
Header.Parent = MainFrame

local HeaderDivider = Instance.new("Frame")
HeaderDivider.Size = UDim2.new(1, 0, 0, 1)
HeaderDivider.Position = UDim2.new(0, 0, 1, -1)
HeaderDivider.BackgroundColor3 = Palette.White
HeaderDivider.BackgroundTransparency = 0.45
HeaderDivider.BorderSizePixel = 0
HeaderDivider.Parent = Header

local HeaderPhoto = Instance.new("ImageLabel")
HeaderPhoto.Name = "HeaderPhoto"
HeaderPhoto.Size = UDim2.new(0, 66, 0, 44)
HeaderPhoto.Position = UDim2.new(0, 10, 0.5, -22)
HeaderPhoto.BackgroundTransparency = 1
HeaderPhoto.BorderSizePixel = 0
HeaderPhoto.ScaleType = Enum.ScaleType.Fit
HeaderPhoto.Parent = Header

task.spawn(function()
	local bannerAsset = loadRemoteFile(BANNER_IMAGE_FILE, "intro_banner.png")
	if bannerAsset and HeaderPhoto and HeaderPhoto.Parent then
		HeaderPhoto.Image = bannerAsset
	end
end)

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -162, 0, 22)
TitleLabel.Position = UDim2.new(0, 82, 0, 7)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Font = FONT_MAIN
TitleLabel.Text = "snowfall auto farm V1!"
TitleLabel.TextSize = 17
TitleLabel.TextColor3 = Palette.White
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Parent = Header

local AuthorRow = Instance.new("Frame")
AuthorRow.Size = UDim2.new(1, -162, 0, 18)
AuthorRow.Position = UDim2.new(0, 82, 0, 30)
AuthorRow.BackgroundTransparency = 1
AuthorRow.Parent = Header

local AuthorLayout = Instance.new("UIListLayout")
AuthorLayout.FillDirection = Enum.FillDirection.Horizontal
AuthorLayout.VerticalAlignment = Enum.VerticalAlignment.Center
AuthorLayout.Padding = UDim.new(0, 5)
AuthorLayout.SortOrder = Enum.SortOrder.LayoutOrder
AuthorLayout.Parent = AuthorRow

local SubTitleLabel = Instance.new("TextLabel")
SubTitleLabel.Size = UDim2.new(0, 0, 1, 0)
SubTitleLabel.AutomaticSize = Enum.AutomaticSize.X
SubTitleLabel.BackgroundTransparency = 1
SubTitleLabel.Font = FONT_MAIN
SubTitleLabel.Text = "by cullinans"
SubTitleLabel.TextSize = 13
SubTitleLabel.TextColor3 = Palette.White
SubTitleLabel.TextTransparency = 0.15
SubTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
SubTitleLabel.LayoutOrder = 1
SubTitleLabel.Parent = AuthorRow

local VerifiedBadge = Instance.new("ImageLabel")
VerifiedBadge.Name = "VerifiedBadge"
VerifiedBadge.Size = UDim2.new(0, 15, 0, 15)
VerifiedBadge.LayoutOrder = 2
VerifiedBadge.Parent = AuthorRow
setLucideIcon(VerifiedBadge, "badge-check", 48, Palette.VerifiedBlue)

local function createHeaderIconButton(iconName, offsetX)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 28, 0, 28)
	btn.Position = UDim2.new(1, offsetX, 0.5, -14)
	btn.BackgroundColor3 = Palette.Bg
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.Parent = Header
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

	local st = Instance.new("UIStroke")
	st.Color = Palette.White
	st.Thickness = 1
	st.Transparency = 0.55
	st.Parent = btn

	local ic = Instance.new("ImageLabel")
	ic.Size = UDim2.new(0, 15, 0, 15)
	ic.Position = UDim2.new(0.5, -7.5, 0.5, -7.5)
	ic.Parent = btn
	setLucideIcon(ic, iconName, 48)

	return btn
end

local MinBtn = createHeaderIconButton("minus", -70)
local CloseBtn = createHeaderIconButton("x", -36)

local TabBar = Instance.new("Frame")
TabBar.Name = "TabBar"
TabBar.Size = UDim2.new(1, 0, 0, 36)
TabBar.Position = UDim2.new(0, 0, 0, 56)
TabBar.BackgroundColor3 = Palette.Bg
TabBar.BorderSizePixel = 0
TabBar.Parent = MainFrame

local TabBottomLine = Instance.new("Frame")
TabBottomLine.Size = UDim2.new(1, 0, 0, 1)
TabBottomLine.Position = UDim2.new(0, 0, 1, -1)
TabBottomLine.BackgroundColor3 = Palette.White
TabBottomLine.BackgroundTransparency = 0.45
TabBottomLine.BorderSizePixel = 0
TabBottomLine.Parent = TabBar

local TabSep1 = Instance.new("Frame")
TabSep1.Size = UDim2.new(0, 1, 0.62, 0)
TabSep1.Position = UDim2.new(1 / 3, 0, 0.19, 0)
TabSep1.BackgroundColor3 = Palette.White
TabSep1.BackgroundTransparency = 0.35
TabSep1.BorderSizePixel = 0
TabSep1.Parent = TabBar

local TabSep2 = Instance.new("Frame")
TabSep2.Size = UDim2.new(0, 1, 0.62, 0)
TabSep2.Position = UDim2.new(2 / 3, 0, 0.19, 0)
TabSep2.BackgroundColor3 = Palette.White
TabSep2.BackgroundTransparency = 0.35
TabSep2.BorderSizePixel = 0
TabSep2.Parent = TabBar

local TabIndicator = Instance.new("Frame")
TabIndicator.Size = UDim2.new(0.28, 0, 0, 2)
TabIndicator.Position = UDim2.new(0.026, 0, 1, -2)
TabIndicator.BackgroundColor3 = Palette.White
TabIndicator.BorderSizePixel = 0
TabIndicator.Parent = TabBar

local function createTabButton(text, iconName, tabIndex)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1 / 3, 0, 1, 0)
	btn.Position = UDim2.new((tabIndex - 1) / 3, 0, 0, 0)
	btn.BackgroundTransparency = 1
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.Parent = TabBar

	local holder = Instance.new("Frame")
	holder.Size = UDim2.new(1, 0, 1, 0)
	holder.BackgroundTransparency = 1
	holder.Parent = btn

	local hl = Instance.new("UIListLayout")
	hl.FillDirection = Enum.FillDirection.Horizontal
	hl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	hl.VerticalAlignment = Enum.VerticalAlignment.Center
	hl.Padding = UDim.new(0, 5)
	hl.Parent = holder

	local ic = Instance.new("ImageLabel")
	ic.Size = UDim2.new(0, 14, 0, 14)
	ic.LayoutOrder = 1
	ic.Parent = holder
	setLucideIcon(ic, iconName, 48)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0, 0, 1, 0)
	lbl.AutomaticSize = Enum.AutomaticSize.X
	lbl.BackgroundTransparency = 1
	lbl.Font = FONT_MAIN
	lbl.Text = text
	lbl.TextSize = 14
	lbl.TextColor3 = Palette.White
	lbl.LayoutOrder = 2
	lbl.Parent = holder

	return btn, ic, lbl
end

local FarmTabBtn, FarmTabIcon, FarmTabLbl = createTabButton(T.tabFarm, "coins", 1)
local UtilsTabBtn, UtilsTabIcon, UtilsTabLbl = createTabButton(T.tabUtils, "map", 2)
local MiscTabBtn, MiscTabIcon, MiscTabLbl = createTabButton(T.tabMisc, "sliders-horizontal", 3)

local ContentArea = Instance.new("Frame")
ContentArea.Size = UDim2.new(1, 0, 1, -92)
ContentArea.Position = UDim2.new(0, 0, 0, 92)
ContentArea.BackgroundTransparency = 1
ContentArea.ClipsDescendants = true
ContentArea.Parent = MainFrame

local FarmPage = Instance.new("Frame")
FarmPage.Size = UDim2.new(1, 0, 1, 0)
FarmPage.BackgroundTransparency = 1
FarmPage.Visible = true
FarmPage.Parent = ContentArea

local StatusCard = Instance.new("Frame")
StatusCard.Size = UDim2.new(1, -24, 0, 98)
StatusCard.Position = UDim2.new(0, 12, 0, 14)
StatusCard.BackgroundColor3 = Palette.Surface
StatusCard.BorderSizePixel = 0
StatusCard.Parent = FarmPage
Instance.new("UICorner", StatusCard).CornerRadius = UDim.new(0, 10)

local StatusCardStroke = Instance.new("UIStroke")
StatusCardStroke.Color = Palette.White
StatusCardStroke.Thickness = 1
StatusCardStroke.Transparency = 0.65
StatusCardStroke.Parent = StatusCard

local StatusIcon = Instance.new("ImageLabel")
StatusIcon.Size = UDim2.new(0, 16, 0, 16)
StatusIcon.Position = UDim2.new(0, 12, 0, 13)
StatusIcon.Parent = StatusCard
setLucideIcon(StatusIcon, "sparkles", 48)

local StatusTextLabel = Instance.new("TextLabel")
StatusTextLabel.Size = UDim2.new(1, -44, 0, 20)
StatusTextLabel.Position = UDim2.new(0, 34, 0, 11)
StatusTextLabel.BackgroundTransparency = 1
StatusTextLabel.Font = FONT_MAIN
StatusTextLabel.Text = T.statusPrefix .. T.offState
StatusTextLabel.TextSize = 14
StatusTextLabel.TextColor3 = Palette.White
StatusTextLabel.TextXAlignment = Enum.TextXAlignment.Left
StatusTextLabel.TextTruncate = Enum.TextTruncate.AtEnd
StatusTextLabel.Parent = StatusCard

local CardInnerLine = Instance.new("Frame")
CardInnerLine.Size = UDim2.new(1, -24, 0, 1)
CardInnerLine.Position = UDim2.new(0, 12, 0, 39)
CardInnerLine.BackgroundColor3 = Palette.White
CardInnerLine.BackgroundTransparency = 0.82
CardInnerLine.BorderSizePixel = 0
CardInnerLine.Parent = StatusCard

local BagIcon = Instance.new("ImageLabel")
BagIcon.Size = UDim2.new(0, 15, 0, 15)
BagIcon.Position = UDim2.new(0, 12, 0, 48)
BagIcon.Parent = StatusCard
setLucideIcon(BagIcon, "coins", 48)

local BagCountLabel = Instance.new("TextLabel")
BagCountLabel.Size = UDim2.new(1, -44, 0, 18)
BagCountLabel.Position = UDim2.new(0, 33, 0, 46)
BagCountLabel.BackgroundTransparency = 1
BagCountLabel.Font = FONT_MAIN
BagCountLabel.Text = string.format(T.bagFmt, 0, 50)
BagCountLabel.TextSize = 14
BagCountLabel.TextColor3 = Palette.White
BagCountLabel.TextXAlignment = Enum.TextXAlignment.Left
BagCountLabel.Parent = StatusCard

local ProgressTrack = Instance.new("Frame")
ProgressTrack.Size = UDim2.new(1, -24, 0, 8)
ProgressTrack.Position = UDim2.new(0, 12, 0, 74)
ProgressTrack.BackgroundColor3 = Palette.Track
ProgressTrack.BorderSizePixel = 0
ProgressTrack.Parent = StatusCard
Instance.new("UICorner", ProgressTrack).CornerRadius = UDim.new(1, 0)

local ProgressFill = Instance.new("Frame")
ProgressFill.Size = UDim2.new(0, 0, 1, 0)
ProgressFill.BackgroundColor3 = Palette.White
ProgressFill.BorderSizePixel = 0
ProgressFill.Parent = ProgressTrack
Instance.new("UICorner", ProgressFill).CornerRadius = UDim.new(1, 0)

local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(1, -24, 0, 50)
ToggleBtn.Position = UDim2.new(0, 12, 1, -64)
ToggleBtn.BackgroundColor3 = Palette.Surface
ToggleBtn.Text = ""
ToggleBtn.AutoButtonColor = false
ToggleBtn.Parent = FarmPage
Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(0, 10)

local ToggleStroke = Instance.new("UIStroke")
ToggleStroke.Color = Palette.White
ToggleStroke.Thickness = 1.2
ToggleStroke.Transparency = 0.45
ToggleStroke.Parent = ToggleBtn

local ToggleIcon = Instance.new("ImageLabel")
ToggleIcon.Size = UDim2.new(0, 18, 0, 18)
ToggleIcon.Position = UDim2.new(0, 14, 0.5, -9)
ToggleIcon.Parent = ToggleBtn
setLucideIcon(ToggleIcon, "power", 48)

local ToggleLabel = Instance.new("TextLabel")
ToggleLabel.Size = UDim2.new(1, -100, 1, 0)
ToggleLabel.Position = UDim2.new(0, 40, 0, 0)
ToggleLabel.BackgroundTransparency = 1
ToggleLabel.Font = FONT_MAIN
ToggleLabel.Text = T.autoFarm
ToggleLabel.TextSize = 16
ToggleLabel.TextColor3 = Palette.White
ToggleLabel.TextXAlignment = Enum.TextXAlignment.Left
ToggleLabel.Parent = ToggleBtn

local SwitchPill = Instance.new("Frame")
SwitchPill.Size = UDim2.new(0, 44, 0, 22)
SwitchPill.Position = UDim2.new(1, -56, 0.5, -11)
SwitchPill.BackgroundColor3 = Palette.Track
SwitchPill.BorderSizePixel = 0
SwitchPill.Parent = ToggleBtn
Instance.new("UICorner", SwitchPill).CornerRadius = UDim.new(1, 0)

local SwitchStroke = Instance.new("UIStroke")
SwitchStroke.Color = Palette.White
SwitchStroke.Thickness = 1
SwitchStroke.Transparency = 0.4
SwitchStroke.Parent = SwitchPill

local SwitchKnob = Instance.new("Frame")
SwitchKnob.Size = UDim2.new(0, 16, 0, 16)
SwitchKnob.Position = UDim2.new(0, 3, 0.5, -8)
SwitchKnob.BackgroundColor3 = Palette.White
SwitchKnob.BorderSizePixel = 0
SwitchKnob.Parent = SwitchPill
Instance.new("UICorner", SwitchKnob).CornerRadius = UDim.new(1, 0)

local UtilsPage = Instance.new("Frame")
UtilsPage.Size = UDim2.new(1, 0, 1, 0)
UtilsPage.BackgroundTransparency = 1
UtilsPage.Visible = false
UtilsPage.Parent = ContentArea

local UtilsHeaderRow = Instance.new("Frame")
UtilsHeaderRow.Size = UDim2.new(1, -24, 0, 24)
UtilsHeaderRow.Position = UDim2.new(0, 12, 0, 10)
UtilsHeaderRow.BackgroundTransparency = 1
UtilsHeaderRow.Parent = UtilsPage

local UtilsTitle = Instance.new("TextLabel")
UtilsTitle.Size = UDim2.new(1, -80, 1, 0)
UtilsTitle.BackgroundTransparency = 1
UtilsTitle.Font = FONT_MAIN
UtilsTitle.Text = T.selectMapTitle
UtilsTitle.TextSize = 15
UtilsTitle.TextColor3 = Palette.White
UtilsTitle.TextXAlignment = Enum.TextXAlignment.Left
UtilsTitle.Parent = UtilsHeaderRow

local StopVoteBtn = Instance.new("TextButton")
StopVoteBtn.Size = UDim2.new(0, 68, 0, 22)
StopVoteBtn.Position = UDim2.new(1, -68, 0.5, -11)
StopVoteBtn.BackgroundColor3 = Palette.Surface
StopVoteBtn.Font = FONT_MAIN
StopVoteBtn.Text = T.stopVote
StopVoteBtn.TextSize = 13
StopVoteBtn.TextColor3 = Palette.White
StopVoteBtn.Visible = false
StopVoteBtn.Parent = UtilsHeaderRow
Instance.new("UICorner", StopVoteBtn).CornerRadius = UDim.new(0, 6)

local StopVoteStroke = Instance.new("UIStroke")
StopVoteStroke.Color = Palette.White
StopVoteStroke.Thickness = 1
StopVoteStroke.Transparency = 0.4
StopVoteStroke.Parent = StopVoteBtn

local CardsContainer = Instance.new("Frame")
CardsContainer.Size = UDim2.new(1, -24, 0, 118)
CardsContainer.Position = UDim2.new(0, 12, 0, 40)
CardsContainer.BackgroundTransparency = 1
CardsContainer.Parent = UtilsPage

local CardsLayout = Instance.new("UIListLayout")
CardsLayout.FillDirection = Enum.FillDirection.Horizontal
CardsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
CardsLayout.Padding = UDim.new(0, 8)
CardsLayout.SortOrder = Enum.SortOrder.LayoutOrder
CardsLayout.Parent = CardsContainer

local mapCardUI = {}
for i = 1, 3 do
	local card = Instance.new("TextButton")
	card.Size = UDim2.new(1 / 3, -6, 1, 0)
	card.BackgroundColor3 = Palette.Surface
	card.Text = ""
	card.AutoButtonColor = false
	card.LayoutOrder = i
	card.ClipsDescendants = true
	card.Parent = CardsContainer
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

	local cStroke = Instance.new("UIStroke")
	cStroke.Color = Palette.White
	cStroke.Thickness = 1
	cStroke.Transparency = 0.65
	cStroke.Parent = card

	local thumb = Instance.new("ImageLabel")
	thumb.Size = UDim2.new(1, -12, 0, 64)
	thumb.Position = UDim2.new(0, 6, 0, 6)
	thumb.BackgroundColor3 = Palette.Bg
	thumb.BorderSizePixel = 0
	thumb.ScaleType = Enum.ScaleType.Crop
	thumb.Parent = card
	Instance.new("UICorner", thumb).CornerRadius = UDim.new(0, 7)

	local fallbackIcon = Instance.new("ImageLabel")
	fallbackIcon.Size = UDim2.new(0, 22, 0, 22)
	fallbackIcon.Position = UDim2.new(0.5, -11, 0.5, -11)
	fallbackIcon.Parent = thumb
	setLucideIcon(fallbackIcon, "map-pin", 48)

	local checkBadge = Instance.new("ImageLabel")
	checkBadge.Size = UDim2.new(0, 16, 0, 16)
	checkBadge.Position = UDim2.new(1, -20, 0, 4)
	checkBadge.Visible = false
	checkBadge.Parent = thumb
	setLucideIcon(checkBadge, "check", 48)

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, -10, 0, 36)
	nameLbl.Position = UDim2.new(0, 5, 1, -40)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = FONT_MAIN
	nameLbl.Text = T.mapEmpty
	nameLbl.TextSize = 13
	nameLbl.TextColor3 = Palette.White
	nameLbl.TextWrapped = true
	nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
	nameLbl.Parent = card

	mapCardUI[i] = {
		button = card,
		stroke = cStroke,
		thumb = thumb,
		fallback = fallbackIcon,
		check = checkBadge,
		name = nameLbl,
	}
end

local UtilsStatusLbl = Instance.new("TextLabel")
UtilsStatusLbl.Size = UDim2.new(1, -24, 0, 22)
UtilsStatusLbl.Position = UDim2.new(0, 12, 1, -30)
UtilsStatusLbl.BackgroundTransparency = 1
UtilsStatusLbl.Font = FONT_MAIN
UtilsStatusLbl.Text = T.selectMapHint
UtilsStatusLbl.TextSize = 13
UtilsStatusLbl.TextColor3 = Palette.White
UtilsStatusLbl.TextTransparency = 0.2
UtilsStatusLbl.TextXAlignment = Enum.TextXAlignment.Left
UtilsStatusLbl.TextTruncate = Enum.TextTruncate.AtEnd
UtilsStatusLbl.Parent = UtilsPage

local function refreshMapCardsVisual()
	for i = 1, 3 do
		local data = mapSlotsData[i]
		local ui = mapCardUI[i]
		local isSel = (selectedMapSlot == i)
		ui.name.Text = data.name or T.mapEmpty
		if data.image and data.image ~= "" then
			ui.thumb.Image = data.image
			ui.fallback.Visible = false
		else
			ui.thumb.Image = ""
			ui.fallback.Visible = true
		end
		ui.check.Visible = isSel
		ui.stroke.Thickness = isSel and 1.8 or 1
		ui.stroke.Transparency = isSel and 0 or 0.65
		ui.button.BackgroundColor3 = isSel and Palette.SurfaceAlt or Palette.Surface
	end

	if selectedMapSlot and mapSlotsData[selectedMapSlot] then
		StopVoteBtn.Visible = true
		UtilsStatusLbl.Text = string.format(T.votingMapFmt, mapSlotsData[selectedMapSlot].name)
	else
		StopVoteBtn.Visible = false
		UtilsStatusLbl.Text = T.selectMapHint
	end
end

for i = 1, 3 do
	mapCardUI[i].button.Activated:Connect(function()
		if selectedMapSlot == i then
			selectedMapSlot = nil
		else
			selectedMapSlot = i
		end
		refreshMapCardsVisual()
	end)
end

StopVoteBtn.Activated:Connect(function()
	selectedMapSlot = nil
	refreshMapCardsVisual()
end)

local MiscPage = Instance.new("Frame")
MiscPage.Size = UDim2.new(1, 0, 1, 0)
MiscPage.BackgroundTransparency = 1
MiscPage.Visible = false
MiscPage.Parent = ContentArea

local SliderCard = Instance.new("Frame")
SliderCard.Size = UDim2.new(1, -24, 0, 82)
SliderCard.Position = UDim2.new(0, 12, 0, 10)
SliderCard.BackgroundColor3 = Palette.Surface
SliderCard.BorderSizePixel = 0
SliderCard.Parent = MiscPage
Instance.new("UICorner", SliderCard).CornerRadius = UDim.new(0, 10)

local SliderCardStroke = Instance.new("UIStroke")
SliderCardStroke.Color = Palette.White
SliderCardStroke.Thickness = 1
SliderCardStroke.Transparency = 0.65
SliderCardStroke.Parent = SliderCard

local SpeedIcon = Instance.new("ImageLabel")
SpeedIcon.Size = UDim2.new(0, 16, 0, 16)
SpeedIcon.Position = UDim2.new(0, 12, 0, 10)
SpeedIcon.Parent = SliderCard
setLucideIcon(SpeedIcon, "gauge", 48)

local SpeedTitle = Instance.new("TextLabel")
SpeedTitle.Size = UDim2.new(1, -100, 0, 20)
SpeedTitle.Position = UDim2.new(0, 34, 0, 8)
SpeedTitle.BackgroundTransparency = 1
SpeedTitle.Font = FONT_MAIN
SpeedTitle.Text = T.speedTitle
SpeedTitle.TextSize = 14
SpeedTitle.TextColor3 = Palette.White
SpeedTitle.TextXAlignment = Enum.TextXAlignment.Left
SpeedTitle.Parent = SliderCard

local SpeedValueLabel = Instance.new("TextLabel")
SpeedValueLabel.Size = UDim2.new(0, 50, 0, 20)
SpeedValueLabel.Position = UDim2.new(1, -62, 0, 8)
SpeedValueLabel.BackgroundTransparency = 1
SpeedValueLabel.Font = FONT_MAIN
SpeedValueLabel.Text = tostring(tweenSpeed)
SpeedValueLabel.TextSize = 14
SpeedValueLabel.TextColor3 = Palette.White
SpeedValueLabel.TextXAlignment = Enum.TextXAlignment.Right
SpeedValueLabel.Parent = SliderCard

local SliderHitArea = Instance.new("TextButton")
SliderHitArea.Size = UDim2.new(1, -24, 0, 24)
SliderHitArea.Position = UDim2.new(0, 12, 0, 31)
SliderHitArea.BackgroundTransparency = 1
SliderHitArea.Text = ""
SliderHitArea.AutoButtonColor = false
SliderHitArea.Parent = SliderCard

local SliderTrack = Instance.new("Frame")
SliderTrack.Size = UDim2.new(1, 0, 0, 6)
SliderTrack.Position = UDim2.new(0, 0, 0.5, -3)
SliderTrack.BackgroundColor3 = Palette.Track
SliderTrack.BorderSizePixel = 0
SliderTrack.Parent = SliderHitArea
Instance.new("UICorner", SliderTrack).CornerRadius = UDim.new(1, 0)

local initRatio = (tweenSpeed - 10) / (30 - 10)
local SliderFill = Instance.new("Frame")
SliderFill.Size = UDim2.new(initRatio, 0, 1, 0)
SliderFill.BackgroundColor3 = Palette.White
SliderFill.BorderSizePixel = 0
SliderFill.Parent = SliderTrack
Instance.new("UICorner", SliderFill).CornerRadius = UDim.new(1, 0)

local SliderKnob = Instance.new("Frame")
SliderKnob.AnchorPoint = Vector2.new(0.5, 0.5)
SliderKnob.Size = UDim2.new(0, 15, 0, 15)
SliderKnob.Position = UDim2.new(initRatio, 0, 0.5, 0)
SliderKnob.BackgroundColor3 = Palette.White
SliderKnob.BorderSizePixel = 0
SliderKnob.Parent = SliderTrack
Instance.new("UICorner", SliderKnob).CornerRadius = UDim.new(1, 0)

local SliderKnobStroke = Instance.new("UIStroke")
SliderKnobStroke.Color = Palette.Bg
SliderKnobStroke.Thickness = 2
SliderKnobStroke.Parent = SliderKnob

local TipLabel = Instance.new("TextLabel")
TipLabel.Size = UDim2.new(1, -24, 0, 20)
TipLabel.Position = UDim2.new(0, 12, 1, -23)
TipLabel.BackgroundTransparency = 1
TipLabel.Font = FONT_MAIN
TipLabel.Text = T.speedTip
TipLabel.TextSize = 12
TipLabel.TextColor3 = Palette.White
TipLabel.TextTransparency = 0.25
TipLabel.TextXAlignment = Enum.TextXAlignment.Left
TipLabel.TextTruncate = Enum.TextTruncate.AtEnd
TipLabel.Parent = SliderCard

do
	local sliding = false
	local function applySliderFromX(inputX)
		local absPos = SliderTrack.AbsolutePosition.X
		local absSize = SliderTrack.AbsoluteSize.X
		if absSize <= 0 then return end
		local alpha = math.clamp((inputX - absPos) / absSize, 0, 1)
		local val = math.floor(10 + alpha * (30 - 10) + 0.5)
		tweenSpeed = val
		fleeSpeed = val
		SpeedValueLabel.Text = tostring(val)
		local snappedAlpha = (val - 10) / (30 - 10)
		SliderFill.Size = UDim2.new(snappedAlpha, 0, 1, 0)
		SliderKnob.Position = UDim2.new(snappedAlpha, 0, 0.5, 0)
	end

	SliderHitArea.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			sliding = true
			applySliderFromX(input.Position.X)
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					sliding = false
				end
			end)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			applySliderFromX(input.Position.X)
		end
	end)
end

local JoinSmallBtn = Instance.new("TextButton")
JoinSmallBtn.Size = UDim2.new(1, -24, 0, 40)
JoinSmallBtn.Position = UDim2.new(0, 12, 0, 100)
JoinSmallBtn.BackgroundColor3 = Palette.Surface
JoinSmallBtn.Text = ""
JoinSmallBtn.AutoButtonColor = false
JoinSmallBtn.Parent = MiscPage
Instance.new("UICorner", JoinSmallBtn).CornerRadius = UDim.new(0, 10)

local JoinSmallStroke = Instance.new("UIStroke")
JoinSmallStroke.Color = Palette.White
JoinSmallStroke.Thickness = 1
JoinSmallStroke.Transparency = 0.55
JoinSmallStroke.Parent = JoinSmallBtn

local JoinSmallIcon = Instance.new("ImageLabel")
JoinSmallIcon.Size = UDim2.new(0, 16, 0, 16)
JoinSmallIcon.Position = UDim2.new(0, 14, 0.5, -8)
JoinSmallIcon.Parent = JoinSmallBtn
setLucideIcon(JoinSmallIcon, "server", 48)

local JoinSmallLabel = Instance.new("TextLabel")
JoinSmallLabel.Size = UDim2.new(1, -46, 1, 0)
JoinSmallLabel.Position = UDim2.new(0, 38, 0, 0)
JoinSmallLabel.BackgroundTransparency = 1
JoinSmallLabel.Font = FONT_MAIN
JoinSmallLabel.Text = T.joinSmall
JoinSmallLabel.TextSize = 14
JoinSmallLabel.TextColor3 = Palette.White
JoinSmallLabel.TextXAlignment = Enum.TextXAlignment.Left
JoinSmallLabel.Parent = JoinSmallBtn

local joiningSmall = false
JoinSmallBtn.Activated:Connect(function()
	if joiningSmall then return end
	joiningSmall = true
	JoinSmallLabel.Text = T.searchingServer
	task.spawn(function()
		local chosenServer = nil
		local chosenPlayers = math.huge
		local ok, raw = pcall(function()
			local url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100", game.PlaceId)
			return game:HttpGet(url)
		end)
		if ok and type(raw) == "string" then
			local okJson, decoded = pcall(function()
				return HttpService:JSONDecode(raw)
			end)
			if okJson and decoded and type(decoded.data) == "table" then
				for _, srv in ipairs(decoded.data) do
					if type(srv) == "table" and srv.id and srv.id ~= game.JobId then
						local playing = tonumber(srv.playing) or 999
						local maxP = tonumber(srv.maxPlayers) or 0
						if playing > 0 and playing < maxP and playing < chosenPlayers then
							chosenPlayers = playing
							chosenServer = srv.id
						end
					end
				end
			end
		end

		if chosenServer then
			JoinSmallLabel.Text = string.format(T.joiningServerFmt, chosenPlayers)
			pcall(function()
				TeleportService:TeleportToPlaceInstance(game.PlaceId, chosenServer, LocalPlayer)
			end)
		else
			JoinSmallLabel.Text = T.noServerFound
			task.wait(2)
			JoinSmallLabel.Text = T.joinSmall
		end
		joiningSmall = false
	end)
end)

local UnloadBtn = Instance.new("TextButton")
UnloadBtn.Size = UDim2.new(1, -24, 0, 40)
UnloadBtn.Position = UDim2.new(0, 12, 0, 148)
UnloadBtn.BackgroundColor3 = Palette.Surface
UnloadBtn.Text = ""
UnloadBtn.AutoButtonColor = false
UnloadBtn.Parent = MiscPage
Instance.new("UICorner", UnloadBtn).CornerRadius = UDim.new(0, 10)

local UnloadStroke = Instance.new("UIStroke")
UnloadStroke.Color = Palette.White
UnloadStroke.Thickness = 1
UnloadStroke.Transparency = 0.55
UnloadStroke.Parent = UnloadBtn

local UnloadIcon = Instance.new("ImageLabel")
UnloadIcon.Size = UDim2.new(0, 16, 0, 16)
UnloadIcon.Position = UDim2.new(0, 14, 0.5, -8)
UnloadIcon.Parent = UnloadBtn
setLucideIcon(UnloadIcon, "trash-2", 48)

local UnloadLabel = Instance.new("TextLabel")
UnloadLabel.Size = UDim2.new(1, -46, 1, 0)
UnloadLabel.Position = UDim2.new(0, 38, 0, 0)
UnloadLabel.BackgroundTransparency = 1
UnloadLabel.Font = FONT_MAIN
UnloadLabel.Text = T.unloadText
UnloadLabel.TextSize = 14
UnloadLabel.TextColor3 = Palette.White
UnloadLabel.TextXAlignment = Enum.TextXAlignment.Left
UnloadLabel.Parent = UnloadBtn

UnloadBtn.Activated:Connect(function()
	if cleanup then cleanup() end
end)

local function selectTab(tabIndex)
	FarmPage.Visible = (tabIndex == 1)
	UtilsPage.Visible = (tabIndex == 2)
	MiscPage.Visible = (tabIndex == 3)

	local targetX = (tabIndex - 1) / 3 + 0.026
	tw(TabIndicator, 0.22, {Position = UDim2.new(targetX, 0, 1, -2)})

	FarmTabLbl.TextTransparency = (tabIndex == 1) and 0 or 0.45
	FarmTabIcon.ImageTransparency = (tabIndex == 1) and 0 or 0.45
	UtilsTabLbl.TextTransparency = (tabIndex == 2) and 0 or 0.45
	UtilsTabIcon.ImageTransparency = (tabIndex == 2) and 0 or 0.45
	MiscTabLbl.TextTransparency = (tabIndex == 3) and 0 or 0.45
	MiscTabIcon.ImageTransparency = (tabIndex == 3) and 0 or 0.45
end
selectTab(1)

FarmTabBtn.Activated:Connect(function() selectTab(1) end)
UtilsTabBtn.Activated:Connect(function() selectTab(2) end)
MiscTabBtn.Activated:Connect(function() selectTab(3) end)

local borderAngle = 0
local uiAnimConn = RunService.RenderStepped:Connect(function(dt)
	borderAngle = (borderAngle + dt * 45) % 360
	BorderGrad.Rotation = borderAngle
end)

local function makeDraggable(dragHandle, targetFrame)
	local dragging, dragInput, dragStart, startPos
	dragHandle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = targetFrame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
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

MinBtn.Activated:Connect(function()
	MiniPill.Position = MainFrame.Position
	tw(MainScale, 0.16, {Scale = 0.85})
	task.delay(0.14, function()
		MainFrame.Visible = false
		MiniPill.Visible = true
	end)
end)

MiniPill.Activated:Connect(function()
	MainFrame.Position = MiniPill.Position
	MiniPill.Visible = false
	MainFrame.Visible = true
	MainScale.Scale = 0.85
	tw(MainScale, 0.24, {Scale = 1}, Enum.EasingStyle.Back)
end)

CloseBtn.Activated:Connect(function()
	if cleanup then cleanup() end
end)

local lastStatus, lastCount, lastPct
local function updateUI(statusText, dotColor, isDanger)
	if statusText and statusText ~= lastStatus then
		lastStatus = statusText
		StatusTextLabel.Text = T.statusPrefix .. tostring(statusText)
	end

	local countText = string.format(T.bagFmt, collectedCount, collectionLimit)
	if countText ~= lastCount then
		lastCount = countText
		BagCountLabel.Text = countText
	end

	PillLabel.Text = string.format("%s • %d/%d", farmingEnabled and "ON" or "OFF", collectedCount, collectionLimit)

	local ratio = math.clamp(collectionLimit > 0 and (collectedCount / collectionLimit) or 0, 0, 1)
	local pct = math.floor(ratio * 100)
	if pct ~= lastPct then
		lastPct = pct
		tw(ProgressFill, 0.22, {Size = UDim2.new(ratio, 0, 1, 0)})
	end

	StatusCardStroke.Transparency = isDanger and 0.1 or 0.65
end

local function scanLobbyMapPads()
	local lobby = workspace:FindFirstChild("Lobby")
	if not lobby then return end

	local candidates = {}
	local mapVoting = lobby:FindFirstChild("MapVoting") or lobby:FindFirstChild("Voting")
	local searchRoot = mapVoting or lobby

	for _, child in ipairs(searchRoot:GetChildren()) do
		if child:IsA("Model") or child:IsA("Folder") or child:IsA("BasePart") then
			local n = child.Name:lower()
			if n:find("map") or n:find("vote") or child:FindFirstChildWhichIsA("SurfaceGui", true) then
				local padPart = nil
				local mapName = nil
				local mapImg = ""

				if child:IsA("BasePart") then
					padPart = child
				else
					for _, d in ipairs(child:GetDescendants()) do
						if d:IsA("BasePart") then
							if d:FindFirstChildOfClass("TouchTransmitter") or d.Name:lower():find("pad") or d.Name:lower():find("vote") or d.Name:lower():find("button") then
								padPart = d
							elseif not padPart then
								padPart = d
							end
						elseif d:IsA("TextLabel") and d.Text ~= "" and not tonumber(d.Text) then
							local txt = d.Text:gsub("^%s+", ""):gsub("%s+$", "")
							if #txt >= 2 and not txt:lower():find("vote") and not txt:lower():find("voto") then
								mapName = txt
							end
						elseif d:IsA("ImageLabel") and d.Image ~= "" and mapImg == "" then
							mapImg = d.Image
						end
					end
				end

				if padPart then
					table.insert(candidates, {
						pad = padPart,
						name = mapName or child.Name,
						image = mapImg,
						x = padPart.Position.X,
					})
				end
			end
		end
	end

	if #candidates >= 3 then
		table.sort(candidates, function(a, b)
			return a.x < b.x
		end)
		for i = 1, 3 do
			mapSlotsData[i].pad = candidates[i].pad
			mapSlotsData[i].name = candidates[i].name
			mapSlotsData[i].image = candidates[i].image
		end
		refreshMapCardsVisual()
	end
end

task.spawn(function()
	while alive do
		pcall(scanLobbyMapPads)
		task.wait(1.5)
	end
end)

task.spawn(function()
	while alive do
		if selectedMapSlot and not matchActive then
			local slot = mapSlotsData[selectedMapSlot]
			local pad = slot and slot.pad
			local char = LocalPlayer.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")

			if pad and pad.Parent and hrp and hum and hum.Health > 0 then
				hrp.CFrame = pad.CFrame + Vector3.new(0, 3, 0)
				if firetouchinterest then
					pcall(function()
						firetouchinterest(hrp, pad, 0)
						firetouchinterest(hrp, pad, 1)
					end)
				end
				task.wait(0.22)
				if selectedMapSlot and not matchActive and hum and hum.Health > 0 then
					hum.Health = 0
				end
			end
		end
		task.wait(0.35)
	end
end)

local function disableNoclipAndRestore()
	local wasActive = noclipActive or holdPosition ~= nil
	noclipActive = false
	holdPosition = nil
	if not wasActive then return end
	local char = LocalPlayer.Character
	if not char then return end

	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp then
		hrp.Anchored = false
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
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

ToggleBtn.Activated:Connect(function()
	farmingEnabled = not farmingEnabled
	if farmingEnabled then
		tw(SwitchPill, 0.2, {BackgroundColor3 = Palette.White})
		tw(SwitchKnob, 0.2, {Position = UDim2.new(1, -19, 0.5, -8), BackgroundColor3 = Palette.Bg})
		ToggleStroke.Transparency = 0.15
		updateUI(matchActive and T.onState or T.waitMatch)
	else
		disableNoclipAndRestore()
		tw(SwitchPill, 0.2, {BackgroundColor3 = Palette.Track})
		tw(SwitchKnob, 0.2, {Position = UDim2.new(0, 3, 0.5, -8), BackgroundColor3 = Palette.White})
		ToggleStroke.Transparency = 0.45
		updateUI(T.offState)
	end
end)

updateUI(T.offState)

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
				* CFrame.Angles(math.rad(-90), 0, 0)
				* CFrame.Angles(0, spinAngle, 0)
		end
	end
end)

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

local boundsMap, boundsCF, boundsSize, boundsTime = nil, nil, nil, 0
local function getMapBounds(activeMap)
	if boundsMap ~= activeMap or tick() - boundsTime > 5 then
		boundsMap = activeMap
		boundsCF, boundsSize = activeMap:GetBoundingBox()
		boundsTime = tick()
	end
	return boundsCF, boundsSize
end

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

local function debugCoins()
	if not DEBUG or tick() - lastDebugPrint < 3 then return end
	lastDebugPrint = tick()

	local _, container = getActiveMapAndContainer()
	if not container then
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

	updateUI(reasonText, nil, false)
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

			updateUI(farmingEnabled and T.matchStarted or T.matchReadyOff, nil, false)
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
						finishAndParkAboveMap(char, hrp, hum, T.bagFull)
					end
				else
					updateUI(farmingEnabled and T.collecting or T.offState, nil, false)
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
					finishAndParkAboveMap(char, hrp, hum, T.roundEnded)
				else
					disableNoclipAndRestore()
				end
			end))
		end
	end
end)

task.spawn(function()
	while alive do
		local activeMap, container = getActiveMapAndContainer()

		if activeMap and container then
			if not matchActive and not roundFinished then
				matchActive = true
				collectedCount = 0
				table.clear(coinIgnoreUntil)
			end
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
					updateUI(T.waitMatch, nil, false)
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
					updateUI(T.waitMatch, nil, false)
					task.wait(0.35)
				elseif not isInsideMap(hrp, activeMap) then
					disableNoclipAndRestore()
					noCoinSince = nil
					idleParked = false
					updateUI(T.outsideLobby, nil, false)
					task.wait(0.3)
				elseif roundFinished or collectedCount >= collectionLimit then
					disableNoclipAndRestore()
					updateUI(T.parkedTop, nil, false)
					task.wait(0.35)
				else
					collectNearbyCoins(char, hrp)

					local mHrp = getMurdererHRP()
					local distMurderer = mHrp and (hrp.Position - mHrp.Position).Magnitude or 999

					if distMurderer <= dangerRadius then
						updateUI(string.format(T.fleeFmt, math.floor(distMurderer)), nil, true)
						fleeAndCollect(char, hrp, hum, mHrp)
					else
						local coin, totalInMap = getSmartCoin(hrp, mHrp)
						if coin then
							noCoinSince = nil
							idleParked = false
							skipTarget = false
							updateUI(string.format(T.collectLeftFmt, totalInMap), nil, false)
							moveDirectNoclip(char, hrp, hum, coin.Position + Vector3.new(0, 0.4, 0), tweenSpeed, true, coin)
						else
							noCoinSince = noCoinSince or tick()
							debugCoins()
							if tick() - noCoinSince >= 3 then
								if not idleParked then
									idleParked = true
									finishAndParkAboveMap(char, hrp, hum, T.noCoinsParked)
								end
							else
								updateUI(T.searchingCoins, nil, false)
							end
							task.wait(0.3)
						end
					end
				end
			else
				disableNoclipAndRestore()
				updateUI(T.deadRespawn, nil, false)
				task.wait(0.45)
			end
		else
			task.wait(0.25)
		end
		task.wait(0.02)
	end
end)

cleanup = function()
	alive = false
	farmingEnabled = false
	selectedMapSlot = nil
	disableNoclipAndRestore()
	pcall(function() uiAnimConn:Disconnect() end)
	pcall(function() noclipConn:Disconnect() end)
	pcall(function() antiFallConn:Disconnect() end)
	for _, c in ipairs(activeConnections) do
		pcall(function() c:Disconnect() end)
	end
	if ScreenGui then
		pcall(function() ScreenGui:Destroy() end)
	end
	if introGui then
		pcall(function() introGui:Destroy() end)
		introGui = nil
	end
	if env.SnowFarmCleanup == cleanup then
		env.SnowFarmCleanup = nil
	end
end
env.SnowFarmCleanup = cleanup
