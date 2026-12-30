--!strict

local HttpService = game:GetService("HttpService")
local Catalog = require(game:GetService("ReplicatedStorage").FactoryShared.PetCatalog)
local Data = require(script.Parent.PetData)
local Upgrades = require(script.Parent.UpgradeService)
local Index = require(script.Parent.CollectionIndex)

type State = { data: Data.Data, nextRequest: number }
local states: { [Player]: State } = {}
local random = Random.new()
local Pets = {}

local function owns(player: Player, id: string): boolean
	return Upgrades.owns ~= nil and Upgrades.owns(player, id)
end

local function publish(player: Player, state: State)
	local effects: { [string]: number } = {}
	local equipped: { string } = {}
	local remaining = Catalog.Slots + (if owns(player, "pet_harness") then 1 else 0)
		+ (if player:GetAttribute("AscensionPetHarness") then 1 else 0)
	state.data.slotLimit = remaining
	local ids = {}
	for key in state.data.stacks do table.insert(ids, key) end
	table.sort(ids)
	for _, id in ids do
		local stack = state.data.stacks[id]
		stack.equipped = math.min(stack.equipped, remaining)
		remaining -= stack.equipped
	end
	player:SetAttribute("PetSlots", state.data.slotLimit)
	for key, slot in state.data.stacks do
		local tier, rarity, level = Catalog.decode(key)
		if tier and rarity and level and slot.equipped > 0 then
			local specialty = Catalog.specialty(tier)
			local specialization = if specialty == 1 then "pet_combat_bond" elseif specialty == 3 then "pet_factory_bond" elseif specialty == 2 then "pet_collection_bond" else ""
			local multiplier = 1 + (if specialization ~= "" and owns(player, specialization) then 0.16 else 0)
				+ (if level > 0 and owns(player, "pet_evolved_bond") then 0.12 else 0)
			for stat, bonus in Catalog.buffs(tier, rarity, level) do
				local total = bonus * slot.equipped * multiplier
				effects[stat] = (effects[stat] or 0) + (if stat == "StorageCapacity" then math.floor(total) else total)
			end
			for _ = 1, slot.equipped do table.insert(equipped, key) end
		end
	end
	table.sort(equipped)
	Upgrades.setPetBonuses(player, effects)
	player:SetAttribute("EquippedPets", table.concat(equipped, ","))
	player:SetAttribute("PetInventory", HttpService:JSONEncode(state.data))
end

function Pets.load(player: Player, data: Data.Data?)
	local state = { data = data or Data.new(), nextRequest = 0 }
	states[player] = state
	for key, stack in state.data.stacks do if stack.count > 0 then Index.discover(player, "pet_" .. key) end end
	publish(player, state)
end

function Pets.refresh(player: Player)
	local state = states[player]
	if state then publish(player, state) end
end

function Pets.snapshot(player: Player): Data.Data?
	local state = states[player]
	return if state then Data.read(state.data) else nil
end

function Pets.remove(player: Player)
	states[player] = nil
end

function Pets.advance(player: Player, dt: number): boolean
	local state = states[player]
	if not state then return false end
	state.data.seconds = math.min(Catalog.EncounterSeconds, state.data.seconds + dt)
	return state.data.seconds >= Catalog.EncounterSeconds
end

function Pets.grantCrates(player: Player, tier: number, amount: number): boolean
	local state = states[player]
	if not state or not Catalog.Tiers[tier] or not (amount >= 1 and amount <= 1000000 and amount % 1 == 0) then return false end
	local key = tostring(tier)
	local nextCount = (state.data.crates[key] or 0) + amount
	if nextCount > 1000000 then return false end
	state.data.crates[key] = nextCount
	publish(player, state)
	return true
end

function Pets.award(player: Player, tier: number)
	local state = states[player]
	if not state then return end
	state.data.seconds = 0
	Pets.grantCrates(player, tier, 1)
end

local function grant(state: State, player: Player, key: string, amount: number?): boolean
	local quantity = amount or 1
	local stack = state.data.stacks[key]
	if stack then
		if stack.count + quantity > 1000000 then return false end
		stack.count += quantity
	else
		state.data.stacks[key] = { count = quantity, equipped = 0, locked = false, favorite = false }
	end
	Index.discover(player, "pet_" .. key)
	return true
end

function Pets.grantPet(player: Player, key: string, amount: number): boolean
	local state = states[player]
	if not state or not Catalog.decode(key) or not (amount >= 1 and amount <= 1000000 and amount % 1 == 0) then return false end
	if not grant(state, player, key, amount) then return false end
	publish(player, state)
	return true
end

function Pets.request(player: Player, action: unknown, key: unknown): (string?, string?)
	local state = states[player]
	local now = os.clock()
	if not state or now < state.nextRequest or typeof(action) ~= "string" or typeof(key) ~= "string" or #key > 12 then return nil end
	state.nextRequest = now + 0.25
	local data = state.data
	local reward: string? = nil
	if action == "Open" then
		local amount = data.crates[key]
		local tier = tonumber(key)
		if not amount or amount < 1 or not tier or not Catalog.Tiers[tier] then return "No crate available." end
		reward = Catalog.key(tier, Catalog.roll(random), 0)
		if not grant(state, player, reward) then return "That pet stack is full." end
		data.crates[key] = amount - 1
	elseif action == "Best" then
		local ranked = {}
		for id, stack in data.stacks do
			local tier, rarity, level = Catalog.decode(id)
			if tier and rarity and level then
				stack.equipped = 0
				table.insert(ranked, { stack = stack, score = rarity * 12 + level * 8 + tier, id = id })
			end
		end
		table.sort(ranked, function(a, b) return if a.score == b.score then a.id < b.id else a.score > b.score end)
		local available = data.slotLimit
		for _, item in ranked do
			item.stack.equipped = math.min(item.stack.count, available)
			available -= item.stack.equipped
		end
	else
		local stack = data.stacks[key]
		local tier, rarity, level = Catalog.decode(key)
		if not stack or not tier or not rarity or not level then return "Pet unavailable." end
		if action == "Equip" then
			local equipped = 0
			for _, item in data.stacks do equipped += item.equipped end
			if equipped >= data.slotLimit or stack.equipped >= stack.count then return "No free slot or spare pet." end
			stack.equipped += 1
		elseif action == "Unequip" then
			stack.equipped = math.max(0, stack.equipped - 1)
		elseif action == "Lock" then stack.locked = not stack.locked
		elseif action == "Favorite" then stack.favorite = not stack.favorite
		elseif action == "Evolve" then
			if level == 3 and not owns(player, "pet_evolution_four") then return "Unlock Evolution Lab IV." end
			if level == 4 and not owns(player, "pet_evolution_five") then return "Unlock Evolution Lab V." end
			local cost = Catalog.EvolutionCosts[level + 1]
			if not cost or stack.locked or stack.count - stack.equipped < cost then return "Evolution requires unlocked, unequipped duplicates." end
			local nextKey = Catalog.key(tier, rarity, level + 1)
			if not grant(state, player, nextKey) then return "That pet stack is full." end
			stack.count -= cost
			if stack.count == 0 then data.stacks[key] = nil end
		else return nil end
	end
	publish(player, state)
	return if reward then "Crate opened." else "Updated.", reward
end

return Pets
