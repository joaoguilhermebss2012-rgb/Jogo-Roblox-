--!strict
-- Cliente Master: Seletor Gráfico, HUD, Coleção (Index), Minigame 60fps e Alertas
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local GraphicsController = require(script.Parent:WaitForChild("GraphicsController"))
local sharedFolder = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(sharedFolder:WaitForChild("Remotes"))
local FishDatabase = require(sharedFolder:WaitForChild("FishDatabase"))
local RodDatabase = require(sharedFolder:WaitForChild("RodDatabase"))
local BaitDatabase = require(sharedFolder:WaitForChild("BaitDatabase"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local fishCaughtEvent = Remotes.GetEvent("FishCaughtEvent")
local startFishingEvent = Remotes.GetEvent("StartFishingEvent")
local mythicalAlertEvent = Remotes.GetEvent("MythicalAlertEvent")
local notifyEvent = Remotes.GetEvent("NotifyEvent")
local syncIndexEvent = Remotes.GetEvent("SyncIndexEvent")

local discoveredSet: { [string]: boolean } = {}
local isFishing = false

-- Helper para estilo de painel arredondado
local function applyCardStyle(frame: GuiObject, radius: number, strokeColor: Color3, thickness: number?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = strokeColor
	stroke.Thickness = thickness or 2
	stroke.Parent = frame
	return stroke
end

-- 1. SISTEMA DE TOAST NOTIFICATIONS
local toastGui = Instance.new("ScreenGui")
toastGui.Name = "FishingToastGui"
toastGui.ResetOnSpawn = false
toastGui.DisplayOrder = 50
toastGui.Parent = playerGui

local function showToast(message: string, color: Color3?)
	local toast = Instance.new("Frame")
	toast.Size = UDim2.fromOffset(380, 44)
	toast.AnchorPoint = Vector2.new(0.5, 1)
	toast.Position = UDim2.fromScale(0.5, 0.96)
	toast.BackgroundColor3 = Color3.fromRGB(20, 23, 34)
	toast.Parent = toastGui
	applyCardStyle(toast, 10, color or Color3.fromRGB(0, 220, 255), 1.8)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = message
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 14
	label.TextWrapped = true
	label.Parent = toast

	TweenService:Create(toast, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.fromScale(0.5, 0.88),
	}):Play()

	task.delay(2.8, function()
		if toast.Parent then
			local fade = TweenService:Create(toast, TweenInfo.new(0.25), {
				BackgroundTransparency = 1,
				Position = UDim2.fromScale(0.5, 0.84),
			})
			fade:Play()
			fade.Completed:Connect(function()
				toast:Destroy()
			end)
		end
	end)
end

notifyEvent.OnClientEvent:Connect(function(message: string, color: Color3?)
	showToast(message, color)
end)

-- 2. SELETOR DE GRÁFICOS (Inicial + Reabertura pelo botão ⚙️)
local function openGraphicsSelector()
	if playerGui:FindFirstChild("GraphicsSelectorGui") then
		return
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "GraphicsSelectorGui"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 100
	screenGui.IgnoreGuiInset = true

	local backdrop = Instance.new("Frame")
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.fromRGB(10, 10, 16)
	backdrop.BackgroundTransparency = 0.35
	backdrop.Parent = screenGui

	local mainCard = Instance.new("Frame")
	mainCard.Size = UDim2.fromOffset(450, 325)
	mainCard.AnchorPoint = Vector2.new(0.5, 0.5)
	mainCard.Position = UDim2.fromScale(0.5, 0.5)
	mainCard.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
	mainCard.BorderSizePixel = 0
	mainCard.Parent = backdrop
	applyCardStyle(mainCard, 16, Color3.fromRGB(0, 200, 255), 2)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 48)
	title.Position = UDim2.fromOffset(0, 14)
	title.BackgroundTransparency = 1
	title.Text = "🎣 ESCOLHA SEUS GRÁFICOS"
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.Font = Enum.Font.FredokaOne
	title.TextSize = 24
	title.Parent = mainCard

	local subtitle = Instance.new("TextLabel")
	subtitle.Size = UDim2.new(1, -40, 0, 28)
	subtitle.Position = UDim2.fromOffset(20, 60)
	subtitle.BackgroundTransparency = 1
	subtitle.Text = "Ajuste o visual para o melhor desempenho durante a pescaria"
	subtitle.TextColor3 = Color3.fromRGB(175, 185, 210)
	subtitle.Font = Enum.Font.Gotham
	subtitle.TextSize = 13
	subtitle.Parent = mainCard

	local buttonsFrame = Instance.new("Frame")
	buttonsFrame.Size = UDim2.new(1, -40, 0, 185)
	buttonsFrame.Position = UDim2.fromOffset(20, 102)
	buttonsFrame.BackgroundTransparency = 1
	buttonsFrame.Parent = mainCard

	local uiList = Instance.new("UIListLayout")
	uiList.FillDirection = Enum.FillDirection.Vertical
	uiList.Padding = UDim.new(0, 12)
	uiList.Parent = buttonsFrame

	local options = {
		{ Name = "Low", Label = "🟢 BAIXO (Mobile / Batata - 60 FPS)", Color = Color3.fromRGB(46, 204, 113) },
		{ Name = "Medium", Label = "🟡 MÉDIO (Equilibrado / Padrão)", Color = Color3.fromRGB(241, 196, 15) },
		{ Name = "High", Label = "🔴 ALTO (Ultra / Água Realista)", Color = Color3.fromRGB(0, 200, 255) },
	}

	local function selectQuality(level: GraphicsController.QualityLevel, labelText: string)
		GraphicsController.Apply(level)
		local tween = TweenService:Create(backdrop, TweenInfo.new(0.3), { BackgroundTransparency = 1 })
		TweenService:Create(mainCard, TweenInfo.new(0.3), {
			Position = UDim2.fromScale(0.5, 0.58),
			BackgroundTransparency = 1,
		}):Play()
		tween:Play()
		tween.Completed:Connect(function()
			screenGui:Destroy()
			showToast("⚙️ Gráfico aplicado: " .. labelText, Color3.fromRGB(0, 220, 255))
		end)
	end

	for _, opt in ipairs(options) do
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, 0, 0, 48)
		btn.BackgroundColor3 = Color3.fromRGB(32, 35, 48)
		btn.Text = opt.Label
		btn.TextColor3 = Color3.fromRGB(245, 245, 255)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 13
		btn.AutoButtonColor = false
		btn.Parent = buttonsFrame
		local stroke = applyCardStyle(btn, 10, opt.Color, 1.5)

		btn.MouseEnter:Connect(function()
			TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundColor3 = Color3.fromRGB(45, 50, 70) }):Play()
			stroke.Thickness = 2.5
		end)
		btn.MouseLeave:Connect(function()
			TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundColor3 = Color3.fromRGB(32, 35, 48) }):Play()
			stroke.Thickness = 1.5
		end)
		btn.MouseButton1Click:Connect(function()
			selectQuality(opt.Name :: GraphicsController.QualityLevel, opt.Label)
		end)
	end

	screenGui.Parent = playerGui
end

openGraphicsSelector()

-- 3. HUD COMPACTA (MOCHILA + COLEÇÃO + GRÁFICOS)
local hudGui = Instance.new("ScreenGui")
hudGui.Name = "FishingHudGui"
hudGui.ResetOnSpawn = false
hudGui.DisplayOrder = 10
hudGui.Parent = playerGui

local hudPanel = Instance.new("Frame")
hudPanel.Size = UDim2.fromOffset(195, 190)
hudPanel.Position = UDim2.new(0, 16, 0.5, -95)
hudPanel.BackgroundColor3 = Color3.fromRGB(20, 22, 32)
hudPanel.BackgroundTransparency = 0.12
hudPanel.Parent = hudGui
applyCardStyle(hudPanel, 12, Color3.fromRGB(0, 200, 255), 1.8)

local hudLayout = Instance.new("UIListLayout")
hudLayout.Padding = UDim.new(0, 7)
hudLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
hudLayout.VerticalAlignment = Enum.VerticalAlignment.Center
hudLayout.Parent = hudPanel

local backpackLabel = Instance.new("TextLabel")
backpackLabel.Size = UDim2.new(1, -16, 0, 24)
backpackLabel.BackgroundTransparency = 1
backpackLabel.Text = "🎒 Mochila: 0 peixes"
backpackLabel.TextColor3 = Color3.fromRGB(255, 230, 110)
backpackLabel.Font = Enum.Font.FredokaOne
backpackLabel.TextSize = 14
backpackLabel.Parent = hudPanel

local baitLabel = Instance.new("TextLabel")
baitLabel.Size = UDim2.new(1, -16, 0, 22)
baitLabel.BackgroundTransparency = 1
baitLabel.Text = "🪱 Isca: Nenhuma"
baitLabel.TextColor3 = Color3.fromRGB(160, 225, 255)
baitLabel.Font = Enum.Font.GothamBold
baitLabel.TextSize = 12
baitLabel.Parent = hudPanel

local rebirthLabel = Instance.new("TextLabel")
rebirthLabel.Size = UDim2.new(1, -16, 0, 22)
rebirthLabel.BackgroundTransparency = 1
rebirthLabel.Text = "⭐ Multiplicador: 1.0x"
rebirthLabel.TextColor3 = Color3.fromRGB(255, 145, 235)
rebirthLabel.Font = Enum.Font.GothamBold
rebirthLabel.TextSize = 12
rebirthLabel.Parent = hudPanel

local indexBtn = Instance.new("TextButton")
indexBtn.Size = UDim2.new(1, -20, 0, 34)
indexBtn.BackgroundColor3 = Color3.fromRGB(45, 95, 220)
indexBtn.Text = "📖 Coleção (0/" .. #FishDatabase.Ordered .. ")"
indexBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
indexBtn.Font = Enum.Font.FredokaOne
indexBtn.TextSize = 14
indexBtn.Parent = hudPanel
applyCardStyle(indexBtn, 8, Color3.fromRGB(110, 170, 255), 1.2)

local gfxBtn = Instance.new("TextButton")
gfxBtn.Size = UDim2.new(1, -20, 0, 32)
gfxBtn.BackgroundColor3 = Color3.fromRGB(40, 44, 60)
gfxBtn.Text = "⚙️ Gráficos"
gfxBtn.TextColor3 = Color3.fromRGB(220, 230, 255)
gfxBtn.Font = Enum.Font.GothamBold
gfxBtn.TextSize = 13
gfxBtn.Parent = hudPanel
applyCardStyle(gfxBtn, 8, Color3.fromRGB(120, 130, 160), 1.2)

gfxBtn.MouseButton1Click:Connect(openGraphicsSelector)

-- Atualiza isca e multiplicador de rebirth em tempo real
local function updateBaitHud()
	local baitId = player:GetAttribute("ActiveBait")
	local charges = player:GetAttribute("BaitCharges")
	if typeof(baitId) == "string" and typeof(charges) == "number" and charges > 0 and BaitDatabase.ById[baitId] then
		baitLabel.Text = string.format("%s (%dx)", BaitDatabase.ById[baitId].Name, charges)
	else
		baitLabel.Text = "🪱 Isca: Nenhuma"
	end
end
player:GetAttributeChangedSignal("ActiveBait"):Connect(updateBaitHud)
player:GetAttributeChangedSignal("BaitCharges"):Connect(updateBaitHud)
updateBaitHud()

task.spawn(function()
	local ls = player:WaitForChild("leaderstats", 15)
	local rebirths = ls and ls:WaitForChild("Rebirths", 10)
	if rebirths and rebirths:IsA("IntValue") then
		local function updateRebirth()
			rebirthLabel.Text = string.format("⭐ Multiplicador: %.1fx", 1 + rebirths.Value * 0.5)
		end
		rebirths.Changed:Connect(updateRebirth)
		updateRebirth()
	end
end)

-- Atualiza contador da mochila em tempo real
task.spawn(function()
	local inv = player:WaitForChild("FishInventory", 15)
	if not inv then
		return
	end
	local function updateCount()
		backpackLabel.Text = string.format("🎒 Mochila: %d peixe(s)", #inv:GetChildren())
	end
	inv.ChildAdded:Connect(updateCount)
	inv.ChildRemoved:Connect(updateCount)
	updateCount()
end)

-- 4. MENU DA COLEÇÃO (INDEX / POKEDEX DE PEIXES MEMES)
local function toggleIndexModal()
	local existing = playerGui:FindFirstChild("FishIndexGui")
	if existing then
		existing:Destroy()
		return
	end

	local modalGui = Instance.new("ScreenGui")
	modalGui.Name = "FishIndexGui"
	modalGui.ResetOnSpawn = false
	modalGui.DisplayOrder = 40
	modalGui.Parent = playerGui

	local card = Instance.new("Frame")
	card.Size = UDim2.fromOffset(480, 390)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.BackgroundColor3 = Color3.fromRGB(20, 22, 33)
	card.Parent = modalGui
	applyCardStyle(card, 16, Color3.fromRGB(255, 215, 0), 2)

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, -50, 0, 46)
	header.Position = UDim2.fromOffset(16, 8)
	header.BackgroundTransparency = 1
	header.Text = "📖 COLEÇÃO DE PEIXES MEMES"
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.TextColor3 = Color3.fromRGB(255, 230, 100)
	header.Font = Enum.Font.FredokaOne
	header.TextSize = 20
	header.Parent = card

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.fromOffset(34, 34)
	closeBtn.Position = UDim2.new(1, -44, 0, 12)
	closeBtn.BackgroundColor3 = Color3.fromRGB(210, 60, 70)
	closeBtn.Text = "✕"
	closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = 16
	closeBtn.Parent = card
	applyCardStyle(closeBtn, 8, Color3.fromRGB(255, 130, 130), 1)
	closeBtn.MouseButton1Click:Connect(function()
		modalGui:Destroy()
	end)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -28, 1, -68)
	scroll.Position = UDim2.fromOffset(14, 56)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.CanvasSize = UDim2.fromOffset(0, #FishDatabase.Ordered * 74)
	scroll.ScrollBarThickness = 6
	scroll.Parent = card

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.Parent = scroll

	for _, fish in ipairs(FishDatabase.Ordered) do
		local unlocked = discoveredSet[fish.Id] == true
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -10, 0, 64)
		row.BackgroundColor3 = if unlocked then Color3.fromRGB(30, 35, 50) else Color3.fromRGB(24, 24, 30)
		row.Parent = scroll
		applyCardStyle(row, 10, if unlocked then fish.Color else Color3.fromRGB(70, 70, 85), 1.5)

		local titleLbl = Instance.new("TextLabel")
		titleLbl.Size = UDim2.new(1, -16, 0, 28)
		titleLbl.Position = UDim2.fromOffset(10, 6)
		titleLbl.BackgroundTransparency = 1
		titleLbl.TextXAlignment = Enum.TextXAlignment.Left
		titleLbl.Font = Enum.Font.FredokaOne
		titleLbl.TextSize = 15
		titleLbl.TextColor3 = if unlocked then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(130, 135, 150)
		titleLbl.Text = if unlocked
			then string.format("%s  [%s]  •  💰 R$ %d  •  🫧 +R$ %d/s", fish.Name, fish.Rarity, fish.Price, fish.Income)
			else string.format("🔒 ??? (%s)  •  Ainda não pescado", fish.Rarity)
		titleLbl.Parent = row

		local descLbl = Instance.new("TextLabel")
		descLbl.Size = UDim2.new(1, -16, 0, 22)
		descLbl.Position = UDim2.fromOffset(10, 36)
		descLbl.BackgroundTransparency = 1
		descLbl.TextXAlignment = Enum.TextXAlignment.Left
		descLbl.Font = Enum.Font.Gotham
		descLbl.TextSize = 12
		descLbl.TextColor3 = if unlocked then Color3.fromRGB(185, 200, 225) else Color3.fromRGB(100, 105, 120)
		descLbl.Text = if unlocked then fish.Description else "Pesque no Lago ou na Ilha Secreta para desbloquear!"
		descLbl.Parent = row
	end
end

indexBtn.MouseButton1Click:Connect(toggleIndexModal)

syncIndexEvent.OnClientEvent:Connect(function(ids: { string })
	table.clear(discoveredSet)
	local count = 0
	for _, id in ipairs(ids) do
		discoveredSet[id] = true
		count += 1
	end
	indexBtn.Text = string.format("📖 Coleção (%d/%d)", count, #FishDatabase.Ordered)
end)

-- 5. ALERTA GLOBAL DE SORTE RNG
mythicalAlertEvent.OnClientEvent:Connect(function(luckyPlayerName: string, fishName: string, rarity: string)
	local alertGui = playerGui:FindFirstChild("GlobalAlertGui") or Instance.new("ScreenGui")
	alertGui.Name = "GlobalAlertGui"
	alertGui.DisplayOrder = 90
	alertGui.Parent = playerGui

	local banner = Instance.new("Frame")
	banner.Size = UDim2.fromOffset(500, 70)
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.fromScale(0.5, -0.15)
	banner.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
	banner.Parent = alertGui
	applyCardStyle(banner, 14, Color3.fromRGB(255, 0, 110), 3)

	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Text = string.format("⚡ SORTE GLOBAL! ⚡\n%s acabou de pescar [%s] (%s)!", luckyPlayerName, fishName, rarity)
	text.TextColor3 = Color3.fromRGB(255, 230, 0)
	text.Font = Enum.Font.FredokaOne
	text.TextSize = 16
	text.TextStrokeTransparency = 0
	text.Parent = banner

	TweenService:Create(banner, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.fromScale(0.5, 0.04),
	}):Play()

	task.delay(4.5, function()
		if banner.Parent then
			local tween = TweenService:Create(banner, TweenInfo.new(0.4), { Position = UDim2.fromScale(0.5, -0.15) })
			tween:Play()
			tween.Completed:Connect(function()
				banner:Destroy()
			end)
		end
	end)
end)

-- 6. NOTIFICAÇÃO PESSOAL DE CAPTURA
fishCaughtEvent.OnClientEvent:Connect(function(fishName: string, rarity: string, price: number, weight: number, income: number)
	local screenGui = playerGui:FindFirstChild("CatchCardGui")
	if screenGui then
		screenGui:Destroy()
	end

	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "CatchCardGui"
	screenGui.DisplayOrder = 30
	screenGui.Parent = playerGui

	local card = Instance.new("Frame")
	card.Size = UDim2.fromOffset(390, 116)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.05)
	card.BackgroundColor3 = Color3.fromRGB(22, 25, 36)
	card.Parent = screenGui
	applyCardStyle(card, 14, Color3.fromRGB(0, 220, 255), 2)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = string.format(
		"🎣 FISGADO COM SUCESSO!\n%s (%s)\n⚖️ %d kg  |  💰 Venda: R$ %d  |  🫧 Aquário: +R$ %d/s",
		fishName,
		rarity,
		weight,
		price,
		income or 5
	)
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.Font = Enum.Font.FredokaOne
	label.TextSize = 14
	label.TextWrapped = true
	label.Parent = card

	TweenService:Create(card, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.fromScale(0.5, 0.22),
	}):Play()

	task.delay(3.5, function()
		if card.Parent then
			local fade = TweenService:Create(card, TweenInfo.new(0.3), { BackgroundTransparency = 1 })
			fade:Play()
			fade.Completed:Connect(function()
				screenGui:Destroy()
			end)
		end
	end)
end)

-- 7. MINIGAME INTERATIVO DE PESCA (60 FPS)
local function isPlayerNearWaterClient(): boolean
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return false
	end
	if hrp.Position.Z >= 45 then
		return true
	end
	local expansion = Workspace:FindFirstChild("FishingExpansion")
	if expansion then
		for _, name in ipairs({ "LakeWater", "SecretLakeWater" }) do
			local lake = expansion:FindFirstChild(name)
			if lake and lake:IsA("BasePart") then
				if (hrp.Position - lake.Position).Magnitude <= (math.max(lake.Size.X, lake.Size.Z) * 0.65) then
					return true
				end
			end
		end
	end
	return false
end

local function createCastVisual(tool: Tool): (() -> (), BasePart?)
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	local rodTip = tool:FindFirstChild("Tip") or tool:FindFirstChild("Handle")
	if not hrp or not hrp:IsA("BasePart") or not rodTip or not rodTip:IsA("BasePart") then
		return function() end, nil
	end

	local tipAtt = Instance.new("Attachment")
	tipAtt.Name = "FishingLineStart"
	tipAtt.Parent = rodTip

	local bobber = Instance.new("Part")
	bobber.Name = "ClientFishingBobber"
	bobber.Shape = Enum.PartType.Ball
	bobber.Size = Vector3.new(0.8, 0.8, 0.8)
	bobber.Color = Color3.fromRGB(255, 60, 60)
	bobber.Material = Enum.Material.Neon
	bobber.Anchored = true
	bobber.CanCollide = false
	bobber.Position = hrp.Position + hrp.CFrame.LookVector * 14 + Vector3.new(0, -1.5, 0)
	bobber.Parent = Workspace

	local bobberAtt = Instance.new("Attachment")
	bobberAtt.Parent = bobber

	local beam = Instance.new("Beam")
	beam.Attachment0 = tipAtt
	beam.Attachment1 = bobberAtt
	beam.Width0 = 0.08
	beam.Width1 = 0.08
	beam.Color = ColorSequence.new(Color3.fromRGB(230, 245, 255))
	beam.FaceCamera = true
	beam.Parent = bobber

	local function cleanup()
		if tipAtt.Parent then
			tipAtt:Destroy()
		end
		if bobber.Parent then
			bobber:Destroy()
		end
	end

	return cleanup, bobber
end

local function startFishingMinigame(tool: Tool)
	if isFishing then
		return
	end
	if not isPlayerNearWaterClient() then
		showToast("🌊 Chegue perto do Lago ou da Ilha Secreta para pescar!", Color3.fromRGB(80, 200, 255))
		return
	end

	isFishing = true
	local cleanupCast, bobber = createCastVisual(tool)
	local baseBobberPos = if bobber then bobber.Position else Vector3.zero

	local rodData = RodDatabase.GetByToolName(tool.Name)
	local zoneHeightScale = math.clamp(0.28 * rodData.ZoneScale, 0.25, 0.45)

	local minigameGui = Instance.new("ScreenGui")
	minigameGui.Name = "FishingMinigameGui"
	minigameGui.DisplayOrder = 60
	minigameGui.Parent = playerGui

	local barBackground = Instance.new("Frame")
	barBackground.Size = UDim2.fromOffset(58, 260)
	barBackground.AnchorPoint = Vector2.new(0.5, 0.5)
	barBackground.Position = UDim2.fromScale(0.65, 0.5)
	barBackground.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
	barBackground.Parent = minigameGui
	applyCardStyle(barBackground, 12, Color3.fromRGB(0, 220, 255), 2)

	-- Barra lateral de progresso
	local progressBg = Instance.new("Frame")
	progressBg.Size = UDim2.fromOffset(12, 260)
	progressBg.Position = UDim2.new(1, 10, 0, 0)
	progressBg.BackgroundColor3 = Color3.fromRGB(25, 28, 38)
	progressBg.Parent = barBackground
	applyCardStyle(progressBg, 6, Color3.fromRGB(80, 90, 120), 1)

	local progressFill = Instance.new("Frame")
	progressFill.Size = UDim2.fromScale(1, 0)
	progressFill.AnchorPoint = Vector2.new(0, 1)
	progressFill.Position = UDim2.fromScale(0, 1)
	progressFill.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
	progressFill.Parent = progressBg
	Instance.new("UICorner", progressFill).CornerRadius = UDim.new(0, 6)

	-- Zona Verde Alvo
	local greenZone = Instance.new("Frame")
	greenZone.Size = UDim2.new(1, -8, zoneHeightScale, 0)
	greenZone.Position = UDim2.new(0, 4, 0.35, 0)
	greenZone.BackgroundColor3 = Color3.fromRGB(46, 204, 113)
	greenZone.Parent = barBackground
	Instance.new("UICorner", greenZone).CornerRadius = UDim.new(0, 6)

	-- Anzol do Jogador
	local hook = Instance.new("Frame")
	hook.Size = UDim2.new(1, -12, 0, 18)
	hook.Position = UDim2.new(0, 6, 0.75, 0)
	hook.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	hook.Parent = barBackground
	Instance.new("UICorner", hook).CornerRadius = UDim.new(0, 4)

	local helpLabel = Instance.new("TextLabel")
	helpLabel.Size = UDim2.fromOffset(230, 32)
	helpLabel.AnchorPoint = Vector2.new(0.5, 0)
	helpLabel.Position = UDim2.fromScale(0.5, 1.04)
	helpLabel.BackgroundTransparency = 1
	helpLabel.Text = "CLIQUE / TOQUE / ESPAÇO PARA PUXAR!"
	helpLabel.TextColor3 = Color3.fromRGB(255, 230, 60)
	helpLabel.Font = Enum.Font.FredokaOne
	helpLabel.TextSize = 13
	helpLabel.TextStrokeTransparency = 0
	helpLabel.Parent = barBackground

	local hookY = 0.6
	local velocity = 0
	local progress = 0.25
	local zoneY = 0.35
	local zoneDir = 1

	local inputConn = UserInputService.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.Space
		then
			velocity = -0.95
		end
	end)

	local renderConn: RBXScriptConnection
	local elapsed = 0
	renderConn = RunService.RenderStepped:Connect(function(dt)
		if not minigameGui.Parent then
			renderConn:Disconnect()
			inputConn:Disconnect()
			cleanupCast()
			isFishing = false
			return
		end

		elapsed += dt
		if bobber and bobber.Parent then
			bobber.Position = baseBobberPos + Vector3.new(0, math.sin(elapsed * 8) * 0.25, 0)
		end
		-- Movimento suave da área verde
		zoneY += zoneDir * dt * 0.28
		if zoneY <= 0.05 then
			zoneY = 0.05
			zoneDir = 1
		elseif zoneY + zoneHeightScale >= 0.95 then
			zoneY = 0.95 - zoneHeightScale
			zoneDir = -1
		end
		greenZone.Position = UDim2.new(0, 4, zoneY, 0)

		-- Física simples do anzol
		velocity = math.clamp(velocity + dt * 2.1, -1.2, 1.1)
		hookY = math.clamp(hookY + velocity * dt, 0.02, 0.92)
		hook.Position = UDim2.new(0, 6, hookY, 0)

		-- Checa se o anzol está dentro da zona verde
		local inZone = (hookY >= zoneY - 0.03) and (hookY <= zoneY + zoneHeightScale + 0.02)
		if inZone then
			progress = math.clamp(progress + dt * 0.55, 0, 1)
		else
			progress = math.clamp(progress - dt * 0.22, 0, 1)
		end
		progressFill.Size = UDim2.fromScale(1, progress)

		if progress >= 1 then
			renderConn:Disconnect()
			inputConn:Disconnect()
			cleanupCast()
			minigameGui:Destroy()
			isFishing = false
			startFishingEvent:FireServer()
		elseif progress <= 0 or elapsed >= 8 then
			renderConn:Disconnect()
			inputConn:Disconnect()
			cleanupCast()
			minigameGui:Destroy()
			isFishing = false
			showToast("💨 O peixe escapou! Clique mais rápido na barra verde!", Color3.fromRGB(255, 90, 90))
		end
	end)
end

local function hookTool(child: Instance)
	if child:IsA("Tool") and (child:GetAttribute("RodId") or child.Name:find("Vara")) then
		if child:GetAttribute("ClientBound") then
			return
		end
		child:SetAttribute("ClientBound", true)
		child.Activated:Connect(function()
			startFishingMinigame(child)
		end)
	end
end

local function bindRod(character: Model)
	character.ChildAdded:Connect(hookTool)
	for _, child in ipairs(character:GetChildren()) do
		hookTool(child)
	end
end

if player.Character then
	bindRod(player.Character)
end
player.CharacterAdded:Connect(bindRod)
