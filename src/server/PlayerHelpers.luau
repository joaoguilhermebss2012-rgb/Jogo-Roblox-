--!strict
-- Utilitários compartilhados do Servidor
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local sharedFolder = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(sharedFolder:WaitForChild("Remotes"))
local RodDatabase = require(sharedFolder:WaitForChild("RodDatabase"))

local notifyEvent = Remotes.GetEvent("NotifyEvent")

local PlayerHelpers = {}

function PlayerHelpers.Notify(player: Player, message: string, color: Color3?)
	notifyEvent:FireClient(player, message, color or Color3.fromRGB(0, 220, 255))
end

function PlayerHelpers.GetRebirthMultiplier(player: Player): number
	local leaderstats = player:FindFirstChild("leaderstats")
	local rebirths = leaderstats and leaderstats:FindFirstChild("Rebirths")
	if rebirths and rebirths:IsA("IntValue") then
		return 1 + (rebirths.Value * 0.5)
	end
	return 1
end

function PlayerHelpers.GetMoneyValue(player: Player): IntValue?
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		return nil
	end
	local money = leaderstats:FindFirstChild("Dinheiro")
	if money and money:IsA("IntValue") then
		return money
	end
	return nil
end

function PlayerHelpers.HasRod(player: Player, rodId: string): boolean
	local owned = player:FindFirstChild("OwnedRods")
	if owned and owned:FindFirstChild(rodId) then
		return true
	end
	local rod = RodDatabase.List[rodId]
	if not rod then
		return false
	end
	if player.Backpack:FindFirstChild(rod.ToolName) then
		return true
	end
	if player.Character and player.Character:FindFirstChild(rod.ToolName) then
		return true
	end
	return false
end

function PlayerHelpers.GiveRod(player: Player, rodId: string)
	local rod = RodDatabase.List[rodId]
	if not rod then
		return
	end

	local owned = player:FindFirstChild("OwnedRods")
	if owned and not owned:FindFirstChild(rodId) then
		local marker = Instance.new("BoolValue")
		marker.Name = rodId
		marker.Value = true
		marker.Parent = owned
	end

	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end

	if backpack:FindFirstChild(rod.ToolName) or (player.Character and player.Character:FindFirstChild(rod.ToolName)) then
		return
	end

	local tool = Instance.new("Tool")
	tool.Name = rod.ToolName
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	tool:SetAttribute("RodId", rod.Id)
	tool:SetAttribute("LuckMultiplier", rod.LuckMultiplier)
	tool:SetAttribute("ZoneScale", rod.ZoneScale)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.35, 6.5, 0.35)
	handle.Color = rod.Color
	handle.Material = rod.Material
	handle.Parent = tool

	-- Ponta luminosa da vara
	local tip = Instance.new("Part")
	tip.Name = "Tip"
	tip.Size = Vector3.new(0.5, 0.5, 0.5)
	tip.Shape = Enum.PartType.Ball
	tip.Color = Color3.fromRGB(0, 240, 255)
	tip.Material = Enum.Material.Neon
	tip.CanCollide = false
	tip.Massless = true
	tip.CFrame = handle.CFrame * CFrame.new(0, 3.3, 0)
	tip.Parent = tool

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle
	weld.Part1 = tip
	weld.Parent = tip

	tool.Parent = backpack
end

function PlayerHelpers.CreatePadWithLabel(
	parent: Instance,
	name: string,
	position: Vector3,
	size: Vector3,
	color: Color3,
	labelText: string,
	labelColor: Color3?
): (Part, TextLabel)
	local pad = Instance.new("Part")
	pad.Name = name
	pad.Size = size
	pad.Position = position
	pad.Anchored = true
	pad.Material = Enum.Material.Neon
	pad.Color = color
	pad.Parent = parent

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(260, 60)
	gui.StudsOffset = Vector3.new(0, 6, 0)
	gui.AlwaysOnTop = true
	gui.Adornee = pad
	gui.Parent = pad

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = labelText
	label.TextColor3 = labelColor or Color3.fromRGB(255, 255, 255)
	label.Font = Enum.Font.FredokaOne
	label.TextSize = 15
	label.TextStrokeTransparency = 0
	label.Parent = gui

	return pad, label
end

return PlayerHelpers
