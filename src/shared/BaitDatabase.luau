--!strict
-- Configurações das Iscas Especiais (Shared)
export type BaitData = {
	Id: string,
	Name: string,
	Price: number,
	Charges: number,
	LuckBonus: number,
	PreferredFishId: string?, -- Aumenta chance extra de um meme específico
	PadColor: Color3,
	Description: string,
}

local BaitDatabase = {}

BaitDatabase.Ordered = {
	{
		Id = "Queijo",
		Name = "🧀 Isca de Queijo",
		Price = 120,
		Charges = 8,
		LuckBonus = 1.6,
		PreferredFishId = "TungTungHamster",
		PadColor = Color3.fromRGB(255, 220, 90),
		Description = "Atrai muito o Hamster Tung Tung (+1.6x Sorte).",
	},
	{
		Id = "Cogumelo",
		Name = "🍄 Isca Cogumelo Azul",
		Price = 450,
		Charges = 8,
		LuckBonus = 2.4,
		PreferredFishId = "SmurfCat",
		PadColor = Color3.fromRGB(70, 170, 255),
		Description = "Favorita do Shailushai Smurf Cat (+2.4x Sorte).",
	},
	{
		Id = "BrainrotOuro",
		Name = "✨ Isca Brainrot Suprema",
		Price = 1500,
		Charges = 10,
		LuckBonus = 4.0,
		PreferredFishId = "SkibidiShark",
		PadColor = Color3.fromRGB(255, 60, 140),
		Description = "4x Sorte + chance turbinada para Lendários e Skibidi!",
	},
} :: { BaitData }

BaitDatabase.ById = {} :: { [string]: BaitData }
for _, bait in ipairs(BaitDatabase.Ordered) do
	BaitDatabase.ById[bait.Id] = bait
end

return BaitDatabase
