--!strict

local Config = require(script.Parent.Config.Persistence)
local Wallet = {}
local tokens: { [Player]: number } = {}
function Wallet.load(player: Player, amount: number?)
	tokens[player] = amount or 0
	player:SetAttribute("BossTokens", tokens[player])
end
function Wallet.snapshot(player: Player): number
	return tokens[player] or 0
end
function Wallet.remove(player: Player)
	tokens[player] = nil
end
function Wallet.credit(player: Player, amount: number)
	local balance = tokens[player]
	if balance == nil then return end
	tokens[player] = math.min(Config.MaxInteger, balance + amount)
	player:SetAttribute("BossTokens", tokens[player])
end
function Wallet.spend(player: Player, amount: number): boolean
	local balance = tokens[player]
	if balance == nil or balance < amount then return false end
	tokens[player] = balance - amount
	player:SetAttribute("BossTokens", tokens[player])
	return true
end
return Wallet
