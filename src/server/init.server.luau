--!strict
-- Servidor Principal: Brainrot Fishing Tycoon
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")

local sharedFolder = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(sharedFolder:WaitForChild("Remotes"))
local FishDatabase = require(sharedFolder:WaitForChild("FishDatabase"))
local RodDatabase = require(sharedFolder:WaitForChild("RodDatabase"))
local BaitDatabase = require(sharedFolder:WaitForChild("BaitDatabase"))

local PlayerHelpers = require(script:WaitForChild("PlayerHelpers"))
local AquariumManager = require(script:WaitForChild("AquariumManager"))
local ShopManager = require(script:WaitForChild("ShopManager"))
local DailyRewards = require(script:WaitForChild("DailyRewards"))
local OceanManager = require(script:WaitForChild("OceanManager"))
local PetManager = require(script:WaitForChild("PetManager"))
local RebirthAndBoardManager = require(script:WaitForChild("RebirthAndBoardManager"))

-- 1. Inicializa todos os RemoteEvents em ReplicatedStorage.Shared.Remotes
local fishCaughtEvent = Remotes.GetEvent("FishCaughtEvent")
local startFishingEvent = Remotes.GetEvent("StartFishingEvent")
local mythicalAlertEvent = Remotes.GetEvent("MythicalAlertEvent")
local syncIndexEvent = Remotes.GetEvent("SyncIndexEvent")
local _notifyEvent = Remotes.GetEvent("NotifyEvent")

-- 2. Constrói toda a estrutura do jogo no Workspace sem apagar o mapa original
local function buildWorld()
	local oldFolder = Workspace:FindFirstChild("FishingExpansion")
	if oldFolder then
		oldFolder:Destroy()
	end

	local expansionFolder = Instance.new("Folder")
	expansionFolder.Name = "FishingExpansion"
	expansionFolder.Parent = Workspace

	AquariumManager.Build(expansionFolder)
	ShopManager.BuildRodShop(expansionFolder)
	DailyRewards.BuildWheel(expansionFolder)
	OceanManager.BuildOceanExpansion(expansionFolder)
	PetManager.BuildPetShop(expansionFolder)
	RebirthAndBoardManager.Build(expansionFolder)
end

buildWorld()

-- 3. DataStore Seguro
local playerDataStore: GlobalDataStore? = nil
local dsOk, dsResult = pcall(function()
	return DataStoreService:GetDataStore("FishingMemesSave_v2")
end)
if dsOk then
	playerDataStore = dsResult
end

local function isNearWater(hrp: BasePart): boolean
	local pos = hrp.Position
	if pos.Z >= 45 then
		return true
	end
	local expansion = Workspace:FindFirstChild("FishingExpansion")
	if expansion then
		for _, name in ipairs({ "LakeWater", "SecretLakeWater" }) do
			local lake = expansion:FindFirstChild(name)
			if lake and lake:IsA("BasePart") then
				if (pos - lake.Position).Magnitude <= (math.max(lake.Size.X, lake.Size.Z) * 0.65) then
					return true
				end
			end
		end
	end
	return false
end

local function isOnSecretIsland(hrp: BasePart): boolean
	return hrp.Position.Z >= 200
end

local function getEquippedRodData(player: Player): RodDatabase.RodData?
	local character = player.Character
	if not character then
		return nil
	end
	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("Tool") then
			local rodId = child:GetAttribute("RodId")
			if typeof(rodId) == "string" and RodDatabase.List[rodId] then
				return RodDatabase.List[rodId]
			end
			if child.Name:find("Vara") then
				return RodDatabase.GetByToolName(child.Name)
			end
		end
	end
	return nil
end

local function getDiscoveredList(player: Player): { string }
	local list = {}
	local folder = player:FindFirstChild("DiscoveredFish")
	if folder then
		for _, child in ipairs(folder:GetChildren()) do
			table.insert(list, child.Name)
		end
	end
	return list
end

local function onPlayerAdded(player: Player)
	local leaderstats = player:FindFirstChild("leaderstats") or player:WaitForChild("leaderstats", 1)
	if not leaderstats then
		leaderstats = Instance.new("Folder")
		leaderstats.Name = "leaderstats"
		leaderstats.Parent = player
	end

	local money = leaderstats:FindFirstChild("Dinheiro") :: IntValue?
	if not money then
		money = Instance.new("IntValue")
		money.Name = "Dinheiro"
		money.Value = 150
		money.Parent = leaderstats
	end

	local totalCaught = leaderstats:FindFirstChild("Peixes") :: IntValue?
	if not totalCaught then
		totalCaught = Instance.new("IntValue")
		totalCaught.Name = "Peixes"
		totalCaught.Value = 0
		totalCaught.Parent = leaderstats
	end

	local rebirths = leaderstats:FindFirstChild("Rebirths") :: IntValue?
	if not rebirths then
		rebirths = Instance.new("IntValue")
		rebirths.Name = "Rebirths"
		rebirths.Value = 0
		rebirths.Parent = leaderstats
	end

	local inv = Instance.new("Folder")
	inv.Name = "FishInventory"
	inv.Parent = player

	local ownedRods = Instance.new("Folder")
	ownedRods.Name = "OwnedRods"
	ownedRods.Parent = player

	local discovered = Instance.new("Folder")
	discovered.Name = "DiscoveredFish"
	discovered.Parent = player

	if playerDataStore then
		local ok, data = pcall(function()
			return playerDataStore:GetAsync("Player_" .. player.UserId)
		end)
		if ok and typeof(data) == "table" then
			if typeof(data.Money) == "number" and money then
				money.Value = math.max(data.Money, 150)
			end
			if typeof(data.TotalCaught) == "number" and totalCaught then
				totalCaught.Value = data.TotalCaught
			end
			if typeof(data.Rebirths) == "number" and rebirths then
				rebirths.Value = data.Rebirths
			end
			if typeof(data.Rods) == "table" then
				for _, rodId in ipairs(data.Rods) do
					if typeof(rodId) == "string" and RodDatabase.List[rodId] then
						local marker = Instance.new("BoolValue")
						marker.Name = rodId
						marker.Value = true
						marker.Parent = ownedRods
					end
				end
			end
			if typeof(data.Discovered) == "table" then
				for _, fishId in ipairs(data.Discovered) do
					if typeof(fishId) == "string" and FishDatabase.ById[fishId] then
						local marker = Instance.new("BoolValue")
						marker.Name = fishId
						marker.Value = true
						marker.Parent = discovered
					end
				end
			end
			if typeof(data.EquippedPet) == "string" and PetManager.Pets[data.EquippedPet] then
				player:SetAttribute("EquippedPet", data.EquippedPet)
				player:SetAttribute("PetLuckMultiplier", PetManager.Pets[data.EquippedPet].LuckMultiplier)
			end
			if typeof(data.ActiveBait) == "string" and BaitDatabase.ById[data.ActiveBait] and typeof(data.BaitCharges) == "number" and data.BaitCharges > 0 then
				player:SetAttribute("ActiveBait", data.ActiveBait)
				player:SetAttribute("BaitCharges", data.BaitCharges)
			end
		end
	end

	local function grantUnlockedGear()
		task.wait(0.3)
		PlayerHelpers.GiveRod(player, "Bambu")
		for _, marker in ipairs(ownedRods:GetChildren()) do
			PlayerHelpers.GiveRod(player, marker.Name)
		end
		local petKey = player:GetAttribute("EquippedPet")
		if typeof(petKey) == "string" then
			PetManager.EquipPet(player, petKey)
		end
	end

	player.CharacterAdded:Connect(grantUnlockedGear)
	if player.Character then
		task.spawn(grantUnlockedGear)
	else
		PlayerHelpers.GiveRod(player, "Bambu")
	end

	task.delay(1, function()
		if player.Parent then
			syncIndexEvent:FireClient(player, getDiscoveredList(player))
		end
	end)
end

local function savePlayerData(player: Player)
	if not playerDataStore then
		return
	end
	local money = PlayerHelpers.GetMoneyValue(player)
	local leaderstats = player:FindFirstChild("leaderstats")
	local totalCaught = leaderstats and leaderstats:FindFirstChild("Peixes") :: IntValue?
	local rebirths = leaderstats and leaderstats:FindFirstChild("Rebirths") :: IntValue?

	local rods = {}
	local ownedRods = player:FindFirstChild("OwnedRods")
	if ownedRods then
		for _, marker in ipairs(ownedRods:GetChildren()) do
			table.insert(rods, marker.Name)
		end
	end

	local payload = {
		Money = if money then money.Value else 150,
		TotalCaught = if totalCaught then totalCaught.Value else 0,
		Rebirths = if rebirths then rebirths.Value else 0,
		Rods = rods,
		Discovered = getDiscoveredList(player),
		EquippedPet = player:GetAttribute("EquippedPet"),
		ActiveBait = player:GetAttribute("ActiveBait"),
		BaitCharges = player:GetAttribute("BaitCharges"),
	}

	pcall(function()
		playerDataStore:SetAsync("Player_" .. player.UserId, payload)
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(savePlayerData)

for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		savePlayerData(player)
	end
end)

-- 4. Renda Passiva Dinâmica dos Aquários (com multiplicador de Rebirth)
task.spawn(function()
	while true do
		task.wait(1)
		local baseIncomePerSec = AquariumManager.GetTotalPassiveIncome()
		for _, player in ipairs(Players:GetPlayers()) do
			local money = PlayerHelpers.GetMoneyValue(player)
			if money then
				local mult = PlayerHelpers.GetRebirthMultiplier(player)
				money.Value += math.floor(baseIncomePerSec * mult)
			end
		end
	end
end)

-- 5. Lógica de Pesca com Validação, Bônus de Sorte (Vara + Pet + Isca + Ilha) e Alerta Global
local fishingCooldown: { [number]: number } = {}

startFishingEvent.OnServerEvent:Connect(function(player)
	local now = os.clock()
	if now - (fishingCooldown[player.UserId] or 0) < 1.2 then
		return
	end
	fishingCooldown[player.UserId] = now

	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return
	end

	local rod = getEquippedRodData(player)
	if not rod then
		PlayerHelpers.Notify(player, "🎣 Equipe uma Vara de Pescar primeiro!", Color3.fromRGB(255, 190, 60))
		return
	end

	if not isNearWater(hrp) then
		PlayerHelpers.Notify(player, "🌊 Chegue perto do Lago ou da Ilha Secreta para pescar!", Color3.fromRGB(80, 200, 255))
		return
	end

	local inv = player:FindFirstChild("FishInventory")
	local leaderstats = player:FindFirstChild("leaderstats")
	if not inv or not leaderstats then
		return
	end

	-- Calcula multiplicador total de sorte (Vara x Pet x Ilha Secreta x Isca)
	local petLuckAttr = player:GetAttribute("PetLuckMultiplier")
	local petLuck = if typeof(petLuckAttr) == "number" then petLuckAttr else 1.0
	local islandLuck = if isOnSecretIsland(hrp) then 3.0 else 1.0

	local activeBaitId = player:GetAttribute("ActiveBait")
	local baitCharges = player:GetAttribute("BaitCharges")
	local activeBait: BaitDatabase.BaitData? = nil
	if typeof(activeBaitId) == "string" and typeof(baitCharges) == "number" and baitCharges > 0 then
		activeBait = BaitDatabase.ById[activeBaitId]
	end

	local baitLuck = if activeBait then activeBait.LuckBonus else 1.0
	local totalLuck = rod.LuckMultiplier * petLuck * islandLuck * baitLuck

	-- Consome 1 carga da isca ativa
	if activeBait and typeof(baitCharges) == "number" then
		local remaining = baitCharges - 1
		if remaining <= 0 then
			player:SetAttribute("ActiveBait", nil)
			player:SetAttribute("BaitCharges", 0)
			PlayerHelpers.Notify(player, "🪱 Sua " .. activeBait.Name .. " acabou!", Color3.fromRGB(255, 180, 90))
		else
			player:SetAttribute("BaitCharges", remaining)
		end
	end

	-- Sorteio ponderado aplicando sorte nos peixes mais raros e preferência da isca
	local weightedList = {}
	local totalWeight = 0
	for _, fish in ipairs(FishDatabase.Ordered) do
		local w = fish.Chance
		if fish.Price >= 300 then
			w = math.floor(w * totalLuck)
		end
		if activeBait and activeBait.PreferredFishId == fish.Id then
			w = math.floor(w * 3)
		end
		table.insert(weightedList, { Fish = fish, Weight = w })
		totalWeight += w
	end

	local roll = math.random(1, math.max(1, totalWeight))
	local current = 0
	local selectedFish = FishDatabase.Ordered[1]
	for _, entry in ipairs(weightedList) do
		current += entry.Weight
		if roll <= current then
			selectedFish = entry.Fish
			break
		end
	end

	local weightKg = math.random(selectedFish.WeightRange.min, selectedFish.WeightRange.max)

	local fishItem = Instance.new("IntValue")
	fishItem.Name = selectedFish.Name
	fishItem.Value = selectedFish.Price

	local colorVal = Instance.new("Color3Value")
	colorVal.Name = "Color"
	colorVal.Value = selectedFish.Color
	colorVal.Parent = fishItem

	local incVal = Instance.new("IntValue")
	incVal.Name = "Income"
	incVal.Value = selectedFish.Income
	incVal.Parent = fishItem

	local weightVal = Instance.new("NumberValue")
	weightVal.Name = "Weight"
	weightVal.Value = weightKg
	weightVal.Parent = fishItem

	fishItem.Parent = inv

	local caughtVal = leaderstats:FindFirstChild("Peixes")
	if caughtVal and caughtVal:IsA("IntValue") then
		caughtVal.Value += 1
	end

	local discovered = player:FindFirstChild("DiscoveredFish")
	if discovered and not discovered:FindFirstChild(selectedFish.Id) then
		local marker = Instance.new("BoolValue")
		marker.Name = selectedFish.Id
		marker.Value = true
		marker.Parent = discovered
		syncIndexEvent:FireClient(player, getDiscoveredList(player))
	end

	if selectedFish.Rarity == "Lendário" or selectedFish.Rarity == "Lendário+" or selectedFish.Rarity == "MÍTICO" then
		mythicalAlertEvent:FireAllClients(player.Name, selectedFish.Name, selectedFish.Rarity)
	end

	fishCaughtEvent:FireClient(player, selectedFish.Name, selectedFish.Rarity, selectedFish.Price, weightKg, selectedFish.Income)
end)

print("🚀 Brainrot Fishing Tycoon (Fase 2: Lancha, Iscas, Rebirth, Modelos 3D) Iniciado!")
