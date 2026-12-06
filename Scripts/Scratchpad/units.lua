-- The purpose of this file is to only display formats based on what the unit supports.
-- Mirage 2000: The PCN screen only displays DD°MM.m', but the computer accepts and stores DD°MM.mmm'.

return {
	-- Aircraft
	["A-10C"] = {
		{ format = "DDM", precision = 3, lonDegreesWidth = 3 },
		{ format = "MGRS" },
	},
	["A-10C_2"] = {
		{ format = "DDM", precision = 3, lonDegreesWidth = 3 },
		{ format = "MGRS" },
	},
	["AJS37"] = {
		{ format = "DMS", precision = 0 },
	},
	["AV8BNA"] = {
		{ format = "DMS", precision = 0, lonDegreesWidth = 3 },
		{ format = "DMS", precision = 1, lonDegreesWidth = 3 },
		{ format = "DDM", precision = 3, lonDegreesWidth = 3 },
		{ format = "MGRS" },
	},
	["C-130J-30"] = {
		{ format = "DDM", precision = 2, lonDegreesWidth = 3 },
		{ format = "MGRS" },
	},
	["F-14A-135-GR"] = {
		{ format = "DDM", precision = 1 },
		{ format = "DDM", precision = 2 },
	},
	["F-14A-135-GR-Early"] = {
		{ format = "DDM", precision = 1 },
		{ format = "DDM", precision = 2 },
	},
	["F-14A-95-GR"] = {
		{ format = "DDM", precision = 1 },
		{ format = "DDM", precision = 2 },
	},
	["F-14B"] = {
		{ format = "DDM", precision = 1 },
		{ format = "DDM", precision = 2 },
	},
	["F-14BU"] = {
		{ format = "DMS", precision = 2 },
		{ format = "DDM", precision = 4 },
		{ format = "MGRS", precision = 6 },
		{ format = "MGRS", precision = 10 },
	},
	["F-15ESE"] = {
		{ format = "DDM", precision = 3, lonDegreesWidth = 3 },
		{ format = "MGRS" },
	},
	["F-16C_50"] = {
		{ format = "DDM", lonDegreesWidth = 3 },
		{ format = "MGRS" },
	},
	["FA-18C_hornet"] = {
		{ format = "DMS", precision = 0 },
		{ format = "DMS", precision = 2 },
		{ format = "DDM", precision = 4 },
		{ format = "MGRS", precision = 6 },
		{ format = "MGRS", precision = 10 },
	},
	["JF-17"] = {
		{ format = "DMS", precision = 1, lonDegreesWidth = 3 },
	},
	["M-2000C"] = {
		{ format = "DDM", precision = 1, lonDegreesWidth = 3 },
		{ format = "DDM", precision = 3, lonDegreesWidth = 3 },
	},
	["Mirage-F1EE"] = {
		{ format = "DDM", precision = 1, lonDegreesWidth = 3 },
	},
	-- Helicopters
	["AH-64D_BLK_II"] = {
		{ format = "DDM", precision = 2, lonDegreesWidth = 3 },
		{ format = "MGRS", precision = 8 },
	},
	["CH-47Fbl1"] = {
		{ format = "DDM", precision = 3, lonDegreesWidth = 3 },
		{ format = "MGRS" },
	},
	["Ka-50"] = {
		{ format = "DDM", precision = 1, lonDegreesWidth = 3, showNegative = true },
	},
	["Ka-50_3"] = {
		{ format = "DDM", precision = 1, lonDegreesWidth = 3, showNegative = true },
	},
	["OH58D"] = {
		{ format = "DDM", precision = 2, lonDegreesWidth = 3 },
		{ format = "MGRS", precision = 8 },
	},
	["SA342L"] = {
		{ format = "DDM", precision = 1 },
		{ format = "DDM", precision = 2 },
	},
	["SA342M"] = {
		{ format = "DDM", precision = 1 },
		{ format = "DDM", precision = 2 },
	},
	["SA342Minigun"] = {
		{ format = "DDM", precision = 1 },
		{ format = "DDM", precision = 2 },
	},
	["SA342Mistral"] = {
		{ format = "DDM", precision = 1 },
		{ format = "DDM", precision = 2 },
	},
	-- Combined Arms
	["forward_observer"] = {
		{ format = "DDM", lonDegreesWidth = 3 },
		{ format = "MGRS" },
	},
	-- Community
	["A-4E-C"] = {
		{ format = "DDM", precision = 1 },
	},
	["M-2000D"] = {
		{ format = "DDM", precision = 1, lonDegreesWidth = 3 },
		{ format = "DDM", precision = 3, lonDegreesWidth = 3 },
	},
	["UH-60L"] = {
		{ format = "DDM", precision = 2, lonDegreesWidth = 3 },
		{ format = "MGRS", precision = 8 },
	},
}
