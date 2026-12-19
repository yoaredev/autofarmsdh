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
	if env.SnowFarmCleanup == cleanup then
		env.SnowFarmCleanup = nil
	end
end
env.SnowFarmCleanup = cleanup
