--!strict

local Journey = require(script.Parent.ProgressionService)
local BiomeVisual = require(script.Parent.BiomeVisual)
local Wallet = require(script.Parent.BossWallet)
local Workspace = game:GetService("Workspace")
local PlotConfig = require(game:GetService("ReplicatedStorage").FactoryShared.PlotConfig)
local journeyRemote = game:GetService("ReplicatedStorage"):WaitForChild("FactoryJourney") :: RemoteEvent
local Environment = require(script.Parent.FactoryEnvironment)
local FactoryPaint = require(script.Parent.Config.FactoryEnvironment)
local ArenaConfig = require(script.Parent.Config.Arena)
local AutomationConfig = require(script.Parent.Config.Automation)
local FactoryConfig = require(script.Parent.Config.Factory)
local Arena = require(script.Parent.Arena)
local Survival = require(script.Parent.SurvivalService)
local CreatureService = require(script.Parent.CreatureService)
local WeaponService = require(script.Parent.WeaponService)
local ResourceDrops = require(script.Parent.ResourceDrops)
local VacuumService = require(script.Parent.VacuumService)
local FactoryLine = require(script.Parent.FactoryLine)
local Automation = require(script.Parent.AutomationService)
local Access = require(script.Parent.PlotAccess)
local CollectionIndex = require(script.Parent.CollectionIndex)
local Economy = require(script.Parent.PlayerEconomy)
local Upgrades = require(script.Parent.UpgradeService)
local Pets = require(script.Parent.PetService)
local Prestige = require(script.Parent.PrestigeService)
local Schema = require(script.Parent.ProfileSchema)

export type Plot = {
	scene: BiomeVisual.Scene, survival: Survival.Service, root: Folder, center: Vector3, spawn: SpawnLocation,
	creatures: CreatureService.Service, weapons: WeaponService.Runtime, vacuum: VacuumService.Service,
	line: FactoryLine.Service, automation: Automation.Service, drops: ResourceDrops.Service,
}

local Plots = {}
local folder = Instance.new("Folder")
folder.Name = "Factories"

function Plots.start()
	assert(PlotConfig.MaxPlayers > 0 and PlotConfig.MaxPlayers % 1 == 0
		and PlotConfig.Columns > 0 and PlotConfig.Columns % 1 == 0, "Invalid plot slots")
	assert(PlotConfig.Spacing.X >= ArenaConfig.Size.X + 2 * ArenaConfig.SideMargin
		and PlotConfig.Spacing.Y / 2 >= ArenaConfig.Size.Y / 2 + AutomationConfig.PlotStart + AutomationConfig.PlotSize.Z / 2,
		"Plot spacing must fit the arena and workshop")

	-- A low floor connects occupied and unoccupied slots for walking visits.
	local columns = math.min(PlotConfig.Columns, PlotConfig.MaxPlayers)
	local rows = math.ceil(PlotConfig.MaxPlayers / PlotConfig.Columns)
	local walkway = Instance.new("Part")
	walkway.Name = "FactoryWalkway"
	walkway.Size = Vector3.new(columns * PlotConfig.Spacing.X, 1, rows * PlotConfig.Spacing.Y)
	walkway.Position = ArenaConfig.Center + Vector3.new(
		(columns - 1) * PlotConfig.Spacing.X / 2, -0.6, (rows - 1) * PlotConfig.Spacing.Y / 2)
	walkway.Color = FactoryPaint.FactoryFloor
	walkway.TopSurface, walkway.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	walkway.Anchored, walkway.CanTouch = true, false
	walkway.Parent = folder
	Environment.light()
	folder.Parent = Workspace
end

function Plots.create(player: Player, slot: number, data: Schema.Data, combat: RemoteEvent, deposit: RemoteEvent): Plot
	local center = ArenaConfig.Center + Vector3.new((slot % PlotConfig.Columns) * PlotConfig.Spacing.X,
		0, math.floor(slot / PlotConfig.Columns) * PlotConfig.Spacing.Y)
	local root, creatureFolder, spawn = Arena.create(folder, center, player)
	local ok, plot = pcall(function(): Plot
		Environment.build(root, center)
		local drops = ResourceDrops.new(root, center.Y)
		local survival = Survival.new(player, center)
		local creatures = CreatureService.new(creatureFolder, center, player, survival, function(position, killer, creatureYield, variant, fragments)
			if killer then
				CollectionIndex.discover(killer, "slime_" .. variant)
				Journey.record(killer, "kill")
				if fragments then Journey.awardElite(killer, fragments) end
			end
			local bonus = Upgrades.stat(killer, "DropUnits") - FactoryConfig.UnitsPerCreature
			drops:add(position, creatureYield + bonus, nil, variant)
		end)
		local line = FactoryLine.new(root, center, player, deposit)
		local automation = Automation.new(root, creatures, drops, player, center, slot)
		line:restore(data.manualWork, data.manualVariants)
		automation:activate(player)
		automation:restore(data.hopper, data.autoWork, data.hopperVariants, data.autoVariants)
		local scene = BiomeVisual.mount(root, center, player, journeyRemote)
		local terminal = scene.terminal:Clone()
		terminal:ClearAllChildren()
		terminal.Name = "Expedition Terminal"
		terminal.CFrame *= CFrame.new(5, 0, 0)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText, prompt.ObjectText = "Open", "Expedition Terminal"
		prompt.Parent = terminal
		prompt.Triggered:Connect(function(visitor)
			if visitor == player then journeyRemote:FireClient(player, "OpenExpeditions") end
		end)
		terminal.Parent = root
		local biome = if data.journey then data.journey.biome else "factory"
		BiomeVisual.apply(scene, biome)
		creatures:setBiome(biome)
		return {
			scene = scene, survival = survival, root = root, center = center, spawn = spawn, creatures = creatures,
			weapons = WeaponService.new(combat, creatures, root, player, center),
			vacuum = VacuumService.new(player, center, drops), line = line, automation = automation, drops = drops,
		}
	end)
	if not ok then
		root:Destroy()
		error(plot)
	end
	player.RespawnLocation = spawn
	return plot
end

function Plots.snapshot(player: Player, plot: Plot): Schema.Data
	local money, storage, storageVariants = Economy.snapshot(player)
	storage += plot.vacuum:snapshotFlights(storageVariants)
	local hopper, autoWork, hopperVariants, autoVariants = plot.automation:snapshot()
	return {
		journey = Journey.snapshot(player), collection = CollectionIndex.snapshot(player), prestige = Prestige.snapshot(player), pets = Pets.snapshot(player), bossTokens = Wallet.snapshot(player),
		money = money, storage = storage, upgrades = Upgrades.snapshot(player),
		manualWork = plot.line:work(), hopper = hopper, autoWork = autoWork,
		storageVariants = storageVariants, manualVariants = plot.line:workVariants(),
		hopperVariants = hopperVariants, autoVariants = autoVariants,
	}
end

function Plots.travel(plot: Plot, player: Player, id: string): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart")
		or (root.Position - plot.scene.terminal.Position).Magnitude > 12 or not Journey.travel(player, id) then return false end
	plot.creatures:setBiome(id)
	BiomeVisual.apply(plot.scene, id)
	character:PivotTo(plot.spawn.CFrame + Vector3.new(0, 4, 0))
	return true
end

function Plots.returnVisitor(player: Player, home: Plot, foreign: Plot)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character and root and root:IsA("BasePart") and Access.contains(foreign.center, root.Position) then
		character:PivotTo(home.spawn.CFrame + Vector3.new(0, 4, 0))
	end
end

return Plots
