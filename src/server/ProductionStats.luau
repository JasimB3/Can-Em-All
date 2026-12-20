--!strict

local Config = require(script.Parent.Config.Automation)

export type Metric = "CollectionRate" | "CanRate" | "MoneyRate"
type Counts = { [Metric]: number }
local counters: { [Player]: Counts } = {}
local elapsed = 0
local names: { Metric } = { "CollectionRate", "CanRate", "MoneyRate" }
local Stats = {}
local consumer: ((Player, number) -> ())? = nil

function Stats.observeProduction(callback: (Player, number) -> ())
	consumer = callback
end

function Stats.addPlayer(player: Player)
	counters[player] = { CollectionRate = 0, CanRate = 0, MoneyRate = 0 }
	for _, name in names do
		player:SetAttribute("Production_" .. name, 0)
	end
end

function Stats.removePlayer(player: Player)
	counters[player] = nil
end

function Stats.record(player: Player, metric: Metric, amount: number)
	local counts = counters[player]
	if counts then
		counts[metric] += amount
		if metric == "CanRate" and consumer then consumer(player, amount) end
	end
end

function Stats.update(dt: number)
	elapsed += dt
	if elapsed < Config.StatisticsInterval then
		return
	end
	for player, counts in counters do
		for _, name in names do
			local rate = counts[name] / elapsed
			player:SetAttribute("Production_" .. name, math.round(rate * 10) / 10)
			counts[name] = 0
		end
	end
	elapsed = 0
end

return Stats
