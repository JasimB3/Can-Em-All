--!strict

local Theme = require(script.Parent.FactoryTheme)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Catalog = require(ReplicatedStorage.FactoryShared.CollectionCatalog)

local Pets = require(ReplicatedStorage.FactoryShared.PetCatalog)
local Models = require(script.Parent.PetModels)
local MenuFocus = require(script.Parent.MenuFocus)
local Menu = {}

local function row(parent: Instance, caption: string, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Size, label.BackgroundTransparency = UDim2.new(1, -10, 0, 30), 1
	label.Text, label.TextColor3, label.Font, label.TextSize = caption, color, Enum.Font.GothamBold, 15
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	return label
end

function Menu.mount(gui: ScreenGui, folder: Folder, playerGui: PlayerGui)
	local light = Color3.fromRGB(237, 238, 216)
	local muted = Color3.fromRGB(157, 173, 182)
	local open = Instance.new("TextButton")
	open.Name, open.Text, open.Size = "OpenCollection", "Collection", UDim2.fromOffset(103, 28)
	open.Position, open.BackgroundColor3 = UDim2.new(0, 16, 1, -182), Color3.fromRGB(29, 54, 71)
	open.TextColor3, open.Font, open.TextSize, open.Parent = light, Enum.Font.GothamBold, 14, gui
	Theme.button(open)
	local card = Instance.new("Frame")
	card.Name, card.Visible, card.Active = "Collection", false, true
	card.AnchorPoint, card.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	card.Size, card.BackgroundColor3, card.ZIndex = UDim2.fromScale(0.87, 0.83), Color3.fromRGB(23, 39, 53), 8
	card.Parent = gui
	Theme.panel(card)
	local bounds = Instance.new("UISizeConstraint")
	bounds.MaxSize, bounds.Parent = Vector2.new(580, 680), card
	local title = row(card, "Collection", light)
	title.Position, title.ZIndex = UDim2.fromOffset(14, 6), 9
	local close = Instance.new("TextButton")
	close.Size, close.Position = UDim2.fromOffset(64, 30), UDim2.new(1, -74, 0, 6)
	close.Text, close.Modal, close.ZIndex, close.Parent = "Close", true, 10, card
	local list = Instance.new("ScrollingFrame")
	list.Position, list.Size = UDim2.fromOffset(14, 44), UDim2.new(1, -28, 1, -54)
	list.BackgroundTransparency, list.BorderSizePixel = 1, 0
	list.CanvasSize, list.AutomaticCanvasSize = UDim2.fromOffset(0, 0), Enum.AutomaticSize.Y
	list.ZIndex, list.Parent = 9, card
	local layout = Instance.new("UIListLayout")
	layout.SortOrder, layout.Parent = Enum.SortOrder.LayoutOrder, list
	local remote = ReplicatedStorage:WaitForChild("FactoryCollectionClaim") :: RemoteEvent
	local inspection: Frame? = nil
	local function inspectPet(key: string, found: boolean)
		local tier, rarity, level = Pets.decode(key)
		if not tier or not rarity or not level then return end
		if inspection then inspection:Destroy() end
		local view = Instance.new("Frame")
		view.Size, view.ZIndex = UDim2.fromScale(1, 1), 13
		view.BackgroundColor3, view.Parent = Color3.fromRGB(30, 51, 69), card
		inspection = view
		local detail = row(view, if found then Pets.name(tier, rarity) .. " · " .. Pets.Rarities[rarity].name .. " · E" .. level
			else "Undiscovered pet", if found then Pets.Rarities[rarity].color else muted)
		detail.Position, detail.ZIndex = UDim2.fromOffset(12, 5), 14
		local crate = row(view, Pets.crateName(tier), light)
		crate.Position, crate.ZIndex = UDim2.fromOffset(12, 34), 14
		local render = Models.preview(view, Models.pet(tier, rarity, level, not found))
		render.Size, render.Position, render.ZIndex = UDim2.fromScale(0.8, 0.65), UDim2.fromScale(0.1, 0.19), 14
		local back = Instance.new("TextButton")
		back.Size, back.Position, back.Text, back.ZIndex, back.Parent = UDim2.fromOffset(100, 32), UDim2.new(0.5, -50, 1, -44), "Back", 15, view
		back.Activated:Connect(function() view:Destroy(); inspection = nil end)
	end
	local updates: { (number) -> () } = {}
	local order = 0
	local total = 0
	local function buildRows()
		for _, category in Catalog.Categories do
			local heading = row(list, category.name, light)
			order += 1
			heading.LayoutOrder, heading.ZIndex = order, 10
			for _, entry in category.entries do
				total += 1
				local item = row(list, "", muted)
				order += 1
				item.LayoutOrder, item.ZIndex = order, 10
				local petId = entry.id:match("^pet_(.+)")
				if petId then
					local preview = Instance.new("TextButton")
					preview.Size, preview.Text, preview.BackgroundTransparency, preview.ZIndex = UDim2.fromScale(1, 1), "", 1, 11
					preview.Parent = item
					preview.Activated:Connect(function() inspectPet(petId, folder:GetAttribute(entry.id) == true) end)
				end
				table.insert(updates, function()
					local found = folder:GetAttribute(entry.id)
					item.Text = if found then "●  " .. entry.name elseif petId then "◈  Undiscovered pet" elseif category.id == "bosses" then "◈  Undiscovered boss" elseif category.id:sub(1, 3) == "can" then "▮  Undiscovered can" elseif category.id:sub(1, 7) == "crystal" then "◈  Undiscovered crystal"
						elseif category.id == "biomes" then "◈  Undiscovered facility"
						elseif category.id == "achievements" then "◈  Locked achievement" else "●  Undiscovered slime"
					item.TextColor3 = if found then entry.color:Lerp(light, 0.3) else muted
				end)
			end
			table.insert(updates, function()
				local found = 0
				for _, entry in category.entries do if folder:GetAttribute(entry.id) then found += 1 end end
				heading.Text = string.format("%s   %d / %d", category.name, found, #category.entries)
			end)
		end
		for _, reward in Catalog.Rewards do
			local claim = Instance.new("TextButton")
			claim.Size = UDim2.new(1, -12, 0, 34)
			order += 1
			claim.LayoutOrder, claim.ZIndex, claim.Parent = order, 10, list
			claim.Activated:Connect(function()
				if claim.Active then remote:FireServer(reward.id) end
			end)
			table.insert(updates, function(found)
				local claimed = folder:GetAttribute(reward.id)
				claim.Active = not claimed and found >= reward.count
				claim.AutoButtonColor = claim.Active
				claim.Text = if claimed then string.format("%d discoveries · Claimed", reward.count)
					elseif claim.Active then string.format("Claim $%d", reward.money)
					else string.format("Discover %d entries for $%d", reward.count, reward.money)
			end)
		end
	end
	local function refresh()
		local found = 0
		for id in Catalog.Known do if folder:GetAttribute(id) then found += 1 end end
		title.Text = string.format("Collection  ·  %d%%", math.floor(found / total * 100))
		for _, update in updates do update(found) end
	end
	local function visibility(visible: boolean)
		card.Visible = visible
		if visible then
			MenuFocus.open(playerGui, "FactoryCollectionOpen")
			if total == 0 then buildRows() end
			refresh()
		else
			playerGui:SetAttribute("FactoryCollectionOpen", false)
		end
	end
	playerGui:GetAttributeChangedSignal("FactoryCollectionOpen"):Connect(function()
		if not playerGui:GetAttribute("FactoryCollectionOpen") then
			card.Visible = false
			if inspection then inspection:Destroy(); inspection = nil end
		end
	end)
	open.Activated:Connect(function() visibility(not card.Visible) end)
	close.Activated:Connect(function() visibility(false) end)
	folder.AttributeChanged:Connect(function() if card.Visible then refresh() end end)
end

return Menu
