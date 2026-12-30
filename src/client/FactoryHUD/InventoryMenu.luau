--!strict
local CAS = game:GetService("ContextActionService")
local StarterGui = game:GetService("StarterGui")
local Http = game:GetService("HttpService")
local Input = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage")
local Weapons = require(Shared.FactoryShared.WeaponCatalog)
local Upgrades = require(Shared.FactoryShared.UpgradeCatalog)
local Abilities = require(Shared.FactoryShared.AbilityCatalog)
local Products = require(Shared.FactoryShared.ProductVariants)
local Creatures = require(Shared.FactoryShared.CreatureVariants)
local Pets = require(Shared.FactoryShared.PetCatalog)
local Focus = require(script.Parent.MenuFocus)
local Theme = require(script.Parent.FactoryTheme)

local Menu = {}
local accent = Color3.fromRGB(110, 218, 226)
local muted = Color3.fromRGB(159, 180, 199)
local modes = { Melee = "✦", Projectile = "➤", Hitscan = "⌖", Area = "◈", Continuous = "ϟ" }
local weaponLicenses: { [string]: string } = {}
for _, node in Upgrades.List do
	if node.unlock and node.unlock.weapon then weaponLicenses[node.unlock.weapon] = node.id end
end
local categories = { "Weapons", "Tools", "Abilities", "Resources", "Materials", "Crates" }

local function text(parent: Instance, title: string, size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency, label.TextColor3, label.Font = 1, Theme.Ink, Enum.Font.GothamMedium
	label.Text, label.TextSize, label.TextWrapped, label.Parent = title, size, true, parent
	return label
end

local function button(parent: Instance, title: string): TextButton
	local control = Instance.new("TextButton")
	control.BackgroundColor3, control.TextColor3, control.Font = Theme.Button, Theme.Ink, Enum.Font.GothamBold
	control.TextSize, control.Text, control.TextWrapped, control.Parent = 14, title, true, parent
	Theme.button(control)
	return control
end

local function decode(player: Player, name: string): any
	local raw = player:GetAttribute(name)
	if typeof(raw) ~= "string" then return {} end
	local ok, result = pcall(Http.JSONDecode, Http, raw)
	return if ok and typeof(result) == "table" then result else {}
end

function Menu.mount(gui: ScreenGui, player: Player, owned: Folder)
	local playerGui = assert(gui.Parent)
	local remote = Shared:WaitForChild("FactoryJourney") :: RemoteEvent
	task.spawn(function()
		for _ = 1, 20 do
			if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Backpack, false) then return end
			task.wait(0.15)
		end
	end)
	local panel = Instance.new("Frame")
	panel.Name, panel.Visible, panel.AnchorPoint = "Inventory", false, Vector2.new(0.5, 0.5)
	panel.Size, panel.Position = UDim2.fromScale(0.94, 0.83), UDim2.fromScale(0.5, 0.5)
	panel.BackgroundColor3, panel.ZIndex, panel.Parent = Theme.Panel, 15, gui
	Theme.panel(panel)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize, limit.Parent = Vector2.new(910, 660), panel
	local title = text(panel, "Equipment locker", 24)
	title.Size, title.Position, title.TextXAlignment = UDim2.new(1, -140, 0, 37), UDim2.fromOffset(16, 8), Enum.TextXAlignment.Left
	local close = button(panel, "Close")
	close.Size, close.Position = UDim2.fromOffset(66, 31), UDim2.new(1, -78, 0, 10)
	close.Modal = true
	local tabArea = Instance.new("Frame")
	tabArea.BackgroundTransparency, tabArea.Size, tabArea.Position, tabArea.Parent = 1, UDim2.new(1, -26, 0, 64), UDim2.fromOffset(13, 47), panel
	local grid = Instance.new("UIGridLayout")
	grid.CellSize, grid.CellPadding, grid.FillDirectionMaxCells, grid.Parent = UDim2.new(1 / 3, -4, 0, 28), UDim2.fromOffset(4, 4), 3, tabArea
	local search = Instance.new("TextBox")
	search.Text, search.PlaceholderText, search.ClearTextOnFocus = "", "Search inventory", false
	search.TextColor3, search.BackgroundColor3, search.Font, search.TextSize = Theme.Ink, Color3.fromRGB(17, 31, 51), Enum.Font.GothamMedium, 14
	search.Size, search.Position, search.Parent = UDim2.new(1, -148, 0, 31), UDim2.fromOffset(13, 115), panel
	local sort = button(panel, "Owned first")
	sort.Size, sort.Position = UDim2.fromOffset(112, 31), UDim2.new(1, -125, 0, 115)
	local list = Instance.new("ScrollingFrame")
	list.Name, list.BackgroundTransparency, list.BorderSizePixel = "InventoryItems", 1, 0
	list.Position, list.Size = UDim2.fromOffset(13, 153), UDim2.new(1, -26, 1, -244)
	list.CanvasSize, list.AutomaticCanvasSize, list.ScrollBarThickness, list.Parent = UDim2.new(), Enum.AutomaticSize.Y, 5, panel
	local layout = Instance.new("UIListLayout")
	layout.Padding, layout.Parent = UDim.new(0, 7), list

	local bar = Instance.new("Frame")
	bar.BackgroundTransparency, bar.AnchorPoint, bar.ZIndex = 1, Vector2.new(0.5, 1), 8
	bar.Size, bar.Position, bar.Parent = UDim2.new(0.64, 0, 0, 43), UDim2.new(0.5, 0, 1, -16), gui
	local locker = button(bar, "Locker")
	locker.Size, locker.Position = UDim2.new(0.18, -4, 1, 0), UDim2.fromScale(0.82, 0)
	local hot: { TextButton } = {}
	local drop: { TextButton } = {}
	local status = text(panel, "", 13)
	status.Size, status.Position = UDim2.new(1, -24, 0, 22), UDim2.new(0, 12, 1, -25)
	local category, mode = "Weapons", 1
	local selected: string? = nil
	local dragId: string? = nil
	local dragStart = Vector2.zero
	local lastCharacter: Model? = nil

	for slot = 1, 3 do
		local row = button(bar, "")
		row.Size, row.Position = UDim2.new(0.265, -4, 1, 0), UDim2.fromScale((slot - 1) * 0.272, 0)
		hot[slot] = row
		row.Activated:Connect(function() remote:FireServer("WeaponSelect", tostring(slot)) end)
	end
	for slot = 1, 3 do
		local row = button(panel, "")
		row.Size, row.Position = UDim2.new(0.5, -18, 0, 39), UDim2.new((slot - 1) * 0.5, 13, 1, -71)
		drop[slot] = row
		row.Activated:Connect(function()
			if not selected then return end
			remote:FireServer(if category == "Abilities" then "AbilityEquip" else "WeaponAssign", selected, slot)
		end)
	end

	local function equippedId(): string?
		local character = player.Character
		if not character then return nil end
		local tool = character:FindFirstChildOfClass("Tool")
		local id = tool and tool:GetAttribute("LoadoutItem")
		return if typeof(id) == "string" then id else nil
	end

	local function drawBar()
		local equipped = equippedId()
		for slot, row in hot do
			local id = if slot == 3 then "vacuum" else player:GetAttribute("WeaponSlot" .. slot)
			local def = if typeof(id) == "string" then Weapons.ById[id] else nil
			row.Text = slot .. "  " .. (if slot == 3 then "Vacuum" elseif def then (modes[def.mode] or "") .. " " .. def.name else "Empty")
			row.BackgroundColor3 = if typeof(id) == "string" and id == equipped then Color3.fromRGB(30, 111, 128) else Theme.Button
		end
	end

	type Row = { id: string, name: string, note: string, owned: boolean, color: Color3 }
	local function render()
		drawBar()
		if not panel.Visible then return end
		for _, child in list:GetChildren() do if child ~= layout then child:Destroy() end end
		for slot, control in drop do
			control.Visible = (category == "Weapons" and slot <= 2) or (category == "Abilities" and slot <= 3)
			local columns = if category == "Abilities" then 3 else 2
			control.Size = UDim2.new(1 / columns, -14, 0, 39)
			control.Position = UDim2.new((slot - 1) / columns, 10, 1, -71)
			local id = player:GetAttribute((if category == "Abilities" then "AbilitySlot" else "WeaponSlot") .. slot)
			local entry = if typeof(id) == "string" then (if category == "Abilities" then Abilities[id] else Weapons.ById[id]) else nil
			control.Text = (if selected then "Assign " else "") .. "Slot " .. slot .. "  ·  " .. (if entry then entry.name else "Empty")
		end
		local rows: { Row } = {}
		local function row(id: string, name: string, note: string, unlocked: boolean?, color: Color3?)
			if #search.Text > 0 and not (name .. " " .. id):lower():find(search.Text:lower(), 1, true) then return end
			table.insert(rows, { id = id, name = name, note = note, owned = unlocked ~= false, color = color or accent })
		end
		if category == "Weapons" then
			for _, id in Weapons.Order do
				local item = Weapons.ById[id]
				local license = weaponLicenses[id]
				local unlocked = item.starter == true or (license ~= nil and owned:GetAttribute(license) == true)
				if mode ~= 3 or unlocked then
					local hits = player:GetAttribute("WeaponHits_" .. id) :: number? or 0
					local note = string.format("%s  ·  %g damage  ·  %g studs  ·  %.2fs\nMastery level %d  ·  %d hits", item.mode, item.damage, item.range, item.interval, math.floor(hits / 50) + 1, hits)
					if player:GetAttribute("WeaponSlot1") == id then note ..= "  ·  Slot 1"
					elseif player:GetAttribute("WeaponSlot2") == id then note ..= "  ·  Slot 2" end
					row(id, (modes[item.mode] or "◆") .. "   " .. item.name, note, unlocked, item.color)
				end
			end
		elseif category == "Tools" then
			row("vacuum", "↓   Vacuum", "Dedicated collection tool  ·  Slot 3")
		elseif category == "Abilities" then
			for id, item in Abilities do
				local note = item.cooldown .. "s base cooldown"
				for slot = 1, 3 do
					if player:GetAttribute("AbilitySlot" .. slot) == id then note ..= "  ·  Slot " .. slot; break end
				end
				row(id, "ϟ   " .. item.name, note, owned:GetAttribute("ability_" .. id) == true)
			end
		elseif category == "Resources" then
			for id, count in decode(player, "ResourceInventory") do
				local variant = Creatures.ById[Products.base(id)]
				row(id, (if Products.isShiny(id) then "Shiny " else "") .. variant.name .. " crystals", "Quantity  " .. count, true, variant.color)
			end
		elseif category == "Materials" then
			local operations = decode(player, "FactoryJourney").operations or {}
			row("fragments", "Mutation fragments", tostring(operations.fragments or 0))
			row("expeditions", "Expedition tokens", tostring(operations.tokens or 0))
			row("boss", "Boss tokens", tostring(player:GetAttribute("BossTokens") or 0))
			row("prestige", "Prestige credits", tostring(player:GetAttribute("PrestigeCredits") or 0))
			row("ascension", "Ascension credits", tostring(player:GetAttribute("AscensionCredits") or 0))
		else
			for key, count in decode(player, "PetInventory").crates or {} do
				local tier = tonumber(key)
				if tier and count > 0 then row(key, Pets.crateName(tier), "Quantity  " .. count .. "  ·  Open in Pets") end
			end
		end
		table.sort(rows, function(a, b) return if mode == 1 and a.owned ~= b.owned then a.owned else a.name < b.name end)
		for index, item in rows do
			local card = button(list, "")
			card.LayoutOrder, card.Size = index, UDim2.new(1, -10, 0, 67)
			card.BackgroundColor3 = if selected == item.id then Color3.fromRGB(35, 88, 108) else Color3.fromRGB(29, 52, 76)
			local heading = text(card, item.name .. (if item.owned then "" else "  ·  Locked"), 16)
			heading.TextColor3 = if item.owned then item.color else muted
			heading.Position, heading.Size, heading.TextXAlignment = UDim2.fromOffset(12, 4), UDim2.new(1, -24, 0, 23), Enum.TextXAlignment.Left
			local info = text(card, item.note, 12)
			info.Position, info.Size, info.TextXAlignment = UDim2.fromOffset(12, 26), UDim2.new(1, -24, 0, 34), Enum.TextXAlignment.Left
			if item.owned and (category == "Weapons" or category == "Abilities") then
				card.Activated:Connect(function() selected = item.id; render() end)
				if category == "Weapons" then
					card.InputBegan:Connect(function(event)
						if event.UserInputType == Enum.UserInputType.MouseButton1 then
							dragId, dragStart = item.id, Vector2.new(event.Position.X, event.Position.Y)
						end
					end)
				end
			end
		end
		if #rows == 0 then
			local empty = text(list, "No items in this view.", 15)
			empty.Size = UDim2.new(1, -10, 0, 48)
		end
	end

	for _, name in categories do
		local tab = button(tabArea, name)
		tab.Activated:Connect(function() category, selected = name, nil; list.CanvasPosition = Vector2.zero; render() end)
	end
	sort.Activated:Connect(function() mode = mode % 3 + 1; sort.Text = ({ "Owned first", "Name A–Z", "Owned only" })[mode]; render() end)
	search:GetPropertyChangedSignal("Text"):Connect(render)
	Input.InputEnded:Connect(function(event)
		if event.UserInputType ~= Enum.UserInputType.MouseButton1 or not dragId then return end
		local id = dragId
		dragId = nil
		local point = Vector2.new(event.Position.X, event.Position.Y)
		if not panel.Visible or (point - dragStart).Magnitude < 10 then return end
		for slot, target in drop do
			if not target.Visible then continue end
			local low, high = target.AbsolutePosition, target.AbsolutePosition + target.AbsoluteSize
			if point.X >= low.X and point.X <= high.X and point.Y >= low.Y and point.Y <= high.Y then
				selected = id
				remote:FireServer("WeaponAssign", id, slot)
				render()
				break
			end
		end
	end)
	local function toggle()
		if panel.Visible then playerGui:SetAttribute("FactoryInventoryOpen", false)
		else Focus.open(playerGui, "FactoryInventoryOpen") end
	end
	locker.Activated:Connect(toggle)
	close.Activated:Connect(toggle)
	playerGui:GetAttributeChangedSignal("FactoryInventoryOpen"):Connect(function()
		panel.Visible = playerGui:GetAttribute("FactoryInventoryOpen") == true
		bar.Visible = not panel.Visible and not playerGui:GetAttribute("FactorySkillTreeOpen")
		render()
	end)
	playerGui:GetAttributeChangedSignal("FactorySkillTreeOpen"):Connect(function()
		bar.Visible = not panel.Visible and not playerGui:GetAttribute("FactorySkillTreeOpen")
	end)
	local function watchCharacter(character: Model)
		lastCharacter = character
		character.ChildAdded:Connect(function() if lastCharacter == character then drawBar() end end)
		character.ChildRemoved:Connect(function() if lastCharacter == character then drawBar() end end)
		drawBar()
	end
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then watchCharacter(player.Character) end
	owned.AttributeChanged:Connect(render)
	player.AttributeChanged:Connect(function(key)
		if key == "WeaponSlot1" or key == "WeaponSlot2" or key == "AbilitySlot1" or key == "AbilitySlot2" or key == "AbilitySlot3"
			or key == "ResourceInventory" or key == "PetInventory" or key == "FactoryJourney" or key == "BossTokens" then render() end
	end)
	remote.OnClientEvent:Connect(function(kind, value)
		if panel.Visible and kind == "Notice" and typeof(value) == "string" then status.Text = value end
	end)
	for slot, key in { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three } do
		local pad = ({ Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight, Enum.KeyCode.DPadDown })[slot]
		CAS:BindAction("FactoryWeapon" .. slot, function(_, state)
			if state ~= Enum.UserInputState.Begin or Input:GetFocusedTextBox() or panel.Visible or playerGui:GetAttribute("FactorySkillTreeOpen") then return Enum.ContextActionResult.Pass end
			remote:FireServer("WeaponSelect", tostring(slot))
			return Enum.ContextActionResult.Sink
		end, false, key, pad)
	end
	CAS:BindAction("FactoryLocker", function(_, state)
		if state == Enum.UserInputState.Begin and not Input:GetFocusedTextBox() then toggle(); return Enum.ContextActionResult.Sink end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.I)
	drawBar()
end

return Menu
