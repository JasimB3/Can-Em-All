--!strict

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Admins = require(script.Parent.Config.EncounterAdmins)
local Config = require(script.Parent.Config.Persistence)
local Schema = require(script.Parent.ProfileSchema)

type Data = Schema.Data
type State = {
	player: Player, key: string, token: string, data: Data?, snapshot: (() -> Data)?,
	expires: number, nextSave: number, busy: boolean, closing: boolean, lost: boolean, closeReason: string?, onFinished: ((boolean) -> ())?,
}
local sessions: { [Player]: State } = {}
local memory: { [string]: any } = {}
local store: GlobalDataStore? = nil
local closingServer = false
local debugLogs = false
local backend = "uninitialized"
local Service = {}

local function debugLog(message: string)
	if debugLogs then
		print("[FactoryData] " .. message)
	end
end

local function summary(data: Data): string
	return string.format("money=%d storage=%d upgrades=%d", data.money, data.storage, #data.upgrades)
end

function Service.start()
	assert(Config.AutosaveSeconds + Config.AutosaveJitter + Config.LeaseSafetySeconds < Config.LeaseSeconds,
		"Autosave must renew before the profile lease becomes unsafe")
	assert(Config.RequestAttempts >= 1 and Config.RequestAttempts % 1 == 0 and Config.RetrySeconds > 0
		and Config.AutosaveSeconds > 0 and Config.AutosaveJitter >= 0 and Config.LeaseSafetySeconds > 0
		and Config.ShutdownSeconds > 0,
		"Invalid profile retry or shutdown tuning")
	local studio = RunService:IsStudio()
	debugLogs = studio or Config.DebugInLive
	if studio and (not Config.StudioUsesDataStore or game.GameId == 0) then
		store = nil
		backend = "Studio memory"
		local reason = if not Config.StudioUsesDataStore then "StudioUsesDataStore is disabled" else "this place has no published universe"
		warn("[FactoryData] Using " .. backend .. " because " .. reason .. ". Progress resets when Play stops.")
		return
	end

	local testPlace = not studio and Admins.TestPlaceIds[game.PlaceId] == true
	local scope = if studio then Config.StudioScope elseif testPlace then "encounter-test-" .. tostring(game.PlaceId) else Config.LiveScope
	assert(not (studio or testPlace) or scope ~= Config.LiveScope, "Test saves must use a separate scope")
	store = DataStoreService:GetDataStore(Config.StoreName, scope)
	backend = string.format("DataStore %s/%s universe=%d", Config.StoreName, scope, game.GameId)
	debugLog("Using " .. backend)
end

local function update(key: string, transform: (any) -> any): any
	if store then
		return store:UpdateAsync(key, transform)
	end
	local result = transform(memory[key])
	if result ~= nil then
		memory[key] = result
	end
	return result
end

local function deadline(): number
	return os.clock() + Config.AutosaveSeconds + math.random() * Config.AutosaveJitter
end

local function write(state: State, mode: "load" | "save" | "release", data: Data?): (Schema.Record?, string?)
	local writeId = HttpService:GenerateGUID(false)
	local reason = "request failed"
	for attempt = 1, Config.RequestAttempts do
		local rejected: string? = nil
		local ok, result = pcall(update, state.key, function(raw)
			rejected = nil
			local record, invalid = Schema.read(raw)
			if not record then
				rejected = invalid
				return nil
			end
			local now = os.time()
			local lease = record.lease
			if mode == "load" then
				if lease and lease.token ~= state.token and lease.expires > now then
					rejected = "profile is in use"
					return nil
				end
			elseif record.lastWrite == writeId then
				return record
			elseif not lease or lease.token ~= state.token or lease.expires <= now then
				rejected = "session lock lost"
				return nil
			end

			record.data = data or record.data
			record.lease = if mode == "release" then nil else { token = state.token, expires = now + Config.LeaseSeconds }
			record.lastWrite = writeId
			return record
		end)

		if ok and result ~= nil then
			return result, nil
		end
		reason = if ok then rejected or "transaction was cancelled" else tostring(result)
		local terminal = ok and rejected ~= nil and rejected ~= "profile is in use"
		if not terminal and attempt < Config.RequestAttempts and not (mode == "load" and state.closing) then
			warn(string.format("[FactoryData] %s %s attempt %d/%d failed (%s): %s; retrying",
				mode, state.key, attempt, Config.RequestAttempts, backend, reason))
			task.wait(Config.RetrySeconds * 2 ^ (attempt - 1))
		else
			break
		end
	end
	return nil, reason
end

local function finish(state: State)
	if state.busy then
		return
	end
	local data = state.data
	if not data or state.lost then
		sessions[state.player] = nil
		if state.onFinished then state.onFinished(false) end
		return
	end
	state.busy = true
	task.spawn(function()
		local result, reason = write(state, "release", data)
		local trigger = state.closeReason or "close"
		local saved = result ~= nil and result.lease == nil
		if result and saved then
			debugLog(string.format("Final save %s via %s (%s): %s; session lock released",
				state.key, trigger, backend, summary(result.data)))
		else
			warn(string.format("[FactoryData] Final save failed for %s via %s (%s): %s",
				state.key, trigger, backend, reason or "release was not confirmed"))
		end
		sessions[state.player] = nil
		if state.onFinished then state.onFinished(saved) end
	end)
end

function Service.open(player: Player): (Data?, string?)
	if closingServer or sessions[player] then
		return nil, "server is closing or profile is already opening"
	end
	local state: State = {
		player = player, key = "player_" .. tostring(player.UserId), token = HttpService:GenerateGUID(false),
		data = nil, snapshot = nil, expires = 0, nextSave = deadline(), busy = true, closing = false, lost = false,
	}
	sessions[player] = state
	local record, reason = write(state, "load", nil)
	state.busy = false
	if not record or not record.lease or record.lease.token ~= state.token then
		local message = reason or "session lock was not confirmed"
		warn(string.format("[FactoryData] Load failed for %s (%s): %s", state.key, backend, message))
		sessions[player] = nil
		return nil, message
	end
	debugLog(string.format("Loaded %s (%s): %s; session lock acquired", state.key, backend, summary(record.data)))
	state.data = record.data
	state.expires = record.lease.expires
	if state.closing or closingServer then
		finish(state)
		return nil, "profile opening was cancelled"
	end
	return record.data, nil
end

function Service.attach(player: Player, snapshot: () -> Data)
	local state = assert(sessions[player])
	state.snapshot = snapshot
end

function Service.active(player: Player): boolean
	local state = sessions[player]
	return state ~= nil and state.data ~= nil and not state.closing and not state.lost
		and os.time() < state.expires - Config.LeaseSafetySeconds
end

function Service.close(player: Player, reason: string?)
	local state = sessions[player]
	if not state or state.closing then
		return
	end
	state.closing = true
	state.closeReason = reason
	if state.snapshot and not state.lost then
		local ok, data = pcall(state.snapshot)
		if ok then
			state.data = data
		else
			state.lost = true
			warn("[FactoryData] Final save failed to capture state for " .. state.key .. ": " .. tostring(data))
		end
	end
	state.snapshot = nil
	finish(state)
end

-- Fence a full reset with the same lease, retry ID and release transaction
-- used for the final save. A disconnected player cannot snapshot old state.
function Service.replaceAndClose(player: Player, data: Data, reason: string, completed: (boolean) -> ()): boolean
	local state = sessions[player]
	if closingServer or not state or state.busy or not Service.active(player) then return false end
	local checked = Schema.read({ version = Schema.Version, data = data })
	if not checked then return false end
	state.closing = true
	state.closeReason = reason
	state.snapshot = nil
	state.data = checked.data
	state.onFinished = completed
	finish(state)
	return true
end

function Service.wipeStudio(player: Player, onFinished: (boolean) -> ())
	local state = sessions[player]
	if not RunService:IsStudio() or not state or not Service.active(player) then
		return
	end

	-- Keep the fenced write and wait for any autosave already in progress.
	state.closing = true
	state.closeReason = "Studio wipe"
	state.snapshot = nil
	state.data = Schema.new()
	state.onFinished = onFinished
	finish(state)
end

function Service.step(onUnsafe: (Player) -> ())
	local now = os.clock()
	for player, state in sessions do
		if state.closing or not state.snapshot then
			continue
		end
		if not Service.active(player) then
			onUnsafe(player)
		elseif not state.busy and now >= state.nextSave then
			local captured, data = pcall(state.snapshot)
			if not captured then
				warn("[FactoryData] Autosave failed to capture state for " .. state.key .. ": " .. tostring(data))
				onUnsafe(player)
				continue
			end
			state.busy = true
			state.nextSave = deadline()
			task.spawn(function()
				local result, reason = write(state, "save", data)
				state.busy = false
				if result and result.lease and result.lease.token == state.token then
					state.expires = result.lease.expires
					debugLog(string.format("Autosaved %s (%s): %s; session lock renewed",
						state.key, backend, summary(result.data)))
				else
					warn(string.format("[FactoryData] Autosave failed for %s (%s): %s",
						state.key, backend, reason or "session lock renewal was not confirmed"))
					if result or reason == "session lock lost" or reason == "invalid save data"
						or reason == "unsupported save version" or reason == "invalid session lock" or reason == "invalid write ID" then
						state.lost = true
					else
						state.nextSave = math.min(state.nextSave, os.clock() + Config.RetrySeconds)
					end
				end
				if state.closing then
					finish(state)
				end
			end)
		end
	end
end

function Service.beginShutdown()
	closingServer = true
	for player in sessions do
		Service.close(player, "BindToClose")
	end
end

function Service.awaitShutdown()
	local endTime = os.clock() + Config.ShutdownSeconds
	while next(sessions) and os.clock() < endTime do
		task.wait(0.1)
	end
	for _, state in sessions do
		warn("[FactoryData] Shutdown reached its save deadline before completion for " .. state.key .. " (" .. backend .. ")")
	end
end

return Service
