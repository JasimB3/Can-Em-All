--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.FactoryShared.PrestigeCatalog)
local Endgame = require(ReplicatedStorage.FactoryShared.EndgameCatalog)
local Economy = require(script.Parent.PlayerEconomy)
local Profiles = require(script.Parent.ProfileService)
local Schema = require(script.Parent.ProfileSchema)
local Upgrades = require(script.Parent.UpgradeService)

type Data = Schema.PrestigeData
local states: { [Player]: Data } = {}
local Prestige = {}

local function requirement(times: number): number
	return math.floor(Config.FirstRequirement * Config.RequirementGrowth ^ times + 0.5)
end

local function publish(player: Player, state: Data)
	player:SetAttribute("PrestigeCount", state.count)
	player:SetAttribute("PrestigeCredits", state.credits)
	player:SetAttribute("PrestigeRequiredMoney", requirement(state.count))
	player:SetAttribute("PrestigeAtLimit", state.count >= Config.MaxPrestiges)
	for id in Config.Perks do player:SetAttribute("Prestige_" .. id, state.perks[id] == true) end
end

local function benefits(state: Data)
	local money = 0
	local effects: { [string]: number } = {}
	for id, definition in Config.Perks do
		if state.perks[id] then
			money += definition.startingMoney
			for stat, bonus in definition.effects do effects[stat] = (effects[stat] or 0) + bonus end
		end
	end
	return money, effects
end

function Prestige.load(player: Player, saved: Data?)
	local state = if saved then { count = saved.count, credits = saved.credits, perks = table.clone(saved.perks) }
		else { count = 0, credits = 0, perks = {} }
	states[player] = state
	local _, effects = benefits(state)
	Upgrades.setPermanent(player, state.count, effects)
	publish(player, state)
end

function Prestige.snapshot(player: Player): Data
	local state = assert(states[player])
	return { count = state.count, credits = state.credits, perks = table.clone(state.perks) }
end

function Prestige.remove(player: Player)
	states[player] = nil
end

function Prestige.maxForTesting(player: Player): string
	local state = states[player]
	if not state or not Profiles.active(player) then return "Prestige unavailable." end
	local earned = math.max(0, Config.MaxPrestiges - state.count)
	state.count = math.max(state.count, Config.MaxPrestiges)
	state.credits += earned * Config.Reward
	local _, effects = benefits(state)
	Upgrades.setPermanent(player, state.count, effects)
	publish(player, state)
	return string.format("Prestige set to %d. Added %d prestige credits. Facilities are available at your terminal.", state.count, earned * Config.Reward)
end

function Prestige.buy(player: Player, id: unknown): string
	local state = states[player]
	if not state or not Profiles.active(player) or typeof(id) ~= "string" or #id > 60 then return "Perk unavailable." end
	local perk = Config.Perks[id]
	if not perk or state.perks[id] or state.credits < perk.cost then return "Perk unavailable." end
	if state.count < (perk.prestige or 0) or (perk.requires and not state.perks[perk.requires]) then
		return "Meet the perk prerequisites first."
	end
	state.credits -= perk.cost
	state.perks[id] = true
	local _, effects = benefits(state)
	Upgrades.setPermanent(player, state.count, effects)
	publish(player, state)
	return "Purchased " .. perk.name .. "."
end

function Prestige.reset(player: Player, expected: unknown, capture: () -> Schema.Data, complete: (boolean) -> ()): string
	local state = states[player]
	if not state or not Profiles.active(player) or expected ~= state.count then return "Prestige request expired." end
	if state.count >= Config.MaxPrestiges then return "Prestige limit reached." end
	if Economy.snapshot(player) < requirement(state.count) then return "More factory money is required." end
	local current = capture()
	local reset = Schema.new()
	reset.money = benefits(state)
	reset.journey = current.journey
	if current.journey then
		for id in current.journey.perks do reset.money += Endgame.Perks[id].startingMoney end
	end
	reset.collection, reset.pets, reset.bossTokens = current.collection, current.pets, current.bossTokens
	reset.prestige = { count = state.count + 1, credits = state.credits + Config.Reward, perks = table.clone(state.perks) }
	if not Profiles.replaceAndClose(player, reset, "prestige", complete) then return "Prestige unavailable. Try again shortly." end
	return "Saving your new prestige level…"
end

return Prestige
