--!strict
local Catalog = require(game:GetService("ReplicatedStorage").FactoryShared.AbilityCatalog)
local Upgrades = require(script.Parent.UpgradeService)
local Journey = require(script.Parent.ProgressionService)
local Plots = require(script.Parent.FactoryPlots)
local Creatures = require(script.Parent.CreatureService)

type State = { slots: { [number]: string }, ready: { [string]: number } }
local states: { [Player]: State } = {}
local Service = {}

function Service.load(player: Player)
	local profile = Journey.snapshot(player)
	local state: State = { slots = {}, ready = {} }
	states[player] = state
	if not profile then return end
	for key, id in profile.operations.equipped do
		local slot = tonumber(key)
		if slot and Upgrades.owns(player, "ability_" .. id)
			and (slot == 1 or Upgrades.owns(player, "ability_second_slot")) then
			state.slots[slot] = id
			player:SetAttribute("AbilitySlot" .. slot, id)
		end
	end
end

function Service.remove(player: Player)
	states[player] = nil
end

function Service.equip(player: Player, plot: Plots.Plot, id: string, slot: number): string
	if not Catalog[id] or not Upgrades.owns(player, "ability_" .. id) then return "Unlock the ability in the skill tree." end
	if slot ~= 1 and (slot ~= 2 or not Upgrades.owns(player, "ability_second_slot")) then return "Ability slot unavailable." end
	if plot.survival.encounterCenter or plot.survival:target() then return "Equip abilities outside the arena." end
	local state = states[player] or { slots = {}, ready = {} }
	states[player] = state
	for index, equipped in state.slots do
		if equipped == id and index ~= slot then state.slots[index] = nil; player:SetAttribute("AbilitySlot" .. index, nil) end
	end
	state.slots[slot] = id
	Journey.storeAbilities(player, state.slots)
	player:SetAttribute("AbilitySlot" .. slot, id)
	player:SetAttribute("AbilityReady" .. slot, workspace:GetServerTimeNow() + math.max(0, (state.ready[id] or 0) - os.clock()))
	return Catalog[id].name .. " equipped."
end

function Service.activate(player: Player, plot: Plots.Plot, creatures: Creatures.Service, slot: number)
	local state = states[player]
	local id = state and state.slots[slot]
	if not state or not id or not Upgrades.owns(player, "ability_" .. id) then return end
	local now = os.clock()
	if (state.ready[id] or 0) > now then return end
	local ability = Catalog[id]
	local survival = plot.survival
	local encounter = survival.encounterCenter
	local roomTarget = survival:target(encounter)
	local humanoid = survival.humanoid
	if not humanoid or humanoid.Health <= 0 then return end
	if id == "phase_dash" then
		if not survival:dash(if encounter then 0.26 else ability.duration) then return end
	elseif id == "energy_shield" then
		survival.shield, survival.shieldUntil = 30, now + ability.duration
	elseif id == "nano_repair" then
		if humanoid.Health >= humanoid.MaxHealth then return end
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + 26)
	elseif id == "shockwave" or id == "gravity_bomb" or id == "time_distortion" then
		if encounter or not roomTarget then return end
		creatures:applyAbility(id, roomTarget.Position, ability.duration)
	elseif ability.effects then
		Upgrades.setTimedBonus(player, id, ability.duration, ability.effects)
	end
	local cooldown = ability.cooldown * (if Upgrades.owns(player, "ability_" .. id .. "_tuning") then 0.8 else 1)
	state.ready[id] = now + cooldown
	player:SetAttribute("AbilityReady" .. slot, workspace:GetServerTimeNow() + cooldown)
end

return Service
