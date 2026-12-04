--!strict
-- Banco de Dados Unificado de Peixes e Memes Brainrot
export type FishData = {
	Id: string,
	Name: string,
	Rarity: string,
	Price: number,
	Income: number,
	Chance: number,
	WeightRange: { min: number, max: number },
	Color: Color3,
	Description: string,
}

local FishDatabase = {}

FishDatabase.Ordered = {
	{
		Id = "TilapiaBasica",
		Name = "🐟 Tilápia Normal",
		Rarity = "Comum",
		Price = 25,
		Income = 2,
		Chance = 450,
		WeightRange = { min = 1, max = 5 },
		Color = Color3.fromRGB(160, 165, 175),
		Description = "Apenas um peixe comum tentando sobreviver.",
	},
	{
		Id = "PeixeDourado",
		Name = "🐠 Dourado Reluzente",
		Rarity = "Incomum",
		Price = 90,
		Income = 6,
		Chance = 280,
		WeightRange = { min = 3, max = 10 },
		Color = Color3.fromRGB(255, 215, 0),
		Description = "Brilha tanto que cega os outros peixes.",
	},
	{
		Id = "TungTungHamster",
		Name = "🐹 Hamster Tung Tung Triste",
		Rarity = "Raro",
		Price = 380,
		Income = 25,
		Chance = 150,
		WeightRange = { min = 4, max = 14 },
		Color = Color3.fromRGB(255, 175, 120),
		Description = "Toca violino no fundo do lago com olhos gigantes.",
	},
	{
		Id = "SmurfCat",
		Name = "🍄 Shailushai (Smurf Cat)",
		Rarity = "Épico",
		Price = 950,
		Income = 70,
		Chance = 75,
		WeightRange = { min = 8, max = 24 },
		Color = Color3.fromRGB(50, 150, 255),
		Description = "We live, we love, we lie...",
	},
	{
		Id = "ChillFish",
		Name = "🦫 Peixe Chill Guy",
		Rarity = "Lendário",
		Price = 2500,
		Income = 180,
		Chance = 32,
		WeightRange = { min = 15, max = 45 },
		Color = Color3.fromRGB(180, 110, 60),
		Description = "Ele não liga pra nada. Apenas um cara tranquilo.",
	},
	{
		Id = "MewingCatfish",
		Name = "🗿 Peixe Mewing Mandíbula",
		Rarity = "Lendário+",
		Price = 5000,
		Income = 400,
		Chance = 10,
		WeightRange = { min = 25, max = 75 },
		Color = Color3.fromRGB(220, 225, 245),
		Description = "Silêncio! Ele está no mewing streak há 3 meses.",
	},
	{
		Id = "SkibidiShark",
		Name = "🦈 Skibidi Tubarão Titã",
		Rarity = "MÍTICO",
		Price = 15000,
		Income = 1200,
		Chance = 3,
		WeightRange = { min = 80, max = 300 },
		Color = Color3.fromRGB(255, 45, 45),
		Description = "O terror dos 7 mares digitais!",
	},
} :: { FishData }

FishDatabase.ById = {} :: { [string]: FishData }
for _, fish in ipairs(FishDatabase.Ordered) do
	FishDatabase.ById[fish.Id] = fish
end

return FishDatabase
