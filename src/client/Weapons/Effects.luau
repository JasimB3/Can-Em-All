--!strict

local Debris = game:GetService("Debris")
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

function Effects.trace(origin: Vector3, finish: Vector3, color: Color3, beamInterval: number?)
	local distance = (finish - origin).Magnitude
	if distance <= 0.02 then
		return
	end
	local width = if beamInterval then Config.BeamWidth else Config.TracerWidth
	local part = makePart(color, Vector3.new(width, width, distance), CFrame.lookAt((origin + finish) / 2, finish))
	part.Transparency = if beamInterval then 0.24 else 0.14
	Debris:AddItem(part, if beamInterval then beamInterval else Config.TracerLifetime)
end

function Effects.impact(position: Vector3, color: Color3, radius: number?)
	local size = if radius then radius * 2 else Config.HitFlashSize
	local part = makePart(color, Vector3.one * size, CFrame.new(position))
	part.Shape = Enum.PartType.Ball
	part.Transparency = if radius then 0.8 else 0.38

	local particles = Instance.new("ParticleEmitter")
	particles.Enabled = false
	particles.Texture = Presentation.id(if radius then "BlastSprite" else "ImpactSprite") or Config.ParticleTexture
	particles.Color = ColorSequence.new(color)
	particles.Lifetime = NumberRange.new(0.16, 0.36)
	particles.Speed = if radius then NumberRange.new(11, 20) else NumberRange.new(3, 8)
	particles.SpreadAngle = Vector2.new(180, 180)
	particles.Size = NumberSequence.new(if radius then 0.36 else 0.19, 0)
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
