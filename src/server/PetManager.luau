--!strict
-- Sistema de Pets Memes Flutuantes (Server)
local Players = game:GetService("Players")

local PlayerHelpers = require(script.Parent:WaitForChild("PlayerHelpers"))

local PetManager = {}

export type PetInfo = {
	Id: string,
	Name: string,
	Price: number,
	Color: Color3,
	LuckMultiplier: number,
	Position: Vector3,
	PadColor: Color3,
}

PetManager.Pets = {
	["HamsterPet"] = {
		Id = "HamsterPet",
		Name = "🐹 Pet Hamster Triste",
		Price = 500,
		Color = Color3.fromRGB(255, 180, 130),
		LuckMultiplier = 1.5,
		Position = Vector3.new(-45, 1, -20),
		PadColor = Color3.fromRGB(255, 105, 180),
	},
	["ChillPet"] = {
		Id = "ChillPet",
		Name = "🦫 Pet Chill Guy",
		Price = 2000,
		Color = Color3.fromRGB(160, 100, 50),
		LuckMultiplier = 2.5,
		Position = Vector3.new(45, 1, -20),
		PadColor = Color3.fromRGB(210, 130, 70),
	},
} :: { [string]: PetInfo }

-- Cria o Pet visual e faz ele seguir o ombro do jogador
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

	local petPart = Instance.new("Part")
	petPart.Name = "PetBody"
	petPart.Shape = Enum.PartType.Ball
	petPart.Size = Vector3.new(2, 2, 2)
	petPart.Color = petData.Color
	petPart.Material = Enum.Material.Neon
	petPart.CanCollide = false
	petPart.Anchored = false
	petPart.Massless = true
	petPart.CFrame = hrp.CFrame * CFrame.new(3, 2.5, 2)
	petPart.Parent = petModel

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(170, 42)
	billboard.StudsOffset = Vector3.new(0, 2.2, 0)
	billboard.AlwaysOnTop = true
	billboard.Adornee = petPart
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

	local attachment0 = Instance.new("Attachment", petPart)
	local attachment1 = Instance.new("Attachment", hrp)
	attachment1.Position = Vector3.new(3, 2.5, 2)

	local alignPos = Instance.new("AlignPosition")
	alignPos.Attachment0 = attachment0
	alignPos.Attachment1 = attachment1
	alignPos.Responsiveness = 18
	alignPos.MaxForce = 50000
	alignPos.Parent = petPart

	local alignRot = Instance.new("AlignOrientation")
	alignRot.Attachment0 = attachment0
	alignRot.Attachment1 = attachment1
	alignRot.Responsiveness = 18
	alignRot.MaxTorque = 50000
	alignRot.Parent = petPart

	petModel.PrimaryPart = petPart
	petModel.Parent = character
end

-- Constrói os pontos de adoção de Pets no Hub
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
