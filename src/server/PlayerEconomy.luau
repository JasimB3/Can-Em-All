--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.FactoryShared.VacuumConfig)

type Balance = { resources: number, money: number }
local balances: { [Player]: Balance } = {}
local Economy = {}

function Economy.start()
	local function init(player: Player)
		if balances[player] then
			return
		end
		balances[player] = { resources = 0, money = 0 }
		player:SetAttribute("Resources", 0)
		player:SetAttribute("Money", 0)
	end

	Players.PlayerAdded:Connect(init)
	Players.PlayerRemoving:Connect(function(player)
		balances[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		init(player)
	end
end

function Economy.resources(player: Player): number
	local balance = balances[player]
	return if balance then balance.resources else 0
end

function Economy.collect(player: Player): boolean
	local balance = balances[player]
	if not balance or balance.resources >= Config.StorageCapacity then
		return false
	end
	balance.resources += 1
	player:SetAttribute("Resources", balance.resources)
	return true
end

function Economy.withdraw(player: Player, limit: number): number
	local balance = balances[player]
	if not balance then
		return 0
	end
	local amount = math.min(balance.resources, limit)
	balance.resources -= amount
	player:SetAttribute("Resources", balance.resources)
	return amount
end

function Economy.sell(player: Player, reward: number)
	local balance = balances[player]
	if balance then
		balance.money += reward
		player:SetAttribute("Money", balance.money)
	end
end

return Economy
