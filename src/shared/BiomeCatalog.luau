--!strict

export type Facility = {
	name: string, description: string, prestige: number, ascension: number, accent: Color3, frame: Color3, floor: Color3,
	equipment: string, productValue: number, boss: string, events: { string }, slate: { string },
}
local rgb = Color3.fromRGB
local definitions: { [string]: Facility } = {
	factory = { name = "Slime Processing Facility", description = "Learn the combat-to-production loop.", prestige = 0, ascension = 0,
		accent = rgb(87, 186, 110), frame = rgb(44, 76, 103), floor = rgb(228, 215, 178), equipment = "Sorting",
		productValue = 1, boss = "slimeking", events = {"breach","golden"}, slate = {} },
	frozen = { name = "Frozen Facility", description = "Refrigeration, ice bolts and slowing attacks.", prestige = 1, ascension = 0,
		accent = rgb(116, 217, 247), frame = rgb(44, 90, 105), floor = rgb(205, 235, 244), equipment = "Refrigeration",
		productValue = 1.35, boss = "frozen", events = {"blizzard","frozenbreach"}, slate = {"Flurry","Icicle","Cryo Guard","Glacier","Whiteout"} },
	volcanic = { name = "Volcanic Foundry", description = "Furnaces, molten crystals and burning zones.", prestige = 2, ascension = 0,
		accent = rgb(248, 120, 54), frame = rgb(75, 55, 51), floor = rgb(146, 105, 84), equipment = "Furnace",
		productValue = 1.75, boss = "magma", events = {"eruption","molten"}, slate = {"Ember","Cinder","Blast","Basalt","Inferno"} },
	mutant = { name = "Mutant Laboratory", description = "Experimental containment, toxic fields and regenerating slimes.", prestige = 3, ascension = 0,
		accent = rgb(170, 232, 79), frame = rgb(79, 62, 113), floor = rgb(169, 156, 200), equipment = "Containment",
		productValue = 2.15, boss = "mutant", events = {"mutation","labfailure"}, slate = {"Culture","Splinter","Ward","Mender","Overgrowth"} },
	orbital = { name = "Orbital Facility", description = "Energy pods, gravity pulses and phase slimes.", prestige = 4, ascension = 0,
		accent = rgb(99, 225, 227), frame = rgb(34, 44, 87), floor = rgb(191, 205, 235), equipment = "Reactor",
		productValue = 2.65, boss = "cosmic", events = {"meteor","anomaly"}, slate = {"Orbit","Phase","Pulse","Gravity","Nebula"} },
}
local Catalog = { Order = table.freeze({"factory","frozen","volcanic","mutant","orbital"}), ById = table.freeze(definitions) }
function Catalog.allowed(id: string, prestige: number, ascension: number, unlocked: { [string]: boolean }): boolean
	local data = definitions[id]
	return data ~= nil and (unlocked[id] == true or (prestige >= data.prestige and ascension >= data.ascension))
end
return table.freeze(Catalog)
