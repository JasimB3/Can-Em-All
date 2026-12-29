--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local GroupService = game:GetService("GroupService")
local Config = require(script.Parent.Config.EncounterAdmins)
local Profiles = require(script.Parent.ProfileService)
local Boss = require(script.Parent.SharedBoss)
local Events = require(script.Parent.WorldEvents)
local Pets = require(script.Parent.PetService)
local Catalog = require(game:GetService("ReplicatedStorage").FactoryShared.PetCatalog)

type Handler = (Player, { string }) -> string
local Commands = {}
local groupOwner: number? = nil
local studio = RunService:IsStudio()
local help = table.concat({
	"!boss slimeking|crystal|toxic|golden|frozen|magma|mutant|cosmic|random · !killboss · !stopboss",
	"!event breach|golden|shiny|giant|factory|swarm|blizzard|frozenbreach|eruption|molten|mutation|labfailure|meteor|anomaly|random · !stopevent · !eventstatus",
	"!rareslime · !givecrate <tier 1–" .. #Catalog.Tiers .. " or slime name> [amount] · !givepet <tier_rarity_evolution> [amount]",
	"Forced rewards and item grants require Studio or an authorized test place.",
}, "\n")

local function authorized(player: Player): boolean
	local id = player.UserId
	return Config.UserIds[id] == true
		or (game.CreatorType == Enum.CreatorType.User and id == game.CreatorId)
		or (game.CreatorType == Enum.CreatorType.Group and id == groupOwner)
		or (studio and (id <= 0 or game.GameId == 0))
end

local function tierFrom(value: string?): number?
	if not value then return nil end
	local tier = tonumber(value)
	if tier and Catalog.Tiers[tier] then return tier end
	return table.find(Catalog.Tiers, string.lower(value))
end

function Commands.start(remote: RemoteEvent, rareSlime: (Player) -> boolean, testCommands: { [string]: Handler }?)
	if game.CreatorType == Enum.CreatorType.Group then
		task.spawn(function()
			local ok, group = pcall(GroupService.GetGroupInfoAsync, GroupService, game.CreatorId)
			if ok and group.Owner then groupOwner = group.Owner.Id end
		end)
	end
	local lastCommand: { [Player]: number } = {}
	local handlers: { [string]: Handler } = {}
	for name, handler in testCommands or {} do handlers[name] = handler end
	handlers.adminhelp = function()
		return help .. (if testCommands then "\n!maxprestige · !journeystatus · !testcash <1–100000> · !testcrystal <variant> [1–100] · !resettutorial\n!testslime <id> [count] · !bossmove <number> · !bossphase <1–3> · !combatgod · !stopboss\n!testelite <variant> <Modifier> · !testexpedition <difficulty> · !testorder <id> · !testability <id> [slot] · !testchallenge <boss> <1–3>" else "")
	end
	handlers.boss = function(_, args)
		return if Events.startBoss(string.lower(args[2] or "")) then "Boss registration opened." else "Boss unavailable. Check the name and active encounter."
	end
	handlers.killboss = function()
		return if Boss.forceVictory() then "Boss defeated for reward testing." else "No active boss fight. Join and wait for registration to close."
	end
	handlers.stopboss = function()
		return if Boss.stop() then "Boss stopped." else "No boss is running."
	end
	handlers.event = function(_, args)
		return if Events.start(string.lower(args[2] or "")) then "Event started." else "Event unavailable. Check the name and active encounter."
	end
	handlers.stopevent = function()
		return if Events.stop(false) then "Event stopped and cleaned up." else "No server event is running."
	end
	handlers.eventstatus = function() return Events.status() end
	handlers.rareslime = function(player)
		return if rareSlime(player) then "Rare slime spawned." else "A rare slime is already active or your plot is unavailable."
	end
	handlers.givecrate = function(player, args)
		local tier, amount = tierFrom(args[2]), tonumber(args[3] or "1")
		return if tier and amount and amount <= 100 and Pets.grantCrates(player, tier, amount) then "Pet crates granted." else "Use !givecrate <tier 1–" .. #Catalog.Tiers .. " or slime name> [1–100]."
	end
	handlers.givepet = function(player, args)
		local amount = tonumber(args[3] or "1")
		return if amount and amount <= 100 and Pets.grantPet(player, args[2] or "", amount) then "Pets granted." else "Use !givepet <tier_rarity_evolution> [1–100]."
	end

	local function dispatch(player: Player, name: string, raw: string)
		if not authorized(player) or not Profiles.active(player) then return end
		local now = os.clock()
		if now - (lastCommand[player] or -math.huge) < 0.25 then return end
		lastCommand[player] = now
		local restricted = name == "killboss" or name == "givecrate" or name == "givepet" or name == "rareslime" or (testCommands ~= nil and testCommands[name] ~= nil)
		if restricted and not (studio or Config.TestPlaceIds[game.PlaceId]) then
			remote:FireClient(player, "Notice", "That command requires Studio or an authorized test place.")
			return
		end
		local args = string.split(raw, " ")
		local clean = {}
		for _, arg in args do if arg ~= "" then table.insert(clean, arg) end end
		local handler = handlers[name]
		if handler and #raw <= 140 then
			remote:FireClient(player, if name == "adminhelp" then "Help" else "Notice", handler(player, clean))
		end
	end
	local connections: { [Player]: RBXScriptConnection } = {}
	local function bind(player: Player)
		connections[player] = player.Chatted:Connect(function(raw)
			local name = raw:match("^!(%a+)")
			if name and handlers[name] and (#raw == #name + 1 or raw:sub(#name + 2, #name + 2) == " ") then
				dispatch(player, name, raw)
			end
		end)
	end
	Players.PlayerAdded:Connect(bind)
	Players.PlayerRemoving:Connect(function(player)
		local connection = connections[player]
		if connection then connection:Disconnect() end
		connections[player], lastCommand[player] = nil, nil
	end)
	for _, player in Players:GetPlayers() do bind(player) end
	for name in handlers do
		local command = Instance.new("TextChatCommand")
		command.Name, command.PrimaryAlias = "Encounter_" .. name, "/" .. name
		command.Triggered:Connect(function(source: TextSource, raw: string)
			local player = if source then Players:GetPlayerByUserId(source.UserId) else nil
			if player then dispatch(player, name, raw) end
		end)
		command.Parent = TextChatService
	end
end

return Commands
