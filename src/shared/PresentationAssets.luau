--!strict

local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Presentation = {}

function Presentation.id(name: string): string?
	local folder = ReplicatedStorage:FindFirstChild("PresentationAssets")
	local entry = folder and folder:FindFirstChild(name)
	if not entry or not entry:IsA("StringValue") then return nil end
	local digits = string.match(entry.Value, "^rbxassetid://(%d+)$") or string.match(entry.Value, "^(%d+)$")
	return if digits then "rbxassetid://" .. digits else nil
end

function Presentation.sound(parent: Instance, name: string, volume: number, looped: boolean?): Sound?
	local id = Presentation.id(name)
	if not id then return nil end
	local nodeName = "SourcedAudio_" .. name
	local existing = parent:FindFirstChild(nodeName)
	if existing and existing:IsA("Sound") then return existing end
	local sound = Instance.new("Sound")
	sound.Name = nodeName
	sound.SoundId = id
	sound.Volume = volume
	sound.RollOffMaxDistance = 48
	sound.Looped = looped == true
	local group = SoundService:FindFirstChild("FactoryEffects")
	if group and group:IsA("SoundGroup") then sound.SoundGroup = group end
	sound.Parent = parent
	return sound
end

function Presentation.floor(part: BasePart)
	local id = Presentation.id("FloorTexture")
	if not id then return end
	local texture = Instance.new("Texture")
	texture.Name = "IndustrialFloor"
	texture.Texture = id
	texture.Face = Enum.NormalId.Top
	texture.StudsPerTileU = 8
	texture.StudsPerTileV = 8
	texture.Color3 = part.Color:Lerp(Color3.new(1, 1, 1), 0.65)
	texture.Parent = part
end

function Presentation.burst(parent: BasePart, name: string, color: Color3)
	local id = Presentation.id(name)
	if not id then return end
	local nodeName = "SourcedFX_" .. name
	local existing = parent:FindFirstChild(nodeName)
	if existing and existing:IsA("ParticleEmitter") then
		existing:Emit(3)
		return
	end
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = nodeName
	emitter.Texture = id
	emitter.Enabled = false
	emitter.Color = ColorSequence.new(color)
	emitter.Lifetime = NumberRange.new(0.25, 0.45)
	emitter.Speed = NumberRange.new(1, 3)
	emitter.SpreadAngle = Vector2.new(40, 40)
	emitter.Size = NumberSequence.new(0.35, 0)
	emitter.Parent = parent
	emitter:Emit(3)
end

return Presentation
