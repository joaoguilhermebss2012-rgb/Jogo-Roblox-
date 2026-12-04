--!strict
-- Configurações das Varas de Pescar (Shared)
export type RodData = {
	Id: string,
	ToolName: string,
	Price: number,
	LuckMultiplier: number,
	ZoneScale: number, -- Tamanho extra da área verde no minigame
	Color: Color3,
	Material: Enum.Material,
}

local RodDatabase = {}

RodDatabase.List = {
	["Bambu"] = {
		Id = "Bambu",
		ToolName = "🎣 Vara de Pescar",
		Price = 0,
		LuckMultiplier = 1.0,
		ZoneScale = 1.0,
		Color = Color3.fromRGB(139, 90, 43),
		Material = Enum.Material.Wood,
	},
	["Dourada"] = {
		Id = "Dourada",
		ToolName = "🌟 Vara Dourada",
		Price = 200,
		LuckMultiplier = 2.0,
		ZoneScale = 1.25,
		Color = Color3.fromRGB(255, 215, 0),
		Material = Enum.Material.Neon,
	},
	["Mitica"] = {
		Id = "Mitica",
		ToolName = "⚡ Vara Mítica Brainrot",
		Price = 2500,
		LuckMultiplier = 3.5,
		ZoneScale = 1.5,
		Color = Color3.fromRGB(190, 60, 255),
		Material = Enum.Material.Neon,
	},
} :: { [string]: RodData }

function RodDatabase.GetByToolName(toolName: string): RodData
	for _, rod in pairs(RodDatabase.List) do
		if rod.ToolName == toolName then
			return rod
		end
	end
	return RodDatabase.List["Bambu"]
end

return RodDatabase
