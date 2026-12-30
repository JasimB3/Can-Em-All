--!strict

local Theme = require(script.Parent.FactoryTheme)

local Http = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Operations = require(ReplicatedStorage.FactoryShared.OperationsCatalog)
local Abilities = require(ReplicatedStorage.FactoryShared.AbilityCatalog)
local Bosses = require(ReplicatedStorage.FactoryShared.EncounterCatalog)
local SoundService = game:GetService("SoundService")
local Config = require(ReplicatedStorage.FactoryShared.EndgameCatalog)
local Biomes = require(ReplicatedStorage.FactoryShared.BiomeCatalog)
local Variants = require(ReplicatedStorage.FactoryShared.CreatureVariants)
local Focus = require(script.Parent.MenuFocus)

local Menu = {}
local navy = Theme.Panel
local cream = Theme.Ink
local accent = Color3.fromRGB(249, 184, 89)
local instructions = {
	"Equip Sword, enter the slime court and defeat one slime.",
	"Equip Vacuum and hold its collection control near the dropped crystal.",
	"Return to the processor aisle and deposit your crystal at the hopper.",
	"Watch the processor turn your crystal into a can.",
	"Follow the can down the conveyor to earn money.",
	"Open the Skill Tree and purchase an upgrade.",
	"Earn more with your factory, then unlock a machine in the Automation branch.",
	"Unlock an automatic processor and feed it crystals through the field vacuum.",
}

local function text(parent: Instance, caption: string, height: number): TextLabel
	local row = Instance.new("TextLabel")
	row.Size, row.Text, row.TextWrapped, row.BackgroundTransparency = UDim2.new(1, -8, 0, height), caption, true, 1
	row.TextColor3, row.TextSize, row.Font = cream, 14, Enum.Font.GothamMedium
	row.Parent = parent
	return row
end

local function button(parent: Instance, caption: string, callback: () -> ()): TextButton
	local row = Instance.new("TextButton")
	row.Size, row.Text, row.TextWrapped = UDim2.new(1, -8, 0, 43), caption, true
	row.BackgroundColor3, row.TextColor3, row.Font, row.TextSize = Theme.Button, cream, Enum.Font.GothamBold, 13
	row.Parent = parent
	row.Activated:Connect(callback)
	Theme.button(row)
	return row
end

local function statList(effects: { [string]: number }): string
	local output = {}
	for stat, value in effects do table.insert(output, string.format("%s %+.2f", stat, value)) end
	table.sort(output)
	return table.concat(output, " · ")
end

function Menu.mount(gui: ScreenGui, playerGui: PlayerGui, player: Player)
	local remote = ReplicatedStorage:WaitForChild("FactoryJourney") :: RemoteEvent
	local screen = Instance.new("ScreenGui")
	screen.Name, screen.DisplayOrder, screen.ResetOnSpawn, screen.Enabled = "FactoryFacilityConsole", gui.DisplayOrder + 2, false, false
	screen.Parent = playerGui
	local panel = Instance.new("Frame")
	panel.Size, panel.AnchorPoint, panel.Position = UDim2.fromScale(0.92, 0.86), Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	panel.BackgroundColor3, panel.Parent = navy, screen
	Theme.panel(panel)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize, limit.Parent = Vector2.new(680, 665), panel

	local active = "Home"
	local confirmed = false
	local groups = {
		{ name = "Factory operations", icon = "▦", color = Theme.Accents.Factory, pages = { "Facilities", "Orders", "Research", "Specialize" } },
		{ name = "Combat and challenges", icon = "✦", color = Theme.Accents.Combat, pages = { "Bosses", "Expeditions", "Contracts", "Abilities" } },
		{ name = "Permanent progression", icon = "◆", color = Theme.Accents.Prestige, pages = { "Prestige", "Ascension" } },
		{ name = "System", icon = "⚙", color = Theme.Accents.System, pages = { "Settings", "Tutorial" } },
	}
	local features = {
		Facilities = { "▥", "Facilities", "Travel to unlocked facilities." },
		Orders = { "▣", "Production orders", "Accept shipments and track deliveries." },
		Research = { "✣", "Research", "Spend crystals and mutation fragments." },
		Specialize = { "⚙", "Specializations", "Choose how your factory operates." },
		Bosses = { "▲", "Boss challenges", "Register for shared encounters." },
		Expeditions = { "➤", "Expeditions", "Clear rooms and extract for rewards." },
		Contracts = { "▤", "Contracts", "Claim rewards for completed objectives." },
		Abilities = { "ϟ", "Abilities", "Equip your unlocked active abilities." },
		Prestige = { "◆", "Prestige", "Review your reset and spend credits." },
		Ascension = { "✧", "Ascension", "Review requirements and permanent perks." },
		Settings = { "⚙", "Settings", "Adjust audio, visuals, and preferences." },
		Tutorial = { "?", "Tutorial", "Review the next training objective." },
	}
	local heading = text(panel, "Facility Console", 50)
	heading.TextSize, heading.Font = 23, Enum.Font.GothamBold
	heading.Size, heading.Position = UDim2.new(1, -145, 0, 50), UDim2.fromOffset(74, 4)
	local back = button(panel, "‹ Back", function() end)
	back.Size, back.Position = UDim2.fromOffset(65, 32), UDim2.fromOffset(8, 12)
	local close = button(panel, "Close", function() playerGui:SetAttribute("FactoryJourneyOpen", false) end)
	close.Size, close.Position, close.Modal = UDim2.fromOffset(61, 32), UDim2.new(1, -69, 0, 12), true
	local list = Instance.new("ScrollingFrame")
	list.Size, list.Position = UDim2.new(1, -20, 1, -112), UDim2.fromOffset(10, 58)
	list.BackgroundTransparency, list.BorderSizePixel, list.AutomaticCanvasSize = 1, 0, Enum.AutomaticSize.Y
	list.CanvasSize, list.Parent = UDim2.fromOffset(0, 0), panel
	local layout = Instance.new("UIListLayout")
	layout.Padding, layout.SortOrder, layout.Parent = UDim.new(0, 9), Enum.SortOrder.LayoutOrder, list
	local status = text(panel, "", 46)
	status.Position = UDim2.new(0, 5, 1, -51)
	local objective = text(gui, "", 48)
	objective.Size, objective.Position = UDim2.new(0.53, 0, 0, 48), UDim2.fromScale(0.98, 0.83)
	objective.AnchorPoint, objective.BackgroundColor3 = Vector2.new(1, 0), navy
	objective.BackgroundTransparency = 0.2
	local state: any = { unlocked = {factory = true}, biome = "factory", path = "balanced", research = {}, progress = {},
		claimed = {}, perks = {}, settings = {}, tutorial = 0, ascensions = 0, credits = 0 }

	local function send(action: string, id: string, value: any?)
		remote:FireServer(action, id, value)
	end

	local function read()
		local data = player:GetAttribute("FactoryJourney")
		if typeof(data) == "string" then
			local ok, decoded = pcall(Http.JSONDecode, Http, data)
			if ok then state = decoded end
		end
		objective.Text = instructions[state.tutorial + 1] or ""
		objective.Visible = instructions[state.tutorial + 1] ~= nil and not screen.Enabled
		for _, id in { "pets", "damage", "reduced", "skip" } do
			playerGui:SetAttribute("Journey_" .. id, state.settings[id] == 1)
		end
		playerGui:SetAttribute("Journey_master", state.settings.master or 100)
		playerGui:SetAttribute("Journey_effects", state.settings.effects or 100)
		playerGui:SetAttribute("Journey_music", state.settings.music or 100)
		local effects = SoundService:FindFirstChild("FactoryEffects")
		local music = SoundService:FindFirstChild("FactoryMusic")
		if effects and effects:IsA("SoundGroup") then effects.Volume = (state.settings.master or 100) * (state.settings.effects or 100) / 10000 end
		if music and music:IsA("SoundGroup") then music.Volume = (state.settings.master or 100) * (state.settings.music or 100) / 10000 end
	end

	local transition: Tween? = nil
	local function animatePage()
		if transition then transition:Cancel(); transition = nil end
		list.Position = UDim2.fromOffset(10, 58)
		if playerGui:GetAttribute("Journey_reduced") then return end
		list.Position = UDim2.fromOffset(16, 58)
		transition = TweenService:Create(list, TweenInfo.new(0.17, Enum.EasingStyle.Quad), { Position = UDim2.fromOffset(10, 58) })
		transition:Play()
	end

	local function addCard(name: string, note: string, color: Color3, action: string?, callback: (() -> ())?, enabled: boolean?, height: number?)
		local card = Theme.card(list, name, note, color, height or (if action then 112 else 76))
		card.LayoutOrder = #list:GetChildren()
		if action then
			local control = button(card, action, callback or function() end)
			control.Size, control.Position = UDim2.new(1, -20, 0, 30), UDim2.new(0, 10, 1, -37)
			control.Active, control.AutoButtonColor = enabled ~= false, enabled ~= false
			control.BackgroundColor3 = Theme.Button:Lerp(color, if enabled == false then 0.10 else 0.29)
		end
		return card
	end

	local function refresh()
		read()
		if not screen.Enabled then return end
		for _, child in list:GetChildren() do if child ~= layout then child:Destroy() end end
		heading.Text = if active == "Home" then "Facility Console" else features[active][2]
		back.Visible = active ~= "Home" or playerGui:GetAttribute("FactoryJourneyReturn") == "Tree"
		if active == "Home" then
			local ops = state.operations or { tokens = 0, fragments = 0, mastery = {} }
			local progress = {
				Facilities = Biomes.ById[state.biome].name, Orders = (ops.mastery[state.biome] or 0) .. " shipments completed",
				Research = ops.fragments .. " mutation fragments", Expeditions = ops.tokens .. " expedition tokens",
				Prestige = "Prestige " .. tostring(player:GetAttribute("PrestigeCount") or 0),
				Ascension = state.credits .. " ascension credits", Tutorial = "Training " .. state.tutorial .. "/" .. #instructions,
			}
			for _, group in groups do
				local section = text(list, group.icon .. "  " .. group.name, 29)
				section.LayoutOrder, section.TextXAlignment, section.TextColor3 = #list:GetChildren(), Enum.TextXAlignment.Left, group.color
				local tiles = Instance.new("Frame")
				tiles.LayoutOrder, tiles.BackgroundTransparency = #list:GetChildren() + 1, 1
				tiles.Size, tiles.Parent = UDim2.new(1, -6, 0, math.ceil(#group.pages / 2) * 107), list
				local grid = Instance.new("UIGridLayout")
				grid.CellPadding, grid.CellSize, grid.Parent = UDim2.fromOffset(7, 7), UDim2.new(0.5, -4, 0, 100), tiles
				for index, page in group.pages do
					local feature = features[page]
					local card = Theme.card(tiles, feature[1] .. "  " .. feature[2], feature[3]
						.. (if progress[page] then "\n" .. progress[page] else ""), group.color, 100)
					card.LayoutOrder = index
					local hit = button(card, "", function()
						if page == "Prestige" then
							playerGui:SetAttribute("FactoryJourneyOpen", false)
							playerGui:SetAttribute("FactoryPrestigeReturn", "Console")
							Focus.open(playerGui, "FactoryPrestigeOpen")
						else
							active, confirmed = page, false
							list.CanvasPosition = Vector2.zero
							refresh()
							animatePage()
						end
					end)
					hit.Size, hit.BackgroundTransparency = UDim2.fromScale(1, 1), 1
				end
			end
		elseif active == "Facilities" then
			text(list, "Use your plot’s Facility Terminal to travel. Stored crystals and queued cans go with you.", 40)
			for _, id in Biomes.Order do
				local facility = Biomes.ById[id]
				local prestige = player:GetAttribute("PrestigeCount") :: number? or 0
				local allowed = Biomes.allowed(id, prestige, state.ascensions, state.unlocked)

				local caption = if state.biome == id then "Current facility" elseif allowed then "Travel"
					else string.format("Locked · Prestige %d%s", facility.prestige, if facility.ascension > 0 then " + Ascension " .. facility.ascension else "")
				addCard("▥  " .. facility.name, facility.description .. "\nPrestige " .. facility.prestige, facility.accent, caption,
					function() if allowed and state.biome ~= id then send("Travel", id) end end, allowed and state.biome ~= id, 124)
			end
		elseif active == "Orders" then
			local operations = state.operations or { mastery = {}, orders = {} }
			local primary = operations.orders[state.biome]
			local parallel = (operations.parallelOrders or {})[state.biome]
			local purchased = player:FindFirstChild("PurchasedUpgrades")
			local allowSecond = purchased and purchased:GetAttribute("parallel_orders") == true
			local mastery = operations.mastery[state.biome] or 0
			text(list, "Completed shipments · " .. mastery .. "\nMatching finished cans go directly to the accepted order.", 54)
			for _, id in Operations.OrderKeys do
				local item = Operations.Orders[state.biome][id]
				local order = if primary and primary.id == id then primary elseif parallel and parallel.id == id then parallel else nil
				local parts, delivered, total = {}, 0, 0
				for variant, needed in item.needs do
					local count = if order and order.id == id then order.counts[variant] or 0 else 0
					table.insert(parts, variant:gsub("_", " ") .. " " .. count .. "/" .. needed)
					delivered += count
					total += needed
				end
				table.sort(parts)
				local shipment = addCard("▣  " .. item.name .. " · $" .. item.reward, item.customer .. "\n" .. table.concat(parts, "   "), Theme.Accents.Factory, if order and order.id == id then "Delivering" elseif mastery < item.mastery then "Requires " .. item.mastery .. " shipments" else "Accept shipment",
					function() if not order and (not primary or allowSecond and not parallel) and mastery >= item.mastery then send("AcceptOrder", id) end end, not order and (not primary or allowSecond and not parallel) and mastery >= item.mastery, 130)
				Theme.meter(shipment, delivered / math.max(1, total), Theme.Accents.Factory).Position = UDim2.new(0, 10, 1, -48)
			end
		elseif active == "Expeditions" then
			local operations = state.operations or { tokens = 0, expeditions = {} }
			local record = operations.expeditions[state.biome]
			text(list, (player:GetAttribute("ExpeditionStatus") :: string? or "Start at your Expedition Terminal") .. "\n"
				.. operations.tokens .. " expedition tokens" .. (if record then " · " .. record.turns .. " clears · best " .. record.best .. "s" else ""), 62)
			if player:GetAttribute("ExpeditionActive") then
				button(list, "Withdraw for partial rewards", function() send("ExpeditionLeave", "") end)
			else
				for _, id in Operations.DifficultyOrder do
					local item = Operations.Difficulties[id]
					addCard("➤  " .. item.label, item.rooms .. " rooms  ·  " .. (if item.rank > 1 then "Clear previous difficulty to unlock" else "Open to this facility"), Theme.Accents.Expeditions, "Start expedition", function()
						send("ExpeditionStart", id)
						playerGui:SetAttribute("FactoryJourneyOpen", false)
					end, (if record then record.rank else 0) >= item.rank - 1)
				end
			end
			if not player:GetAttribute("ExpeditionActive") then
				local host = Instance.new("TextBox")
				host.PlaceholderText, host.Text, host.ClearTextOnFocus = "Host Roblox User ID", "", false
				host.Size, host.TextColor3, host.BackgroundColor3, host.Parent = UDim2.new(1, -8, 0, 35), cream, navy, list
				button(list, "Join host's expedition", function()
					local id = tonumber(host.Text)
					if id then send("ExpeditionJoin", "", id); playerGui:SetAttribute("FactoryJourneyOpen", false) end
				end)
			end
			button(list, "Exchange 20 tokens for a regional Scout crate", function() send("ExpeditionExchange", "") end)
		elseif active == "Abilities" then
			text(list, "Unlock abilities in the skill tree and equip them outside the arena. Use Z, X, and C or press the controller sticks.", 55)
			for id, ability in Abilities do
				local card = addCard("ϟ  " .. ability.name, ability.cooldown .. "s base cooldown", Theme.Accents.Abilities, nil, nil, nil, 111)
				local first = button(card, "Slot 1", function() send("AbilityEquip", id, 1) end)
				local second = button(card, "Slot 2", function() send("AbilityEquip", id, 2) end)
				local third = button(card, "Slot 3", function() send("AbilityEquip", id, 3) end)
				for index, control in { first, second, third } do
					control.Size, control.Position = UDim2.new(1/3, -12, 0, 29), UDim2.new((index - 1)/3, 7, 1, -34)
				end
			end
		elseif active == "Bosses" then
			local ranks = if state.operations then state.operations.bossRank else {}
			for _, id in Bosses.BossOrder do
				local boss = Bosses.Bosses[id]
				local cards = addCard("▲  " .. boss.name, "Highest clear  ·  " .. (({ "Normal", "Hard", "Nightmare" })[ranks[id] or 0] or "None"), boss.color, nil, nil, nil, 110)
				for level, difficulty in { "Normal", "Hard", "Nightmare" } do
					local available = (ranks[id] or 0) >= level - 1
					local option = button(cards, difficulty .. (if available then "" else " · Locked"), function()
						if available then send("BossChallenge", id, level) end
					end)
					option.Size, option.Position, option.Active = UDim2.new(1/3, -12, 0, 31), UDim2.new((level - 1)/3, 7, 1, -37), available
				end
			end
		elseif active == "Research" then
			local operations = state.operations or { fragments = 0, research = false }
			text(list, operations.fragments .. " mutation fragments", 36)
			addCard("✣  Reactive Plating", "+6% resistance  ·  15 mutation fragments", Theme.Accents.Mutations,
				if operations.research then "Completed" else "Start research",
				function() if not operations.research then send("MutationResearch", "") end end,
				not operations.research and operations.fragments >= 15)
			text(list, "Spend exact crystal variants at your own terminal. Research survives regular prestige.", 45)
			for id, item in Config.Research do
				local shiny = item.resource:sub(1, 6) == "shiny_"
				local cost = (if shiny then "Shiny " else "") .. Variants.ById[if shiny then item.resource:sub(7) else item.resource].name .. " crystals ×" .. item.amount
				local requirement = (if item.requires then " · Requires " .. Config.Research[item.requires].name else "")
				addCard("✣  " .. item.name, item.description .. "\n" .. cost .. requirement, Theme.Accents.Research,
					if state.research[id] then "Completed" else "Start research", function() send("Research", id) end, not state.research[id], 135)
			end
		elseif active == "Contracts" then
			for id, item in Config.Contracts do
				local progress = state.progress[id] or 0
				addCard("▤  " .. item.name, string.format("Progress   %d / %d", progress, item.amount), Theme.Accents.Vacuum, if state.claimed[id] then "Claimed" elseif progress >= item.amount then "Claim $" .. item.money else "In progress",
					function() if progress >= item.amount and not state.claimed[id] then send("Claim", id) end end, progress >= item.amount and not state.claimed[id])
			end
		elseif active == "Specialize" then
			text(list, string.format("Switching costs $%d. Effects apply immediately.", Config.SwitchCost), 36)
			for id, item in Config.Paths do
				addCard("⚙  " .. item.name, item.description .. "\n" .. statList(item.effects), Theme.Accents.Factory,
					if state.path == id then "Active" else "Switch specialization", function() send("Specialize", id) end, state.path ~= id, 138)
			end
		elseif active == "Ascension" then
			local rule = Config.Ascension
			local upgrades = player:FindFirstChild("PurchasedUpgrades")
			local collection = player:FindFirstChild("FactoryCollection")
			local upgradeCount, perks, bosses = 0, 0, 0
			for _, value in (if upgrades then upgrades:GetAttributes() else {}) do if value == true then upgradeCount += 1 end end
			for key, value in player:GetAttributes() do if key:match("^Prestige_") and value == true then perks += 1 end end
			for key, value in (if collection then collection:GetAttributes() else {}) do
				if key:match("^boss_") and value == true then bosses += 1 end
			end
			addCard("✧  Ascension " .. state.ascensions, state.credits .. " available credits", Theme.Accents.Ascension)
			local requirements = {
				{ "Prestige", player:GetAttribute("PrestigeCount") or 0, rule.Prestige },
				{ Biomes.ById[rule.Biome].name .. " access", if state.unlocked[rule.Biome] then 1 else 0, 1 },
				{ "Regular upgrades", upgradeCount, rule.Upgrades }, { "Prestige perks", perks, rule.Perks },
				{ "Boss discoveries", bosses, rule.Bosses },
			}
			local eligible = true
			for _, item in requirements do
				local current, target = item[2] :: number, item[3] :: number
				if current < target then eligible = false end
				local requirement = addCard(item[1] :: string, string.format("%d / %d", current, target),
					if current >= target then Theme.Accents.Survival else Theme.Accents.Ascension, nil, nil, nil, 72)
				Theme.meter(requirement, current / math.max(1, target), Theme.Accents.Ascension).Position = UDim2.new(0, 10, 1, -13)
			end
			addCard("Ascension reset", "Resets money, factory queues and storage, weapons, regular upgrades, prestige, research and specialization. Keeps pets, collections, tokens, facilities, contracts, settings and ascension perks.",
				Theme.Accents.Ascension, if confirmed then "Confirm ascension and rejoin" else "Review ascension reset", function()
					if not eligible then return end
					if confirmed then send("Ascend", "", state.ascensions) else confirmed = true; task.defer(refresh) end
				end, eligible, 162)
			for id, perk in Config.Perks do
				addCard("✧  " .. perk.name .. " · " .. perk.cost .. " credits", ""
					.. (if perk.startingMoney > 0 then "Starting cash $" .. perk.startingMoney else perk.description or statList(perk.effects))
					.. (if perk.requires then "\nRequires " .. Config.Perks[perk.requires].name else ""), Theme.Accents.Ascension,
					if state.perks[id] then "Owned" else "Purchase perk", function() send("AscensionPerk", id) end,
					not state.perks[id] and state.credits >= perk.cost and (not perk.requires or state.perks[perk.requires] == true), 130)
			end
		elseif active == "Settings" then
			for _, item in { {"master","Master volume"}, {"music","Music volume"}, {"effects","Effects volume"} } do
				local volume = state.settings[item[1]] or 100
				addCard(item[2], "Audio level", Theme.Accents.System, volume .. "%  ·  Adjust",
					function() send("Setting", item[1], if volume == 0 then 100 else math.max(0, volume - 25)) end)
			end
			for _, item in { {"damage","Hide damage numbers"}, {"pets","Hide other players’ pets"}, {"reduced","Reduce visual effects"}, {"skip","Skip crate animation"} } do
				local enabled = state.settings[item[1]] == 1
				addCard(item[2], "", Theme.Accents.System, if enabled then "On" else "Off",
					function() send("Setting", item[1], if enabled then 0 else 1) end, true, 79)
			end
		elseif active == "Tutorial" then
			text(list, instructions[state.tutorial + 1] or "Training complete.", 68)
			button(list, "Skip training", function() send("SkipTutorial", "") end)
		end
	end

	back.Activated:Connect(function()
		if playerGui:GetAttribute("FactoryJourneyReturn") == "Tree" then
			playerGui:SetAttribute("FactoryJourneyReturn", nil)
			Focus.open(playerGui, "FactorySkillTreeOpen")
			return
		end
		active, confirmed = "Home", false
		list.CanvasPosition = Vector2.zero
		refresh()
		animatePage()
	end)
	local function open(page: string?)
		active, confirmed = page or "Home", false
		list.CanvasPosition = Vector2.zero
		playerGui:SetAttribute("FactoryJourneyReturn", nil)
		screen.Enabled = true
		Focus.open(playerGui, "FactoryJourneyOpen")
		refresh()
		animatePage()
	end
	local launch = button(gui, "Facility Console", function() open() end)
	launch.Size, launch.Position = UDim2.fromOffset(114, 30), UDim2.new(0, 16, 1, -310)
	launch.Modal = false
	playerGui:GetAttributeChangedSignal("FactoryJourneyOpen"):Connect(function()
		screen.Enabled = playerGui:GetAttribute("FactoryJourneyOpen") == true
		if not screen.Enabled then confirmed = false; read()
		else
			local requested = playerGui:GetAttribute("FactoryJourneyPage")
			if requested == "Ascension" or requested == "Research" then active = requested; playerGui:SetAttribute("FactoryJourneyPage", nil); list.CanvasPosition = Vector2.zero end
			refresh()
		end
	end)
	remote.OnClientEvent:Connect(function(kind, value)
		if kind == "Open" then open()
		elseif kind == "OpenExpeditions" then open("Expeditions")
		elseif kind == "Notice" and typeof(value) == "string" then status.Text = value; refresh() end
	end)
	player:GetAttributeChangedSignal("FactoryJourney"):Connect(refresh)
	local expeditionHud = text(gui, "", 36)
	expeditionHud.Position, expeditionHud.Size = UDim2.new(0.5, -145, 0, 48), UDim2.fromOffset(290, 36)
	expeditionHud.BackgroundTransparency, expeditionHud.BackgroundColor3 = 0.22, navy
	local function expeditionStatus()
		expeditionHud.Text = player:GetAttribute("ExpeditionStatus") :: string? or ""
		expeditionHud.Visible = player:GetAttribute("ExpeditionActive") == true
		if screen.Enabled then refresh() end
	end
	player:GetAttributeChangedSignal("ExpeditionStatus"):Connect(expeditionStatus)
	player:GetAttributeChangedSignal("ExpeditionActive"):Connect(expeditionStatus)
	expeditionStatus()
	local slots = {}
	for index, key in { Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C } do
		local input = ({ Enum.KeyCode.ButtonL3, Enum.KeyCode.ButtonR3, Enum.KeyCode.DPadUp })[index]
		local row = button(gui, "", function() if not screen.Enabled then send("AbilityUse", tostring(index)) end end)
		row.Position, row.Size = UDim2.new(1, -165, 1, -170 + (index - 1) * 37), UDim2.fromOffset(150, 34)
		slots[index] = row
		ContextActionService:BindAction("FactoryAbility" .. index, function(_, phase)
			if phase ~= Enum.UserInputState.Begin or screen.Enabled or not row.Visible then return Enum.ContextActionResult.Pass end
			send("AbilityUse", tostring(index))
			return Enum.ContextActionResult.Sink
		end, false, key, input)
	end
	local nextHud = 0
	RunService.Heartbeat:Connect(function()
		local now = workspace:GetServerTimeNow()
		if now < nextHud then return end
		nextHud = now + 0.1
		for index, row in slots do
			local id = player:GetAttribute("AbilitySlot" .. index)
			local ability = if typeof(id) == "string" then Abilities[id] else nil
			local cooldown = math.max(0, math.ceil((player:GetAttribute("AbilityReady" .. index) :: number? or 0) - now))
			row.Visible = ability ~= nil and not screen.Enabled and not playerGui:GetAttribute("FactorySkillTreeOpen")
			if ability then
				local current = player:GetAttribute("AbilityCharges" .. index) :: number? or 1
				local max = player:GetAttribute("AbilityMaxCharges" .. index) :: number? or 1
				local interval = player:GetAttribute("AbilityRecharge" .. index) :: number? or 0
				local deadline = player:GetAttribute("AbilityReady" .. index) :: number? or 0
				if interval > 0 and deadline > 0 and now >= deadline then current = math.min(max, current + 1 + math.floor((now - deadline) / interval)) end
				row.Text = ({ "Z · ", "X · ", "C · " })[index] .. ability.name .. " · " .. current .. "/" .. max
					.. (if cooldown > 0 and current == 0 then " · " .. cooldown .. "s" else "")
			end
		end
	end)
	read()
end

return Menu
