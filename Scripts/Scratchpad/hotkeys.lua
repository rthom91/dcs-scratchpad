local lfs = require("lfs")

return function(app, actions)
	local S = app.state
	actions = actions or {}

	local function extractKeyboard(data, cmd)
		local pos = data:find(cmd)
		if not pos then return nil end
		local after = data:sub(pos)
		local key = after:match('%["key"%]%s*=%s*"([^"]+)"')
		if not key then return nil end
		if key:find("^JOY_") or key:find("^MOUSE_") then return nil end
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

	local function readCurrentBind()
		return scanFor(lfs.writedir() .. "Config/Input/Scratchpad/", "40101") or "Ctrl+Shift+X"
	end

	local function readCurrentClearBind()
		return scanFor(lfs.writedir() .. "Config/Input/Scratchpad/", "40102")
	end

	local function readCurrentInsertBind()
		return scanFor(lfs.writedir() .. "Config/Input/Scratchpad/", "40103")
	end

	S._currentBind = nil
	S._currentBindCallback = nil
	S._currentClearBind = nil
	S._currentClearCallback = nil
	S._currentInsertBind = nil
	S._currentInsertCallback = nil

	local function refreshBind()
		if not S.window then return end
		local combo = readCurrentBind()
		if combo ~= S._currentBind then
			if S._currentBind and S._currentBindCallback then
				S.window:removeHotKeyCallback(S._currentBind, S._currentBindCallback)
			end
			S._currentBind = combo
			S._currentBindCallback = function()
				if S.isHidden then
					if actions.show then actions.show() end
				else
					if actions.hide then actions.hide() end
				end
			end
			S.window:addHotKeyCallback(combo, S._currentBindCallback)
		end
		local clearCombo = readCurrentClearBind()
		if clearCombo and clearCombo ~= S._currentClearBind then
			if S._currentClearBind and S._currentClearCallback then
				S.window:removeHotKeyCallback(S._currentClearBind, S._currentClearCallback)
			end
			S._currentClearBind = clearCombo
			S._currentClearCallback = function()
				if S.isHidden then return end
				if actions.clearPage then actions.clearPage() end
			end
			S.window:addHotKeyCallback(clearCombo, S._currentClearCallback)
		elseif not clearCombo and S._currentClearBind and S._currentClearCallback then
			S.window:removeHotKeyCallback(S._currentClearBind, S._currentClearCallback)
			S._currentClearBind = nil
			S._currentClearCallback = nil
		end
		local insertCombo = readCurrentInsertBind()
		if insertCombo and insertCombo ~= S._currentInsertBind then
			if S._currentInsertBind and S._currentInsertCallback then
				S.window:removeHotKeyCallback(S._currentInsertBind, S._currentInsertCallback)
			end
			S._currentInsertBind = insertCombo
			S._currentInsertCallback = function()
				if S.isHidden then return end
				if actions.tryInsertCoords then actions.tryInsertCoords() end
			end
			S.window:addHotKeyCallback(insertCombo, S._currentInsertCallback)
		elseif not insertCombo and S._currentInsertBind and S._currentInsertCallback then
			S.window:removeHotKeyCallback(S._currentInsertBind, S._currentInsertCallback)
			S._currentInsertBind = nil
			S._currentInsertCallback = nil
		end
	end

	refreshBind()
	S.refreshBind = refreshBind
end
