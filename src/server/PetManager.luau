--!strict
-- Sistema de Pets Memes 3D Flutuantes (Server)
local Players = game:GetService("Players")

local PlayerHelpers = require(script.Parent:WaitForChild("PlayerHelpers"))

local PetManager = {}

export type PetInfo = {
	Id: string,
	Name: string,
	Price: number,
	Color: Color3,
	AccentColor: Color3,
	LuckMultiplier: number,
	Position: Vector3,
	PadColor: Color3,
}

PetManager.Pets = {
	["HamsterPet"] = {
		Id = "HamsterPet",
		Name = "🐹 Pet Hamster Triste",
		Price = 500,
		Color = Color3.fromRGB(255, 185, 130),
		AccentColor = Color3.fromRGB(255, 225, 200),
		LuckMultiplier = 1.5,
		Position = Vector3.new(-45, 1, -20),
		PadColor = Color3.fromRGB(255, 105, 180),
	},
	["ChillPet"] = {
		Id = "ChillPet",
		Name = "🦫 Pet Chill Guy",
		Price = 2000,
		Color = Color3.fromRGB(165, 105, 55),
		AccentColor = Color3.fromRGB(70, 120, 210),
		LuckMultiplier = 2.5,
		Position = Vector3.new(45, 1, -20),
		PadColor = Color3.fromRGB(210, 130, 70),
	},
} :: { [string]: PetInfo }

local function attachPart(root: BasePart, part: BasePart, offset: CFrame)
	part.CanCollide = false
	part.Anchored = false
	part.Massless = true
	part.CFrame = root.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = part
	weld.Parent = part
end

function PetManager.EquipPet(player: Player, petKey: string)
	local petData = PetManager.Pets[petKey]
	if not petData then
		return
	end

	player:SetAttribute("EquippedPet", petKey)
	player:SetAttribute("PetLuckMultiplier", petData.LuckMultiplier)

	local character = player.Character
	if not character then
		return
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return
	end

	local oldPet = character:FindFirstChild("EquippedMemePet")
	if oldPet then
		oldPet:Destroy()
	end

	local petModel = Instance.new("Model")
	petModel.Name = "EquippedMemePet"

	local petBody = Instance.new("Part")
	petBody.Name = "PetBody"
	petBody.Shape = Enum.PartType.Ball
	petBody.Size = Vector3.new(2.1, 2.0, 2.1)
	petBody.Color = petData.Color
	petBody.Material = Enum.Material.SmoothPlastic
	petBody.CanCollide = false
	petBody.Anchored = false
	petBody.Massless = true
	petBody.CFrame = hrp.CFrame * CFrame.new(3, 2.5, 2)
	petBody.Parent = petModel

	-- Orelhas / Acessório
	local earL = Instance.new("Part")
	earL.Shape = Enum.PartType.Ball
	earL.Size = Vector3.new(0.65, 0.65, 0.4)
	earL.Color = petData.AccentColor
	earL.Material = Enum.Material.SmoothPlastic
	earL.Parent = petModel
	attachPart(petBody, earL, CFrame.new(-0.75, 0.85, 0.1))

	local earR = earL:Clone()
	earR.Parent = petModel
	attachPart(petBody, earR, CFrame.new(0.75, 0.85, 0.1))

	-- Olhos brilhantes (meme triste / chill)
	local eyeL = Instance.new("Part")
	eyeL.Shape = Enum.PartType.Ball
	eyeL.Size = Vector3.new(0.45, 0.45, 0.35)
	eyeL.Color = Color3.fromRGB(15, 15, 20)
	eyeL.Material = Enum.Material.SmoothPlastic
	eyeL.Parent = petModel
	attachPart(petBody, eyeL, CFrame.new(-0.45, 0.25, -0.92))

	local eyeR = eyeL:Clone()
	eyeR.Parent = petModel
	attachPart(petBody, eyeR, CFrame.new(0.45, 0.25, -0.92))

	local aura = Instance.new("ParticleEmitter")
	aura.Rate = 5
	aura.Lifetime = NumberRange.new(0.6, 1.1)
	aura.Speed = NumberRange.new(1, 2)
	aura.Size = NumberSequence.new(0.3, 0)
	aura.Color = ColorSequence.new(petData.Color, Color3.fromRGB(255, 255, 180))
	aura.Parent = petBody

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(170, 42)
	billboard.StudsOffset = Vector3.new(0, 2.3, 0)
	billboard.AlwaysOnTop = true
	billboard.Adornee = petBody
	billboard.Parent = petModel

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = string.format("%s\n[+%.1fx Sorte]", petData.Name, petData.LuckMultiplier)
	label.TextColor3 = Color3.fromRGB(255, 255, 0)
	label.Font = Enum.Font.FredokaOne
	label.TextSize = 12
	label.TextStrokeTransparency = 0
	label.Parent = billboard

	local attachment0 = Instance.new("Attachment", petBody)
	local attachment1 = Instance.new("Attachment", hrp)
	attachment1.Position = Vector3.new(3, 2.5, 2)

	local alignPos = Instance.new("AlignPosition")
	alignPos.Attachment0 = attachment0
	alignPos.Attachment1 = attachment1
	alignPos.Responsiveness = 18
	alignPos.MaxForce = 50000
	alignPos.Parent = petBody

	local alignRot = Instance.new("AlignOrientation")
	alignRot.Attachment0 = attachment0
	alignRot.Attachment1 = attachment1
	alignRot.Responsiveness = 18
	alignRot.MaxTorque = 50000
	alignRot.Parent = petBody

	petModel.PrimaryPart = petBody
	petModel.Parent = character
end

function PetManager.BuildPetShop(parentFolder: Folder)
	local debounceByPlayer: { [number]: number } = {}

	for petKey, petData in pairs(PetManager.Pets) do
		local petPad = PlayerHelpers.CreatePadWithLabel(
			parentFolder,
			"PetShopPad_" .. petKey,
			petData.Position,
			Vector3.new(14, 1.2, 14),
			petData.PadColor,
			string.format("🐾 %s (R$ %d) 🐾\n[Pise para Adotar (+%.1fx Sorte)]", petData.Name, petData.Price, petData.LuckMultiplier)
		)

		petPad.Touched:Connect(function(hit)
			local player = Players:GetPlayerFromCharacter(hit.Parent)
			if not player then
				return
			end
			local now = os.clock()
			if now - (debounceByPlayer[player.UserId] or 0) < 1.5 then
				return
			end
			debounceByPlayer[player.UserId] = now

			if player:GetAttribute("EquippedPet") == petKey then
				PlayerHelpers.Notify(player, "✅ Você já está com " .. petData.Name .. " equipado!", Color3.fromRGB(150, 230, 150))
				return
			end

			local money = PlayerHelpers.GetMoneyValue(player)
			if not money then
				return
			end

			if money.Value >= petData.Price then
				money.Value -= petData.Price
				PetManager.EquipPet(player, petKey)
				PlayerHelpers.Notify(player, string.format("🐾 Adotou %s! (+%.1fx Sorte)", petData.Name, petData.LuckMultiplier), Color3.fromRGB(255, 130, 210))
			else
				PlayerHelpers.Notify(
					player,
					string.format("❌ Faltam R$ %d para adotar %s!", petData.Price - money.Value, petData.Name),
					Color3.fromRGB(255, 90, 90)
				)
			end
		end)
	end
end

return PetManager
