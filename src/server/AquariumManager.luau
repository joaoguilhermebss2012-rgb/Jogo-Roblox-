--!strict
-- Gerenciador dos Aquários nas 4 Portas, Lago Principal e Área de Venda
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local PlayerHelpers = require(script.Parent:WaitForChild("PlayerHelpers"))

local AquariumManager = {}

local MAX_FISH_PER_TANK = 6

local function recalculateTankIncome(tankFishFolder: Folder): number
	local total = 0
	for _, fish in ipairs(tankFishFolder:GetChildren()) do
		local incVal = fish:FindFirstChild("Income")
		if incVal and incVal:IsA("IntValue") then
			total += incVal.Value
		else
			total += 5
		end
	end
	return total
end

local function spawnSwimmingFish(tank: Model, centerPos: Vector3, fishColor: Color3, weight: number)
	local scale = math.clamp(0.8 + (weight / 80), 0.8, 2.2)
	local swimmingFish = Instance.new("Part")
	swimmingFish.Name = "SwimmingFish"
	swimmingFish.Size = Vector3.new(1.2 * scale, 0.8 * scale, 2.4 * scale)
	swimmingFish.Color = fishColor
	swimmingFish.Material = Enum.Material.Neon
	swimmingFish.Anchored = true
	swimmingFish.CanCollide = false
	swimmingFish.Parent = tank

	task.spawn(function()
		local angle = math.random(0, 360)
		local speed = math.random(22, 36) / 10
		local radiusX = math.random(40, 65) / 10
		local radiusZ = math.random(30, 45) / 10
		while swimmingFish.Parent do
			angle += speed
			local rad = math.rad(angle)
			local yOffset = math.sin(angle * 0.05) * 2
			swimmingFish.CFrame = CFrame.new(centerPos + Vector3.new(math.cos(rad) * radiusX, yOffset, math.sin(rad) * radiusZ))
				* CFrame.Angles(0, -rad + math.pi / 2, 0)
			task.wait(0.03)
		end
	end)
end

function AquariumManager.Build(expansionFolder: Folder)
	-- 1. Os 4 Aquários alinhados às baias/portas do mapa
	local bays = {
		{ Pos = Vector3.new(-38, 5, -5), Name = "Aquário 1" },
		{ Pos = Vector3.new(-13, 5, -5), Name = "Aquário 2" },
		{ Pos = Vector3.new(13, 5, -5), Name = "Aquário 3" },
		{ Pos = Vector3.new(38, 5, -5), Name = "Aquário 4" },
	}

	for i, bay in ipairs(bays) do
		local tank = Instance.new("Model")
		tank.Name = "BayAquarium_" .. i
		tank.Parent = expansionFolder

		local water = Instance.new("Part")
		water.Name = "Water"
		water.Size = Vector3.new(18, 12, 14)
		water.Position = bay.Pos
		water.Anchored = true
		water.CanCollide = false
		water.Material = Enum.Material.Glass
		water.Transparency = 0.35
		water.Color = Color3.fromRGB(0, 150, 255)
		water.Parent = tank

		local glass = Instance.new("Part")
		glass.Name = "FrontGlass"
		glass.Size = Vector3.new(18.2, 12.2, 1)
		glass.Position = bay.Pos + Vector3.new(0, 0, 7)
		glass.Anchored = true
		glass.Material = Enum.Material.Glass
		glass.Transparency = 0.75
		glass.Color = Color3.fromRGB(200, 240, 255)
		glass.Parent = tank

		local rim = Instance.new("Part")
		rim.Name = "NeonRim"
		rim.Size = Vector3.new(19, 1, 15)
		rim.Position = bay.Pos + Vector3.new(0, 6.2, 0)
		rim.Anchored = true
		rim.Material = Enum.Material.Neon
		rim.Color = Color3.fromRGB(0, 255, 255)
		rim.Parent = tank

		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.fromOffset(260, 60)
		billboard.StudsOffset = Vector3.new(0, 8.5, 0)
		billboard.AlwaysOnTop = true
		billboard.Adornee = water
		billboard.Parent = tank

		local infoTxt = Instance.new("TextLabel")
		infoTxt.Name = "InfoLabel"
		infoTxt.Size = UDim2.fromScale(1, 1)
		infoTxt.BackgroundTransparency = 1
		infoTxt.Text = string.format("🫧 %s (0/%d) 🫧\n[Vazio - Deposite Peixes]", bay.Name, MAX_FISH_PER_TANK)
		infoTxt.TextColor3 = Color3.fromRGB(255, 255, 255)
		infoTxt.Font = Enum.Font.FredokaOne
		infoTxt.TextSize = 14
		infoTxt.TextStrokeTransparency = 0
		infoTxt.Parent = billboard

		local tankFishFolder = Instance.new("Folder")
		tankFishFolder.Name = "FishFolder"
		tankFishFolder.Parent = tank

		local depositPad = PlayerHelpers.CreatePadWithLabel(
			tank,
			"DepositPad",
			bay.Pos + Vector3.new(0, -4.5, 9.5),
			Vector3.new(8, 0.8, 8),
			Color3.fromRGB(0, 255, 150),
			"📥 DEPOSITAR PEIXE\n[Pise para Guardar]"
		)

		local debounceByPlayer: { [number]: number } = {}
		depositPad.Touched:Connect(function(hit)
			local player = Players:GetPlayerFromCharacter(hit.Parent)
			if not player then
				return
			end
			local now = os.clock()
			if now - (debounceByPlayer[player.UserId] or 0) < 1.2 then
				return
			end
			debounceByPlayer[player.UserId] = now

			local inv = player:FindFirstChild("FishInventory")
			if not inv or #inv:GetChildren() == 0 then
				PlayerHelpers.Notify(player, "🎒 Sua mochila está vazia! Pesque um peixe primeiro.", Color3.fromRGB(255, 190, 60))
				return
			end

			if #tankFishFolder:GetChildren() >= MAX_FISH_PER_TANK then
				PlayerHelpers.Notify(player, "🫧 Este aquário está cheio! Use outro ou venda os peixes.", Color3.fromRGB(255, 120, 80))
				return
			end

			-- Escolhe o peixe mais valioso da mochila para colocar no aquário
			local bestFish: IntValue? = nil
			local bestValue = -1
			for _, child in ipairs(inv:GetChildren()) do
				if child:IsA("IntValue") and child.Value > bestValue then
					bestValue = child.Value
					bestFish = child
				end
			end

			if not bestFish then
				return
			end

			local fishColorVal = bestFish:FindFirstChild("Color")
			local fishColor = if fishColorVal and fishColorVal:IsA("Color3Value") then fishColorVal.Value else Color3.fromRGB(255, 215, 0)
			local weightVal = bestFish:FindFirstChild("Weight")
			local weight = if weightVal and weightVal:IsA("NumberValue") then weightVal.Value else 5
			local incVal = bestFish:FindFirstChild("Income")
			local income = if incVal and incVal:IsA("IntValue") then incVal.Value else 5

			bestFish.Parent = tankFishFolder
			spawnSwimmingFish(tank, bay.Pos, fishColor, weight)

			local totalIncome = recalculateTankIncome(tankFishFolder)
			infoTxt.Text = string.format("🫧 %s (%d/%d) 🫧\n[+R$ %d/s Renda Passiva]", bay.Name, #tankFishFolder:GetChildren(), MAX_FISH_PER_TANK, totalIncome)
			PlayerHelpers.Notify(player, string.format("🫧 %s colocado no %s (+R$ %d/s)!", bestFish.Name, bay.Name, income), Color3.fromRGB(0, 255, 160))
		end)
	end

	-- 2. Lago de Pesca Principal
	local lake = Instance.new("Part")
	lake.Name = "LakeWater"
	lake.Size = Vector3.new(120, 6, 100)
	lake.Position = Vector3.new(0, -2, 105)
	lake.Anchored = true
	lake.CanCollide = false
	lake.Material = Enum.Material.Glass
	lake.Transparency = 0.25
	lake.Color = Color3.fromRGB(0, 170, 255)
	lake.Parent = expansionFolder

	local lakeLight = Instance.new("PointLight")
	lakeLight.Color = Color3.fromRGB(0, 220, 255)
	lakeLight.Range = 70
	lakeLight.Brightness = 2.5
	lakeLight.Parent = lake

	local lakeGui = Instance.new("BillboardGui")
	lakeGui.Size = UDim2.fromOffset(300, 60)
	lakeGui.StudsOffset = Vector3.new(0, 10, 0)
	lakeGui.AlwaysOnTop = true
	lakeGui.Adornee = lake
	lakeGui.Parent = lake

	local lakeTxt = Instance.new("TextLabel")
	lakeTxt.Size = UDim2.fromScale(1, 1)
	lakeTxt.BackgroundTransparency = 1
	lakeTxt.Text = "🎣 LAGO DOS MEMES VIRAIS 🌊"
	lakeTxt.TextColor3 = Color3.fromRGB(0, 255, 255)
	lakeTxt.Font = Enum.Font.FredokaOne
	lakeTxt.TextSize = 22
	lakeTxt.TextStrokeTransparency = 0
	lakeTxt.Parent = lakeGui

	-- 3. Sell Pad (Venda de Peixes)
	local sellPad = PlayerHelpers.CreatePadWithLabel(
		expansionFolder,
		"SellPad",
		Vector3.new(0, 1, -25),
		Vector3.new(14, 1.2, 14),
		Color3.fromRGB(255, 215, 0),
		"💰 VENDER PEIXES 💰\n[Pise para Vender Tudo]",
		Color3.fromRGB(255, 255, 0)
	)

	local sellDebounce: { [number]: number } = {}
	sellPad.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if not player then
			return
		end
		local now = os.clock()
		if now - (sellDebounce[player.UserId] or 0) < 1.2 then
			return
		end
		sellDebounce[player.UserId] = now

		local inv = player:FindFirstChild("FishInventory")
		local money = PlayerHelpers.GetMoneyValue(player)
		if not inv or not money then
			return
		end

		local count = #inv:GetChildren()
		if count == 0 then
			PlayerHelpers.Notify(player, "💰 Sem peixes na mochila para vender!", Color3.fromRGB(255, 200, 80))
			return
		end

		local total = 0
		for _, fish in ipairs(inv:GetChildren()) do
			if fish:IsA("IntValue") then
				total += fish.Value
			end
			fish:Destroy()
		end
		money.Value += total
		PlayerHelpers.Notify(player, string.format("💰 Vendeu %d peixe(s) por R$ %d!", count, total), Color3.fromRGB(255, 215, 0))
	end)
end

-- Calcula a renda passiva somando os peixes reais de todos os aquários
function AquariumManager.GetTotalPassiveIncome(): number
	local expansion = Workspace:FindFirstChild("FishingExpansion")
	local totalIncome = 5 -- Base por segundo no servidor
	if not expansion then
		return totalIncome
	end
	for _, child in ipairs(expansion:GetChildren()) do
		if child.Name:find("BayAquarium") then
			local fishFolder = child:FindFirstChild("FishFolder")
			if fishFolder and fishFolder:IsA("Folder") then
				totalIncome += recalculateTankIncome(fishFolder)
			end
		end
	end
	return totalIncome
end

return AquariumManager
