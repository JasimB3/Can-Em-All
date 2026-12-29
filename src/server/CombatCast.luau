--!strict
local Patterns = require(script.Parent.CombatPatterns)
local Effects = require(script.Parent.CombatEffects)
local Cast = {}
export type Entry = { zone: Patterns.Zone, cue: Model, ready: number, last: number }
export type State = { entries: { Entry }, hits: { [BasePart]: number }, color: Color3, damage: number, effect: string? }

function Cast.start(parent: Instance, id: string, kind: string, origin: Vector3, target: Vector3,
	radius: number, warning: number, damage: number, color: Color3, now: number, effect: string?): State
	local state: State = { entries = {}, hits = {}, damage = damage, color = color, effect = effect }
	for _, zone in Patterns.plan(kind, origin, target, radius) do
		local cue = Effects.create(parent, id, zone, color)
		Effects.pose(cue, zone, if zone.shape == "ring" and zone.speed > 0 then 1 else 0, false, color)
		table.insert(state.entries, { zone = zone, cue = cue, ready = now + warning + zone.delay, last = 0 })
	end
	return state
end

function Cast.clear(state: State)
	for _, entry in state.entries do entry.cue:Destroy() end
	table.clear(state.entries)
end

function Cast.update(state: State, now: number, targets: { BasePart }, floor: number, hit: (BasePart, number, Vector3, string?) -> ()): boolean
	for index = #state.entries, 1, -1 do
		local entry = state.entries[index]
		local age = now - entry.ready
		if age < 0 then continue end
		local expired = age >= entry.zone.life
		local sample = math.min(age, entry.zone.life)
		local zone = entry.zone
		if zone.shape == "tracking" and targets[1] then
			local previous = Patterns.pose(zone, entry.last)
			local offset = targets[1].Position - previous
			local desired = math.atan2(offset.Z, offset.X)
			local turn = (desired - zone.angle + math.pi) % (2 * math.pi) - math.pi
			zone.angle += math.clamp(turn, -(sample - entry.last), sample - entry.last)
			local moved = Patterns.pose(zone, entry.last)
			zone.point += previous - moved
		end
		for _, root in targets do
			if root.Position.Y - floor <= 5.5 and (state.hits[root] or -math.huge) <= now
				and (Patterns.contains(zone, root.Position, sample)
					or (zone.speed ~= 0 and Patterns.contains(zone, root.Position, (sample + entry.last) / 2))) then
				state.hits[root] = now + 0.85
				hit(root, state.damage, entry.zone.point, state.effect)
			end
		end
		entry.last = sample
		if expired then
			entry.cue:Destroy()
			table.remove(state.entries, index)
		else
			Effects.pose(entry.cue, entry.zone, sample, true, state.color)
		end
	end
	return #state.entries == 0
end

return Cast
