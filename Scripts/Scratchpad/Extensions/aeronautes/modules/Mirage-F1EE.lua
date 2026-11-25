--[[
	Mirage F1EE

	Waypoint entry. Supports DDM.
]]

wpseq({ enable = true, cur = 1, diff = 1 })

local ft = {}

local delay = 0.15

local keys = {
	['1'] = 3010, ['2'] = 3011, ['3'] = 3012, ['4'] = 3013, ['5'] = 3014,
	['6'] = 3015, ['7'] = 3016, ['8'] = 3017, ['9'] = 3018, ['0'] = 3009,
	['N'] = 3011, ['S'] = 3017, ['E'] = 3015, ['W'] = 3013,
	['ENT'] = 3004, ['EFF'] = 3023, ['DOWN'] = 3008,
}

local function press(action, value)
	push_stop_command(delay, { device = 22, action = action, value = value or 1 }) -- NADIR-style device
end

function wp(coord)
	loglocal('Mirage-F1EE wp: ' .. tostring(coord))
	for i = 1, #coord do
		local c = string.upper(string.sub(coord, i, i))
		if keys[c] then press(keys[c]) end
	end
	press(keys['ENT'])
end

return ft
