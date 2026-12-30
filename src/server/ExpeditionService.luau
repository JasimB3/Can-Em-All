--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage")
local Catalog = require(Shared.FactoryShared.OperationsCatalog)
local Biomes = require(Shared.FactoryShared.BiomeCatalog)
local Variants = require(Shared.FactoryShared.CreatureVariants)
local Plots = require(script.Parent.FactoryPlots)
local Creature = require(script.Parent.CreatureService)
local Weapons = require(script.Parent.WeaponService)
local Journey = require(script.Parent.ProgressionService)
local Cast = require(script.Parent.CombatCast)
local Scenery = require(script.Parent.EncounterScenery)
local combat = Shared:WaitForChild("FactoryCombat") :: RemoteEvent

type Member = { plot: Plots.Plot, weapons: Weapons.Runtime }
type Run = {
	owner: Player, members: { [Player]: Member },
	plot: Plots.Plot, folder: Folder, biome: string, center: Vector3, creatures: Creature.Service,
	cleared: number, deadline: number, started: number,
	id: string, objective: string, random: Random, gate: Part, arch: Model, sign: TextLabel, hazard: Cast.State?, nextHazard: number,
}
local runs: { [Player]: Run } = {}
local Service = {}
local biomeHazards: { [string]: string } = {
	frozen = "Glacier Front", volcanic = "Caldera Hazard", mutant = "Culture Spill", orbital = "Orbital Hazard",
}

local function exitMember(run: Run, player: Player, success: boolean, returnHome: boolean)
	local member = run.members[player]
	if not member then return end
	run.members[player], runs[player], run.creatures.expeditionAllies[player] = nil, nil, nil
	member.plot.survival.center = member.plot.center
	member.weapons:reset()
	local rule = Catalog.Difficulties[run.id]
	local tokens = run.cleared * rule.tokens + (if success then 6 * rule.rank else 0)
	player:SetAttribute("ExpeditionActive", false)
	player:SetAttribute("ExpeditionStatus", (if success then "Extracted" else "Expedition ended") .. " · " .. tokens .. " tokens")
	if tokens > 0 then Journey.awardExpedition(player, run.biome, rule.rank, tokens, if success then os.clock() - run.started else nil) end
	if success then
		local pool = Variants.Pools[run.biome] or Variants.Order
		member.plot.drops:add(member.plot.spawn.Position + Vector3.new(4, 0, 0), 8 * rule.rank, nil, pool[1])
	end
	if returnHome and player.Character then player.Character:PivotTo(member.plot.spawn.CFrame + Vector3.yAxis * 4) end
end

local function finish(run: Run, success: boolean, leaving: Player?)
	local party = table.clone(run.members)
	for player in party do exitMember(run, player, success, player ~= leaving) end
	run.folder:Destroy()
end

local function room(run: Run, now: number)
	local rule = Catalog.Difficulties[run.id]
	local n = run.cleared + 1
	local objectives = { "Elite hunt", "Survive", "Cross the hazards" }
	run.objective = if n == 1 then "Elimination" elseif n == rule.rooms then "Guardian"
		elseif n == rule.rooms - 1 then "Miniboss" else objectives[(n + run.random:NextInteger(0, 2)) % 3 + 1]
	Scenery.checkpoint(run.sign, run.biome, n, run.objective)
	local final = run.objective == "Guardian"
	local boss = final or run.objective == "Miniboss"
	local pool = Variants.Pools[run.biome] or Variants.Order
	local partySize = 0
	for _ in run.members do partySize += 1 end
	for index = 1, if final then 1 elseif boss then 2 else 2 + rule.rank + partySize do
		local variant = if final then pool[5] else pool[run.random:NextInteger(1, math.min(#pool, 2 + rule.rank))]
		local modifier = if index == 1 and (boss or run.objective == "Elite hunt") then "Armored"
			elseif index == 2 and rule.rank >= 2 then "Stormbound" else nil
		run.creatures:spawnExpedition(variant, modifier, boss and index == 1, if boss and index == 1 and rule.rank >= 2 then "Stormbound" else nil)
	end
	run.gate.Position = run.center + Vector3.new(run.random:NextInteger(-20, 20), 2.5, -21)
	run.gate.Transparency = if run.objective == "Cross the hazards" then 0.72 else 1
	Scenery.placeGate(run.arch, run.gate.Position, run.objective == "Cross the hazards", false)
	run.deadline = now + (if run.objective == "Survive" then 22 else 90)
	run.nextHazard = now + 1.8
	local slot = 0
	for player in run.members do
		if player.Character then player.Character:PivotTo(CFrame.new(run.center + Vector3.new(slot * 3, 3, 20))) end
		player:SetAttribute("ExpeditionStatus", string.format("Room %d/%d · %s · Host %d", n, rule.rooms, run.objective, run.owner.UserId))
		slot += 1
	end
end

function Service.active(player: Player): boolean return runs[player] ~= nil end
function Service.start(player: Player, plot: Plots.Plot, id: string): string
	local rule, profile = Catalog.Difficulties[id], Journey.snapshot(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local terminal = plot.root:FindFirstChild("Expedition Terminal")
	if not rule or not profile or runs[player] then return "Expedition unavailable." end
	if not root or not root:IsA("BasePart") or not terminal or not terminal:IsA("BasePart") or (root.Position - terminal.Position).Magnitude > 14 then
		return "Use your Expedition Terminal."
	end
	local biome = profile.biome
	local progress = profile.operations.expeditions[biome]
	if (if progress then progress.rank else 0) < rule.rank - 1 then return "Clear the previous difficulty in this facility first." end
	local center = plot.center + Vector3.new(0, 0, 3200)
	local folder = Instance.new("Folder")
	folder.Name = "Expedition_" .. player.UserId
	for _, side in { -1, 1 } do
		local wall = Instance.new("Part")
		wall.Name, wall.Size, wall.Position = "Expedition bulkhead", Vector3.new(1, 7, 52), center + Vector3.new(side * 36, 3.5, 0)
		wall.Anchored, wall.Color, wall.Parent = true, Biomes.ById[biome].frame, folder
		wall.Transparency, wall.Material = 0.68, Enum.Material.Glass
		local cap = wall:Clone()
		cap.Size, cap.Position, cap.Parent = Vector3.new(72, 7, 1), center + Vector3.new(0, 3.5, side * 26), folder
	end
	local floor = Instance.new("Part")
	floor.Name, floor.Size, floor.Position = "Expedition Floor", Vector3.new(72, 1, 52), center - Vector3.yAxis * 0.5
	floor.Anchored, floor.Color, floor.Parent = true, Biomes.ById[biome].floor, folder
	local gate = Instance.new("Part")
	gate.Name, gate.Size, gate.Anchored, gate.CanCollide, gate.CanQuery = "Checkpoint", Vector3.new(6, 5, 0.5), true, false, false
	gate.Color, gate.Material, gate.Parent = Biomes.ById[biome].accent, Enum.Material.Neon, folder
	local sign = Scenery.build(folder, center, 36, 26, biome)
	local arch = Scenery.gate(folder, Biomes.ById[biome])
	local enemies = Instance.new("Folder")
	enemies.Parent = folder
	local creatures = Creature.new(enemies, center, player, plot.survival, function(_, killer, _, _, fragments)
		if killer and fragments then Journey.awardElite(killer, fragments) end
	end)
	creatures.expedition = true
	creatures:setBiome(biome)
	local now = os.clock()
	local run: Run = { owner = player, members = { [player] = { plot = plot, weapons = Weapons.new(combat, creatures, folder, player, center) } },
		plot = plot, folder = folder, biome = biome, center = center, creatures = creatures, cleared = 0, id = id, started = now,
		deadline = now, objective = "", random = Random.new(), gate = gate, arch = arch, sign = sign, nextHazard = 0, hazard = nil }
	runs[player] = run
	plot.weapons:reset()
	plot.survival.center = center
	folder.Parent = workspace
	player:SetAttribute("ExpeditionActive", true)
	room(run, now)
	return "Expedition started."
end

function Service.leave(player: Player, returnHome: boolean?)
	local run = runs[player]
	if not run then return end
	if run.owner == player then
		finish(run, false, if returnHome == false then player else nil)
	else
		exitMember(run, player, false, returnHome ~= false)
	end
end

function Service.join(player: Player, plot: Plots.Plot, userId: number): string
	if runs[player] or plot.survival.encounterCenter or userId % 1 ~= 0 then return "Cannot join this expedition." end
	local owner = Players:GetPlayerByUserId(userId)
	local run = owner and runs[owner]
	local profile = Journey.snapshot(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local terminal = plot.root:FindFirstChild("Expedition Terminal")
	if not run or run.owner ~= owner or run.cleared ~= 0 or not profile or not profile.unlocked[run.biome]
		or not character or not root or not root:IsA("BasePart") or not terminal or not terminal:IsA("BasePart")
		or (root.Position - terminal.Position).Magnitude > 14 then return "Join from your terminal before the first room is cleared." end
	local count = 0
	for _ in run.members do count += 1 end
	local record = profile.operations.expeditions[run.biome]
	if count >= 4 or (if record then record.rank else 0) < Catalog.Difficulties[run.id].rank - 1 then
		return "Party full or difficulty locked."
	end
	run.members[player] = { plot = plot, weapons = Weapons.new(combat, run.creatures, run.folder, player, run.center) }
	runs[player], run.creatures.expeditionAllies[player] = run, true
	plot.weapons:reset()
	plot.survival.center = run.center
	player:SetAttribute("ExpeditionActive", true)
	player:SetAttribute("ExpeditionStatus", "Joined expedition · " .. run.objective)
	character:PivotTo(CFrame.new(run.center + Vector3.new(count * 3, 3, 20)))
	return "Joined expedition."
end

function Service.creatures(player: Player): Creature.Service?
	local run = runs[player]
	return if run then run.creatures else nil
end

function Service.handle(player: Player, action: unknown, direction: unknown): boolean
	local run = runs[player]
	if not run then return false end
	run.members[player].weapons:handle(player, action, direction)
	return true
end

function Service.update(player: Player, dt: number)
	local run = runs[player]
	if not run then return end
	if run.owner ~= player then
		if not run.members[player].plot.survival:target() then exitMember(run, player, false, true) end
		return
	end
	local now, root = os.clock(), run.plot.survival:target()
	if not root then finish(run, false); return end
	if run.objective == "Extraction" then
		if (root.Position - run.gate.Position).Magnitude < 6 then finish(run, true)
		elseif now >= run.deadline then finish(run, false) end
		return
	end
	run.creatures:update(dt)
	for _, member in run.members do member.weapons:update(dt) end
	local survival, crossing = run.objective == "Survive", run.objective == "Cross the hazards"
	if survival or crossing then
		if run.hazard then
			local targets, recipients = {}, {}
			for _, member in run.members do
				local target = member.plot.survival:target()
				if target then table.insert(targets, target); recipients[target] = member end
			end
			if Cast.update(run.hazard, now, targets, run.center.Y, function(hit, damage, origin)
				recipients[hit].plot.survival:damage(hit, damage, origin + Vector3.yAxis, 9)
			end) then run.hazard = nil end
		elseif now >= run.nextHazard then
			local point = Vector3.new(root.Position.X, run.center.Y + 0.10, root.Position.Z)
			run.hazard = Cast.start(run.folder, biomeHazards[run.biome] or "Sorting Pressure", if crossing then "wall" else "meteors",
				run.center, point, 4.5, 1.25, 14, Biomes.ById[run.biome].accent, now)
			run.nextHazard = now + 4.5
		end
	end
	local complete = if survival then now >= run.deadline elseif crossing then (root.Position - run.gate.Position).Magnitude < 6
		else run.creatures:remaining() == 0
	if not complete then
		if now >= run.deadline then finish(run, false) end
		return
	end
	run.cleared += 1
	if run.hazard then Cast.clear(run.hazard); run.hazard = nil end
	run.creatures:clearExpedition()
	for _, member in run.members do member.weapons:reset() end
	if run.cleared >= Catalog.Difficulties[run.id].rooms then
		run.objective, run.deadline, run.gate.Transparency = "Extraction", now + 35, 0.72
		Scenery.placeGate(run.arch, run.gate.Position, true, true)
		Scenery.checkpoint(run.sign, run.biome, run.cleared, "Extraction")
		for participant in run.members do participant:SetAttribute("ExpeditionStatus", "Follow the host to the glowing extraction gate") end
	else
		room(run, now)
	end
end

return Service
