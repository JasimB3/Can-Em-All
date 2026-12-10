--!strict

local Config = require(script.Parent.Config.Persistence)

export type Data = {
	money: number,
	storage: number,
	upgrades: { string },
	manualWork: number,
	hopper: number,
	autoWork: { number },
}
export type Lease = { token: string, expires: number }
export type Record = { version: number, data: Data, lease: Lease?, lastWrite: string? }

local Schema = {}
Schema.Version = 1

function Schema.new(): Data
	return { money = 0, storage = 0, upgrades = {}, manualWork = 0, hopper = 0, autoWork = {} }
end

local function isCount(value: any): boolean
	return typeof(value) == "number" and value >= 0 and value <= Config.MaxInteger and value % 1 == 0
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
	return {
		money = value.money, storage = value.storage, upgrades = ids,
		manualWork = value.manualWork, hopper = value.hopper, autoWork = work,
	}
end

function Schema.read(raw: any): (Record?, string?)
	if raw == nil then
		return { version = Schema.Version, data = Schema.new() }, nil
	end
	if typeof(raw) ~= "table" or raw.version ~= Schema.Version then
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
