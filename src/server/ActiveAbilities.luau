--!strict
local Paths = require(game:GetService("ReplicatedStorage").FactoryShared.AbilityPaths)
local Catalog = require(game:GetService("ReplicatedStorage").FactoryShared.AbilityCatalog)
local Upgrades = require(script.Parent.UpgradeService)
local Journey = require(script.Parent.ProgressionService)
local Plots = require(script.Parent.FactoryPlots)
local Creatures = require(script.Parent.CreatureService)

type Charge = { used: number, nextAt: number, interval: number }
type State = { slots: { [number]: string }, charge: { [string]: Charge } }
local states: { [Player]: State } = {}
local Service = {}

local function settings(player: Player, id: string)
	local tuning = { duration = 0, power = 0, range = 0, push = 0, damage = 0, charges = 0, recharge = 0, cleanse = 0 }
	local bonuses: { [string]: number } = {}
	for index, perk in Paths[id] do
		if Upgrades.owns(player, "ability_" .. id .. "_path_" .. index) then
			if perk.stat then bonuses[perk.stat] = (bonuses[perk.stat] or 0) + perk.amount
			else tuning[perk.effect] += perk.amount end
		end
	end
	return tuning, bonuses
end

local function refreshCharges(player: Player, state: State, slot: number, id: string, maximum: number, now: number)
	local charge = state.charge[id]
	if charge and charge.used > 0 and now >= charge.nextAt then
		local restored = math.floor((now - charge.nextAt) / charge.interval) + 1
		charge.used = math.max(0, charge.used - restored)
		charge.nextAt += restored * charge.interval
	end
	local used = if charge then charge.used else 0
	player:SetAttribute("AbilityCharges" .. slot, maximum - used)
	player:SetAttribute("AbilityMaxCharges" .. slot, maximum)
	player:SetAttribute("AbilityRecharge" .. slot, if charge then charge.interval else 0)
	player:SetAttribute("AbilityReady" .. slot, if charge and used > 0 then workspace:GetServerTimeNow() + (charge.nextAt - now) else 0)
	return used
end

local function eligibleSlot(player: Player, slot: number): boolean
	if slot == 1 then return true end
	if slot == 2 then return Upgrades.owns(player, "ability_second_slot") end
	return slot == 3 and Upgrades.owns(player, "ability_third_slot")
end

function Service.load(player: Player)
	local profile = Journey.snapshot(player)
	local state: State = { slots = {}, charge = {} }
	states[player] = state
	if not profile then return end
	for key, id in profile.operations.equipped do
		local slot = tonumber(key)
		if slot and Upgrades.owns(player, "ability_" .. id)
			and eligibleSlot(player, slot) then
			state.slots[slot] = id
			player:SetAttribute("AbilitySlot" .. slot, id)
			local tuning = settings(player, id)
			refreshCharges(player, state, slot, id, 1 + tuning.charges, os.clock())
		end
	end
end

function Service.remove(player: Player)
	states[player] = nil
end

function Service.equip(player: Player, plot: Plots.Plot, id: string, slot: number): string
	if not Catalog[id] or not Upgrades.owns(player, "ability_" .. id) then return "Unlock the ability in the skill tree." end
	if not eligibleSlot(player, slot) then return "Ability slot unavailable." end
	if plot.survival.encounterCenter or plot.survival:target() then return "Equip abilities outside the arena." end
	local state = states[player] or { slots = {}, charge = {} }
	states[player] = state
	for index, equipped in state.slots do
		if equipped == id and index ~= slot then state.slots[index] = nil; player:SetAttribute("AbilitySlot" .. index, nil) end
	end
	state.slots[slot] = id
	Journey.storeAbilities(player, state.slots)
	player:SetAttribute("AbilitySlot" .. slot, id)
	local tuning = settings(player, id)
	refreshCharges(player, state, slot, id, 1 + tuning.charges, os.clock())
	return Catalog[id].name .. " equipped."
end

function Service.activate(player: Player, plot: Plots.Plot, creatures: Creatures.Service, slot: number)
	local state = states[player]
	local id = state and state.slots[slot]
	if not state or not id or not Upgrades.owns(player, "ability_" .. id) then return end
	local now = os.clock()
	local tuning, extras = settings(player, id)
	local maxCharges = 1 + tuning.charges
	local used = refreshCharges(player, state, slot, id, maxCharges, now)
	if used >= maxCharges then return end
	local ability = Catalog[id]
	local survival = plot.survival
	local encounter = survival.encounterCenter
	local roomTarget = survival:target(encounter)
	local humanoid = survival.humanoid
	if not humanoid or humanoid.Health <= 0 then return end
	local duration = ability.duration + tuning.duration
	if id == "phase_dash" then
		if not survival:dash(if encounter then 0.26 else duration, 1 + tuning.power) then return end
	elseif id == "energy_shield" then
		survival.shield, survival.shieldUntil = 30 + tuning.damage, now + duration
	elseif id == "nano_repair" then
		if humanoid.Health >= humanoid.MaxHealth and not (tuning.cleanse > 0 and survival.slowUntil > now) then return end
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + 26 + tuning.damage)
		if tuning.cleanse > 0 then survival.slowUntil = 0 end
		if duration > 0 then survival.repairUntil = now + duration end
	elseif id == "shockwave" or id == "gravity_bomb" or id == "time_distortion" then
		if encounter or not roomTarget then return end
		creatures:applyAbility(id, roomTarget.Position, duration, tuning.range, tuning.push, tuning.damage)
	end
	for stat, amount in ability.effects or {} do extras[stat] = (extras[stat] or 0) + amount * (1 + tuning.power) end
	if next(extras) then Upgrades.setTimedBonus(player, id, math.max(3, duration), extras) end
	local cooldown = ability.cooldown * (1 - tuning.recharge) * (if Upgrades.owns(player, "ability_" .. id .. "_tuning") then 0.8 else 1)
	local old = state.charge[id]
	state.charge[id] = { used = used + 1, nextAt = if old and used > 0 then old.nextAt else now + cooldown, interval = cooldown }
	refreshCharges(player, state, slot, id, maxCharges, now)
end

return Service
