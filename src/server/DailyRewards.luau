--!strict
-- Roleta da Sorte / Recompensa Periódica (Server)
local Players = game:GetService("Players")

local PlayerHelpers = require(script.Parent:WaitForChild("PlayerHelpers"))

local DailyRewards = {}

local COOLDOWN_SECONDS = 30

function DailyRewards.BuildWheel(parentFolder: Folder)
	local platform, label = PlayerHelpers.CreatePadWithLabel(
		parentFolder,
		"DailyPlatform",
		Vector3.new(45, 1, 15),
		Vector3.new(14, 1.2, 14),
		Color3.fromRGB(0, 255, 180),
		"🎁 ROLETA DA SORTE 🎁\n[Pise para Ganhar R$ 150 - R$ 600]",
		Color3.fromRGB(0, 255, 230)
	)
	label.TextSize = 15

	local cooldowns: { [number]: number } = {}
	local touchDebounce: { [number]: number } = {}

	platform.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if not player then
			return
		end

		local now = os.clock()
		if now - (touchDebounce[player.UserId] or 0) < 1.2 then
			return
		end
		touchDebounce[player.UserId] = now

		local lastClaim = cooldowns[player.UserId] or 0
		local elapsed = os.time() - lastClaim

		if elapsed >= COOLDOWN_SECONDS then
			cooldowns[player.UserId] = os.time()
			local money = PlayerHelpers.GetMoneyValue(player)
			if money then
				local prizes = { 150, 250, 400, 600 }
				local won = prizes[math.random(1, #prizes)]
				money.Value += won
				PlayerHelpers.Notify(player, string.format("🎁 Bônus da Roleta: +R$ %d!", won), Color3.fromRGB(0, 255, 190))
			end
		else
			local remaining = COOLDOWN_SECONDS - elapsed
			PlayerHelpers.Notify(player, string.format("⏳ Aguarde %ds para girar a roleta novamente!", remaining), Color3.fromRGB(255, 200, 80))
		end
	end)
end

return DailyRewards
