--!strict

local player = game:GetService("Players").LocalPlayer
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Presentation = require(game:GetService("ReplicatedStorage"):WaitForChild("FactoryShared"):WaitForChild("PresentationAssets") :: ModuleScript)
local Config = require(script.Parent.PresentationConfig)
local Effects = {}

local function makePart(color: Color3, size: Vector3, frame: CFrame, parent: Instance?): Part
	local part = Instance.new("Part")
	part.Name = "WeaponEffect"
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	part.Material, part.Color, part.Size, part.CFrame = Enum.Material.Neon, color, size, frame
	part.Parent = parent or Workspace
	return part
end

local axis = CFrame.Angles(0, math.pi / 2, 0)
local gold = Color3.fromRGB(255, 216, 83)
local pelletGold = Color3.fromRGB(255, 180, 63)
local amber = Color3.fromRGB(255, 190, 61)
local cyan = Color3.fromRGB(39, 225, 255)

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
type Flight = { visual: Part | Model, origin: Vector3, logicalOrigin: Vector3,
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
	local part = cylinder(if rapid then amber else pelletGold)
	local width = if rapid then Config.MachineTracerWidth else Config.PelletTracerWidth
	local length = if rapid then Config.MachineTracerLength else Config.PelletTracerLength
	line(part, origin, origin + delta.Unit * math.min(length, delta.Magnitude), width)
	table.insert(streaks, { part = part, origin = origin, direction = delta.Unit,
		distance = delta.Magnitude, started = os.clock(), speed = if rapid then 240 else 190,
		length = length, width = width })
end

function Effects.beam(userId: number, origin: Vector3, finish: Vector3, interval: number, muzzle: () -> Vector3?)
	local beam = beams[userId]
	if not beam then
		beam = { core = cylinder(Color3.fromRGB(226, 255, 255)), glow = cylinder(cyan, 0.63),
			muzzle = muzzle, fallback = origin, finish = finish, expires = 0 }
		beams[userId] = beam
	end
	beam.finish, beam.fallback, beam.expires = finish, origin, os.clock() + interval + 0.055
	beam.muzzle = muzzle
	line(beam.core, origin, finish, Config.LaserCoreWidth)
	line(beam.glow, origin, finish, Config.LaserGlowWidth)
end

function Effects.endFlight(serial: number, impact: Vector3?)
	local flight = flights[serial]
	if not flight then return end
	flights[serial] = nil
	local visual = flight.visual
	if impact and visual:IsA("Part") then
		local ray = impact - flight.origin
		if ray.Magnitude > 0.02 then
			line(visual, impact - ray.Unit * math.min(ray.Magnitude, Config.PistolTracerLength),
				impact, Config.PistolTracerWidth)
			TweenService:Create(visual, TweenInfo.new(0.065), { Transparency = 1 }):Play()
			Debris:AddItem(visual, 0.08)
			return
		end
	end
	visual:Destroy()
end

local function makeRocket(muzzle: Vector3, direction: Vector3): Model
	local rocket = Instance.new("Model")
	rocket.Name = "ArcadeRocket"
	local function section(name: string, color: Color3, from: number, to: number, diameter: number, glow: boolean?): Part
		local part = makePart(color, Vector3.new(to - from, diameter, diameter), CFrame.new((from + to) / 2, 0, 0), rocket)
		part.Name = name
		part.Shape = Enum.PartType.Cylinder
		part.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
		return part
	end

	-- The body spans 1.2 studs along +X. The exhaust sits behind it.
	local body = section("Body", Color3.fromRGB(119, 138, 122), -0.60, 0.20, 0.40)
	section("AccentBand", Color3.fromRGB(255, 206, 62), -0.41, -0.33, 0.414)
	for i = 0, 5 do
		local start = 0.20 + i * (0.4 / 6)
		section("Nose", Color3.fromRGB(235, 48, 44), start, start + 0.4 / 6, 0.40 - i * 0.070)
	end
	for i = 0, 3 do
		local rotation = CFrame.Angles(i * math.pi / 2, 0, 0)
		local fin = makePart(Color3.fromRGB(72, 84, 78), Vector3.new(0.24, 0.17, 0.035),
			rotation * CFrame.new(-0.46, 0.225, 0) * CFrame.Angles(0, 0, math.rad(-18)), rocket)
		fin.Name = "RearFin"
		fin.Material = Enum.Material.SmoothPlastic
	end
	section("Exhaust", Color3.fromRGB(255, 109, 29), -0.97, -0.59, 0.21, true)
	section("ExhaustCore", Color3.fromRGB(255, 211, 84), -0.84, -0.60, 0.22, true)

	local nozzle = Instance.new("Attachment")
	nozzle.Position = Vector3.new(-0.60 - body.Position.X, 0, 0)
	nozzle.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	nozzle.Parent = body
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Rate = 24
	smoke.Lifetime = NumberRange.new(0.16, 0.30)
	smoke.Speed = NumberRange.new(2, 4)
	smoke.EmissionDirection = Enum.NormalId.Front
	smoke.SpreadAngle = Vector2.new(20, 20)
	smoke.Size = NumberSequence.new(0.19, 0.52)
	smoke.Transparency = NumberSequence.new(0.25, 1)
	smoke.Color = ColorSequence.new(Color3.fromRGB(233, 207, 182), Color3.fromRGB(148, 143, 137))
	smoke.Parent = nozzle

	rocket.WorldPivot = CFrame.identity
	local up = if math.abs(direction.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
	rocket:PivotTo(CFrame.lookAt(muzzle, muzzle + direction, up) * axis)
	rocket.Parent = Workspace
	return rocket
end

function Effects.launch(serial: number, muzzle: Vector3, origin: Vector3, finish: Vector3, speed: number, rocket: boolean)
	local delta = finish - origin
	if delta.Magnitude <= 0.02 then return end
	local visual: Part | Model
	if rocket then
		visual = makeRocket(muzzle, delta.Unit)
	else
		local bullet = cylinder(gold)
		line(bullet, muzzle, muzzle + delta.Unit * Config.PistolTracerLength, Config.PistolTracerWidth)
		visual = bullet
	end
	flights[serial] = { visual = visual, origin = muzzle, logicalOrigin = origin,
		direction = delta.Unit, distance = delta.Magnitude, started = os.clock(), speed = speed }
end

RunService.PreRender:Connect(function()
	local now = os.clock()
	for i = #streaks, 1, -1 do
		local streak = streaks[i]
		local distance = (now - streak.started) * streak.speed + streak.length
		local fade = math.max(0, (distance - streak.distance) / streak.speed) / 0.055
		if fade >= 1 then
			streak.part:Destroy()
			streaks[i] = streaks[#streaks]
			table.remove(streaks)
		else
			local front = math.min(distance, streak.distance)
			line(streak.part, streak.origin + streak.direction * math.max(0, front - streak.length),
				streak.origin + streak.direction * front, streak.width)
			streak.part.Transparency = fade * 0.9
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
			local visual = flight.visual
			if visual:IsA("Model") then
				local up = if math.abs(flight.direction.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
				visual:PivotTo(CFrame.lookAt(point, point + flight.direction, up) * axis)
			else
				line(visual, point, point + flight.direction * Config.PistolTracerLength, Config.PistolTracerWidth)
			end
		end
	end
	for userId, beam in beams do
		if now > beam.expires then
			beam.core:Destroy()
			beam.glow:Destroy()
			beams[userId] = nil
		else
			local origin = beam.muzzle() or beam.fallback
			local pulse = math.sin(now * 20 + userId)
			line(beam.core, origin, beam.finish, Config.LaserCoreWidth + pulse * 0.012)
			line(beam.glow, origin, beam.finish, Config.LaserGlowWidth + pulse * 0.035)
			beam.glow.Transparency = 0.64 - pulse * 0.045
		end
	end
end)

function Effects.impact(position: Vector3, color: Color3, radius: number?, laser: boolean?)
	if radius then
		local flare = makePart(Color3.fromRGB(255, 178, 64), Vector3.one * 0.55, CFrame.new(position))
		flare.Shape = Enum.PartType.Ball
		TweenService:Create(flare, TweenInfo.new(0.17, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = Vector3.one * math.min(radius * 0.44, 2.9), Transparency = 1 }):Play()
		Debris:AddItem(flare, 0.20)
	end
	local gui = player:FindFirstChildOfClass("PlayerGui")
	if gui and gui:GetAttribute("Journey_reduced") == true then return end
	local part = makePart(color, Vector3.one * 0.05, CFrame.new(position))
	part.Transparency = 1

	local particles = Instance.new("ParticleEmitter")
	particles.Enabled = false
	particles.Texture = Presentation.id(if radius then "BlastSprite" else "ImpactSprite") or Config.ParticleTexture
	particles.Color = if radius then ColorSequence.new(Color3.fromRGB(255, 218, 103), Color3.fromRGB(255, 100, 32))
		else ColorSequence.new(if laser then cyan else color)
	particles.Lifetime = NumberRange.new(0.16, 0.36)
	particles.Speed = if radius then NumberRange.new(11, 20) else NumberRange.new(3, 8)
	particles.SpreadAngle = Vector2.new(180, 180)
	particles.Size = NumberSequence.new(if radius then 0.46 else if laser then 0.20 else 0.12, 0)
	particles.LightEmission = if radius or laser then 0.75 else 0.4
	particles.Parent = part
	particles:Emit(if radius then Config.BlastParticles else Config.HitParticles)
	if radius then
		local smoke = Instance.new("ParticleEmitter")
		smoke.Enabled = false
		smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
		smoke.Color = ColorSequence.new(Color3.fromRGB(157, 143, 130))
		smoke.Lifetime = NumberRange.new(0.20, 0.39)
		smoke.Speed = NumberRange.new(2, 5)
		smoke.SpreadAngle = Vector2.new(180, 180)
		smoke.Size = NumberSequence.new(0.45, 1.45)
		smoke.Transparency = NumberSequence.new(0.35, 1)
		smoke.Parent = part
		smoke:Emit(7)
	end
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
	local effectsGroup = SoundService:FindFirstChild("FactoryEffects")
	if effectsGroup and effectsGroup:IsA("SoundGroup") then sound.SoundGroup = effectsGroup end
	sound.Parent = anchor
	sound:Play()
	Debris:AddItem(anchor, Config.SoundLifetime)
end

return Effects
