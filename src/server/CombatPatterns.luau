--!strict
-- The same shapes drive the warning, active visual, and damage query.
local Patterns = {}

export type Zone = { shape: string, point: Vector3, angle: number, a: number, b: number,
	delay: number, life: number, spin: number, speed: number }
local flat = Vector3.new(1, 0, 1)
local function direction(angle: number): Vector3
	return Vector3.new(math.cos(angle), 0, math.sin(angle))
end

function Patterns.plan(kind: string, origin: Vector3, target: Vector3, radius: number): { Zone }
	local delta = (target - origin) * flat
	local aim = math.atan2(delta.Z, delta.X)
	local zones: { Zone } = {}
	local function add(shape: string, point: Vector3, a: number, b: number?, delay: number?, life: number?, angle: number?, spin: number?, speed: number?)
		table.insert(zones, { shape = shape, point = point, a = a, b = b or 0, angle = angle or aim,
			delay = delay or 0, life = life or 0.22, spin = spin or 0, speed = speed or 0 })
	end
	if kind == "circle" or kind == "jump" then add("circle", target, radius)
	elseif kind == "slam" then add("circle", origin, radius)
	elseif kind == "pool" then add("circle", target, radius, nil, 0, 2.4)
	elseif kind == "trail" then
		for i = 1, 3 do add("circle", origin:Lerp(target, i / 3), radius, nil, (i - 1) * 0.34, 1.35) end
	elseif kind == "ring" or kind == "donut" or kind == "collapse" then
		add("ring", if kind == "donut" then target else origin, radius, 2.3, 0, if kind == "donut" then 0.32 else 1.0,
			nil, 0, if kind == "ring" then radius - 3 elseif kind == "collapse" then 3 - radius else 0)
	elseif kind == "line" or kind == "charge" then
		local length = math.max(3, delta.Magnitude + 2)
		add("box", origin + direction(aim) * length / 2, length, radius)
	elseif kind == "doubleDash" then
		for i = 0, 1 do
			local angle = aim + i * math.pi / 3
			add("box", origin + direction(angle) * radius / 2, radius, 1.5, i * 0.55, 0.3, angle, 0, 18)
		end
	elseif kind == "cross" then
		for i = 0, 1 do add("box", target, radius * 3, 2, 0, 0.27, aim + i * math.pi / 2) end
	elseif kind == "cone" then
		for i = -2, 2 do
			local angle = aim + i * 0.25
			add("box", origin + direction(angle) * radius / 2, radius, 1.35, 0, 0.25, angle)
		end
	elseif kind == "sweep" or kind == "rotate" then
		add("beam", origin, radius, 1.65, 0, 2.3, aim - 0.8, if kind == "rotate" then 1.5 else 0.85)
	elseif kind == "wall" then
		add("box", target - direction(aim) * 7, 2, radius, 0, 1.65, aim, 0, 9)
	elseif kind == "sequence" or kind == "meteors" then
		for i = 0, 3 do
			local point = if kind == "sequence" then origin:Lerp(target, (i + 1) / 4)
				else target + direction(aim + i * math.pi / 2) * (if i == 0 then 0 else radius * 1.55)
			add("circle", point, radius, nil, i * 0.42)
		end
	elseif kind == "fan" or kind == "radial" or kind == "spiral" or kind == "track" or kind == "stars" then
		local count = if kind == "radial" or kind == "spiral" then 8 elseif kind == "track" then 1 else 5
		for i = 1, count do
			local angle = aim + (if count == 8 then (i - 1) * math.pi / 4 else (i - (count + 1) / 2) * 0.23)
			add(if kind == "track" then "tracking" elseif kind == "stars" then "star" else "orb", origin, radius, nil,
				if kind == "spiral" then (i - 1) * 0.15 else 0, 1.45, angle, 0, 20)
		end
	elseif kind == "orbit" then
		for i = 0, 3 do add("orbit", origin, 1.5, radius, i * 0.14, 2.6, i * math.pi / 2, 1.35) end
	elseif kind == "safe" then
		add("ring", target, radius / 2, radius / 2 - 4, 0, 0.24)
	end
	return zones
end

function Patterns.pose(zone: Zone, age: number): (Vector3, number, number)
	local angle = zone.angle + zone.spin * age
	if zone.shape == "orbit" then return zone.point + direction(angle) * zone.b, angle, zone.a end
	if zone.shape == "ring" then
		local a = zone.a + (if zone.speed > 0 then -zone.speed else 0) + zone.speed * math.clamp(age, 0, 1)
		return zone.point, angle, a
	end
	return zone.point + direction(angle) * (zone.speed * age + (if zone.shape == "beam" then zone.a / 2 else 0)), angle, zone.a
end

function Patterns.contains(zone: Zone, point: Vector3, age: number): boolean
	local center, angle, a = Patterns.pose(zone, age)
	local delta = (point - center) * flat
	if zone.shape == "ring" then
		return math.abs(delta.Magnitude - a) <= zone.b
	elseif zone.shape == "box" or zone.shape == "beam" then
		return math.abs(delta:Dot(direction(angle))) <= a / 2
			and math.abs(delta:Dot(direction(angle + math.pi / 2))) <= zone.b
	end
	return delta.Magnitude <= a
end

return Patterns
