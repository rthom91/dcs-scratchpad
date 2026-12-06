local Input = require("Input")

return function(app)
	local S = app.state

	local function unlockKeyboardInput()
		if S.keyboardLocked then
			DCS.unlockKeyboardInput(true)
			S.keyboardLocked = false
		end
	end

	local function lockKeyboardInput()
		if S.keyboardLocked then
			return
		end

		local keyboardEvents = Input.getDeviceKeys(Input.getKeyboardDeviceName())
		local inputActions = Input.getEnvTable().Actions

		local removeCommandEvents = function(commandEvents)
			for i, commandEvent in ipairs(commandEvents) do
				for j = #keyboardEvents, 1, -1 do
					if keyboardEvents[j] == commandEvent then
						table.remove(keyboardEvents, j)
						break
					end
				end
			end
		end

		removeCommandEvents(Input.getUiLayerCommandKeyboardKeys(inputActions.iCommandChat))
		removeCommandEvents(Input.getUiLayerCommandKeyboardKeys(inputActions.iCommandAllChat))
		removeCommandEvents(Input.getUiLayerCommandKeyboardKeys(inputActions.iCommandFriendlyChat))
		removeCommandEvents(Input.getUiLayerCommandKeyboardKeys(inputActions.iCommandChatShowHide))

		DCS.lockKeyboardInput(keyboardEvents)
		S.keyboardLocked = true
	end

	-- Virtual keyboard UI

	local function isEnabled()
		return S.config and S.config.showKeyboard == true
	end

	local function isKeypadEnabled()
		return S.config and S.config.showKeypad == true
	end

	local function setButtonFontSize(button, fontSize)
		if not button or not button.getSkin then
			return
		end
		local sk = button:getSkin()
		if sk and sk.skinData and sk.skinData.states and sk.skinData.states.released and sk.skinData.states.released[1] and sk.skinData.states.released[1].text then
			sk.skinData.states.released[1].text.fontSize = fontSize
			button:setSkin(sk)
		end
	end

	local function scaleToWidth(width)
		local panel = S.keyboardPanel
		if not panel or not panel._scaleChildren or not panel._layoutW or panel._layoutW <= 0 then
			return
		end

		local qwertyOn = isEnabled()
		local keypadOn = isKeypadEnabled()
		local qwertyW = panel._qwertyLayoutW or panel._layoutW
		local totalW = panel._layoutW

		local kpMinX, kpMaxX = math.huge, 0
		for _, child in pairs(panel._scaleChildren) do
			if child.isKeypad and child.x and child.w then
				kpMinX = math.min(kpMinX, child.x)
				kpMaxX = math.max(kpMaxX, child.x + child.w)
			end
		end
		local kpNaturalW = (kpMaxX > kpMinX) and (kpMaxX - kpMinX) or 0

		panel._keypadHeightScale = nil
		if qwertyOn and keypadOn then
			local scale = width / totalW
			for _, child in pairs(panel._scaleChildren) do
				if child.button and child.x and child.w then
					child.button:setVisible(true)
					child.button:setBounds(
						math.floor(child.x * scale + 0.5),
						child.y or 0,
						math.max(1, math.floor(child.w * scale + 0.5)),
						child.h or 32
					)
					if child.isKeypad then
						setButtonFontSize(child.button, child._baseFontSize or 14)
					end
				end
			end
		elseif qwertyOn then
			local scale = width / qwertyW
			for _, child in pairs(panel._scaleChildren) do
				if child.button then
					if child.isKeypad then
						child.button:setVisible(false)
					else
						child.button:setVisible(true)
						if child.x and child.w then
							child.button:setBounds(
								math.floor(child.x * scale + 0.5),
								child.y or 0,
								math.max(1, math.floor(child.w * scale + 0.5)),
								child.h or 32
							)
						end
					end
				end
			end
		elseif keypadOn and kpNaturalW > 0 then
			local widthScale = 1.10
			local targetW = math.floor(width * 0.32 * widthScale)
			local scale = targetW / kpNaturalW
			local offsetX = width - targetW
			local heightScale = 1.33
			panel._keypadHeightScale = heightScale
			for _, child in pairs(panel._scaleChildren) do
				if child.button then
					if child.isKeypad and child.x and child.w then
						child.button:setVisible(true)
						local relX = child.x - kpMinX
						local baseH = child.h or 32
						child.button:setBounds(
							math.floor(offsetX + relX * scale + 0.5),
							math.floor((child.y or 0) * heightScale + 0.5),
							math.max(1, math.floor(child.w * scale + 0.5)),
							math.max(1, math.floor(baseH * heightScale + 0.5))
						)
						local baseFs = child._baseFontSize or 14
						setButtonFontSize(child.button, math.floor(baseFs * 1.05 + 0.5))
					else
						child.button:setVisible(false)
					end
				end
			end
		else
			for _, child in pairs(panel._scaleChildren) do
				if child.button then
					child.button:setVisible(false)
				end
			end
		end
	end

	local function applyVisibility()
		local on = isEnabled() or isKeypadEnabled()
		if S.keyboardPanel then
			S.keyboardPanel:setVisible(on and not S.isHidden)
		end
		if S.keyboardToggleBtn then
			S.keyboardToggleBtn:setText(isEnabled() and "ABC*" or "ABC")
		end
	end

	local function applyKeypadVisibility()
		local on = isKeypadEnabled()
		if S.keypadToggleBtn then
			S.keypadToggleBtn:setText(on and "123*" or "123")
		end
		applyVisibility()
	end

	local function toggle()
		if not S.config then
			return
		end
		S.config.showKeyboard = not isEnabled()
		app.config.save()
		applyVisibility()
	end

	local function toggleKeypad()
		if not S.config then
			return
		end
		S.config.showKeypad = not isKeypadEnabled()
		app.config.save()
		applyKeypadVisibility()
	end

	local function panelHeight(panel)
		if not panel or not panel._isKeyboard or not panel._layoutH then
			return nil
		end
		local keypadOnly = isKeypadEnabled() and not isEnabled()
		if keypadOnly then
			local scale = panel._keypadHeightScale or 1.33
			local base = panel._keypadLayoutH or panel._layoutH
			return math.floor(base * scale + 0.5)
		end
		return panel._layoutH
	end

	local function setupPanel(panel, container)
		panel._isKeyboard = true
		S.keyboardPanel = panel
		panel:setVisible(false)
		local qwertyMax = 0
		local keypadMaxH = 0
		local keyMap = {}
		local keyMapX = {}
		for _, child in pairs(container.children) do
			if not child.isKeypad and child.x and child.w then
				qwertyMax = math.max(qwertyMax, child.x + child.w)
			end
			if child.isKeypad and child.y and child.h then
				keypadMaxH = math.max(keypadMaxH, child.y + child.h)
			end
			local title = string.lower(tostring(child.title or ""))
			if title ~= "" and child.button then
				local x = child.x or 0
				if keyMapX[title] == nil or x < keyMapX[title] then
					keyMap[title] = child.button
					keyMapX[title] = x
				end
			end
		end
		local aliases = {
			back = "bksp",
			backspace = "bksp",
			enter = "enter",
			["return"] = "enter",
			tab = "tab",
			space = "space",
			left = "←",
			right = "→",
			up = "↑",
			down = "↓",
			home = "home",
			["end"] = "end",
			delete = "del",
			insert = "ins",
			capslock = "caps",
			lshift = "shift",
			rshift = "shift",
			lctrl = "ctrl",
			rctrl = "ctrl",
			lalt = "alt",
			ralt = "alt",
			lwin = "win",
			rwin = "win",
		}
		for _, child in pairs(container.children) do
			local title = tostring(child.title or "")
			if title ~= "" and child.button and #title == 1 then
				local x = child.x or 0
				local lower = string.lower(title)
				if keyMapX[lower] == nil or x < keyMapX[lower] then
					keyMap[title] = child.button
					keyMap[lower] = child.button
					keyMapX[lower] = x
				end
			end
		end
		for src, dst in pairs(aliases) do
			local target = keyMap[dst] or keyMap[string.lower(dst)]
			if target and not keyMap[src] then
				keyMap[src] = target
			end
		end
		local function splitPair(name)
			local buttons = {}
			for _, child in pairs(container.children) do
				if not child.isKeypad and child.button then
					local title = string.lower(tostring(child.title or ""))
					if title == name then
						table.insert(buttons, { x = child.x or 0, btn = child.button })
					end
				end
			end
			table.sort(buttons, function(a, b) return a.x < b.x end)
			if buttons[1] then
				keyMap[name] = buttons[1].btn
			end
			if buttons[2] then
				keyMap[name .. "_r"] = buttons[2].btn
			elseif buttons[1] then
				keyMap[name .. "_r"] = buttons[1].btn
			end
		end
		splitPair("shift")
		splitPair("ctrl")
		splitPair("alt")
		splitPair("win")

		local rightNames = {
			["right shift"] = "shift_r",
			["right ctrl"] = "ctrl_r",
			["right alt"] = "alt_r",
			["right win"] = "win_r",
		}
		for src, dst in pairs(rightNames) do
			if keyMap[dst] then
				keyMap[src] = keyMap[dst]
			end
		end

		S.qwertyKeyMap = keyMap
		local kpMap = {}
		for _, child in pairs(container.children) do
			if child.isKeypad and child.button then
				local title = tostring(child.title or "")
				if title ~= "" then
					kpMap[string.lower(title)] = child.button
				end
				if child.isKeypadEnter or title == "↩" then
					S.keypadEnterBtn = child.button
					kpMap["↩"] = child.button
					kpMap["enter"] = child.button
					kpMap["return"] = child.button
				end
			end
		end
		S.keypadKeyMap = kpMap
		if not S.numLockButton then
			for _, child in pairs(container.children) do
				if child.isNumLock and child.button then
					S.numLockButton = child.button
					break
				end
			end
		end

		local user32
		pcall(function()
			local ffi = require("ffi")
			ffi.cdef[[
				typedef struct {
					unsigned long type;
					unsigned short wVk;
					unsigned short wScan;
					unsigned long dwFlags;
					unsigned long time;
					uintptr_t dwExtraInfo;
					unsigned int pad0;
					uintptr_t pad1;
				} INPUT;
				unsigned int SendInput(unsigned int nInputs, INPUT* pInputs, int cbSize);
			]]
			user32 = ffi.load("user32")
		end)
		local VK_NUMLOCK = 0x90

		_G.ScratchpadToggleNumLock = function()
			local now = os.clock()
			if S._numLockToggleAt and (now - S._numLockToggleAt) < 0.45 then
				return
			end
			S._numLockToggleAt = now
			if not user32 then
				os.execute('powershell -NoProfile -WindowStyle Hidden -Command "(New-Object -ComObject WScript.Shell).SendKeys(\'{NUMLOCK}\')"')
				return
			end
			pcall(function()
				local EXT = 0x0001
				local UP = 0x0002
				local inputs = ffi.new("INPUT[2]")
				inputs[0].type = 1
				inputs[0].wVk = VK_NUMLOCK
				inputs[0].wScan = 0x45
				inputs[0].dwFlags = EXT
				inputs[1].type = 1
				inputs[1].wVk = VK_NUMLOCK
				inputs[1].wScan = 0x45
				inputs[1].dwFlags = EXT + UP
				user32.SendInput(2, inputs, ffi.sizeof(inputs[0]))
			end)
		end

		panel._qwertyLayoutW = qwertyMax > 0 and qwertyMax or panel._layoutW
		panel._keypadLayoutH = keypadMaxH > 0 and keypadMaxH or panel._layoutH
	end

	-- Key flash

	local function flashButton(btn)
		if not btn or not btn.getSkin or not btn.setSkin then
			return
		end
		local skin = btn:getSkin()
		if not skin or not skin.skinData or not skin.skinData.states then
			return
		end
		local states = skin.skinData.states
		if not states.pressed or not states.released then
			return
		end
		if btn._flashOrig then
			btn._flashUntil = (S._flashFrame or 0) + 10
			return
		end
		btn._flashOrig = states.released
		states.released = states.pressed
		btn:setSkin(skin)
		btn._flashUntil = (S._flashFrame or 0) + 10
		S._flashingButtons = S._flashingButtons or {}
		S._flashingButtons[btn] = true
	end

	local function unicodeChar(unicode)
		if type(unicode) == "number" then
			if unicode > 0 and unicode < 128 then
				return string.char(unicode)
			end
			if unicode > 0 and utf8 and utf8.char then
				local ok, ch = pcall(utf8.char, unicode)
				if ok then
					return ch
				end
			end
			return nil
		end
		if type(unicode) == "string" and unicode ~= "" then
			return unicode
		end
		return nil
	end

	local function isRightModifier(k)
		return k:find("right", 1, true)
			or k:sub(1, 1) == "r" and (k:find("shift", 1, true) or k:find("ctrl", 1, true) or k:find("control", 1, true) or k:find("alt", 1, true) or k:find("win", 1, true) or k:find("meta", 1, true))
			or k:find("_r", 1, true)
			or k:find("gr", 1, true)
	end

	local function modifierButton(map, k)
		local right = isRightModifier(k)
		if k:find("shift", 1, true) then
			return (right and map["shift_r"]) or map["shift"]
		end
		if k:find("caps", 1, true) or k:find("capital", 1, true) then
			return map["caps"]
		end
		if k:find("ctrl", 1, true) or k:find("control", 1, true) then
			return (right and map["ctrl_r"]) or map["ctrl"]
		end
		if k:find("alt", 1, true) then
			return (right and map["alt_r"]) or map["alt"]
		end
		if k:find("win", 1, true) or k:find("meta", 1, true) or k:find("super", 1, true) or k:find("gui", 1, true) then
			return (right and map["win_r"]) or map["win"]
		end
		return nil
	end

	local function isPageUp(k)
		local compact = k:gsub("[%s_%-]", "")
		return compact == "pageup" or compact == "pgup" or compact == "prior"
	end

	local function isPageDown(k)
		local compact = k:gsub("[%s_%-]", "")
		return compact == "pagedown" or compact == "pgdn" or compact == "pgdown" or compact == "next"
	end

	local function keypadKey(k)
		local digit = k:match("^%[(%d)%]$")
		if digit then
			return digit
		end
		if k == "[.]" then return "." end
		if k == "[+]" then return "+" end
		if k == "[*]" then return "*" end
		if k == "[/]" then return "/" end
		if k == "[-]" then return "-" end
		return nil
	end

	local function flashKey(keyName, unicode)
		local k = string.lower(tostring(keyName or ""))
		if isPageUp(k) then
			if S.nextButton then
				flashButton(S.nextButton)
			end
			local pg = S.qwertyKeyMap and (S.qwertyKeyMap["pgup"] or S.qwertyKeyMap["pageup"])
			if pg then
				flashButton(pg)
			end
			if app.pages and app.pages.next then
				app.pages.next()
			end
			return
		end
		if isPageDown(k) then
			if S.prevButton then
				flashButton(S.prevButton)
			end
			local pg = S.qwertyKeyMap and (S.qwertyKeyMap["pgdn"] or S.qwertyKeyMap["pagedown"])
			if pg then
				flashButton(pg)
			end
			if app.pages and app.pages.prev then
				app.pages.prev()
			end
			return
		end
		local kpDigit = keypadKey(k)
		if kpDigit and S.keypadKeyMap then
			local btn = S.keypadKeyMap[kpDigit] or S.keypadKeyMap[string.lower(kpDigit)]
			if btn then
				flashButton(btn)
				return
			end
		end

		if k == "enter" or k == "return" then
			local kpBtn = S.keypadEnterBtn or (S.keypadKeyMap and (S.keypadKeyMap["↩"] or S.keypadKeyMap["enter"]))
			if kpBtn then
				flashButton(kpBtn)
			end
			local mainEnter = S.qwertyKeyMap and (S.qwertyKeyMap["enter"] or S.qwertyKeyMap["return"])
			if mainEnter then
				flashButton(mainEnter)
			end
			return
		end
		if k == "space" then
			local kpSpace = S.keypadKeyMap and (S.keypadKeyMap["␣"] or S.keypadKeyMap["space"])
			if kpSpace then
				flashButton(kpSpace)
			end
		end
		if k == "backspace" then
			local kpBs = S.keypadKeyMap and S.keypadKeyMap["⌫"]
			if kpBs then
				flashButton(kpBs)
			end
		end
		local map = S.qwertyKeyMap
		if not map then
			return
		end
		local btn = map[k]
		if not btn then
			local ch = unicodeChar(unicode)
			if ch then
				btn = map[string.lower(ch)] or map[ch]
			end
		end
		if not btn then
			btn = modifierButton(map, k)
		end
		if btn then
			flashButton(btn)
		end
	end

	local function tickFlash()
		S._flashFrame = (S._flashFrame or 0) + 1
		local flashing = S._flashingButtons
		if not flashing then
			return
		end
		local frame = S._flashFrame
		for btn in pairs(flashing) do
			if not btn._flashUntil or frame >= btn._flashUntil then
				local skin = btn:getSkin()
				if skin and skin.skinData and skin.skinData.states and btn._flashOrig then
					skin.skinData.states.released = btn._flashOrig
					btn:setSkin(skin)
				end
				btn._flashOrig = nil
				btn._flashUntil = nil
				flashing[btn] = nil
			end
		end
	end

	return {
		lock = lockKeyboardInput,
		unlock = unlockKeyboardInput,
		isEnabled = isEnabled,
		isKeypadEnabled = isKeypadEnabled,
		scaleToWidth = scaleToWidth,
		applyVisibility = applyVisibility,
		applyKeypadVisibility = applyKeypadVisibility,
		toggle = toggle,
		toggleKeypad = toggleKeypad,
		panelHeight = panelHeight,
		setupPanel = setupPanel,
		flashKey = flashKey,
		tickFlash = tickFlash,
	}
end
