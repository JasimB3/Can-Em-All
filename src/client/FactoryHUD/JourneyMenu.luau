--!strict

local Http = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Config = require(ReplicatedStorage.FactoryShared.EndgameCatalog)
local Biomes = require(ReplicatedStorage.FactoryShared.BiomeCatalog)
local Variants = require(ReplicatedStorage.FactoryShared.CreatureVariants)
local Focus = require(script.Parent.MenuFocus)

local Menu = {}
local navy = Color3.fromRGB(24, 44, 63)
local cream = Color3.fromRGB(245, 229, 190)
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
	row.BackgroundColor3, row.TextColor3, row.Font, row.TextSize = Color3.fromRGB(49, 78, 104), cream, Enum.Font.GothamBold, 13
	row.Parent = parent
	row.Activated:Connect(callback)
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
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize, limit.Parent = Vector2.new(680, 665), panel

	local active = "Facilities"
	local confirmed = false
	local tabs = Instance.new("Frame")
	tabs.Size, tabs.BackgroundTransparency, tabs.Parent = UDim2.new(1, -16, 0, 77), 1, panel
	tabs.Position = UDim2.fromOffset(8, 8)
	local tabLayout = Instance.new("UIGridLayout")
	tabLayout.CellSize, tabLayout.CellPadding, tabLayout.Parent = UDim2.new(0.25, -4, 0, 34), UDim2.fromOffset(4, 4), tabs
	local list = Instance.new("ScrollingFrame")
	list.Size, list.Position = UDim2.new(1, -20, 1, -142), UDim2.fromOffset(10, 87)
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
		elseif active == "Research" then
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
					.. (if perk.startingMoney > 0 then "Starting cash $" .. perk.startingMoney else statList(perk.effects))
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

	for _, name in { "Facilities", "Research", "Contracts", "Specialize", "Ascension", "Settings", "Tutorial", "Close" } do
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
		if not screen.Enabled then confirmed = false; read() end
	end)
	remote.OnClientEvent:Connect(function(kind, value)
		if kind == "Open" then open()
		elseif kind == "Notice" and typeof(value) == "string" then status.Text = value end
	end)
	player:GetAttributeChangedSignal("FactoryJourney"):Connect(refresh)
	read()
end

return Menu
