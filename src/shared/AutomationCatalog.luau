--!strict

local names: { [string]: string } = table.freeze({
	turret = "Automatic turret",
	vacuum = "Field vacuum",
	transport = "Resource transport",
	processor = "Automatic processor",
	parallel = "Second automatic processor",
})

return names
