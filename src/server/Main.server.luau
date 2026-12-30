--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
Players.CharacterAutoLoads = false

local PlotConfig = require(ReplicatedStorage.FactoryShared.PlotConfig)
local FactoryConfig = require(script.Parent.Config.Factory)
local Journey = require(script.Parent.ProgressionService)
local Boss = require(script.Parent.SharedBoss)
local Events = require(script.Parent.WorldEvents)
local Commands = require(script.Parent.EncounterCommands)
local Products = require(ReplicatedStorage.FactoryShared.ProductVariants)
local Wallet = require(script.Parent.BossWallet)
local EncounterConfig = require(ReplicatedStorage.FactoryShared.EncounterCatalog)
local Pets = require(script.Parent.PetService)
local Prestige = require(script.Parent.PrestigeService)
local CollectionIndex = require(script.Parent.CollectionIndex)
local Economy = require(script.Parent.PlayerEconomy)
local Upgrades = require(script.Parent.UpgradeService)
local WeaponInventory = require(script.Parent.WeaponInventory)
local SwordVisual = require(script.Parent.SwordVisual)
local Profiles = require(script.Parent.ProfileService)
local Abilities = require(script.Parent.ActiveAbilities)
local Expedition = require(script.Parent.ExpeditionService)
local Plots = require(script.Parent.FactoryPlots)
local Access = require(script.Parent.PlotAccess)
local Stats = require(script.Parent.ProductionStats)

type Entry = { slot: number, plot: Plots.Plot?, connections: { RBXScriptConnection }, characterConnections: { RBXScriptConnection } }
local entries: { [Player]: Entry } = {}
local available = {}
local shuttingDown = false
local combat = ReplicatedStorage:WaitForChild("FactoryCombat") :: RemoteEvent
local vacuum = ReplicatedStorage:WaitForChild("FactoryVacuum") :: RemoteEvent
local deposit = ReplicatedStorage:WaitForChild("FactoryDeposit") :: RemoteEvent
local upgrade = ReplicatedStorage:WaitForChild("FactoryUpgrade") :: RemoteEvent

assert(FactoryConfig.UpdateInterval > 0 and FactoryConfig.MaxUpdateDelta >= FactoryConfig.UpdateInterval,
	"Invalid factory update timing")
Profiles.start()
Plots.start()
Access.start()
Economy.start()
SwordVisual.install()
local visuals = require(script.Parent.SourcedVisuals)
visuals.installVacuum()
visuals.installPetTemplate()
WeaponInventory.start()
for index = PlotConfig.MaxPlayers - 1, 0, -1 do
	table.insert(available, index)
end

local function activePlot(player: Player): Plots.Plot?
	local entry = entries[player]
	return if entry and Profiles.active(player) then entry.plot else nil
end

local encounters = ReplicatedStorage:WaitForChild("FactoryEncounters") :: RemoteEvent
Events.init({
	spawn = function(player, serial, variant, count)
		local plot = activePlot(player)
		return if plot and not Expedition.active(player) and plot.survival:target() then plot.creatures:spawnEventWave(serial, variant, count) else 0
	end,
	clear = function(player, serial)
		local entry = entries[player]
		if entry and entry.plot then entry.plot.creatures:clearEvent(serial) end
	end,
})
Stats.observeProduction(Events.production)
Boss.setResourceReward(function(player, variant, count)
	local plot = activePlot(player)
	if plot then plot.drops:add(plot.spawn.Position + Vector3.new(6, 0, 0), count, nil, variant) end
end)
Commands.start(encounters, function(player)
	local plot = activePlot(player)
	return plot ~= nil and plot.creatures:spawnRareEncounter()
end, {
	journeystatus = function(player)
		local state = Journey.snapshot(player)
		if not state then return "Journey unavailable." end
		local prestige = Prestige.snapshot(player)
		return string.format("Facility %s · Prestige %d (%d credits) · Ascension %d (%d credits) · Training %d/8",
			state.biome, prestige.count, prestige.credits, state.ascensions, state.credits, state.tutorial)
	end,
	testslime = function(player, args)
		local plot = activePlot(player)
		return if plot and plot.creatures:spawnForTesting(args[2] or "", tonumber(args[3] or "1") or 0)
			then "Slimes spawned." else "Use !testslime <variant ID> [1–12]."
	end,
	bossmove = function(player, args)
		return if Boss.testMove(player, tonumber(args[2] or "") or 0) then "Attack started." else "Join a fight and use !bossmove <ability number>."
	end,
	bossphase = function(player, args)
		return if Boss.testPhase(player, tonumber(args[2] or "") or 0) then "Phase set." else "Join a fight and use !bossphase <1–3>."
	end,
	combatgod = function(player)
		local enabled = player:GetAttribute("CombatTestInvulnerable") ~= true
		player:SetAttribute("CombatTestInvulnerable", enabled)
		return if enabled then "Combat invulnerability enabled." else "Combat invulnerability disabled."
	end,
	maxprestige = function(player) return Prestige.maxForTesting(player) end,
	testcash = function(player, args)
		local amount = tonumber(args[2] or "")
		if not amount or amount < 1 or amount > 100000 or amount % 1 ~= 0 then return "Use !testcash <1–100000>." end
		Economy.creditMoney(player, amount)
		return "Test cash credited."
	end,
	testcrystal = function(player, args)
		local plot = activePlot(player)
		local variant, amount = args[2] or "", tonumber(args[3] or "1")
		if not plot or not Products.valid(variant) or not amount or amount < 1 or amount > 100 or amount % 1 ~= 0 then
			return "Use !testcrystal <variant> [1–100]."
		end
		plot.drops:add(plot.spawn.Position + Vector3.new(6, 0, 0), amount, nil, variant)
		return "Test crystals dropped beside your spawn."
	end,
	testelite = function(player, args)
		local plot = activePlot(player)
		return if plot and plot.creatures:spawnForTesting(args[2] or "common", 1, args[3] or "Armored") then "Elite spawned." else "Use !testelite <variant> <Modifier>."
	end,
	testexpedition = function(player, args)
		local plot = activePlot(player)
		return if plot and not plot.survival.encounterCenter then Expedition.start(player, plot, args[2] or "normal") else "Expedition unavailable."
	end,
	testability = function(player, args)
		local plot = activePlot(player)
		return if plot and not Expedition.active(player) then Abilities.equip(player, plot, args[2] or "", tonumber(args[3] or "1") or 0) else "Ability testing unavailable."
	end,
	testorder = function(player, args) return Journey.action(player, "AcceptOrder", args[2] or "standard") or "Order unavailable." end,
	testchallenge = function(player, args)
		local difficulty = tonumber(args[3] or "2")
		if not difficulty or difficulty % 1 ~= 0 or difficulty < 1 or difficulty > 3 then return "Use !testchallenge <boss> <1–3>." end
		return if Events.startBoss(args[2] or "slimeking", difficulty, true) then "Challenge registration opened." else "Encounter unavailable."
	end,
	resettutorial = function(player)
		return if Journey.resetTutorial(player) then "Training restarted." else "Journey unavailable."
	end,
})

local nextEncounterRequest: { [Player]: number } = {}
encounters.OnServerEvent:Connect(function(player: Player, action: unknown)
	local plot = activePlot(player)
	if not plot or typeof(action) ~= "string" then return end
	local now = os.clock()
	if now < (nextEncounterRequest[player] or 0) then return end
	nextEncounterRequest[player] = now + 0.4
	if action == "Join" and not Expedition.active(player) then Boss.join(player, plot.survival)
	elseif action == "Leave" then Boss.leave(player)
	elseif action == "EventToggle" then Events.toggle(player)
	elseif action == "ExchangeMoney" then
		if Wallet.spend(player, EncounterConfig.Exchange.MoneyCost) then Economy.creditMoney(player, EncounterConfig.Exchange.Money) end
	elseif action == "ExchangeCrate" then
		local exchange = EncounterConfig.Exchange
		if Wallet.spend(player, exchange.CrateCost) and not Pets.grantCrates(player, exchange.CrateTier, 1) then Wallet.credit(player, exchange.CrateCost) end
	end
end)

local journeyRemote = ReplicatedStorage:WaitForChild("FactoryJourney") :: RemoteEvent
local nextJourney: { [Player]: number } = {}
journeyRemote.OnServerEvent:Connect(function(player: Player, action: unknown, id: unknown, value: unknown)
	local plot = activePlot(player)
	if not plot or typeof(action) ~= "string" or #action > 24 or typeof(id) ~= "string" or #id > 40 then return end
	local now = os.clock()
	if now < (nextJourney[player] or 0) then return end
	nextJourney[player] = now + 0.28
	local message
	if action == "WeaponAssign" and typeof(value) == "number" then
		local humanoid = plot.survival.humanoid
		message = if not humanoid or humanoid.Health <= 0 or Expedition.active(player) or plot.survival.encounterCenter
			or plot.survival:target() then "Assign weapons away from active combat." else WeaponInventory.assign(player, id, value)
	elseif action == "WeaponSelect" and (id == "1" or id == "2" or id == "3") then
		WeaponInventory.select(player, tonumber(id) :: number)
	elseif action == "BossChallenge" and typeof(value) == "number" and value % 1 == 0 and value >= 1 and value <= 3 then
		local boss = EncounterConfig.Bosses[id]
		local profile = Journey.snapshot(player)
		local rank = if profile then profile.operations.bossRank[id] or 0 else 0
		if not boss or Expedition.active(player) or not plot.survival.humanoid or plot.survival.humanoid.Health <= 0
			or (boss.biome and not Journey.hasBiome(player, boss.biome)) or rank < value - 1 then
			message = "Challenge locked. Clear the preceding difficulty first."
		else
			message = if Events.startBoss(id, value) then "Boss registration opened." else "A server encounter is already active."
		end
	elseif action == "AbilityEquip" and typeof(value) == "number" then
		message = if Expedition.active(player) then "Leave the expedition first." else Abilities.equip(player, plot, id, value)
	elseif action == "AbilityUse" and (id == "1" or id == "2" or id == "3") then
		Abilities.activate(player, plot, Expedition.creatures(player) or plot.creatures, tonumber(id) :: number)
	elseif action == "ExpeditionJoin" and typeof(value) == "number" then
		message = Expedition.join(player, plot, value)
	elseif action == "ExpeditionStart" then
		message = if plot.survival.encounterCenter ~= nil then "Leave the boss encounter first." else Expedition.start(player, plot, id)
	elseif action == "ExpeditionLeave" then
		Expedition.leave(player)
	elseif Expedition.active(player) and (action == "Travel" or action == "Ascend") then
		message = "Leave the expedition first."
	elseif action == "Travel" then
		message = if Plots.travel(plot, player, id) then "Facility entered." else "Visit your terminal and check the facility requirements."
	elseif action == "Ascend" then
		message = Journey.ascend(player, value, function() return Plots.snapshot(player, plot) end, function(saved)
			if player.Parent == Players then
				player:Kick(if saved then "Ascension saved. Rejoin to begin your next run." else "Ascension save was not confirmed. Rejoin to check your profile.")
			end
		end)
	elseif action == "Research" then
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		message = if root and root:IsA("BasePart") and (root.Position - plot.scene.terminal.Position).Magnitude <= 12
			then Journey.action(player, action, id, value) else "Use your factory terminal to research."
	else
		message = Journey.action(player, action, id, value)
	end
	if message then journeyRemote:FireClient(player, "Notice", message) end
end)

Upgrades.start(upgrade, function(player, node)
	local plot = activePlot(player)
	Journey.record(player, "upgrade")
	if node.branch == "Pets" then Pets.refresh(player) end
	local unlock = node.unlock
	if plot and unlock then
		if unlock.machine then
			Journey.record(player, "automation")
			plot.automation:activate(player)
		end
	end
end)

local collection = ReplicatedStorage:WaitForChild("FactoryCollectionClaim") :: RemoteEvent
collection.OnServerEvent:Connect(function(player, id)
	if activePlot(player) then CollectionIndex.claim(player, id) end
end)

local prestige = ReplicatedStorage:WaitForChild("FactoryPrestige") :: RemoteEvent
prestige.OnServerEvent:Connect(function(player, action, value)
	local plot = activePlot(player)
	if not plot then return end
	if action == "perk" then
		prestige:FireClient(player, Prestige.buy(player, value))
	elseif action == "reset" then
		prestige:FireClient(player, Prestige.reset(player, value, function()
			return Plots.snapshot(player, plot)
		end, function(saved)
			if player.Parent == Players then
				player:Kick(if saved then "Prestige saved. Rejoin to start your new factory."
					else "Prestige save could not be confirmed. Rejoin to check your progress.")
			end
		end))
	end
end)

local petRemote = ReplicatedStorage:WaitForChild("FactoryPets") :: RemoteEvent
petRemote.OnServerEvent:Connect(function(player, action, key)
	if not activePlot(player) then return end
	local message, award = Pets.request(player, action, key)
	if message then petRemote:FireClient(player, message, award) end
end)

local dash = ReplicatedStorage:WaitForChild("FactoryDash") :: RemoteEvent
dash.OnServerEvent:Connect(function(player)
	local plot = activePlot(player)
	if plot then plot.survival:dash() end
end)

combat.OnServerEvent:Connect(function(player: Player, action: unknown, direction: unknown)
	local plot = activePlot(player)
	if plot and not Expedition.handle(player, action, direction) then plot.weapons:handle(player, action, direction) end
end)
vacuum.OnServerEvent:Connect(function(player: Player, held: unknown)
	local plot = activePlot(player)
	if plot then plot.vacuum:handle(player, held) end
end)
deposit.OnServerEvent:Connect(function(player: Player)
	local plot = activePlot(player)
	if plot then plot.line:depositResources(player, deposit) end
end)

local function disconnect(connections: { RBXScriptConnection })
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

local function remove(player: Player, reason: string?)
	Expedition.leave(player, false)
	Abilities.remove(player)
	WeaponInventory.remove(player)
	local entry = entries[player]
	if not entry then
		return
	end
	Boss.leave(player, true)
	Events.remove(player)
	nextEncounterRequest[player] = nil
	Profiles.close(player, reason) -- Snapshot while the wallet, upgrades and machines still exist.
	entries[player] = nil
	disconnect(entry.connections)
	disconnect(entry.characterConnections)
	local plot = entry.plot
	if plot then
		player.RespawnLocation = nil
		plot.root:Destroy()
	end
	Upgrades.remove(player)
	CollectionIndex.remove(player)
	Wallet.remove(player)
	Pets.remove(player)
	Journey.remove(player)
	nextJourney[player] = nil
	Prestige.remove(player)
	Economy.remove(player)
	table.insert(available, entry.slot)
end

if RunService:IsStudio() then
	local wipe = Instance.new("RemoteEvent")
	wipe.Name = "FactoryDevWipeProfile"
	wipe.OnServerEvent:Connect(function(player: Player)
		if not activePlot(player) then return end
		Profiles.wipeStudio(player, function(saved)
			if player.Parent == Players then
				player:Kick(if saved then "Studio test save wiped. Stop and start Play to begin fresh."
					else "Studio test wipe could not be confirmed. See Server Output before trying again.")
			end
		end)
	end)
	wipe.Parent = ReplicatedStorage
end

local function join(player: Player)
	if entries[player] or shuttingDown or player.Parent ~= Players then
		return
	end
	local slot = table.remove(available)
	if slot == nil then
		player:Kick("This server has no free factory plots. Please join another server.")
		return
	end
	local entry: Entry = { slot = slot, plot = nil, connections = {}, characterConnections = {} }
	entries[player] = entry
	local data, reason = Profiles.open(player)
	if not data or entries[player] ~= entry or not Profiles.active(player) then
		if entries[player] == entry then
			remove(player)
		end
		if player.Parent == Players and not shuttingDown then
			warn("Factory data was not loaded for " .. player.UserId .. ": " .. tostring(reason))
			player:Kick("Your factory data could not be loaded safely. Please rejoin in a moment.")
		end
		return
	end

	local ok, failure = pcall(function()
		Economy.load(player, data.money, data.storage, data.storageVariants)
		CollectionIndex.load(player, data.collection)
		Upgrades.load(player, data.upgrades)
		Prestige.load(player, data.prestige)
		Journey.load(player, data.journey)
		Abilities.load(player)
		Wallet.load(player, data.bossTokens)
		Pets.load(player, data.pets)
		local plot = Plots.create(player, slot, data, combat, deposit)
		entry.plot = plot
		Profiles.attach(player, function()
			return Plots.snapshot(player, plot)
		end)
		WeaponInventory.load(player)
	end)
	if not ok then
		warn("Factory setup failed for " .. player.UserId .. ": " .. tostring(failure))
		remove(player)
		player:Kick("Your factory could not be started. Please rejoin.")
		return
	end

	local function spawnCharacter()
		if entries[player] == entry and Profiles.active(player) and player.Parent == Players then
			local spawned, failure = pcall(player.LoadCharacterAsync, player)
			if not spawned and player.Parent == Players and entries[player] == entry then
				warn("Factory spawn failed: " .. tostring(failure))
				remove(player)
				player:Kick("Your character could not be loaded. Please rejoin.")
			end
		end
	end
	table.insert(entry.connections, player.CharacterAdded:Connect(function(character)
		disconnect(entry.characterConnections)
		table.insert(entry.characterConnections, character.DescendantAdded:Connect(Access.configurePart))
		for _, item in character:GetDescendants() do
			Access.configurePart(item)
		end
		task.spawn(function()
			local humanoid = character:WaitForChild("Humanoid", 10)
			if humanoid and humanoid:IsA("Humanoid") and entries[player] == entry and player.Character == character then
				local plot = entry.plot
				if plot then
					plot.survival:spawn(character, humanoid)
					Boss.onSpawn(player)
				end
				table.insert(entry.characterConnections, humanoid.Died:Once(function()
					task.delay(Players.RespawnTime, function()
						if player.Character == character or player.Character == nil then
							spawnCharacter()
						end
					end)
				end))
			end
		end)
	end))
	spawnCharacter()
end

Players.PlayerRemoving:Connect(function(player)
	remove(player, "PlayerRemoving")
end)
Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end

local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	if shuttingDown then return end
	elapsed += dt
	local factoryStep = elapsed >= FactoryConfig.UpdateInterval
	local step = math.min(elapsed, FactoryConfig.MaxUpdateDelta)
	if factoryStep then
		elapsed = 0
		Events.update(step)
		Profiles.step(function(player)
			remove(player)
			player:Kick("Your factory session could not be renewed safely. Please rejoin.")
		end)
	end
	for player in entries do
		local plot = activePlot(player)
		if not plot then continue end
		plot.survival:update(dt)
		if Expedition.active(player) then
			Expedition.update(player, dt)
		else
			plot.creatures:update(dt)
			plot.weapons:update(dt)
		end
		if factoryStep then
			if not PlotConfig.AllowVisitors then
				for otherPlayer, entry in entries do
					if otherPlayer ~= player and entry.plot then
						Plots.returnVisitor(player, plot, entry.plot)
					end
				end
			end
			plot.vacuum:update(step)
			plot.line:update(step)
			plot.automation:update(step)
		end
	end
	Stats.update(dt)
end)

game:BindToClose(function()
	shuttingDown = true
	Profiles.beginShutdown()
	for player in entries do
		remove(player)
	end
	Profiles.awaitShutdown()
end)
