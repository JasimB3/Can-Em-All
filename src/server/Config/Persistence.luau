--!strict

return table.freeze({
	StoreName = "CreatureFactoryProfiles",
	LiveScope = "production",
	StudioScope = "studio-test",
	StudioUsesDataStore = true,
	DebugInLive = false,
	AutosaveSeconds = 55,
	AutosaveJitter = 8,
	LeaseSeconds = 180,
	LeaseSafetySeconds = 20,
	RequestAttempts = 5,
	RetrySeconds = 1,
	ShutdownSeconds = 26,
	MaxInteger = 9007199254740991,
})
