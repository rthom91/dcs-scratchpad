local lfs = require("lfs")

local INPUT_DIR = "Config/Input/Scratchpad/"

-- command id -> { stateKey, default, makeCallback }
local BINDS = {
	{ cmd = "40101", key = "toggle", default = "Ctrl+Shift+X",
	  action = function(actions, S)
	  	return function()
	  		if S.isHidden then
	  			if actions.show then actions.show() end
	  		else
	  			if actions.hide then actions.hide() end
	  		end
	  	end
	  end },
	{ cmd = "40102", key = "clear",
	  action = function(actions, S)
	  	return function()
	  		if S.isHidden then return end
	  		if actions.clearPage then actions.clearPage() end
	  	end
	  end },
	{ cmd = "40103", key = "insert",
	  action = function(actions, S)
	  	return function()
	  		if S.isHidden then return end
	  		if actions.tryInsertCoords then actions.tryInsertCoords() end
	  	end
	  end },
}

local function extractKeyboard(data, cmd)
	local pos = data:find(cmd)
	if not pos then return nil end
	local after = data:sub(pos)
	local key = after:match('%["key"%]%s*=%s*"([^"]+)"')
	if not key or key:find("^JOY_") or key:find("^MOUSE_") then return nil end

	local mods = {}
	local ref = after:match('%["reformers"%]%s*=%s*{(.-)}')
	if ref then
		for m in ref:gmatch('"([^"]+)"') do
			local rl = m:lower()
			if rl:find("ctrl") then table.insert(mods, "Ctrl")
			elseif rl:find("shift") then table.insert(mods, "Shift")
			elseif rl:find("alt") then table.insert(mods, "Alt")
			end
		end
	end
	if #mods > 0 then
		return table.concat(mods, "+") .. "+" .. key
	end
	return key
end

local function scanFor(dir, cmd)
	local function scan(d)
		local ok, it, st = pcall(lfs.dir, d)
		if not ok then return end
		for e in it, st do
			if e ~= "." and e ~= ".." then
				local p = d .. e
				local a = lfs.attributes(p)
				if a and a.mode == "directory" then
					local r = scan(p .. "/")
					if r then return r end
				elseif e:match("%.lua$") then
					local fh = io.open(p, "r")
					if fh then
						local data = fh:read("*a")
						fh:close()
						local combo = extractKeyboard(data, cmd)
						if combo then return combo end
					end
				end
			end
		end
	end
	return scan(dir)
end

local function readBind(cmd, default)
	local combo = scanFor(lfs.writedir() .. INPUT_DIR, cmd)
	return combo or default
end

return function(app, actions)
	local S = app.state
	actions = actions or {}

	-- current[key] = { combo = "...", callback = fn }
	local current = {}

	local function applyBind(spec, combo)
		local prev = current[spec.key]
		if combo == (prev and prev.combo) then return end

		if prev and prev.callback then
			S.window:removeHotKeyCallback(prev.combo, prev.callback)
		end

		if combo then
			local cb = spec.action(actions, S)
			S.window:addHotKeyCallback(combo, cb)
			current[spec.key] = { combo = combo, callback = cb }
		else
			current[spec.key] = nil
		end
	end

	local function refreshBind()
		if not S.window then return end
		for _, spec in ipairs(BINDS) do
			applyBind(spec, readBind(spec.cmd, spec.default))
		end
	end

	refreshBind()
	S.refreshBind = refreshBind
end
