--!strict

local Http = game:GetService("HttpService")
local Players = game:GetService("Players")
local Persistence = require(script.Parent.Config.Persistence)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local Stats = require(script.Parent.ProductionStats)
local Variants = require(script.Parent.ResourceVariants)

type Balance = { resources: number, money: number, unlimited: boolean, variants: Variants.Counts }
local balances: { [Player]: Balance } = {}
local Economy = {}

local function publishStorage(player: Player, balance: Balance)
	player:SetAttribute("ResourceInventory", Http:JSONEncode(balance.variants))
end

function Economy.load(player: Player, money: number, storage: number, variants: Variants.Counts?)
	balances[player] = { resources = storage, money = money, unlimited = false, variants = Variants.legacy(storage, variants) }
	player:SetAttribute("Resources", storage)
	publishStorage(player, balances[player])
	player:SetAttribute("Money", money)
	Stats.addPlayer(player)
end

function Economy.snapshot(player: Player): (number, number, Variants.Counts)
	local balance = assert(balances[player])
	return balance.money, balance.resources, table.clone(balance.variants)
end

function Economy.remove(player: Player)
	balances[player] = nil
	Stats.removePlayer(player)
end

function Economy.start()

	if RunService:IsStudio() then
		local function toggle(player: Player)
			local balance = balances[player]
			if balance then
				balance.unlimited = not balance.unlimited
				player:SetAttribute("DevInfiniteMoney", balance.unlimited)
			end
		end

		local remote = Instance.new("RemoteEvent")
		remote.Name = "FactoryDevMoney"
		remote.OnServerEvent:Connect(toggle)
		remote.Parent = ReplicatedStorage

		local command = Instance.new("TextChatCommand")
		command.Name = "FactoryInfiniteMoney"
		command.PrimaryAlias = "/infmoney"
		command.SecondaryAlias = "/infinitemoney"
		command.Triggered:Connect(function(source: TextSource)
			local player = if source then Players:GetPlayerByUserId(source.UserId) else nil
			if player then
				toggle(player)
			end
		end)
		command.Parent = TextChatService
	end
end

function Economy.resources(player: Player): number
	local balance = balances[player]
	return if balance then balance.resources else 0
end

function Economy.collect(player: Player, capacity: number, variant: unknown): boolean
	local balance = balances[player]
	if not balance or balance.resources >= capacity then
		return false
	end
	balance.resources += 1
	Variants.credit(balance.variants, Variants.id(variant), 1)
	Stats.record(player, "CollectionRate", 1)
	player:SetAttribute("Resources", balance.resources)
	publishStorage(player, balance)
	return true
end

function Economy.withdraw(player: Player, limit: number): (number, Variants.Counts)
	local balance = balances[player]
	if not balance then
		return 0, {}
	end
	local amount = math.min(balance.resources, limit)
	balance.resources -= amount
	player:SetAttribute("Resources", balance.resources)
	local taken = Variants.take(balance.variants, amount)
	publishStorage(player, balance)
	return amount, taken
end

function Economy.spendResource(player: Player, id: string, amount: number): boolean
	local balance = balances[player]
	if not balance or amount <= 0 or (balance.variants[id] or 0) < amount then return false end
	local remaining = balance.variants[id] - amount
	balance.variants[id] = if remaining > 0 then remaining else nil
	balance.resources -= amount
	player:SetAttribute("Resources", balance.resources)
	publishStorage(player, balance)
	return true
end

function Economy.trySpend(player: Player, amount: number): boolean
	local balance = balances[player]
	if not balance or not (amount >= 0 and amount < math.huge) then
		return false
	end
	if balance.unlimited then
		return true
	end
	if amount > balance.money then
		return false
	end
	balance.money -= amount
	player:SetAttribute("Money", balance.money)
	return true
end

function Economy.creditMoney(player: Player, reward: number): number
	local balance = balances[player]
	if balance then
		local credited = math.min(reward, Persistence.MaxInteger - balance.money)
		balance.money += credited
		player:SetAttribute("Money", balance.money)
		return credited
	end
	return 0
end

function Economy.sell(player: Player, reward: number)
	Stats.record(player, "MoneyRate", Economy.creditMoney(player, reward))
end

return Economy
