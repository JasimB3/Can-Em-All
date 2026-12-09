--!strict

return table.freeze({
	MaxHealth = 30,
	MoveSpeed = 5,
	FleeSpeed = 13,
	FleeDuration = 3,
	SpawnInterval = 0.35,
	MaxPopulation = 40,
	SimulationStep = 1 / 20,
	MaxSimulationDelta = 0.15,
	IdleTimeMin = 0.3,
	IdleTimeMax = 1.5,
	Size = Vector3.new(2, 2, 2),
	Color = Color3.fromRGB(118, 225, 153),
})
