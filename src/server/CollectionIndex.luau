--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Catalog = require(ReplicatedStorage.FactoryShared.CollectionCatalog)
local Economy = require(script.Parent.PlayerEconomy)
local Profiles = require(script.Parent.ProfileService)

export type Data = { found: { [string]: boolean }, claimed: { [string]: boolean } }
type State = { data: Data, folder: Folder, count: number }
local states: { [Player]: State } = {}
local Index = {}

function Index.load(player: Player, saved: Data?)
	local folder = Instance.new("Folder")
	folder.Name = "FactoryCollection"
	local data = if saved then { found = table.clone(saved.found), claimed = table.clone(saved.claimed) }
		else { found = {}, claimed = {} }
	local count = 0
	for id in data.found do
		folder:SetAttribute(id, true)
		if Catalog.Known[id] then count += 1 end
	end
	for id in data.claimed do folder:SetAttribute(id, true) end
	states[player] = { data = data, folder = folder, count = count }
	folder.Parent = player
end

function Index.discover(player: Player, id: string): boolean
	local state = states[player]
	if not state or not Catalog.Known[id] or state.data.found[id] then return false end
	state.data.found[id] = true
	state.count += 1
	state.folder:SetAttribute(id, true)
	return true
end

function Index.snapshot(player: Player): Data
	local state = assert(states[player])
	return { found = table.clone(state.data.found), claimed = table.clone(state.data.claimed) }
end

function Index.remove(player: Player)
	local state = states[player]
	if state then state.folder:Destroy() end
	states[player] = nil
end

function Index.claim(player: Player, id: unknown): boolean
	local state = states[player]
	if not state or not Profiles.active(player) or typeof(id) ~= "string" or #id > 60 then return false end
	for _, reward in Catalog.Rewards do
		if reward.id == id and state.count >= reward.count and not state.data.claimed[id] then
			state.data.claimed[id] = true
			Economy.creditMoney(player, reward.money)
			state.folder:SetAttribute(id, true)
			return true
		end
	end
	return false
end

return Index
