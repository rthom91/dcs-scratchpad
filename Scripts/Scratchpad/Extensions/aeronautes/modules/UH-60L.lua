--[[
	UH-60L Black Hawk (Kinkkujuustovoileipa)

	Waypoint entry. Supports DDM.
]]

wpseq({ enable = true, cur = 1, diff = 1 })

local ft = {}

-- Device 26 = AN/ASN-128B
local device = 26
local delay = 0.15

local keys = {
	['1'] = 3242, ['2'] = 3243, ['3'] = 3244, ['4'] = 3246, ['5'] = 3247,
	['6'] = 3248, ['7'] = 3250, ['8'] = 3251, ['9'] = 3252, ['0'] = 3255,
	['DispSel'] = 3236, ['ModSel'] = 3235, ['KYBD'] = 3237,
	['LTR_L'] = 3238, ['LTR_M'] = 3239, ['LTR_R'] = 3240,
	['INC'] = 3249, ['DEC'] = 3253, ['CLR'] = 3254, ['ENT'] = 3256,
	-- Letter mode
	['A'] = {3238,3242}, ['D'] = {3238,3243}, ['G'] = {3238,3244},
	['J'] = {3238,3246}, ['M'] = {3238,3247}, ['P'] = {3238,3248},
	['S'] = {3238,3250}, ['V'] = {3238,3251}, ['Y'] = {3238,3252},
	['B'] = {3239,3242}, ['E'] = {3239,3243}, ['H'] = {3239,3244},
	['K'] = {3239,3246}, ['N'] = {3239,3247}, ['Q'] = {3239,3248},
	['T'] = {3239,3250}, ['W'] = {3239,3251}, ['Z'] = {3239,3252},
	['#'] = {3239,3255},
	['C'] = {3240,3242}, ['F'] = {3240,3243}, ['I'] = {3240,3244},
	['L'] = {3240,3246}, ['O'] = {3240,3247}, ['R'] = {3240,3248},
	['U'] = {3240,3250}, ['X'] = {3240,3251}, ['*'] = {3240,3252},
}

local function pressKey(k)
	local entry = keys[k]
	if type(entry) == 'table' then
		push_stop_command(delay, { device = device, action = entry[1], value = 1 })
		push_stop_command(delay, { device = device, action = entry[2], value = 1 })
	elseif entry then
		push_stop_command(delay, { device = device, action = entry, value = 1 })
	end
end

local function typeString(s)
	for i = 1, #s do
		pressKey(string.upper(string.sub(s, i, i)))
	end
end

function wp(coord)
	loglocal('UH-60L wp: ' .. tostring(coord))
	-- Set modes
	push_stop_command(delay, { device = device, action = keys.DispSel, value = 0.05 })
	push_stop_command(delay, { device = device, action = keys.ModSel, value = 0.04 })
	pressKey('INC')
	pressKey('KYBD')
	typeString(coord or '')
	pressKey('ENT')
end

return ft
