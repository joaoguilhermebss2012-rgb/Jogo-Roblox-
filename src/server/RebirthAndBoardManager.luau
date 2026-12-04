--!strict
-- Sistema de Rebirth (Renascimento) e Placar Holográfico 3D no Hub
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local sharedFolder = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(sharedFolder:WaitForChild("Remotes"))
local PlayerHelpers = require(script.Parent:WaitForChild("PlayerHelpers"))

local mythicalAlertEvent = Remotes.GetEvent("MythicalAlertEvent")

local RebirthAndBoardManager = {}

local BASE_REBIRTH_COST = 10000

local function getRebirthCost(rebirthsCount: number): number
	return BASE_REBIRTH_COST * (rebirthsCount + 1)
end

function RebirthAndBoardManager.Build(parentFolder: Folder)
	-- 1. Pad de Rebirth no Hub
	local rebirthPad = PlayerHelpers.CreatePadWithLabel(
		parentFolder,
		"RebirthPad",
		Vector3.new(0, 1, -45),
		Vector3.new(14, 1.2, 14),
		Color3.fromRGB(255, 50, 180),
		"⭐ REBIRTH / RENASCER ⭐\n[Custo inicial: R$ 10.000 | +50% Ganho Permanente!]",
		Color3.fromRGB(255, 220, 255)
	)

	local debounce: { [number]: number } = {}
	rebirthPad.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if not player then
			return
		end
		local now = os.clock()
		if now - (debounce[player.UserId] or 0) < 2 then
			return
		end
		debounce[player.UserId] = now

		local leaderstats = player:FindFirstChild("leaderstats")
		local rebirthsVal = leaderstats and leaderstats:FindFirstChild("Rebirths")
		local money = PlayerHelpers.GetMoneyValue(player)
		if not money or not rebirthsVal or not rebirthsVal:IsA("IntValue") then
			return
		end

		local cost = getRebirthCost(rebirthsVal.Value)
		if money.Value >= cost then
			money.Value = 150
			rebirthsVal.Value += 1
			local mult = PlayerHelpers.GetRebirthMultiplier(player)
			PlayerHelpers.Notify(
				player,
				string.format("⭐ REBIRTH #%d CONCLUÍDO! Multiplicador agora é %.1fx!", rebirthsVal.Value, mult),
				Color3.fromRGB(255, 110, 230)
			)
			mythicalAlertEvent:FireAllClients(player.Name, "⭐ Rebirth #" .. rebirthsVal.Value, string.format("%.1fx Ganho", mult))
		else
			PlayerHelpers.Notify(
				player,
				string.format("⭐ Rebirth #%d custa R$ %d (faltam R$ %d)!", rebirthsVal.Value + 1, cost, cost - money.Value),
				Color3.fromRGB(255, 180, 220)
			)
		end
	end)

	-- 2. Placar Holográfico 3D no Hub
	local boardPart = Instance.new("Part")
	boardPart.Name = "GlobalLeaderboardWall"
	boardPart.Size = Vector3.new(20, 12, 1.5)
	boardPart.CFrame = CFrame.new(24, 7.5, -42) * CFrame.Angles(0, math.rad(25), 0)
	boardPart.Anchored = true
	boardPart.Color = Color3.fromRGB(20, 24, 36)
	boardPart.Material = Enum.Material.SmoothPlastic
	boardPart.Parent = parentFolder

	local surfaceGui = Instance.new("SurfaceGui")
	surfaceGui.Face = Enum.NormalId.Front
	surfaceGui.CanvasSize = Vector2.new(600, 360)
	surfaceGui.Parent = boardPart

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(18, 22, 34)
	bg.Parent = surfaceGui

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, 0, 0, 56)
	header.BackgroundColor3 = Color3.fromRGB(30, 36, 56)
	header.Text = "🏆 TOP PESCADORES DO SERVIDOR 🏆"
	header.TextColor3 = Color3.fromRGB(255, 220, 60)
	header.Font = Enum.Font.FredokaOne
	header.TextSize = 26
	header.Parent = bg

	local rowsLabel = Instance.new("TextLabel")
	rowsLabel.Size = UDim2.new(1, -30, 1, -70)
	rowsLabel.Position = UDim2.fromOffset(15, 62)
	rowsLabel.BackgroundTransparency = 1
	rowsLabel.TextXAlignment = Enum.TextXAlignment.Left
	rowsLabel.TextYAlignment = Enum.TextYAlignment.Top
	rowsLabel.TextColor3 = Color3.fromRGB(240, 245, 255)
	rowsLabel.Font = Enum.Font.GothamBold
	rowsLabel.TextSize = 22
	rowsLabel.Text = "Carregando placar..."
	rowsLabel.Parent = bg

	task.spawn(function()
		while boardPart.Parent do
			local entries = {}
			for _, player in ipairs(Players:GetPlayers()) do
				local ls = player:FindFirstChild("leaderstats")
				local m = ls and ls:FindFirstChild("Dinheiro")
				local f = ls and ls:FindFirstChild("Peixes")
				local r = ls and ls:FindFirstChild("Rebirths")
				table.insert(entries, {
					Name = player.Name,
					Money = if m and m:IsA("IntValue") then m.Value else 0,
					Fish = if f and f:IsA("IntValue") then f.Value else 0,
					Rebirths = if r and r:IsA("IntValue") then r.Value else 0,
				})
			end
			table.sort(entries, function(a, b)
				return a.Money > b.Money
			end)

			local lines = {}
			for rank = 1, math.min(6, #entries) do
				local e = entries[rank]
				table.insert(lines, string.format("#%d  %s  •  💰 R$ %d  •  🐟 %d  •  ⭐ %d", rank, e.Name, e.Money, e.Fish, e.Rebirths))
			end
			if #lines == 0 then
				rowsLabel.Text = "Aguardando jogadores..."
			else
				rowsLabel.Text = table.concat(lines, "\n\n")
			end
			task.wait(3)
		end
	end)
end

return RebirthAndBoardManager
