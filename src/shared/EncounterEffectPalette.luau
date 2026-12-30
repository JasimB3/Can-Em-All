--!strict
local rgb = Color3.fromRGB
local styles = {
	impact = { tint = rgb(255, 209, 141), particles = 6, speed = 8 },
	frost = { tint = rgb(165, 240, 255), particles = 8, speed = 8 },
	ember = { tint = rgb(255, 128, 42), particles = 9, speed = 12 },
	toxin = { tint = rgb(187, 244, 92), particles = 7, speed = 5 },
	cosmic = { tint = rgb(180, 150, 255), particles = 8, speed = 10 },
	crystal = { tint = rgb(223, 157, 255), particles = 7, speed = 11 },
	gold = { tint = rgb(255, 210, 78), particles = 8, speed = 10 },
}
local families = {
	{ "frost", "flurry", "icicle", "cryo", "glacier", "whiteout", "frost", "ice ", "blizzard", "frozen" },
	{ "ember", "ember", "cinder", "blast vent", "basalt", "inferno", "heat", "lava", "fire", "flame", "caldera", "volcanic", "fault", "clearing eruption" },
	{ "toxin", "culture", "splinter", "ward reversal", "mender", "growth", "toxic", "venom", "spore", "mutagen", "brood", "poison", "mutation" },
	{ "cosmic", "orbit", "phase", "pulse", "gravity", "nebul", "meteor", "event horizon", "vacuum corridor", "eclipse", "zenith" },
	{ "crystal", "crystal", "shard", "prism", "refract", "shatter" },
	{ "gold", "angel", "gild", "bullion", "crown", "golden", "mint", "treasury" },
}
local Palette = { Styles = styles }
function Palette.style(name: string): string
	local text = string.lower(name)
	for _, family in families do
		for index = 2, #family do
			if string.find(text, family[index], 1, true) then return family[1] end
		end
	end
	return "impact"
end
return Palette
