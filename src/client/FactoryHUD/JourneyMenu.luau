--!strict

local Theme = require(script.Parent.FactoryTheme)

local Http = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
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

	local active = "Facilities"
	local confirmed = false
	local tabs = Instance.new("Frame")
	tabs.Size, tabs.BackgroundTransparency, tabs.Parent = UDim2.new(1, -16, 0, 115), 1, panel
	tabs.Position = UDim2.fromOffset(8, 8)
	local tabLayout = Instance.new("UIGridLayout")
	tabLayout.CellSize, tabLayout.CellPadding, tabLayout.Parent = UDim2.new(0.25, -4, 0, 34), UDim2.fromOffset(4, 4), tabs
	local list = Instance.new("ScrollingFrame")
	list.Size, list.Position = UDim2.new(1, -20, 1, -180), UDim2.fromOffset(10, 125)
	list.BackgroundTransparency, list.BorderSizePixel, list.AutomaticCanvasSize = 1, 0, Enum.AutomaticSize.Y
	list.CanvasSize, list.Parent = UDim2.fromOffset(0, 0), panel
	local layout = Instance.new("UIListLayout")
	layout.Padding, layout.Parent = UDim.new(0, 6), list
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

	local function refresh()
		read()
		if not screen.Enabled then return end
		for _, child in list:GetChildren() do if child ~= layout then child:Destroy() end end
		if active == "Facilities" then
			text(list, "Use your plot’s Facility Terminal to travel. Stored crystals and queued cans go with you.", 40)
			for _, id in Biomes.Order do
				local facility = Biomes.ById[id]
				local prestige = player:GetAttribute("PrestigeCount") :: number? or 0
				local allowed = Biomes.allowed(id, prestige, state.ascensions, state.unlocked)
				text(list, facility.name .. "\n" .. facility.description, 43).TextColor3 = facility.accent
				local caption = if state.biome == id then "Current facility" elseif allowed then "Travel"
					else string.format("Locked · Prestige %d%s", facility.prestige, if facility.ascension > 0 then " + Ascension " .. facility.ascension else "")
				local row = button(list, caption, function() if allowed and state.biome ~= id then send("Travel", id) end end)
				row.Active = allowed and state.biome ~= id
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
				local parts = {}
				for variant, needed in item.needs do
					local count = if order and order.id == id then order.counts[variant] or 0 else 0
					table.insert(parts, variant:gsub("_", " ") .. " " .. count .. "/" .. needed)
				end
				table.sort(parts)
				text(list, item.customer .. " · " .. item.name .. " · $" .. item.reward .. "\n" .. table.concat(parts, "   "), 55)
				button(list, if order and order.id == id then "Delivering" elseif mastery < item.mastery then "Requires " .. item.mastery .. " shipments" else "Accept shipment",
					function() if not order and (not primary or allowSecond and not parallel) and mastery >= item.mastery then send("AcceptOrder", id) end end)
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
					button(list, item.label .. " · " .. item.rooms .. " rooms", function()
						send("ExpeditionStart", id)
						playerGui:SetAttribute("FactoryJourneyOpen", false)
					end)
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
				text(list, ability.name .. " · " .. ability.cooldown .. "s cooldown", 35)
				button(list, "Equip in slot 1", function() send("AbilityEquip", id, 1) end)
				button(list, "Equip in slot 2", function() send("AbilityEquip", id, 2) end)
				button(list, "Equip in slot 3", function() send("AbilityEquip", id, 3) end)
			end
		elseif active == "Bosses" then
			local ranks = if state.operations then state.operations.bossRank else {}
			for _, id in Bosses.BossOrder do
				local boss = Bosses.Bosses[id]
				text(list, boss.name, 32)
				for level, difficulty in { "Normal", "Hard", "Nightmare" } do
					local available = (ranks[id] or 0) >= level - 1
					button(list, difficulty .. (if available then "" else " · Clear previous difficulty"), function()
						if available then send("BossChallenge", id, level) end
					end)
				end
			end
		elseif active == "Research" then
			local operations = state.operations or { fragments = 0, research = false }
			text(list, operations.fragments .. " mutation fragments", 36)
			button(list, if operations.research then "Reactive Plating researched" else "Reactive Plating · 15 fragments · +6% resistance",
				function() if not operations.research then send("MutationResearch", "") end end)
			text(list, "Spend exact crystal variants at your own terminal. Research survives regular prestige.", 45)
			for id, item in Config.Research do
				local cost = Variants.ById[item.resource].name .. " crystals ×" .. item.amount
				local requirement = (if item.requires then " · Requires " .. Config.Research[item.requires].name else "")
				text(list, item.name .. " · " .. cost .. requirement .. "\n" .. item.description, 52)
				button(list, if state.research[id] then "Completed" else "Research " .. item.name, function() send("Research", id) end)
			end
		elseif active == "Contracts" then
			for id, item in Config.Contracts do
				local progress = state.progress[id] or 0
				text(list, string.format("%s   %d / %d", item.name, progress, item.amount), 31)
				button(list, if state.claimed[id] then "Claimed" elseif progress >= item.amount then "Claim $" .. item.money else "In progress",
					function() if progress >= item.amount and not state.claimed[id] then send("Claim", id) end end)
			end
		elseif active == "Specialize" then
			text(list, string.format("Switching costs $%d. Effects apply immediately.", Config.SwitchCost), 36)
			for id, item in Config.Paths do
				text(list, item.name .. "\n" .. item.description .. "\n" .. statList(item.effects), 62)
				button(list, if state.path == id then "Active" else "Switch to " .. item.name, function() send("Specialize", id) end)
			end
		elseif active == "Ascension" then
			local rule = Config.Ascension
			text(list, string.format("Ascension %d · %d credits\nRequires Prestige %d, %s access, %d regular upgrades, %d prestige perks and %d boss discovery.",
				state.ascensions, state.credits, rule.Prestige, Biomes.ById[rule.Biome].name, rule.Upgrades, rule.Perks, rule.Bosses), 66)
			text(list, "Resets money, factory queues and storage, weapons, regular upgrades, prestige, research and specialization. Keeps pets, collections, tokens, unlocked facilities, contracts, settings and ascension perks.", 86)
			button(list, if confirmed then "Confirm ascension and rejoin" else "Review ascension reset", function()
				if confirmed then send("Ascend", "", state.ascensions) else confirmed = true; task.defer(refresh) end
			end)
			for id, perk in Config.Perks do
				text(list, perk.name .. " · " .. perk.cost .. " credits\n"
					.. (if perk.startingMoney > 0 then "Starting cash $" .. perk.startingMoney else perk.description or statList(perk.effects))
					.. (if perk.requires then " · Requires " .. Config.Perks[perk.requires].name else ""), 52)
				button(list, if state.perks[id] then "Owned" else "Buy " .. perk.name, function() send("AscensionPerk", id) end)
			end
		elseif active == "Settings" then
			for _, item in { {"master","Master volume"}, {"music","Music volume"}, {"effects","Effects volume"} } do
				local volume = state.settings[item[1]] or 100
				button(list, item[2] .. " · " .. volume .. "% (tap to cycle)", function() send("Setting", item[1], if volume == 0 then 100 else math.max(0, volume - 25)) end)
			end
			for _, item in { {"damage","Hide damage numbers"}, {"pets","Hide other players’ pets"}, {"reduced","Reduce visual effects"}, {"skip","Skip crate animation"} } do
				local enabled = state.settings[item[1]] == 1
				button(list, item[2] .. (if enabled then " · On" else " · Off"), function() send("Setting", item[1], if enabled then 0 else 1) end)
			end
		elseif active == "Tutorial" then
			text(list, instructions[state.tutorial + 1] or "Training complete.", 68)
			button(list, "Skip training", function() send("SkipTutorial", "") end)
		end
	end

	for _, name in { "Facilities", "Research", "Orders", "Expeditions", "Abilities", "Bosses", "Contracts", "Specialize", "Ascension", "Settings", "Tutorial", "Close" } do
		button(tabs, name, function()
			if name == "Close" then playerGui:SetAttribute("FactoryJourneyOpen", false); return end
			active, confirmed = name, false
			list.CanvasPosition = Vector2.zero
			refresh()
		end)
	end
	local function open()
		screen.Enabled = true
		Focus.open(playerGui, "FactoryJourneyOpen")
		refresh()
	end
	local launch = button(gui, "Facility Console", open)
	launch.Size, launch.Position = UDim2.fromOffset(114, 30), UDim2.new(0, 16, 1, -310)
	launch.Modal = false
	playerGui:GetAttributeChangedSignal("FactoryJourneyOpen"):Connect(function()
		screen.Enabled = playerGui:GetAttribute("FactoryJourneyOpen") == true
		if not screen.Enabled then confirmed = false; read()
		else
			local requested = playerGui:GetAttribute("FactoryJourneyPage")
			if requested == "Ascension" then active = requested; playerGui:SetAttribute("FactoryJourneyPage", nil); list.CanvasPosition = Vector2.zero end
			refresh()
		end
	end)
	remote.OnClientEvent:Connect(function(kind, value)
		if kind == "Open" then open()
		elseif kind == "OpenExpeditions" then active = "Expeditions"; open()
		elseif kind == "Notice" and typeof(value) == "string" then status.Text = value end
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
			row.Visible = ability ~= nil and not screen.Enabled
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
