--!strict

local Config = require(script.Parent.Config.Persistence)
local Journey = require(script.Parent.ProgressionData)
local PetData = require(script.Parent.PetData)
local Variants = require(script.Parent.ResourceVariants)

export type CollectionData = { found: { [string]: boolean }, claimed: { [string]: boolean } }
export type PrestigeData = { count: number, credits: number, perks: { [string]: boolean } }
export type Data = {
	prestige: PrestigeData?,
	pets: PetData.Data?,
	bossTokens: number?,
	journey: Journey.Data?,
	collection: CollectionData?,
	money: number,
	storage: number,
	upgrades: { string },
	manualWork: number,
	hopper: number,
	autoWork: { number },
	storageVariants: Variants.Counts?,
	manualVariants: Variants.Counts?,
	hopperVariants: Variants.Counts?,
	autoVariants: { Variants.Counts }?,
}
export type Lease = { token: string, expires: number }
export type Record = { version: number, data: Data, lease: Lease?, lastWrite: string? }

local Schema = {}
Schema.Version = 5

function Schema.new(): Data
	return { money = 0, storage = 0, upgrades = {}, manualWork = 0, hopper = 0, autoWork = {} }
end

local function isCount(value: any): boolean
	return typeof(value) == "number" and value >= 0 and value <= Config.MaxInteger and value % 1 == 0
end

local function variantCounts(value: any, total: number): Variants.Counts?
	if value == nil then return Variants.legacy(total) end
	if typeof(value) ~= "table" then return nil end
	local counts: Variants.Counts = {}
	local remaining = total
	for key, amount in value do
		if typeof(key) ~= "string" or Variants.id(key) ~= key or not isCount(amount) or amount > remaining then
			return nil
		end
		remaining -= amount
		Variants.credit(counts, key, amount)
	end
	return if remaining == 0 then counts else nil
end

local function collectionFlags(value: any): { [string]: boolean }?
	if typeof(value) ~= "table" then return nil end
	local flags: { [string]: boolean } = {}
	local count = 0
	for id, flag in value do
		count += 1
		if count > 2048 or typeof(id) ~= "string" or #id > 60 or not id:match("^[%w_]+$") or flag ~= true then
			return nil
		end
		flags[id] = true
	end
	return flags
end

local function decodeData(value: any): Data?
	if typeof(value) ~= "table" or not isCount(value.money) or not isCount(value.storage)
		or not isCount(value.manualWork) or not isCount(value.hopper) or typeof(value.autoWork) ~= "table"
		or typeof(value.upgrades) ~= "table" then
		return nil
	end
	local ids, work = {}, {}
	for index, id in value.upgrades do
		if not isCount(index) or index < 1 or index > 4096 or typeof(id) ~= "string"
			or #id > 60 or not string.match(id, "^[%w_]+$") then
			return nil
		end
		ids[index] = id
	end
	for index, amount in value.autoWork do
		if not isCount(index) or index < 1 or index > 64 or not isCount(amount) then
			return nil
		end
		work[index] = amount
	end
	-- Reject sparse arrays instead of silently dropping valid saved entries.
	for index in ids do
		if index > #ids then return nil end
	end
	for index = 1, #ids do
		if not ids[index] then return nil end
	end
	for index in work do
		if index > #work then return nil end
	end
	for index = 1, #work do
		if work[index] == nil then return nil end
	end
	local storageVariants = variantCounts(value.storageVariants, value.storage)
	local manualVariants = variantCounts(value.manualVariants, value.manualWork)
	local hopperVariants = variantCounts(value.hopperVariants, value.hopper)
	if not storageVariants or not manualVariants or not hopperVariants then return nil end
	if value.autoVariants ~= nil and typeof(value.autoVariants) ~= "table" then return nil end
	if value.autoVariants then
		for i in value.autoVariants do
			if not isCount(i) or i < 1 or i > #work then return nil end
		end
	end
	local autoVariants = {}
	for i, total in work do
		local counts = variantCounts(if value.autoVariants then value.autoVariants[i] else nil, total)
		if not counts then return nil end
		autoVariants[i] = counts
	end
	local collection: CollectionData? = nil
	if value.collection ~= nil then
		if typeof(value.collection) ~= "table" then return nil end
		local found, claimed = collectionFlags(value.collection.found), collectionFlags(value.collection.claimed)
		if not found or not claimed then return nil end
		collection = { found = found, claimed = claimed }
	end
	local prestige: PrestigeData? = nil
	if value.prestige ~= nil then
		local record = value.prestige
		if typeof(record) ~= "table" or not isCount(record.count) or not isCount(record.credits) then return nil end
		local perks = collectionFlags(record.perks)
		if not perks then return nil end
		prestige = { count = record.count, credits = record.credits, perks = perks }
	end
	local pets = if value.pets ~= nil then PetData.read(value.pets) else nil
	if value.pets ~= nil and not pets then return nil end
	if value.bossTokens ~= nil and not isCount(value.bossTokens) then return nil end
	local journey = if value.journey ~= nil then Journey.read(value.journey) else nil
	if value.journey ~= nil and not journey then return nil end
	return {
		journey = journey, bossTokens = value.bossTokens, pets = pets, prestige = prestige,
		collection = collection,
		money = value.money, storage = value.storage, upgrades = ids,
		manualWork = value.manualWork, hopper = value.hopper, autoWork = work,
		storageVariants = storageVariants, manualVariants = manualVariants,
		hopperVariants = hopperVariants, autoVariants = autoVariants,
	}
end

function Schema.read(raw: any): (Record?, string?)
	if raw == nil then
		return { version = Schema.Version, data = Schema.new() }, nil
	end
	if typeof(raw) ~= "table" or (raw.version ~= 1 and raw.version ~= 2 and raw.version ~= 3 and raw.version ~= 4 and raw.version ~= Schema.Version) then
		return nil, "unsupported save version"
	end
	local data = decodeData(raw.data)
	if not data then
		return nil, "invalid save data"
	end
	local lease = raw.lease
	if lease ~= nil then
		if typeof(lease) ~= "table" or typeof(lease.token) ~= "string" or not isCount(lease.expires) then
			return nil, "invalid session lock"
		end
		lease = { token = lease.token, expires = lease.expires }
	end
	if raw.lastWrite ~= nil and typeof(raw.lastWrite) ~= "string" then
		return nil, "invalid write ID"
	end
	return { version = Schema.Version, data = data, lease = lease, lastWrite = raw.lastWrite }, nil
end

return Schema
