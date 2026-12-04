--!strict
-- Gerenciador da Ilha Secreta, Lancha Dirigível e Viagem Rápida (Server)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local PlayerHelpers = require(script.Parent:WaitForChild("PlayerHelpers"))

local OceanManager = {}

local function spawnSpeedBoat(parentFolder: Folder, spawnCFrame: CFrame)
	local existingBoat = parentFolder:FindFirstChild("BrainrotSpeedBoat")
	if existingBoat then
		existingBoat:Destroy()
	end

	local boat = Instance.new("Model")
	boat.Name = "BrainrotSpeedBoat"

	local hull = Instance.new("Part")
	hull.Name = "Hull"
	hull.Size = Vector3.new(7, 1.8, 14)
	hull.CFrame = spawnCFrame
	hull.Color = Color3.fromRGB(30, 35, 55)
	hull.Material = Enum.Material.SmoothPlastic
	hull.Parent = boat

	local neonTrim = Instance.new("Part")
	neonTrim.Name = "NeonTrim"
	neonTrim.Size = Vector3.new(7.4, 0.4, 14.4)
	neonTrim.CFrame = hull.CFrame * CFrame.new(0, 0.6, 0)
	neonTrim.Color = Color3.fromRGB(0, 230, 255)
	neonTrim.Material = Enum.Material.Neon
	neonTrim.CanCollide = false
	neonTrim.Massless = true
	neonTrim.Parent = boat

	local windshield = Instance.new("Part")
	windshield.Name = "Windshield"
	windshield.Size = Vector3.new(6, 1.8, 0.4)
	windshield.CFrame = hull.CFrame * CFrame.new(0, 1.6, -2.5) * CFrame.Angles(math.rad(-25), 0, 0)
	windshield.Color = Color3.fromRGB(160, 235, 255)
	windshield.Material = Enum.Material.Glass
	windshield.Transparency = 0.45
	windshield.CanCollide = false
	windshield.Massless = true
	windshield.Parent = boat

	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriverSeat"
	seat.Size = Vector3.new(2.2, 1, 2.2)
	seat.CFrame = hull.CFrame * CFrame.new(0, 1.2, 0.5)
	seat.MaxSpeed = 65
	seat.Torque = 20
	seat.TurnSpeed = 12
	seat.Color = Color3.fromRGB(255, 200, 40)
	seat.Parent = boat

	for _, part in ipairs({ neonTrim, windshield, seat }) do
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hull
		weld.Part1 = part
		weld.Parent = part
	end

	-- Física simples de direção com LinearVelocity + AngularVelocity no assento
	local att = Instance.new("Attachment", hull)
	local linVel = Instance.new("LinearVelocity")
	linVel.Attachment0 = att
	linVel.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	linVel.PrimaryTangentAxis = Vector3.new(1, 0, 0)
	linVel.SecondaryTangentAxis = Vector3.new(0, 0, 1)
	linVel.MaxForce = 80000
	linVel.Enabled = false
	linVel.Parent = hull

	local angVel = Instance.new("AngularVelocity")
	angVel.Attachment0 = att
	angVel.MaxTorque = 80000
	angVel.Enabled = false
	angVel.Parent = hull

	local heartbeatConn: RBXScriptConnection
	heartbeatConn = RunService.Heartbeat:Connect(function()
		if not boat.Parent or not seat.Parent then
			heartbeatConn:Disconnect()
			return
		end
		if seat.Occupant then
			linVel.Enabled = true
			angVel.Enabled = true
			local forward = hull.CFrame.LookVector * (seat.Throttle * 55)
			linVel.PlaneVelocity = Vector2.new(forward.X, forward.Z)
			angVel.AngularVelocity = Vector3.new(0, -seat.Steer * 2.2, 0)
		else
			linVel.Enabled = false
			angVel.Enabled = false
		end
	end)

	boat.PrimaryPart = hull
	boat.Parent = parentFolder
end

function OceanManager.BuildOceanExpansion(parentFolder: Folder)
	-- 1. Água da Ilha Secreta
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

	-- 2. Ilha Secreta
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

	-- 3. Pad de Lancha Dirigível na beira do Lago
	local dockPad = PlayerHelpers.CreatePadWithLabel(
		parentFolder,
		"BoatSpawnPad",
		Vector3.new(-52, 1, 50),
		Vector3.new(14, 1.2, 14),
		Color3.fromRGB(0, 165, 255),
		"🚤 CHAMAR LANCHA BRAINROT 🚤\n[Pise para Spawnar Barco Dirigível]"
	)

	-- Spawna uma lancha inicial pronta para usar!
	spawnSpeedBoat(parentFolder, CFrame.new(-28, 3, 75))

	local dockDebounce: { [number]: number } = {}
	dockPad.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if not player then
			return
		end
		local now = os.clock()
		if now - (dockDebounce[player.UserId] or 0) < 3 then
			return
		end
		dockDebounce[player.UserId] = now
		spawnSpeedBoat(parentFolder, CFrame.new(-28, 3, 75))
		PlayerHelpers.Notify(player, "🚤 Lancha Brainrot spawnada na água! Sente para dirigir!", Color3.fromRGB(0, 220, 255))
	end)

	-- 4. Pad de Viagem Rápida -> Ilha Secreta
	local boatPad = PlayerHelpers.CreatePadWithLabel(
		parentFolder,
		"SpawnBoatPad",
		Vector3.new(52, 1, 50),
		Vector3.new(14, 1.2, 14),
		Color3.fromRGB(0, 200, 255),
		"⚡ TELEPORTE ILHA SECRETA ⚡\n[Pise para Ir Rápido (3x Sorte!)]"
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

	-- 5. Portal de Volta para o Hub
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
