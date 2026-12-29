--!strict
export type Move = { name: string, kind: string, radius: number, damage: number, windup: number,
	reach: number, recovery: number, effect: string? }

local function move(name: string, kind: string, radius: number, damage: number, windup: number,
	reach: number?, recovery: number?, effect: string?): Move
	return table.freeze({ name = name, kind = kind, radius = radius, damage = damage, windup = windup,
		reach = reach or 24, recovery = recovery or 2.8, effect = effect })
end
local slimes: { [string]: Move } = {
	common = move("Puddle Hop", "jump", 2.5, 9, 0.75, 5, 1.65),
	fast = move("Blue Streak", "charge", 1.55, 12, 0.65, 10, 1.4),
	heavy = move("Crush Ring", "ring", 7, 20, 1.05, 7, 2.5),
	rare = move("Angel Star Fan", "stars", 1.15, 16, 1.1, 20, 2.5),
	giant = move("Forecast Stomp", "meteors", 3.8, 24, 1.25, 13, 2.9),
	golden = move("Gilded Corona", "radial", 1.1, 15, 0.95, 16, 2.8, "guard"),
	frozen_1 = move("Flurry Fan", "fan", 0.85, 12, 0.8, 16, 2, "slow"),
	frozen_2 = move("Icicle Fall", "meteors", 2.6, 14, 1.15, 19, 2.1, "slow"),
	frozen_3 = move("Cryo Bastion", "cross", 4, 16, 1.05, 12, 2.2, "guard"),
	frozen_4 = move("Glacier Front", "wall", 4.2, 19, 1.25, 13, 2.8, "slow"),
	frozen_5 = move("Whiteout Eye", "collapse", 11, 22, 1.4, 10, 3, "slow"),
	volcanic_1 = move("Ember Wake", "trail", 2.7, 13, 0.85, 13, 2.2),
	volcanic_2 = move("Cinder Bed", "pool", 4, 15, 1.0, 15, 2.3),
	volcanic_3 = move("Blast Vent", "donut", 5.5, 19, 1.2, 14, 2.7),
	volcanic_4 = move("Basalt Fan", "cone", 14, 21, 1.2, 12, 2.9, "guard"),
	volcanic_5 = move("Inferno Fault", "sequence", 3.8, 24, 1.3, 20, 3),
	mutant_1 = move("Culture Spill", "pool", 4.5, 17, 0.9, 13, 2.6, "slow"),
	mutant_2 = move("Splinter Spray", "spiral", 1.0, 17, 0.85, 17, 2.4),
	mutant_3 = move("Ward Reversal", "donut", 6, 20, 1.1, 10, 2.6, "guard"),
	mutant_4 = move("Mender Sweep", "sweep", 12, 18, 1.25, 10, 2.9),
	mutant_5 = move("Overgrowth Roots", "trail", 4, 24, 1.35, 16, 3, "slow"),
	orbital_1 = move("Orbit Sweep", "rotate", 12, 17, 1.02, 10, 2.5),
	orbital_2 = move("Phase Rupture", "doubleDash", 12, 19, 1.08, 17, 2.5),
	orbital_3 = move("Pulse Lance", "line", 2.4, 21, 1, 22, 2.5),
	orbital_4 = move("Gravity Sink", "pool", 5.2, 23, 1.2, 19, 2.8, "slow"),
	orbital_5 = move("Nebula Spiral", "spiral", 1.6, 25, 1.35, 21, 3),
}
local b = move
local bosses: { [string]: { Move } } = {
	slimeking = { b("Royal Landing","jump",7,16,1.15), b("Crown Fan","fan",1.4,14,1.15), b("Court Guard","summon",4,0,1.3),
		b("Royal Shockwave","ring",19,16,1.5), b("Royal Procession","sequence",4.8,20,1.25) },
	crystal = { b("Crystal Eruption","meteors",4,17,1.2), b("Shard Volley","fan",1.4,15,1.1), b("Crystal Armor","armor",0,0,1.15),
		b("Prism Cross","cross",11,19,1.35), b("Refracted Beam","rotate",26,19,1.45), b("Armor Shatter","radial",1.7,20,1.3) },
	toxic = { b("Toxic Spill","pool",7,15,1.1), b("Venom Spray","cone",21,16,1.25), b("Toxic Shell","shield",0,0,1.1),
		b("Outbreak","summon",4,0,1.3), b("Toxic Migration","track",1.55,19,1.4), b("Spore Spiral","spiral",1.7,20,1.35) },
	golden = { b("Bullion Rush","charge",3,17,1.15), b("Golden Burst","radial",1.55,15,1.15), b("Gilded Shell","shield",0,0,1.1),
		b("Mint Stamp","donut",8,18,1.3), b("Golden Pursuit","meteors",5,19,1.2), b("Treasury Sweep","sweep",26,20,1.4) },
	frozen = { b("Icicle Rain","meteors",4,17,1.2), b("Frostbound","fan",1.45,16,1.15,nil,nil,"slow"), b("Ice Front","wall",9,20,1.35),
		b("Closing Frost","collapse",18,21,1.5), b("Cryo Beam","rotate",26,21,1.5), b("Blizzard Eye","safe",30,21,1.65),
		b("Frozen Patch","pool",8,18,1.4,nil,nil,"slow"), b("Ice Split","cross",11,22,1.5) },
	magma = { b("Rising Heat","sequence",5,18,1.15), b("Lava Pool","pool",7,16,1.2), b("Fire Fan","cone",23,19,1.25),
		b("Flame Front","wall",9,20,1.4), b("Caldera Ring","ring",21,21,1.5), b("Volcanic Bombs","meteors",5,22,1.45),
		b("Fault Cross","cross",12,22,1.35), b("Clearing Eruption","safe",31,23,1.65) },
	mutant = { b("Toxic Bloom","pool",8,18,1.15), b("Mutagen Spray","fan",1.6,18,1.2), b("Hardened Tissue","armor",0,0,1.2),
		b("Mutant Brood","summon",4,0,1.35), b("Growth Front","trail",5,20,1.3), b("Mutation Cross","cross",12,22,1.4),
		b("Poison Spiral","spiral",1.75,22,1.55), b("Reject Culture","donut",9,23,1.5) },
	cosmic = { b("Meteor Array","meteors",5,19,1.25), b("Gravity Well","pool",8,18,1.2,nil,nil,"slow"), b("Orbital Pulse","orbit",10,20,1.25),
		b("Phase Arrival","jump",8,21,1.35), b("Event Horizon","collapse",23,22,1.55), b("Orbital Laser","rotate",32,22,1.55),
		b("Vacuum Corridor","wall",10,22,1.5), b("Nebular Spiral","spiral",1.9,24,1.55), b("Eclipse Eye","safe",33,25,1.8),
		b("Zenith Cross","cross",13,24,1.55) },
}
local phases: { [string]: { { number } } } = {
	slimeking = { {1, 2}, {3, 1, 4}, {4, 5, 2, 1} },
	crystal = { {1, 2}, {3, 4, 2}, {5, 3, 6, 1} },
	toxic = { {1, 2}, {4, 3, 1}, {5, 6, 2, 4} },
	golden = { {1, 2}, {3, 4, 1}, {5, 6, 2, 1} },
	frozen = { {1, 2, 3}, {4, 7, 5, 1}, {6, 3, 8, 5} },
	magma = { {1, 2, 3}, {4, 1, 5, 2}, {6, 7, 8, 4} },
	mutant = { {1, 2}, {3, 4, 5, 2}, {6, 7, 8, 4} },
	cosmic = { {1, 2, 3}, {4, 5, 6, 2}, {7, 8, 9, 10, 6} },
}
return { Slimes = slimes, Bosses = bosses, Phases = phases }
