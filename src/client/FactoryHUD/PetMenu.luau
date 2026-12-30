--!strict

local Theme = require(script.Parent.FactoryTheme)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Catalog = require(ReplicatedStorage.FactoryShared.PetCatalog)
local Stats = require(ReplicatedStorage.FactoryShared.UpgradeCatalog).Stats
local Presentation = require(ReplicatedStorage.FactoryShared.PresentationAssets)
local Models = require(script.Parent.PetModels)
local Focus = require(script.Parent.MenuFocus)

local Menu = {}
local cream = Color3.fromRGB(255, 237, 198)
local navy = Color3.fromRGB(24, 43, 62)
local steel = Color3.fromRGB(48, 79, 104)

local function button(parent: Instance, text: string, width: number): TextButton
	local item = Instance.new("TextButton")
	item.Size, item.Text, item.BackgroundColor3 = UDim2.fromOffset(width, 30), text, steel
	item.Font, item.TextColor3, item.TextSize = Enum.Font.GothamBold, cream, 13
	item.Parent = parent
	Theme.button(item)
	return item
end

local function label(parent: Instance, text: string, size: UDim2): TextLabel
	local item = Instance.new("TextLabel")
	item.Size, item.Text, item.BackgroundTransparency = size, text, 1
	item.Font, item.TextColor3, item.TextSize = Enum.Font.GothamBold, cream, 14
	item.TextWrapped, item.Parent = true, parent
	return item
end

local function petCard(parent: Instance, key: string, width: number, height: number): Frame
	local tier, rarity, level = Catalog.decode(key)
	assert(tier and rarity and level)
	local data = Catalog.Rarities[rarity]
	local card = Instance.new("Frame")
	card.Size, card.BackgroundColor3, card.Parent = UDim2.fromOffset(width, height), navy:Lerp(data.color, 0.26), parent
	Theme.panel(card)
	local border = Instance.new("UIStroke")
	border.Color, border.Thickness, border.Parent = data.color, if rarity >= 5 then 3 else 1, card
	local renderArea = Instance.new("Frame")
	renderArea.Size, renderArea.BackgroundTransparency, renderArea.Parent = UDim2.new(1, 0, 1, -40), 1, card
	Models.preview(renderArea, Models.pet(tier, rarity, level))
	local caption = label(card, Catalog.name(tier, rarity) .. "\n" .. data.name .. " · E" .. level, UDim2.new(1, 0, 0, 40))
	caption.Position, caption.TextColor3 = UDim2.new(0, 0, 1, -40), data.color
	return card
end

local function buffText(tier: number, rarity: number, level: number): string
	local result = {}
	for stat, value in Catalog.buffs(tier, rarity, level) do
		table.insert(result, string.format("%s +%g%s", Stats[stat].label, value, Stats[stat].unit))
	end
	table.sort(result)
	return table.concat(result, "\n")
end

local function revealEffects(parent: Frame, rarity: number, color: Color3)
	if rarity < 2 then return end
	local count = if rarity >= 5 then 12 else rarity + 2
	for index = 1, count do
		local angle = index * math.pi * 2 / count
		local spark = Instance.new("Frame")
		spark.Size = if rarity >= 5 then UDim2.fromOffset(52, 5) else UDim2.fromOffset(6, 6)
		spark.AnchorPoint, spark.Position, spark.Rotation = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), math.deg(angle)
		spark.BorderSizePixel, spark.BackgroundColor3, spark.Parent = 0, color:Lerp(cream, index % 3 / 3), parent
		TweenService:Create(spark, TweenInfo.new(0.75, Enum.EasingStyle.Quart), {
			Position = UDim2.fromScale(0.5 + math.cos(angle) * 0.34, 0.5 + math.sin(angle) * 0.34),
			Rotation = spark.Rotation + (if rarity >= 5 then 34 else 0),
			BackgroundTransparency = 1,
		}):Play()
		Debris:AddItem(spark, 0.8)
	end
	local sound = Presentation.sound(parent, "PetReveal" .. Catalog.Rarities[rarity].name, 0.22)
		or Presentation.sound(parent, "Sale", 0.17)
	if sound then sound.PlaybackSpeed = 0.8 + rarity * 0.09; sound:Play() end
end

function Menu.mount(gui: ScreenGui, playerGui: PlayerGui, player: Player)
	local remote = ReplicatedStorage:WaitForChild("FactoryPets") :: RemoteEvent
	local open = button(gui, "Pets", 92)
	open.Position = UDim2.new(0, 16, 1, -246)
	local screen = Instance.new("ScreenGui")
	screen.Name, screen.DisplayOrder, screen.ResetOnSpawn = "FactoryPetMenu", gui.DisplayOrder + 1, false
	screen.Enabled, screen.Parent = false, playerGui
	local panel = Instance.new("Frame")
	panel.Size, panel.Position, panel.AnchorPoint = UDim2.fromScale(0.92, 0.88), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5)
	panel.BackgroundColor3, panel.Parent = navy, screen
	Theme.panel(panel)
	local title = label(panel, "PETS", UDim2.new(1, -185, 0, 34))
	title.Position = UDim2.fromOffset(12, 4)
	local close = button(panel, "Close", 70)
	close.Position, close.Modal = UDim2.new(1, -78, 0, 6), true
	local sort = button(panel, "Sort: rarity", 98)
	sort.Position = UDim2.fromOffset(8, 43)
	local best = button(panel, "Equip best", 91)
	best.Position = UDim2.fromOffset(110, 43)
	local hide = button(panel, "Hide other pets", 118)
	hide.Position = UDim2.fromOffset(205, 43)
	local search = Instance.new("TextBox")
	search.Size, search.Position, search.PlaceholderText = UDim2.new(1, -339, 0, 30), UDim2.fromOffset(331, 43), "Search pets"
	search.BackgroundColor3, search.TextColor3, search.Text, search.ClearTextOnFocus = steel, cream, "", false
	search.Parent = panel
	local inventory = Instance.new("ScrollingFrame")
	inventory.Size, inventory.Position = UDim2.new(0.56, -16, 1, -118), UDim2.fromOffset(9, 81)
	inventory.BackgroundColor3, inventory.BorderSizePixel = Color3.fromRGB(19, 36, 53), 0
	inventory.CanvasSize, inventory.AutomaticCanvasSize, inventory.Parent = UDim2.fromOffset(0, 0), Enum.AutomaticSize.Y, panel
	local grid = Instance.new("UIGridLayout")
	grid.CellSize, grid.CellPadding, grid.Parent = UDim2.fromOffset(115, 151), UDim2.fromOffset(7, 8), inventory
	local details = Instance.new("ScrollingFrame")
	details.Size, details.Position = UDim2.new(0.44, -14, 1, -118), UDim2.new(0.56, 4, 0, 81)
	details.CanvasSize, details.AutomaticCanvasSize = UDim2.fromOffset(0, 0), Enum.AutomaticSize.Y
	details.BackgroundTransparency, details.Parent = 1, panel
	local layout = Instance.new("UIListLayout")
	layout.Padding, layout.Parent = UDim.new(0, 6), details
	local status = label(panel, "", UDim2.new(1, -126, 0, 30))
	status.Position = UDim2.new(0, 8, 1, -32)
	local nextPage = button(panel, "Page 1 / 1", 106)
	nextPage.Position = UDim2.new(1, -114, 1, -33)
	local toast = label(gui, "", UDim2.new(0.65, 0, 0, 46))
	toast.AnchorPoint, toast.Position = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.07)
	toast.BackgroundColor3, toast.BackgroundTransparency, toast.Visible = navy, 0.14, false
	local function notify(message: string)
		status.Text, toast.Text, toast.Visible = message, message, true
		task.delay(4, function() if toast.Text == message then toast.Visible = false end end)
	end
	local function resize()
		local narrow = panel.AbsoluteSize.X < 465
		hide.Position = if narrow then UDim2.fromOffset(8, 76) else UDim2.fromOffset(205, 43)
		search.Position = if narrow then UDim2.fromOffset(132, 76) else UDim2.fromOffset(331, 43)
		search.Size = UDim2.new(1, if narrow then -140 else -339, 0, 30)
		local top = if narrow then 113 else 81
		inventory.Position = UDim2.fromOffset(9, top)
		inventory.Size = UDim2.new(0.56, -16, 1, -top - 37)
		details.Position = UDim2.new(0.56, 4, 0, top)
		details.Size = UDim2.new(0.44, -14, 1, -top - 37)
	end
	panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()
	local selected: string? = nil
	local sortMode, page, pageCount = 1, 1, 1
	local pageSize = 15
	local modes = { "rarity", "evolution", "category" }
	local overlay: Frame? = nil
	local pending = false

	local function read()
		local value = player:GetAttribute("PetInventory")
		if typeof(value) ~= "string" then return { stacks = {}, crates = {} } end
		local ok, data = pcall(HttpService.JSONDecode, HttpService, value)
		return if ok then data else { stacks = {}, crates = {} }
	end

	local function dismiss()
		if overlay then overlay:Destroy(); overlay = nil end
	end

	local function showOverlay(): Frame
		dismiss()
		local layer = Instance.new("Frame")
		layer.Size, layer.BackgroundColor3, layer.Parent = UDim2.fromScale(1, 1), navy, screen
		overlay = layer
		return layer
	end

	local function chooseCrate(tier: number)
		if pending then return end
		local layer = showOverlay()
		local heading = label(layer, Catalog.crateName(tier), UDim2.new(1, 0, 0, 44))
		heading.TextSize = 24
		local window = Instance.new("Frame")
		window.Size, window.Position, window.BackgroundTransparency, window.Parent = UDim2.fromScale(0.65, 0.44), UDim2.fromScale(0.175, 0.09), 1, layer
		Models.preview(window, Models.crate())
		local odds = {}
		local total = 0
		for _, rarity in Catalog.Rarities do total += rarity.weight end
		for index, rarity in Catalog.Rarities do
			table.insert(odds, string.format("%s   %s   %g%%", rarity.name, Catalog.name(tier, index), rarity.weight / total * 100))
		end
		local pool = label(layer, table.concat(odds, "\n"), UDim2.fromScale(0.9, 0.31))
		pool.Position = UDim2.fromScale(0.05, 0.51)
		local go = button(layer, "Open earned crate", 160)
		go.AnchorPoint, go.Position = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.84)
		local back = button(layer, "Back", 100)
		back.AnchorPoint, back.Position = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.91)
		back.Activated:Connect(dismiss)
		go.Activated:Connect(function()
			if pending then return end
			pending, go.Text = true, "Opening…"
			remote:FireServer("Open", tostring(tier))
			task.delay(5, function()
				if pending and overlay == layer then pending, go.Text = false, "Open earned crate" end
			end)
		end)
	end

	local function refresh()
		if not screen.Enabled then return end
		local data = read()
		for _, item in inventory:GetChildren() do if item ~= grid then item:Destroy() end end
		for _, item in details:GetChildren() do if item ~= layout then item:Destroy() end end
		local keys, used = {}, 0
		for key, stack in data.stacks do
			used += stack.equipped
			local tier, rarity = Catalog.decode(key)
			if tier and rarity and Catalog.name(tier, rarity):lower():find(search.Text:lower(), 1, true) then table.insert(keys, key) end
		end
		title.Text = string.format("PETS   ·   %d / %d equipped", used, player:GetAttribute("PetSlots") :: number? or Catalog.Slots)
		table.sort(keys, function(a, b)
			local at, ar, ae = Catalog.decode(a)
			local bt, br, be = Catalog.decode(b)
			if data.stacks[a].favorite ~= data.stacks[b].favorite then return data.stacks[a].favorite end
			if sortMode == 2 and ae ~= be then return (ae or 0) > (be or 0) end
			if sortMode == 3 and at ~= bt then return Catalog.specialty(at or 1) < Catalog.specialty(bt or 1) end
			if ar ~= br then return (ar or 0) > (br or 0) end
			return a < b
		end)
		pageCount = math.max(1, math.ceil(#keys / pageSize))
		page = math.min(page, pageCount)
		nextPage.Text = string.format("Page %d / %d", page, pageCount)
		for index = (page - 1) * pageSize + 1, math.min(page * pageSize, #keys) do
			local key = keys[index]
			local card = petCard(inventory, key, 115, 151)
			card.LayoutOrder = index
			local stack = data.stacks[key]
			local pick = button(card, string.format("×%d%s", stack.count, if stack.equipped > 0 then " · Equipped" else ""), 115)
			pick.Size, pick.BackgroundTransparency = UDim2.fromScale(1, 1), 1
			pick.TextYAlignment, pick.ZIndex = Enum.TextYAlignment.Top, 4
			pick.Activated:Connect(function() selected = key; refresh() end)
		end
		if #keys == 0 then label(inventory, "Earn pets from rare slime crates.", UDim2.fromOffset(115, 151)) end
		local tier, rarity, level = Catalog.decode(selected)
		local stack = if selected then data.stacks[selected] else nil
		if tier and rarity and level and stack and selected then
			local key = selected
			petCard(details, key, 145, 138)
			local buffs = label(details, buffText(tier, rarity, level), UDim2.new(1, -8, 0, 85))
			buffs.TextXAlignment = Enum.TextXAlignment.Left
			for _, action in { "Equip", "Unequip", "Lock", "Favorite" } do
				local caption = if action == "Lock" and stack.locked then "Unlock"
					elseif action == "Favorite" and stack.favorite then "Unfavorite" else action
				button(details, caption, 120).Activated:Connect(function() remote:FireServer(action, key) end)
			end
			local cost = Catalog.EvolutionCosts[level + 1]
			if cost then
				local nextKey = Catalog.key(tier, rarity, level + 1)
				local eligible = not stack.locked and stack.count - stack.equipped >= cost
				label(details, string.format("Evolution · %d / %d available%s", stack.count - stack.equipped, cost,
					if stack.locked then " · Locked" else ""), UDim2.new(1, -8, 0, 35))
				petCard(details, nextKey, 145, 138)
				label(details, buffText(tier, rarity, level + 1), UDim2.new(1, -8, 0, 85))
				local evolve = button(details, if eligible then "Review evolution" else "Evolution locked", 145)
				evolve.Active = eligible
				local confirming = false
				evolve.Activated:Connect(function()
					if not eligible then return end
					if confirming then remote:FireServer("Evolve", key)
					else
						confirming = true
						evolve.Text = string.format("Consume %d copies", cost)
					end
				end)
			end
		end
		for tierIndex in Catalog.Tiers do
			local count = data.crates[tostring(tierIndex)] or 0
			if count > 0 then
				local crateButton = button(details, Catalog.crateName(tierIndex) .. " ×" .. count, 172)
				crateButton.Activated:Connect(function() chooseCrate(tierIndex) end)
			end
		end
	end

	local function reveal(key: string)
		local tier, rarity = Catalog.decode(key)
		if not tier or not rarity then return end
		local layer = showOverlay()
		local opening = label(layer, Catalog.crateName(tier), UDim2.new(1, 0, 0, 46))
		opening.TextSize = 24
		local crateArea = Instance.new("Frame")
		crateArea.Size, crateArea.Position = UDim2.fromScale(0.65, 0.60), UDim2.fromScale(0.175, 0.17)
		crateArea.BackgroundTransparency, crateArea.Parent = 1, layer
		local crate = Models.crate()
		Models.preview(crateArea, crate)
		local lid = crate:FindFirstChild("Lid")
		if lid and lid:IsA("BasePart") then
			TweenService:Create(lid, TweenInfo.new(0.55, Enum.EasingStyle.Back), {
				CFrame = lid.CFrame * CFrame.new(0, 0.35, 0.15) * CFrame.Angles(-0.75, 0, 0),
			}):Play()
		end
		local winning = 29
		local cardWidth, spacing = 120, 8
		local roll = Random.new()
		local top = label(layer, "Crate opened · scrolling cards are reward-pool previews", UDim2.new(1, 0, 0, 36))
		top.Position, top.Visible = UDim2.fromScale(0, 0.20), false
		local clip = Instance.new("Frame")
		clip.Size, clip.Position, clip.ClipsDescendants = UDim2.new(0.92, 0, 0, 155), UDim2.fromScale(0.04, 0.35), true
		clip.Visible = false
		clip.BackgroundColor3, clip.Parent = Color3.fromRGB(15, 27, 44), layer
		local track = Instance.new("Frame")
		track.Size, track.Position, track.BackgroundTransparency, track.Parent = UDim2.fromOffset(1, 146), UDim2.new(0.5, -cardWidth / 2, 0, 4), 1, clip
		for index = 1, winning + 3 do
			local preview = if index == winning then key else Catalog.key(tier, Catalog.roll(roll), 0)
			local card = petCard(track, preview, cardWidth, 144)
			card.Position = UDim2.fromOffset((index - 1) * (cardWidth + spacing), 1)
		end
		local mark = Instance.new("Frame")
		mark.Size, mark.Position, mark.BackgroundColor3, mark.ZIndex = UDim2.new(0, 3, 1, 0), UDim2.fromScale(0.5, 0), cream, 6
		mark.Parent = clip
		local skip = button(layer, "Skip", 100)
		skip.Position = UDim2.new(0.5, -50, 0.82, 0)
		local shown = false
		local tween = TweenService:Create(track, TweenInfo.new(4.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, -cardWidth / 2 - (winning - 1) * (cardWidth + spacing), 0, 4),
		})
		local lastIndex = -1
		track:GetPropertyChangedSignal("Position"):Connect(function()
			local near = math.floor((-track.Position.X.Offset - cardWidth / 2) / (cardWidth + spacing))
			if near == lastIndex or shown then return end
			lastIndex = near
			local sound = Presentation.sound(layer, "PetCrateTick", 0.10) or Presentation.sound(layer, "Sale", 0.09)
			if sound then sound:Play() end
		end)
		local function finish()
			if shown or overlay ~= layer then return end
			shown = true
			tween:Cancel()
			local winner = showOverlay()
			local data = Catalog.Rarities[rarity]
			winner.BackgroundColor3 = navy:Lerp(data.color, 0.34)
			revealEffects(winner, rarity, data.color)
			local headline = label(winner, string.upper(data.name), UDim2.new(1, 0, 0, 55))
			headline.Position, headline.TextSize, headline.TextColor3 = UDim2.fromScale(0, 0.13), if rarity >= 5 then 39 else 28, data.color
			local card = petCard(winner, key, 220, 230)
			card.AnchorPoint, card.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.50)
			local scale = Instance.new("UIScale")
			scale.Scale, scale.Parent = if rarity >= 5 then 0.5 else 0.81, card
			TweenService:Create(scale, TweenInfo.new(0.42, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			local continue = button(winner, "View inventory", 150)
			continue.Position = UDim2.new(0.5, -75, 0.83, 0)
			continue.Activated:Connect(function() selected = key; dismiss(); refresh() end)
			local exit = button(winner, "Close", 88)
			exit.Position = UDim2.new(0.5, -44, 0.90, 0)
			exit.Activated:Connect(function() playerGui:SetAttribute("FactoryPetsOpen", false) end)
		end
		skip.Activated:Connect(finish)
		tween.Completed:Connect(function(state) if state == Enum.PlaybackState.Completed then finish() end end)
		task.delay(0.62, function()
			if overlay ~= layer or shown then return end
			crateArea:Destroy()
			opening:Destroy()
			top.Visible, clip.Visible = true, true
			tween:Play()
		end)
	end

	open.Activated:Connect(function() Focus.open(playerGui, "FactoryPetsOpen") end)
	close.Activated:Connect(function() playerGui:SetAttribute("FactoryPetsOpen", false) end)
	playerGui:GetAttributeChangedSignal("FactoryPetsOpen"):Connect(function()
		screen.Enabled = playerGui:GetAttribute("FactoryPetsOpen") == true
		if screen.Enabled then refresh() else dismiss() end
	end)
	best.Activated:Connect(function() remote:FireServer("Best", "") end)
	hide.Activated:Connect(function()
		local hidden = not playerGui:GetAttribute("HideOtherPets")
		playerGui:SetAttribute("HideOtherPets", hidden)
		hide.Text = if hidden then "Show other pets" else "Hide other pets"
	end)
	sort.Activated:Connect(function() sortMode = sortMode % #modes + 1; page = 1; sort.Text = "Sort: " .. modes[sortMode]; refresh() end)
	search:GetPropertyChangedSignal("Text"):Connect(function()
		page = 1
		inventory.CanvasPosition = Vector2.zero
		refresh()
	end)
	nextPage.Activated:Connect(function()
		page = page % pageCount + 1
		inventory.CanvasPosition = Vector2.zero
		refresh()
	end)
	player:GetAttributeChangedSignal("PetInventory"):Connect(refresh)
	remote.OnClientEvent:Connect(function(message, reward)
		if typeof(message) ~= "string" then return end
		notify(message)
		if pending then pending = false end
		if typeof(reward) == "string" and screen.Enabled then
			if playerGui:GetAttribute("Journey_skip") then selected = reward; dismiss(); refresh() else reveal(reward) end
		end
	end)
end

return Menu
