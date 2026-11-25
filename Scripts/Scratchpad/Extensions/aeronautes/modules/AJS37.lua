--[[
	AJS-37 Viggen

	Waypoint entry. Supports DMS.
	Only B and M points supported.
]]

wpseq({ enable = true, cur = 1, diff = 1 })

local ft = {}

local NAV = 12
local NAVPANEL = 23
local delay = 0.2

local keys = {
	['0'] = 3020, ['1'] = 3021, ['2'] = 3022, ['3'] = 3023, ['4'] = 3024,
	['5'] = 3025, ['6'] = 3026, ['7'] = 3027, ['8'] = 3028, ['9'] = 3029,
	['B1'] = 3011, ['B2'] = 3012, ['B3'] = 3013, ['B4'] = 3014, ['B5'] = 3015,
	['B6'] = 3016, ['B7'] = 3017, ['B8'] = 3018, ['B9'] = 3019,
	['IN/OUT'] = 3008, ['Selector'] = 3009,
}

local function press(dev, action, value)
	push_stop_command(delay, { device = dev, action = action, value = value or 1 })
end

function wp(lonlat)
	loglocal('AJS37 wp: ' .. tostring(lonlat))
	press(NAVPANEL, keys['Selector'], 0.5)   -- REF/LOLA
	press(NAVPANEL, keys['IN/OUT'], 0.95)    -- INPUT
	for i = 1, #lonlat do
		local c = string.sub(lonlat, i, i)
		if keys[c] then press(NAV, keys[c]) end
	end
	-- Caller should also press the B# button after
	press(NAVPANEL, keys['IN/OUT'], 0)
	press(NAVPANEL, keys['Selector'], 0.6)   -- AKT POS
end

return ft
