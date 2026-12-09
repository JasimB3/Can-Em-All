--!strict

return table.freeze({
	HealthBarDuration = 4,
	HealthBarMaxDistance = 42,
	HealthBarSize = UDim2.fromOffset(56, 7),
	HealthBarClearance = 0.6,
	TracerWidth = 0.10,
	BeamWidth = 0.20,
	TracerLifetime = 0.075,
	HitFlashSize = 0.48,
	ImpactLifetime = 0.4,
	HitParticles = 5,
	BlastParticles = 14,
	ParticleTexture = "rbxasset://textures/particles/sparkles_main.dds",
	SoundVolume = 0.45,
	SoundDistance = 70,
	SoundLifetime = 2,
	RecoilRotation = CFrame.new(0, 0, 0.24) * CFrame.Angles(math.rad(14), 0, 0),
	StrikeRotation = CFrame.Angles(math.rad(-78), math.rad(20), math.rad(-24)),
	StrikeCooldownFraction = 0.3,
	RecoveryCooldownFraction = 0.6,
})
