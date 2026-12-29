--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.FactoryShared.EncounterCatalog)
local Journey = require(script.Parent.ProgressionService)
local Economy = require(script.Parent.PlayerEconomy)
local Profiles = require(script.Parent.ProfileService)
local Upgrades = require(script.Parent.UpgradeService)
local Boss = require(script.Parent.SharedBoss)
local remote = ReplicatedStorage:WaitForChild("FactoryEncounters") :: RemoteEvent

type Adapter = { spawn: (Player, number, string, number) -> number, clear: (Player, number) -> () }
type Member = { progress: number, quota: number, wave: number, left: number, joined: boolean }
type Running = { id: string, serial: number, definition: Config.Event, members: { [Player]: Member },
	active: boolean, ends: number, retryAt: number, goal: number }
local Events = {}
local current: Running? = nil
local adapter: Adapter? = nil
local counter = 0
local nextBoss, nextEvent, cooldownUntil, nextPublish = 0, 0, 0, 0
local wasBoss, eventBoss = false, false
local cooldowns: { [string]: number } = {}
local random = Random.new()

local function eligible(biome: string?): boolean
	if not biome then return true end
	for _, player in Players:GetPlayers() do
		if Profiles.active(player) and player:GetAttribute("FactoryBiome") == biome then return true end
	end
	return false
end

function Events.init(callbacks: Adapter)
	adapter = callbacks
	local now = workspace:GetServerTimeNow()
	nextBoss, nextEvent = now + Config.BossInterval, now + Config.EventInterval
end

function Events.startBoss(id: string, difficulty: number?, challengeTest: boolean?): boolean
	if current or Boss.active() then return false end
	local name = id
	if id == "random" then
		local options = {}
		for _, boss in Config.BossOrder do
			if eligible(Config.Bosses[boss].biome) then table.insert(options, boss) end
		end
		name = options[random:NextInteger(1, #options)]
	end
	return Boss.start(name, difficulty, challengeTest)
end

function Events.start(id: string): boolean
	if current or Boss.active() then return false end
	if id == "random" then id = Config.EventOrder[random:NextInteger(1, #Config.EventOrder)] end
	local definition = Config.Events[id]
	if not definition then return false end
	if definition.mode == "boss" then
		eventBoss = Events.startBoss("random")
		return eventBoss
	end
	counter += 1
	current = { id = id, serial = counter, definition = definition, members = {}, active = false,
		ends = workspace:GetServerTimeNow() + definition.announcement, retryAt = 0, goal = 0 }
	remote:FireAllClients("Notice", definition.name .. " starts shortly.")
	return true
end

local function cleanup(event: Running)
	for player in event.members do
		if adapter then adapter.clear(player, event.serial) end
	end
	remote:FireAllClients("Event", nil)
end

function Events.stop(completed: boolean?, timedOut: boolean?): boolean
	local event = current
	if not event then
		if eventBoss and Boss.active() then
			eventBoss = false
			return Boss.stop()
		end
		return false
	end
	current = nil
	local now = workspace:GetServerTimeNow()
	cooldowns[event.id] = now + event.definition.cooldown
	cooldownUntil = now + Config.Cooldown
	if completed then
		for player, member in event.members do
			if member.joined and member.progress >= member.quota and Profiles.active(player) then
				Economy.creditMoney(player, event.definition.reward)
				Journey.record(player, "event")
				remote:FireClient(player, "Notice", event.definition.name .. " reward: $" .. event.definition.reward)
			end
		end
	end
	cleanup(event)
	remote:FireAllClients("Notice", event.definition.name .. (if timedOut then " ended before the goal was met." elseif completed then " ended." else " was cancelled."))
	return true
end

local function startActive(event: Running, now: number)
	event.active, event.ends = true, now + event.definition.duration
	for _, player in Players:GetPlayers() do
		if not Profiles.active(player) or (event.definition.biome and player:GetAttribute("FactoryBiome") ~= event.definition.biome) then continue end
		local definition = event.definition
		local quota = if definition.mode == "factory" then math.clamp(math.floor(Upgrades.stat(player, "ProcessRate") * 5), Config.FactoryQuota, Config.FactoryMaxQuota)
			elseif definition.mode == "waves" then (definition.waves or 1) * (definition.perWave or 1) else 1
		event.members[player] = { progress = 0, quota = quota, wave = 0, left = 0, joined = definition.mode ~= "waves" }
		event.goal += quota
	end
	remote:FireAllClients("Notice", event.definition.name .. " is live.")
end

function Events.toggle(player: Player)
	local event = current
	local member = event and event.members[player]
	if not event or not member or event.definition.mode ~= "waves" then return end
	member.joined = not member.joined
	if not member.joined then
		if adapter then adapter.clear(player, event.serial) end
		member.wave, member.left, member.progress = 0, 0, 0
	end
end

function Events.remove(player: Player)
	local event = current
	if not event then return end
	local member = event.members[player]
	if not member then return end
	if adapter then adapter.clear(player, event.serial) end
	event.goal -= member.quota
	event.members[player] = nil
end

function Events.spawnBonuses(): (number, number)
	local event = current
	if not event or not event.active then return 0, 0 end
	return if event.definition.mode == "golden" then Config.GoldenWeight else 0,
		if event.definition.mode == "shiny" then Config.ShinyBonus else 0
end

function Events.kill(player: Player, variant: string, wave: number?)
	local event = current
	local member = event and event.members[player]
	if not event or not event.active or not member or not member.joined then return end
	local mode = event.definition.mode
	if mode == "waves" and wave == event.serial then
		member.left = math.max(0, member.left - 1)
		member.progress += 1
	elseif mode == "golden" and (variant == "golden" or variant == "shiny_golden") then member.progress = 1
	elseif mode == "shiny" and variant:match("^shiny_") then member.progress = 1 end
end

function Events.production(player: Player, amount: number)
	local event = current
	local member = event and event.members[player]
	if event and event.active and event.definition.mode == "factory" and member then
		member.progress = math.min(member.quota * 2, member.progress + amount)
	end
end

local function cooperativeGoal(event: Running): number
	return if event.goal > 0 then math.ceil(event.goal * 0.72) else 0
end

local function total(event: Running): number
	local sum = 0
	for _, member in event.members do sum += math.min(member.quota, member.progress) end
	return sum
end

local function publish(event: Running)
	local shared = total(event)
	for _, player in Players:GetPlayers() do
		local member = event.members[player]
		remote:FireClient(player, "Event", {
			name = event.definition.name, description = event.definition.description, ends = event.ends, active = event.active,
			progress = if member then member.progress else 0, quota = if member then member.quota else 0,
			toggle = event.definition.mode == "waves" and member ~= nil, joined = member ~= nil and member.joined,
			wave = if member then member.wave else 0, waves = event.definition.waves, enemies = if member then member.left else 0,
			total = shared, goal = if event.definition.mode == "factory" then cooperativeGoal(event) else event.goal,
		})
	end
end

function Events.status(): string
	local now = workspace:GetServerTimeNow()
	local activeName = if current then current.definition.name .. " (" .. math.max(0, math.ceil(current.ends - now)) .. "s)" elseif Boss.active() then Boss.status(now) else "Waiting"
	return string.format("%s · Scheduled event %ds · Scheduled boss %ds", activeName, math.max(0, math.ceil(nextEvent - now)), math.max(0, math.ceil(nextBoss - now)))
end

local function scheduledEvent(now: number, players: number): string?
	local weight = 0
	for _, id in Config.EventOrder do
		local definition = Config.Events[id]
		if players >= definition.minimumPlayers and now >= (cooldowns[id] or 0) and eligible(definition.biome) then weight += definition.weight end
	end
	if weight <= 0 then return nil end
	local pick = random:NextNumber(0, weight)
	for _, id in Config.EventOrder do
		local definition = Config.Events[id]
		if players >= definition.minimumPlayers and now >= (cooldowns[id] or 0) and eligible(definition.biome) then
			pick -= definition.weight
			if pick < 0 then return id end
		end
	end
	return nil
end

function Events.update(dt: number)
	local now = workspace:GetServerTimeNow()
	Boss.update(dt, now)
	local bossActive = Boss.active()
	if wasBoss and not bossActive then
		cooldownUntil = now + Config.Cooldown
		eventBoss = false
	end
	wasBoss = bossActive
	if bossActive then
		if now >= nextPublish then Boss.publish(); nextPublish = now + 0.25 end
		return
	end
	local event = current
	if event then
		if now >= event.ends then
			if not event.active then startActive(event, now)
			else
				local success = event.definition.mode ~= "factory" or (event.goal > 0 and total(event) >= cooperativeGoal(event))
				Events.stop(success, not success)
				return
			end
		end
		local mode = event.definition.mode
		if event.active and mode == "waves" and adapter and now >= event.retryAt then
			event.retryAt = now + 1.3
			for player, member in event.members do
				if not member.joined or member.left > 0 or member.wave >= (event.definition.waves or 1) or not Profiles.active(player)
					or (event.definition.biome and player:GetAttribute("FactoryBiome") ~= event.definition.biome) then continue end
				member.wave += 1
				local count = math.min(Config.MaxWaveSize, (event.definition.perWave or 1) + member.wave - 1)
				local variant = event.definition.variant or (if member.wave == 1 then "common" elseif member.wave == 2 then "fast" else "heavy")
				member.left = adapter.spawn(player, event.serial, variant, count)
				if member.left == 0 then member.wave -= 1 end
			end
		end
		-- The full window remains available even after the cooperative quota is
		-- reached so a slower factory can still earn its personal reward.
		if now >= nextPublish then publish(event); nextPublish = now + 0.45 end
		return
	end
	if now < cooldownUntil or (now < nextBoss and now < nextEvent) then return end
	local ready = 0
	for _, player in Players:GetPlayers() do if Profiles.active(player) then ready += 1 end end
	if ready == 0 then return end
	if now >= nextBoss then
		if Events.startBoss("random") then nextBoss = now + Config.BossInterval end
	elseif now >= nextEvent then
		local id = scheduledEvent(now, ready)
		nextEvent = now + (if id then Config.EventInterval else 15)
		if id then
			if id == "boss" then nextBoss = now + Config.BossInterval; cooldowns.boss = now + Config.Events.boss.cooldown end
			Events.start(id)
		end
	end
end

return Events
