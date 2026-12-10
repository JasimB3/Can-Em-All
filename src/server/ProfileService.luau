--!strict

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Config = require(script.Parent.Config.Persistence)
local Schema = require(script.Parent.ProfileSchema)

type Data = Schema.Data
type State = {
	player: Player, key: string, token: string, data: Data?, snapshot: (() -> Data)?,
	expires: number, nextSave: number, busy: boolean, closing: boolean, lost: boolean,
}
local sessions: { [Player]: State } = {}
local memory: { [string]: any } = {}
local store: GlobalDataStore? = nil
local closingServer = false
local Service = {}

function Service.start()
	assert(Config.AutosaveSeconds + Config.AutosaveJitter + Config.LeaseSafetySeconds < Config.LeaseSeconds,
		"Autosave must renew before the profile lease becomes unsafe")
	assert(Config.RequestAttempts >= 1 and Config.RequestAttempts % 1 == 0 and Config.RetrySeconds > 0
		and Config.AutosaveSeconds > 0 and Config.AutosaveJitter >= 0 and Config.LeaseSafetySeconds > 0
		and Config.ShutdownSeconds > 0,
		"Invalid profile retry or shutdown tuning")
	local studio = RunService:IsStudio()
	if not studio or Config.StudioUsesDataStore then
		assert(not studio or Config.StudioScope ~= Config.LiveScope, "Studio saves must use a separate scope")
		store = DataStoreService:GetDataStore(Config.StoreName, if studio then Config.StudioScope else Config.LiveScope)
	end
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
		if ok and rejected and rejected ~= "profile is in use" then
			return nil, rejected
		end
		reason = if ok then rejected or "save transaction was cancelled" else tostring(result)
		if attempt < Config.RequestAttempts and not (mode == "load" and state.closing) then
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
		return
	end
	state.busy = true
	task.spawn(function()
		local result, reason = write(state, "release", data)
		if not result then
			warn("Final factory save failed for " .. state.key .. ": " .. tostring(reason))
		end
		sessions[state.player] = nil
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
	if not record then
		sessions[player] = nil
		return nil, reason
	end
	state.data = record.data
	state.expires = assert(record.lease).expires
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

function Service.close(player: Player)
	local state = sessions[player]
	if not state or state.closing then
		return
	end
	state.closing = true
	if state.snapshot and not state.lost then
		local ok, data = pcall(state.snapshot)
		if ok then
			state.data = data
		else
			state.lost = true
			warn("Could not capture final factory state for " .. state.key .. ": " .. tostring(data))
		end
	end
	state.snapshot = nil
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
				warn("Could not capture factory state for " .. state.key .. ": " .. tostring(data))
				onUnsafe(player)
				continue
			end
			state.busy = true
			state.nextSave = deadline()
			task.spawn(function()
				local result, reason = write(state, "save", data)
				state.busy = false
				if result and result.lease then
					state.expires = result.lease.expires
				elseif reason == "session lock lost" or reason == "invalid save data" or reason == "unsupported save version" or reason == "invalid session lock"
					or reason == "invalid write ID" then
					state.lost = true
				else
					warn("Factory autosave failed for " .. state.key .. ": " .. tostring(reason))
					state.nextSave = math.min(state.nextSave, os.clock() + Config.RetrySeconds)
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
		Service.close(player)
	end
end

function Service.awaitShutdown()
	local endTime = os.clock() + Config.ShutdownSeconds
	while next(sessions) and os.clock() < endTime do
		task.wait(0.1)
	end
end

return Service
