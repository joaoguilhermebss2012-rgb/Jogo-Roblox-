--!strict
-- Loja de Varas de Pesca e Iscas Especiais (Server)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local sharedFolder = ReplicatedStorage:WaitForChild("Shared")
local RodDatabase = require(sharedFolder:WaitForChild("RodDatabase"))
local BaitDatabase = require(sharedFolder:WaitForChild("BaitDatabase"))
local PlayerHelpers = require(script.Parent:WaitForChild("PlayerHelpers"))

local ShopManager = {}

function ShopManager.BuildRodShop(parentFolder: Folder)
	local shopConfigs = {
		{
			RodId = "Dourada",
			Position = Vector3.new(-45, 1, 15),
			PadColor = Color3.fromRGB(255, 200, 0),
			Text = "🌟 VARA DOURADA (R$ 200) 🌟\n[2x Sorte + Minigame Fácil]",
		},
		{
			RodId = "Mitica",
			Position = Vector3.new(-45, 1, 32),
			PadColor = Color3.fromRGB(160, 50, 255),
			Text = "⚡ VARA MÍTICA BRAINROT (R$ 2.500) ⚡\n[3.5x Sorte + Mega Área Verde]",
		},
	}

	local debounceByPlayer: { [number]: number } = {}

	for _, cfg in ipairs(shopConfigs) do
		local rod = RodDatabase.List[cfg.RodId]
		if not rod then
			continue
		end

		local shopPad = PlayerHelpers.CreatePadWithLabel(
			parentFolder,
			"ShopPad_" .. cfg.RodId,
			cfg.Position,
			Vector3.new(14, 1.2, 14),
			cfg.PadColor,
			cfg.Text,
			Color3.fromRGB(255, 240, 140)
		)

		shopPad.Touched:Connect(function(hit)
			local player = Players:GetPlayerFromCharacter(hit.Parent)
			if not player then
				return
			end
			local now = os.clock()
			if now - (debounceByPlayer[player.UserId] or 0) < 1.5 then
				return
			end
			debounceByPlayer[player.UserId] = now

			if PlayerHelpers.HasRod(player, cfg.RodId) then
				PlayerHelpers.GiveRod(player, cfg.RodId)
				PlayerHelpers.Notify(player, "✅ Você já possui a " .. rod.ToolName .. "!", Color3.fromRGB(140, 230, 140))
				return
			end

			local money = PlayerHelpers.GetMoneyValue(player)
			if not money then
				return
			end

			if money.Value >= rod.Price then
				money.Value -= rod.Price
				PlayerHelpers.GiveRod(player, cfg.RodId)
				PlayerHelpers.Notify(player, "🎉 Comprou " .. rod.ToolName .. "! Equipe na mochila!", Color3.fromRGB(255, 215, 0))
			else
				PlayerHelpers.Notify(
					player,
					string.format("❌ Faltam R$ %d para comprar %s!", rod.Price - money.Value, rod.ToolName),
					Color3.fromRGB(255, 90, 90)
				)
			end
		end)
	end

	-- Loja de Iscas (Baits) na frente do Lago (Z = 34)
	local baitPositions = {
		Vector3.new(-22, 1, 34),
		Vector3.new(0, 1, 34),
		Vector3.new(22, 1, 34),
	}

	for i, bait in ipairs(BaitDatabase.Ordered) do
		local pos = baitPositions[i]
		if not pos then
			continue
		end

		local baitPad = PlayerHelpers.CreatePadWithLabel(
			parentFolder,
			"BaitPad_" .. bait.Id,
			pos,
			Vector3.new(12, 1.2, 12),
			bait.PadColor,
			string.format("%s (R$ %d)\n[%dx usos | %.1fx Sorte]", bait.Name, bait.Price, bait.Charges, bait.LuckBonus),
			Color3.fromRGB(255, 255, 255)
		)

		baitPad.Touched:Connect(function(hit)
			local player = Players:GetPlayerFromCharacter(hit.Parent)
			if not player then
				return
			end
			local now = os.clock()
			if now - (debounceByPlayer[player.UserId] or 0) < 1.5 then
				return
			end
			debounceByPlayer[player.UserId] = now

			local money = PlayerHelpers.GetMoneyValue(player)
			if not money then
				return
			end

			if money.Value >= bait.Price then
				money.Value -= bait.Price
				local currentBait = player:GetAttribute("ActiveBait")
				local currentCharges = player:GetAttribute("BaitCharges")
				local newCharges = bait.Charges
				if currentBait == bait.Id and typeof(currentCharges) == "number" then
					newCharges += currentCharges
				end
				player:SetAttribute("ActiveBait", bait.Id)
				player:SetAttribute("BaitCharges", newCharges)
				PlayerHelpers.Notify(player, string.format("%s equipada (%dx usos)!", bait.Name, newCharges), bait.PadColor)
			else
				PlayerHelpers.Notify(
					player,
					string.format("❌ Faltam R$ %d para comprar %s!", bait.Price - money.Value, bait.Name),
					Color3.fromRGB(255, 90, 90)
				)
			end
		end)
	end
end

return ShopManager
