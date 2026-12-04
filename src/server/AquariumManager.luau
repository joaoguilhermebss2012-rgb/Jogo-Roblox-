--!strict
-- Gerenciador dos Aquários 3D nas 4 Portas, Lago Principal e Área de Venda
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

local function create3DFishModel(parent: Instance, color: Color3, scale: number, isRare: boolean): (Model, Part)
	local model = Instance.new("Model")
	model.Name = "SwimmingFishModel"

	-- Corpo principal
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(1.1 * scale, 0.85 * scale, 2.1 * scale)
	body.Shape = Enum.PartType.Ball
	body.Color = color
	body.Material = Enum.Material.SmoothPlastic
	body.Anchored = true
	body.CanCollide = false
	body.Parent = model

	-- Cauda
	local tail = Instance.new("Part")
	tail.Name = "Tail"
	tail.Size = Vector3.new(0.25 * scale, 0.85 * scale, 0.9 * scale)
	tail.Color = color
	tail.Material = Enum.Material.Neon
	tail.Anchored = true
	tail.CanCollide = false
	tail.Parent = model

	-- Barbatana dorsal
	local fin = Instance.new("Part")
	fin.Name = "DorsalFin"
	fin.Size = Vector3.new(0.18 * scale, 0.5 * scale, 0.7 * scale)
	fin.Color = Color3.fromRGB(255, 255, 255)
	fin.Material = Enum.Material.Neon
	fin.Anchored = true
	fin.CanCollide = false
	fin.Parent = model

	-- Olhos
	local leftEye = Instance.new("Part")
	leftEye.Name = "EyeL"
	leftEye.Shape = Enum.PartType.Ball
	leftEye.Size = Vector3.new(0.24 * scale, 0.24 * scale, 0.24 * scale)
	leftEye.Color = Color3.fromRGB(15, 15, 20)
	leftEye.Material = Enum.Material.SmoothPlastic
	leftEye.Anchored = true
	leftEye.CanCollide = false
	leftEye.Parent = model

	local rightEye = leftEye:Clone()
	rightEye.Name = "EyeR"
	rightEye.Parent = model

	if isRare then
		local sparkles = Instance.new("ParticleEmitter")
		sparkles.Rate = 8
		sparkles.Lifetime = NumberRange.new(0.6, 1.2)
		sparkles.Speed = NumberRange.new(1, 2)
		sparkles.Size = NumberSequence.new(0.25, 0)
		sparkles.Color = ColorSequence.new(color, Color3.fromRGB(255, 255, 255))
		sparkles.Parent = body
	end

	model.PrimaryPart = body
	model.Parent = parent
	return model, body
end

local function spawnSwimmingFish(tank: Model, centerPos: Vector3, fishColor: Color3, weight: number, isRare: boolean)
	local scale = math.clamp(0.75 + (weight / 85), 0.75, 1.85)
	local fishModel, body = create3DFishModel(tank, fishColor, scale, isRare)
	local tail = fishModel:FindFirstChild("Tail") :: BasePart
	local fin = fishModel:FindFirstChild("DorsalFin") :: BasePart
	local eyeL = fishModel:FindFirstChild("EyeL") :: BasePart
	local eyeR = fishModel:FindFirstChild("EyeR") :: BasePart

	task.spawn(function()
		local angle = math.random(0, 360)
		local speed = math.random(20, 34) / 10
		local radiusX = math.random(35, 62) / 10
		local radiusZ = math.random(25, 42) / 10
		local baseY = (math.random(-20, 20) / 10)
		while fishModel.Parent and body.Parent do
			angle += speed
			local rad = math.rad(angle)
			local yOffset = baseY + math.sin(angle * 0.06) * 1.2
			local pos = centerPos + Vector3.new(math.cos(rad) * radiusX, yOffset, math.sin(rad) * radiusZ)
			local cf = CFrame.new(pos) * CFrame.Angles(0, -rad + math.pi, 0)
			local tailWag = math.sin(angle * 0.25) * 0.35

			body.CFrame = cf
			tail.CFrame = cf * CFrame.new(0, 0, 1.15 * scale) * CFrame.Angles(0, tailWag, 0)
			fin.CFrame = cf * CFrame.new(0, 0.55 * scale, 0)
			eyeL.CFrame = cf * CFrame.new(-0.38 * scale, 0.16 * scale, -0.75 * scale)
			eyeR.CFrame = cf * CFrame.new(0.38 * scale, 0.16 * scale, -0.75 * scale)
			task.wait(0.03)
		end
	end)
end

function AquariumManager.Build(expansionFolder: Folder)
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
		water.Transparency = 0.38
		water.Color = Color3.fromRGB(0, 155, 255)
		water.Parent = tank

		local bubbles = Instance.new("ParticleEmitter")
		bubbles.Rate = 6
		bubbles.Lifetime = NumberRange.new(1.5, 2.8)
		bubbles.Speed = NumberRange.new(2, 4)
		bubbles.Size = NumberSequence.new(0.2, 0.05)
		bubbles.Color = ColorSequence.new(Color3.fromRGB(200, 245, 255))
		bubbles.Parent = water

		local glass = Instance.new("Part")
		glass.Name = "FrontGlass"
		glass.Size = Vector3.new(18.2, 12.2, 1)
		glass.Position = bay.Pos + Vector3.new(0, 0, 7)
		glass.Anchored = true
		glass.Material = Enum.Material.Glass
		glass.Transparency = 0.78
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
			spawnSwimmingFish(tank, bay.Pos, fishColor, weight, bestValue >= 380)

			local totalIncome = recalculateTankIncome(tankFishFolder)
			infoTxt.Text = string.format("🫧 %s (%d/%d) 🫧\n[+R$ %d/s Renda Passiva]", bay.Name, #tankFishFolder:GetChildren(), MAX_FISH_PER_TANK, totalIncome)
			PlayerHelpers.Notify(player, string.format("🫧 %s colocado no %s (+R$ %d/s)!", bestFish.Name, bay.Name, income), Color3.fromRGB(0, 255, 160))
		end)
	end

	-- Lago Principal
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
	lakeLight.Range = 75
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

	-- Sell Pad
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
		local mult = PlayerHelpers.GetRebirthMultiplier(player)
		local finalTotal = math.floor(total * mult)
		money.Value += finalTotal
		PlayerHelpers.Notify(player, string.format("💰 Vendeu %d peixe(s) por R$ %d (%.1fx Rebirth)!", count, finalTotal, mult), Color3.fromRGB(255, 215, 0))
	end)
end

function AquariumManager.GetTotalPassiveIncome(): number
	local expansion = Workspace:FindFirstChild("FishingExpansion")
	local totalIncome = 5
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
