--!strict
-- Gerenciador da Ilha Secreta dos Memes e Viagem Rápida (Server)
local Players = game:GetService("Players")

local PlayerHelpers = require(script.Parent:WaitForChild("PlayerHelpers"))

local OceanManager = {}

function OceanManager.BuildOceanExpansion(parentFolder: Folder)
	-- 1. Água da Ilha Secreta (ao redor da ilha para poder pescar lá!)
	local secretLake = Instance.new("Part")
	secretLake.Name = "SecretLakeWater"
	secretLake.Size = Vector3.new(210, 6, 210)
	secretLake.Position = Vector3.new(0, -2, 320)
	secretLake.Anchored = true
	secretLake.CanCollide = false
	secretLake.Material = Enum.Material.Glass
	secretLake.Transparency = 0.25
	secretLake.Color = Color3.fromRGB(100, 40, 255)
	secretLake.Parent = parentFolder

	-- 2. Ilha Misteriosa de Pesca em Alto Mar
	local islandBase = Instance.new("Part")
	islandBase.Name = "MemeIslandBase"
	islandBase.Size = Vector3.new(110, 10, 110)
	islandBase.Position = Vector3.new(0, 0, 320)
	islandBase.Anchored = true
	islandBase.Material = Enum.Material.Sand
	islandBase.Color = Color3.fromRGB(240, 215, 160)
	islandBase.Parent = parentFolder

	local holyRock = Instance.new("Part")
	holyRock.Name = "HolyMemeRock"
	holyRock.Size = Vector3.new(18, 24, 18)
	holyRock.Position = Vector3.new(0, 17, 320)
	holyRock.Anchored = true
	holyRock.Material = Enum.Material.Neon
	holyRock.Color = Color3.fromRGB(255, 0, 128)
	holyRock.Parent = parentFolder

	local islandGui = Instance.new("BillboardGui")
	islandGui.Size = UDim2.fromOffset(300, 70)
	islandGui.StudsOffset = Vector3.new(0, 16, 0)
	islandGui.AlwaysOnTop = true
	islandGui.Adornee = holyRock
	islandGui.Parent = holyRock

	local islandLabel = Instance.new("TextLabel")
	islandLabel.Size = UDim2.fromScale(1, 1)
	islandLabel.BackgroundTransparency = 1
	islandLabel.Text = "🏝️ ILHA DO BRAINROT SUPREMO 🏝️\n[Pesque na água roxa: 3x Sorte Mítica!]"
	islandLabel.TextColor3 = Color3.fromRGB(255, 255, 0)
	islandLabel.Font = Enum.Font.FredokaOne
	islandLabel.TextSize = 15
	islandLabel.TextStrokeTransparency = 0
	islandLabel.Parent = islandGui

	-- 3. Pad de Viagem no Lago Inicial -> Ilha Secreta
	local boatPad = PlayerHelpers.CreatePadWithLabel(
		parentFolder,
		"SpawnBoatPad",
		Vector3.new(45, 1, 95),
		Vector3.new(14, 1.2, 14),
		Color3.fromRGB(0, 200, 255),
		"🚤 VIAJAR PARA A ILHA SECRETA 🚤\n[Pise para Ir (3x Sorte!)]"
	)

	local debounce: { [number]: number } = {}
	boatPad.Touched:Connect(function(hit)
		local character = hit.Parent
		local player = character and Players:GetPlayerFromCharacter(character)
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if player and hrp and hrp:IsA("BasePart") then
			local now = os.clock()
			if now - (debounce[player.UserId] or 0) < 2 then
				return
			end
			debounce[player.UserId] = now
			hrp.CFrame = CFrame.new(0, 8, 285)
			PlayerHelpers.Notify(player, "🏝️ Bem-vindo à Ilha Secreta! Chance de Míticos x3!", Color3.fromRGB(255, 100, 220))
		end
	end)

	-- 4. Portal de Volta para o Hub
	local returnPad = PlayerHelpers.CreatePadWithLabel(
		parentFolder,
		"ReturnPad",
		Vector3.new(0, 5.5, 275),
		Vector3.new(12, 1, 12),
		Color3.fromRGB(46, 204, 113),
		"🏠 VOLTAR AO LOBBY"
	)

	local returnDebounce: { [number]: number } = {}
	returnPad.Touched:Connect(function(hit)
		local character = hit.Parent
		local player = character and Players:GetPlayerFromCharacter(character)
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if player and hrp and hrp:IsA("BasePart") then
			local now = os.clock()
			if now - (returnDebounce[player.UserId] or 0) < 2 then
				return
			end
			returnDebounce[player.UserId] = now
			hrp.CFrame = CFrame.new(0, 6, 0)
			PlayerHelpers.Notify(player, "🏠 Você voltou ao Lobby!", Color3.fromRGB(46, 204, 113))
		end
	end)
end

return OceanManager
