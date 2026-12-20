--!strict

local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Presentation = require(game:GetService("ReplicatedStorage"):WaitForChild("FactoryShared"):WaitForChild("PresentationAssets") :: ModuleScript)
local Config = require(script.Parent.PresentationConfig)
local Effects = {}

local function makePart(color: Color3, size: Vector3, frame: CFrame): Part
	local part = Instance.new("Part")
	part.Name = "WeaponEffect"
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	part.Material, part.Color, part.Size, part.CFrame = Enum.Material.Neon, color, size, frame
	part.Parent = Workspace
	return part
end

local axis = CFrame.Angles(0, math.pi / 2, 0)
local gold = Color3.fromRGB(255, 201, 104)
local amber = Color3.fromRGB(255, 170, 73)
local cyan = Color3.fromRGB(69, 229, 255)

local function cylinder(color: Color3, transparency: number?): Part
	local part = makePart(color, Vector3.one * 0.025, CFrame.identity)
	part.Shape = Enum.PartType.Cylinder
	part.Transparency = transparency or 0
	return part
end

local function line(part: Part, start: Vector3, finish: Vector3, width: number)
	local delta = finish - start
	local distance = delta.Magnitude
	if distance < 0.001 then return end
	part.Size = Vector3.new(distance, width, width)
	local up = if math.abs(delta.Y / distance) > 0.98 then Vector3.xAxis else Vector3.yAxis
	part.CFrame = CFrame.lookAt((start + finish) / 2, finish, up) * axis
end

type Streak = { part: Part, origin: Vector3, direction: Vector3, distance: number,
	started: number, speed: number, length: number, width: number }
type Flight = { part: Part, tip: Part?, origin: Vector3, logicalOrigin: Vector3,
	direction: Vector3, distance: number, started: number, speed: number }
type Beam = { core: Part, glow: Part, muzzle: () -> Vector3?, fallback: Vector3,
	finish: Vector3, expires: number }
local streaks: { Streak } = {}
local flights: { [number]: Flight } = {}
local beams: { [number]: Beam } = {}

function Effects.flash(origin: Vector3)
	local flash = makePart(gold, Vector3.one * 0.10, CFrame.new(origin))
	flash.Shape = Enum.PartType.Ball
	Debris:AddItem(flash, 0.045)
end

function Effects.trace(origin: Vector3, finish: Vector3, rapid: boolean)
	local delta = finish - origin
	if delta.Magnitude <= 0.02 or #streaks >= 96 then return end
	local part = cylinder(if rapid then amber else gold)
	local width = if rapid then 0.025 else 0.030
	line(part, origin, origin + delta.Unit * math.min(0.35, delta.Magnitude), width)
	table.insert(streaks, { part = part, origin = origin, direction = delta.Unit,
		distance = delta.Magnitude, started = os.clock(), speed = 420,
		length = if rapid then 3.0 else 1.6, width = width })
end

function Effects.beam(userId: number, origin: Vector3, finish: Vector3, interval: number, muzzle: () -> Vector3?)
	local beam = beams[userId]
	if not beam then
		beam = { core = cylinder(Color3.fromRGB(203, 255, 255)), glow = cylinder(cyan, 0.68),
			muzzle = muzzle, fallback = origin, finish = finish, expires = 0 }
		beams[userId] = beam
	end
	beam.finish, beam.fallback, beam.expires = finish, origin, os.clock() + interval + 0.055
	beam.muzzle = muzzle
	line(beam.core, origin, finish, 0.027)
	line(beam.glow, origin, finish, 0.080)
end

function Effects.endFlight(serial: number)
	local flight = flights[serial]
	if not flight then return end
	flight.part:Destroy()
	if flight.tip then flight.tip:Destroy() end
	flights[serial] = nil
end

function Effects.launch(serial: number, muzzle: Vector3, origin: Vector3, finish: Vector3, speed: number, rocket: boolean)
	local delta = finish - origin
	if delta.Magnitude <= 0.02 then return end
	local part = cylinder(if rocket then Color3.fromRGB(126, 146, 125) else gold)
	local tip: Part? = nil
	if rocket then
		part.Material = Enum.Material.SmoothPlastic
		tip = makePart(Color3.fromRGB(219, 65, 46), Vector3.one * 0.13, CFrame.new(muzzle))
		tip.Material = Enum.Material.SmoothPlastic
		tip.Shape = Enum.PartType.Ball
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = Vector3.new(-0.19, 0.04, 0), Vector3.new(-0.19, -0.04, 0)
		a.Parent, b.Parent = part, part
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a, b
		trail.FaceCamera = true
		trail.Lifetime = 0.15
		trail.Color = ColorSequence.new(Color3.fromRGB(255, 157, 66), Color3.fromRGB(122, 118, 116))
		trail.Transparency = NumberSequence.new(0.18, 1)
		trail.Parent = part
	end
	line(part, muzzle, muzzle + delta.Unit * (if rocket then 0.42 else 0.3), if rocket then 0.13 else 0.026)
	flights[serial] = { part = part, tip = tip, origin = muzzle, logicalOrigin = origin,
		direction = delta.Unit, distance = delta.Magnitude, started = os.clock(), speed = speed }
end

RunService.PreRender:Connect(function()
	local now = os.clock()
	for i = #streaks, 1, -1 do
		local streak = streaks[i]
		local distance = (now - streak.started) * streak.speed + 0.08
		if distance > streak.distance + streak.length then
			streak.part:Destroy()
			streaks[i] = streaks[#streaks]
			table.remove(streaks)
		else
			line(streak.part, streak.origin + streak.direction * math.max(0, distance - streak.length),
				streak.origin + streak.direction * math.min(distance, streak.distance), streak.width)
		end
	end
	for serial, flight in flights do
		local distance = (now - flight.started) * flight.speed
		if distance > flight.distance + 0.35 * flight.speed then
			Effects.endFlight(serial)
		else
			local logical = flight.logicalOrigin + flight.direction * math.min(distance, flight.distance)
			-- Start exactly at the visible muzzle, then converge to the server path.
			local converge = math.clamp(distance / math.min(flight.distance, flight.speed * 0.09), 0, 1)
			local point = (flight.origin + flight.direction * distance):Lerp(logical, converge)
			local length = if flight.tip then 0.42 else math.min(distance + 0.14, 0.85)
			line(flight.part, point - flight.direction * length, point, if flight.tip then 0.13 else 0.026)
			if flight.tip then flight.tip.Position = point end
		end
	end
	for userId, beam in beams do
		if now > beam.expires then
			beam.core:Destroy()
			beam.glow:Destroy()
			beams[userId] = nil
		else
			local origin = beam.muzzle() or beam.fallback
			line(beam.core, origin, beam.finish, 0.027)
			line(beam.glow, origin, beam.finish, 0.080)
		end
	end
end)

function Effects.impact(position: Vector3, color: Color3, radius: number?)
	local part = makePart(color, Vector3.one * 0.05, CFrame.new(position))
	part.Transparency = 1

	local particles = Instance.new("ParticleEmitter")
	particles.Enabled = false
	particles.Texture = Presentation.id(if radius then "BlastSprite" else "ImpactSprite") or Config.ParticleTexture
	particles.Color = ColorSequence.new(color)
	particles.Lifetime = NumberRange.new(0.16, 0.36)
	particles.Speed = if radius then NumberRange.new(11, 20) else NumberRange.new(3, 8)
	particles.SpreadAngle = Vector2.new(180, 180)
	particles.Size = NumberSequence.new(if radius then 0.27 else 0.12, 0)
	particles.Parent = part
	particles:Emit(if radius then Config.BlastParticles else Config.HitParticles)
	Debris:AddItem(part, Config.ImpactLifetime)
end

function Effects.sound(id: string?, origin: Vector3)
	if not id or id == "" then
		return
	end
	local anchor = makePart(Color3.new(), Vector3.one * 0.1, CFrame.new(origin))
	anchor.Transparency = 1
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = Config.SoundVolume
	sound.RollOffMaxDistance = Config.SoundDistance
	sound.Parent = anchor
	sound:Play()
	Debris:AddItem(anchor, Config.SoundLifetime)
end

return Effects
