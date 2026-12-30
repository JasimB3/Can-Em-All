--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.FactoryShared
local Config = require(Shared.EncounterCatalog)
local PetCatalog = require(Shared.PetCatalog)
local Cast = require(script.Parent.CombatCast)
local Kits = require(script.Parent.Config.CombatKits)
local Rules = require(script.Parent.BossBalance)
local Survival = require(script.Parent.SurvivalService)
local CreatureArt = require(script.Parent.CreatureArt)
local Scenery = require(script.Parent.EncounterScenery)
local Art = require(script.Parent.EncounterArt)
local Economy = require(script.Parent.PlayerEconomy)
local Journey = require(script.Parent.ProgressionService)
local Wallet = require(script.Parent.BossWallet)
local Pets = require(script.Parent.PetService)
local Index = require(script.Parent.CollectionIndex)
local Upgrades = require(script.Parent.UpgradeService)
local Profiles = require(script.Parent.ProfileService)
local remote = ReplicatedStorage:WaitForChild("FactoryEncounters") :: RemoteEvent

type Member = { player: Player, survival: Survival.Service, home: CFrame, score: Rules.Contribution, tier: number, present: boolean, power: number, resistance: number, resourceBonus: number, tokenBonus: number }
type Add = { part: Part, health: number, nextHit: number }
type Warning = { position: Vector3, marker: Part, ability: Config.Ability, at: number, source: Part? }
type Motion = { origin: Vector3, target: Vector3, start: number, finish: number, height: number }
type Fight = {
	id: string, difficulty: number, challengeTest: boolean, boss: Config.Boss, members: { [Player]: Member }, seen: { [number]: boolean },
	state: string, untilTime: number, started: number, nextAbility: number, cursor: number, phase: number,
	room: Folder, body: Part?, core: Part?, shell: Part?, health: number, maximum: number, armor: number, shieldUntil: number, weakUntil: number,
	casts: { Cast.State }, motion: Motion?, phaseAt: number, warnings: { Warning }, adds: { [Part]: Add },
}
local Boss = {}
local active: Fight? = nil
local resourceReward: ((Player, string, number) -> ())? = nil
local center = Config.ArenaCenter

function Boss.setResourceReward(callback: (Player, string, number) -> ())
	resourceReward = callback
end

local function tile(parent: Instance, name: string, size: Vector3, frame: CFrame, color: Color3, solid: boolean): Part
	local part = Instance.new("Part")
	part.Name, part.Size, part.CFrame, part.Color = name, size, frame, color
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, solid, false, solid
	part.Parent = parent
	return part
end

local function makeArena(id: string, definition: Config.Boss): Folder
	local room = Instance.new("Folder")
	room.Name = "SharedBossArena"
	local half = Config.ArenaHalf
	tile(room, "ArenaFloor", Vector3.new(half * 2 + 4, 1, half * 2 + 4), CFrame.new(center - Vector3.yAxis * 0.5), Color3.fromRGB(177, 162, 130), true)
	for _, angle in { 0, math.pi / 2, math.pi, math.pi * 1.5 } do
		local side = CFrame.new(center) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 2.3, half + 0.5)
		local barrier = tile(room, "ContainmentWall", Vector3.new(half * 2 + 2, 4.6, 1), side, Color3.fromRGB(64, 95, 124), true)
		barrier.Material, barrier.Transparency = Enum.Material.Glass, 0.65
		tile(room, "HazardTrim", Vector3.new(half * 2 + 2, 0.22, 1.02), side * CFrame.new(0, 1.6, 0), Color3.fromRGB(242, 173, 69), false)
	end
	local theme = if id == "crystal" then "crystal" elseif id == "toxic" then "mutant" else nil
	Scenery.build(room, center, half, half, definition.biome or "factory", string.upper(definition.name), definition.color, theme)
	room.Parent = workspace
	return room
end

function Boss.status(now: number): string
	local fight = active
	return if fight then string.format("%s · %s (%ds)", fight.boss.name, fight.state, math.max(0, math.ceil(fight.untilTime - now))) else "Waiting"
end

function Boss.active(): boolean return active ~= nil end

function Boss.start(id: string, difficulty: number?, challengeTest: boolean?): boolean
	local definition = Config.Bosses[id]
	if active or not definition then return false end
	local now = workspace:GetServerTimeNow()
	active = {
		id = id, difficulty = difficulty or 1, challengeTest = challengeTest == true, boss = definition, members = {}, seen = {}, room = makeArena(id, definition),
		state = "Registration", untilTime = now + Config.Registration, started = now,
		nextAbility = 0, cursor = 0, phase = 1, health = 0, maximum = 0,
		casts = {}, phaseAt = now, armor = 0, shieldUntil = 0, weakUntil = 0, warnings = {}, adds = {},
	}
	remote:FireAllClients("Notice", definition.name .. " sighted. Register to join the shared fight.")
	return true
end

local function teleport(member: Member)
	local character = member.player.Character
	if not character then return end
	local angle = member.player.UserId % 16 / 16 * math.pi * 2
	local point = center + Vector3.new(math.cos(angle) * 17, 3, math.sin(angle) * 17)
	member.survival.encounterCenter = center
	character:PivotTo(CFrame.lookAt(point, Vector3.new(center.X, point.Y, center.Z)))
end

function Boss.join(player: Player, survival: Survival.Service): boolean
	local fight = active
	local character = player.Character
	if not fight or fight.state ~= "Registration" or fight.seen[player.UserId] or not character
		or (fight.boss.biome and not Journey.hasBiome(player, fight.boss.biome))
		or (fight.difficulty > 1 and not fight.challengeTest and Journey.bossRank(player, fight.id) < fight.difficulty - 1)
		or not survival.humanoid or survival.humanoid.Health <= 0 then return false end
	local tier = 1
	for index, variant in PetCatalog.Tiers do if Upgrades.spawnWeights(player)[variant] then tier = index end end
	local prestige = player:GetAttribute("PrestigeCount")
	fight.seen[player.UserId] = true
	fight.members[player] = { player = player, survival = survival, home = character:GetPivot(), tier = tier, present = true,
		power = Upgrades.stat(player, "BossDamage"), resistance = Upgrades.stat(player, "BossResistance"),
		resourceBonus = Upgrades.stat(player, "BossResources"), tokenBonus = Upgrades.stat(player, "BossTokens"),
		score = Rules.profile(tier, if typeof(prestige) == "number" then prestige else 0,
			Upgrades.stat(player, "WeaponPower"), Upgrades.stat(player, "AttackSpeed")) }
	teleport(fight.members[player])
	return true
end

function Boss.onSpawn(player: Player)
	local fight = active
	local member = fight and fight.members[player]
	if member and member.present then teleport(member) end
end

function Boss.leave(player: Player, disconnected: boolean?)
	local fight = active
	local member = fight and fight.members[player]
	if not member or not member.present then return end
	member.present = false
	member.survival.encounterCenter = nil
	if not disconnected and player.Character then player.Character:PivotTo(member.home) end
end

function Boss.isFighting(player: Player): boolean
	local fight = active
	local member = fight and fight.members[player]
	return fight ~= nil and fight.state == "Combat" and member ~= nil and member.present
		and member.survival:target(center) ~= nil
end

function Boss.targets(): Folder?
	local fight = active
	return if fight and fight.state == "Combat" then fight.room else nil
end

function Boss.contains(target: BasePart): boolean
	local fight = active
	return fight ~= nil and fight.state == "Combat" and (target == fight.body or target == fight.core or fight.adds[target :: Part] ~= nil)
end

local function finish(victory: boolean, forced: boolean?)
	local fight = active
	if not fight or fight.state ~= "Combat" then return end
	fight.state, fight.untilTime = if victory then "Victory" else "Failure", workspace:GetServerTimeNow() + Config.ResultTime
	if fight.body then fight.body:Destroy(); fight.body, fight.core, fight.shell = nil, nil, nil end
	for part in fight.adds do part:Destroy() end
	table.clear(fight.adds)
	for _, warning in fight.warnings do warning.marker:Destroy() end
	table.clear(fight.warnings)
	for _, cast in fight.casts do Cast.clear(cast) end
	table.clear(fight.casts)
	for player, member in fight.members do
		if member.present and player.Parent == Players then
			local money, tokens, crates, resources = 0, 0, 0, 0
			local discovery = false
			if victory and Profiles.active(player) and (forced or member.score.damage >= member.score.required) then
				money = math.floor(fight.boss.reward * member.score.rewardScale)
				tokens = fight.boss.tokens + (fight.difficulty - 1) * 3 + math.floor(member.score.rewardScale - 1) + member.tokenBonus
				resources = fight.boss.tier * 3 + 5 + member.resourceBonus
				Economy.creditMoney(player, money)
				Wallet.credit(player, tokens)
				local crate = if fight.difficulty == 3 then PetCatalog.NightmareTiers[fight.boss.crate] else fight.boss.crate
				if Pets.grantCrates(player, crate, 1) then crates = 1 end
				if resourceReward then resourceReward(player, fight.boss.variant, resources) end
				discovery = Index.discover(player, "boss_" .. fight.id)
				Journey.record(player, "boss")
				if Journey.recordBossRank then Journey.recordBossRank(player, fight.id, fight.difficulty) end
			end
			remote:FireClient(player, "Result", { victory = victory, boss = fight.boss.name, damage = math.floor(member.score.damage),
				money = money, tokens = tokens, crates = crates, resources = resources, discovery = discovery })
		end
	end
	remote:FireAllClients("Notice", if victory then fight.boss.name .. " was defeated." else fight.boss.name .. " escaped.")
end

function Boss.stop(): boolean
	local fight = active
	if not fight then return false end
	for player in fight.members do Boss.leave(player) end
	fight.room:Destroy()
	active = nil
	remote:FireAllClients("Boss", nil)
	return true
end

function Boss.forceVictory(): boolean
	if not active or active.state ~= "Combat" then return false end
	finish(true, true)
	return true
end

function Boss.damage(player: Player, target: BasePart, strength: number): (number?, number?)
	local fight = active
	if not fight or not Boss.isFighting(player) or not Profiles.active(player) or not (strength > 0 and strength < math.huge) then return nil end
	local member = fight.members[player]
	strength *= 1 + member.power / 100
	local add = fight.adds[target :: Part]
	if add then
		add.health = math.max(0, add.health - strength)
		target:SetAttribute("Health", add.health)
		if add.health == 0 then fight.adds[add.part] = nil; target:Destroy() end
		return add.health, 28
	end
	if target ~= fight.body and target ~= fight.core then return nil end
	local now = workspace:GetServerTimeNow()
	if now < fight.shieldUntil then return fight.health, fight.maximum end
	if fight.armor > 0 then
		local chip = math.min(strength, member.score.budget, fight.armor)
		member.score.budget -= chip
		fight.armor -= chip
		if fight.armor <= 0 then
			fight.weakUntil = now + 7
			if fight.core then fight.core.Transparency, fight.core.CanQuery = 0, true end
		end
		return fight.health, fight.maximum
	end
	if target == fight.core and now < fight.weakUntil then strength *= 1.65 end
	-- Reserve the first part of the fight for contributions from the full group.
	local ceiling = if now - fight.started < 32 then fight.maximum * 0.70 else fight.maximum
	local remaining = if now - fight.started < 32 then math.max(0, fight.health - fight.maximum * 0.15) else fight.health
	-- A hit can reach the next phase threshold, but cannot skip it.
	local floor = if fight.phase == 1 then 0.70 elseif fight.phase == 2 then 0.30 else 0
	remaining = math.min(remaining, math.max(0, fight.health - floor * fight.maximum))
	if fight.phase > 1 and now < fight.phaseAt + 2.5 then remaining = 0 end
	local accepted = Rules.apply(member.score, strength, remaining, ceiling)
	fight.health -= accepted
	if fight.health < 0.000001 then fight.health = 0 end
	if accepted >= 18 then
		for index = #fight.warnings, 1, -1 do
			local warning = fight.warnings[index]
			if warning.ability.kind == "shield" then
				warning.marker:Destroy()
				table.remove(fight.warnings, index)
			end
		end
	end
	if fight.body then fight.body:SetAttribute("Health", fight.health) end
	if fight.core then fight.core:SetAttribute("Health", fight.health) end
	if fight.health <= 0 then finish(true) end
	return fight.health, fight.maximum
end

local function spawn(fight: Fight, now: number)
	local scores = {}
	for player, member in fight.members do
		if member.present and Profiles.active(player) then table.insert(scores, member.score) end
	end
	if #scores == 0 then Boss.stop(); return end
	fight.maximum = Rules.health(scores, fight.boss.healthScale)
	fight.health, fight.state, fight.started = fight.maximum, "Combat", now
	fight.untilTime, fight.nextAbility = now + Config.CombatTime, now + 3
	local color = fight.boss.color
	local body = tile(fight.room, fight.boss.name, Vector3.new(7, 6, 7), CFrame.new(center + Vector3.yAxis * 3), color, false)
	body.Shape, body.CanQuery = Enum.PartType.Ball, true
	body:SetAttribute("Health", fight.health)
	CreatureArt.mount(body, fight.boss.variant, color, false, fight.id)
	fight.body = body
	local shell = Art.part(body, "Active boss shield", body.Size * 1.18, body.CFrame,
		color:Lerp(Color3.fromRGB(205, 231, 255), 0.3), Enum.PartType.Ball, Enum.Material.ForceField)
	shell.Transparency, shell.Anchored, shell.Massless = 1, false, true
	local shellWeld = Instance.new("WeldConstraint")
	shellWeld.Part0, shellWeld.Part1, shellWeld.Parent = body, shell, shell
	fight.shell = shell
	if fight.id == "crystal" or fight.id == "mutant" then
		local core = tile(body, "Exposed Crystal Core", Vector3.new(1.65, 1.65, 1.18),
			body.CFrame * CFrame.new(0, 0.3, -3.55), Color3.fromRGB(255, 165, 250), false)
		core.Shape, core.Material, core.Transparency = Enum.PartType.Ball, Enum.Material.Neon, 1
		core.Anchored, core.Massless = false, true
		core:SetAttribute("Health", fight.health)
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1, weld.Parent = body, core, core
		fight.core = core
	end
end

local function ground(point: Vector3): Vector3
	local x = math.clamp(point.X - center.X, -30, 30)
	local z = math.clamp(point.Z - center.Z, -30, 30)
	return center + Vector3.new(x, 0.1, z)
end

local function beginWarning(fight: Fight, ability: Config.Ability, root: BasePart, now: number, source: Part?)
	local body = fight.body
	if not body then return end
	local selfCast = ability.kind == "armor" or ability.kind == "shield"
	local where = ground(if source then source.Position elseif selfCast then body.Position else root.Position)
	local radius = if selfCast then 4 else ability.radius
	local marker = tile(fight.room, if selfCast then "Defense warning" else ability.kind .. " warning",
		Vector3.new(0.06, radius * 2, radius * 2), CFrame.new(where) * CFrame.Angles(0, 0, math.pi / 2), fight.boss.color, false)
	marker.Shape, marker.Material, marker.Transparency = Enum.PartType.Cylinder, Enum.Material.Neon, 0.55
	table.insert(fight.warnings, { position = where, marker = marker, ability = ability, at = now + ability.windup, source = source })
end

local function updateWarnings(fight: Fight, now: number)
	for index = #fight.warnings, 1, -1 do
		local warning = fight.warnings[index]
		local source = warning.source
		local cancelled = source ~= nil and fight.adds[source] == nil
		if now < warning.at and not cancelled then continue end
		local kind = warning.ability.kind
		if cancelled then
			-- A defeated minion loses its pending strike.
		elseif kind == "armor" then
			fight.armor = 38 + fight.maximum * 0.035
		elseif kind == "shield" then
			fight.shieldUntil = now + 2.0
		elseif kind == "summon" then
			local count = 0
			for _ in fight.adds do count += 1 end
			for slot = 1, math.min(fight.phase + 1, 5 - count) do
				local point = ground(warning.position + Vector3.xAxis * (slot - 2) * 2.1)
				local add = tile(fight.room, "Boss Minion", Vector3.new(1.9, 1.7, 1.9),
					CFrame.new(point + Vector3.yAxis * 0.86), fight.boss.color, false)
				add.Shape, add.CanQuery = Enum.PartType.Ball, true
				add:SetAttribute("Health", 28)
				CreatureArt.mount(add, fight.boss.variant, fight.boss.color, false)
				fight.adds[add] = { part = add, health = 28, nextHit = now + 1.5 }
			end
		else
			for _, member in fight.members do
				local root = if member.present then member.survival:target(center) else nil
				if root and root.Position.Y - center.Y < 5.5 and (ground(root.Position) - warning.position).Magnitude <= warning.ability.radius then
					member.survival:damage(root, warning.ability.damage * (1 - math.clamp(member.resistance, 0, 65) / 100),
						warning.position + Vector3.yAxis, 8, center)
				end
			end
		end
		warning.marker:Destroy()
		table.remove(fight.warnings, index)
	end
end

local function updateAdds(fight: Fight, targets: { BasePart }, dt: number, now: number, canStrike: boolean)
	for _, add in fight.adds do
		local nearest, distance = nil, math.huge
		for _, root in targets do
			local gap = (ground(root.Position) - ground(add.part.Position)).Magnitude
			if gap < distance then nearest, distance = root, gap end
		end
		local windingUp = false
		for _, warning in fight.warnings do
			if warning.source == add.part then windingUp = true; break end
		end
		if nearest and not windingUp then
			if distance > 2.7 then
				add.part.Position += (ground(nearest.Position) - ground(add.part.Position)).Unit * math.min(distance - 2.3, dt * 7)
			elseif canStrike and now >= add.nextHit then
				add.nextHit = now + 1.65
				canStrike = false
				beginWarning(fight, { kind = "minion", radius = 3, damage = 8, windup = 0.78 }, nearest, now, add.part)
			end
		end
	end
end

local function castAbility(fight: Fight, ability: Kits.Move, root: BasePart, now: number, chain: boolean?)
	local body = fight.body
	if not body then return end
	local kind = ability.kind
	if kind == "shield" or kind == "armor" or kind == "summon" then
		beginWarning(fight, { kind = kind, damage = ability.damage, radius = ability.radius, windup = ability.windup }, root, now)
	else
		local origin, target = ground(body.Position), ground(root.Position)
		local warning = math.max(0.74, ability.windup * (if fight.phase == 3 then 0.90 else 1) * (1 - (fight.difficulty - 1) * 0.08))
		if kind == "jump" or kind == "charge" then
			local floorHeight = body.Size.Y / 2 - 0.1
			fight.motion = {
				origin = origin + Vector3.yAxis * floorHeight,
				target = target + Vector3.yAxis * floorHeight,
				start = now + (if kind == "jump" then warning * 0.30 else math.max(0, warning - 0.22)),
				finish = now + warning,
				height = if kind == "jump" then 6 else 0,
			}
		end
		body:SetAttribute("CombatMove", ability.name)
		table.insert(fight.casts, Cast.start(fight.room, ability.name, kind, origin, target, ability.radius,
			warning, ability.damage, fight.boss.color, now, ability.effect))
		-- A late-phase follow-up warns early but lands after the main damage
		-- window. It pressures the original position and leaves the rest open.
		if chain and (kind == "rotate" or kind == "wall" or kind == "sequence" or kind == "spiral") then
			table.insert(fight.casts, Cast.start(fight.room, ability.name .. " Echo", "circle", origin, target,
				4, warning + 2.65, ability.damage * 0.65, fight.boss.color, now))
		end
	end
	if fight.difficulty == 3 and fight.phase > 1 and (kind == "meteors" or kind == "cross") then
		local origin = ground(body.Position)
		table.insert(fight.casts, Cast.start(fight.room, ability.name .. " · Rebound", "ring", origin, origin,
			13, ability.windup + 2.4, ability.damage * 0.65, fight.boss.color, now))
	end
	fight.nextAbility = now + ability.windup + (if fight.phase == 3 then 1.4 else 2.0) - (fight.difficulty - 1) * 0.28
end

local function clearAttacks(fight: Fight)
	for _, cast in fight.casts do Cast.clear(cast) end
	table.clear(fight.casts)
	for _, warning in fight.warnings do warning.marker:Destroy() end
	table.clear(fight.warnings)
	if fight.motion and fight.body then
		local body = fight.body
		body.Position = ground(body.Position) + Vector3.yAxis * (body.Size.Y / 2 - 0.1)
	end
	fight.motion = nil
end

function Boss.testMove(player: Player, index: number): boolean
	local fight = active
	local member = fight and fight.members[player]
	if not fight or not member or fight.state ~= "Combat" then return false end
	local root = member.survival:target(center)
	local ability = Kits.Bosses[fight.id][index]
	if not root or not ability then return false end
	clearAttacks(fight)
	castAbility(fight, ability, root, workspace:GetServerTimeNow())
	return true
end

function Boss.testPhase(player: Player, phase: number): boolean
	local fight = active
	if not fight or not Boss.isFighting(player) or phase % 1 ~= 0 or phase < 1 or phase > 3 then return false end
	fight.health = fight.maximum * ({ 1, 0.70, 0.30 })[phase]
	if fight.body then fight.body:SetAttribute("Health", fight.health) end
	if fight.core then fight.core:SetAttribute("Health", fight.health) end
	return true
end

function Boss.update(dt: number, now: number)
	local fight = active
	if not fight then return end
	if now >= fight.untilTime then
		if fight.state == "Registration" then spawn(fight, now)
		elseif fight.state == "Combat" then finish(false)
		else Boss.stop() end
		return
	end
	if fight.state ~= "Combat" then return end
	local targets: { BasePart } = {}
	local present = false
	for player, member in fight.members do
		if member.present and not Profiles.active(player) then Boss.leave(player, true) end
		if member.present then
			present = true
			Rules.regenerate(member.score, dt)
			local root = member.survival:target(center)
			if root then table.insert(targets, root) end
		end
	end
	if not present then Boss.stop(); return end
	if fight.core and fight.core.CanQuery and now >= fight.weakUntil then
		fight.core.Transparency, fight.core.CanQuery = 1, false
	end
	local remaining = fight.health / fight.maximum
	local phase = if remaining <= 0.300001 then 3 elseif remaining <= 0.700001 then 2 else 1
	if phase ~= fight.phase then
		fight.phase, fight.phaseAt, fight.cursor, fight.nextAbility = phase, now, 0, now + 0.7
		clearAttacks(fight)
		if fight.body then fight.body:SetAttribute("CombatPhase", phase) end
	end
	local motion = fight.motion
	if fight.shell then
		local alpha = if fight.armor > 0 or fight.shieldUntil > now then 0.58 else 1
		if fight.shell.Transparency ~= alpha then fight.shell.Transparency = alpha end
	end
	if motion and fight.body then
		local progress = math.clamp((now - motion.start) / (motion.finish - motion.start), 0, 1)
		local lift = if progress < 1 then math.sin(progress * math.pi) * motion.height else 0
		fight.body.Position = motion.origin:Lerp(motion.target, progress) + Vector3.yAxis * lift
		if progress >= 1 then fight.motion = nil end
	end
	updateWarnings(fight, now)
	updateAdds(fight, targets, dt, now, #fight.casts == 0 and #fight.warnings == 0 and now + 1.0 < fight.nextAbility)
	for index = #fight.casts, 1, -1 do
		if Cast.update(fight.casts[index], now, targets, center.Y, function(root, damage, origin, effect)
			for _, member in fight.members do
				if member.present and member.survival:target(center) == root then
					local reduction = math.clamp(member.resistance, 0, 65) / 100
					local scale = math.clamp(0.83 + member.tier * 0.045, 0.87, 1.1)
					if member.survival:damage(root, damage * scale * (1 - reduction), origin + Vector3.yAxis, 10, center)
						and effect == "slow" then member.survival:slow(1.6) end
					break
				end
			end
		end) then table.remove(fight.casts, index) end
	end
	if #targets == 0 or now < fight.nextAbility or #fight.casts > 0 or #fight.warnings > 0 then return end
	fight.cursor += 1
	local sequence = Kits.Phases[fight.id][phase]
	local ability = Kits.Bosses[fight.id][sequence[(fight.cursor - 1) % #sequence + 1]]
	castAbility(fight, ability, targets[(fight.cursor - 1) % #targets + 1], now, phase == 3 or (fight.difficulty >= 2 and phase >= 2))
end

function Boss.publish()
	local fight = active
	if not fight then return end
	local count = 0
	for _, member in fight.members do if member.present then count += 1 end end
	for _, player in Players:GetPlayers() do
		local member = fight.members[player]
		local score = member and member.score
		local now = workspace:GetServerTimeNow()
		remote:FireClient(player, "Boss", {
			name = fight.boss.name .. (if fight.difficulty == 3 then " · Nightmare" elseif fight.difficulty == 2 then " · Hard" else ""), color = fight.boss.color, state = fight.state, ends = fight.untilTime,
			health = fight.health, maximum = fight.maximum, phase = fight.phase, members = count,
			joined = member ~= nil and member.present, canJoin = fight.state == "Registration" and not fight.seen[player.UserId]
				and (not fight.boss.biome or Journey.hasBiome(player, fight.boss.biome))
				and (fight.difficulty == 1 or fight.challengeTest or Journey.bossRank(player, fight.id) >= fight.difficulty - 1),
			damage = if score then score.damage else 0, required = if score then score.required else 0,
			cap = if score then score.cap else 0,
			condition = if fight.shieldUntil > now then "Shielded" elseif fight.armor > 0 then "Break the armor"
				elseif fight.weakUntil > now then "Core exposed" else "",
		})
	end
end

return Boss
