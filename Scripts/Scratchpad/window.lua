local Button = require("Button")
local DialogLoader = require("DialogLoader")
local dxgui = require("dxgui")
local lfs = require("lfs")
local Panel = require("Panel")
local Skin = require("Skin")

return function(app)
	local S = app.state
	app.sidebar = app.sidebar or require("Scratchpad.sidebar")(app)
	S.windowSkinHidden = Skin.windowSkinChatMin()

	local createScratchpadWindow, createCrosshairWindow
	local setVisible, handleResize, handleMove, updateCoordsMode
	local blur, show, hide, saveCurrentPage, updateSaveButton, flushSizeSave

	function setVisible(b)
		S.window:setVisible(b)
	end

	local function panelSize(panel)
		local w, h = panel:getSize()
		if panel._layoutW and (not w or w < panel._layoutW) then
			w = panel._layoutW
		end
		if panel._layoutH and (not h or h < panel._layoutH) then
			h = panel._layoutH
		end
		if panel._isKeyboard and app.keyboard and app.keyboard.panelHeight then
			local kh = app.keyboard.panelHeight(panel)
			if kh then
				h = kh
			end
		end
		return w, h
	end

	local function scaleKeyboardToWidth(width)
		if app.keyboard and app.keyboard.scaleToWidth then
			app.keyboard.scaleToWidth(width)
		end
	end

	local function layoutToolbar(width)
		width = width or 260
		local gap = 3
		local x = 0
		local function place(btn, w, y, useGap)
			if not btn then
				return
			end
			btn:setBounds(x, y or 0, w, 20)
			x = x + w + (useGap == nil and gap or useGap)
		end

		place(S.savePageBtn, 55)
		place(S.crosshairCheckbox, 20, 1)
		place(S.insertCoordsBtn, 44)
		place(S.briefingBtn, 60)
		place(S.clearPageBtn, 40)
		place(S.extensionsBtn, 36)

		local right = math.max(width, 420)
		local kpW = 40
		local abcW = 40
		local nlW = 32
		if S.keypadToggleBtn then
			S.keypadToggleBtn:setBounds(right - kpW, 0, kpW, 20)
		end
		if S.keyboardToggleBtn then
			S.keyboardToggleBtn:setBounds(right - kpW - gap - abcW, 0, abcW, 20)
		end
		if S.numLockButton then
			S.numLockButton:setBounds(right - kpW - gap - abcW - gap - nlW, 0, nlW, 20)
		end
	end

	local function keyboardEnabled()
		return app.keyboard and app.keyboard.isEnabled and app.keyboard.isEnabled()
	end

	local function keypadEnabled()
		return app.keyboard and app.keyboard.isKeypadEnabled and app.keyboard.isKeypadEnabled()
	end

	local function panelCountsForLayout(panel)
		if panel._isKeyboard and not (keyboardEnabled() or keypadEnabled()) then
			return false
		end
		if panel._extId and panel._extEnabled == false then
			return false
		end
		return true
	end

	local function applyKeyboardVisibility()
		if app.keyboard and app.keyboard.applyVisibility then
			app.keyboard.applyVisibility()
		end
	end

	local function applyKeypadVisibility()
		if app.keyboard and app.keyboard.applyKeypadVisibility then
			app.keyboard.applyKeypadVisibility()
		end
	end

	local function toggleKeyboard()
		if app.keyboard and app.keyboard.toggle then
			app.keyboard.toggle()
		end
		if S.window and not S.isHidden then
			S._preserveTextHeight = true
			handleResize(S.window)
			S._preserveTextHeight = false
		end
	end

	local function toggleKeypad()
		if app.keyboard and app.keyboard.toggleKeypad then
			app.keyboard.toggleKeypad()
		end
		if S.window and not S.isHidden then
			S._preserveTextHeight = true
			handleResize(S.window)
			S._preserveTextHeight = false
		end
	end

	local EDGE_PX = 8
	local MIN_W = 450
	local MIN_H = 240 -- Text area + toolbar
	local TITLE_H = 20
	local MIN_TEXT_H = 180 -- Text area

	local function visiblePanelsHeight()
		local total = 0
		for i = 1, #S.panels do
			local panel = S.panels[i]
			if panelCountsForLayout(panel) then
				local _, h = panelSize(panel)
				total = total + (h or 0)
			end
		end
		return total
	end

	local function minWindowHeight()
		return math.max(MIN_H, TITLE_H + MIN_TEXT_H + visiblePanelsHeight())
	end

	local function rememberGeom(x, y, w, h)
		S._winX, S._winY, S._winW, S._winH = x, y, w, h
	end

	local function hitResizeEdge(px, py, winX, winY, winW, winH)
		if px < winX - 2 or px > winX + winW + 2 or py < winY - 2 or py > winY + winH + 2 then
			return nil
		end
		local left = px - winX <= EDGE_PX
		local right = winX + winW - px <= EDGE_PX
		local top = py - winY <= EDGE_PX
		local bottom = winY + winH - py <= EDGE_PX
		if top and left then return "nw" end
		if top and right then return "ne" end
		if bottom and left then return "sw" end
		if bottom and right then return "se" end
		if top then return "n" end
		if bottom then return "s" end
		if left then return "w" end
		if right then return "e" end
		return nil
	end

	local function applyEdgeResize(self, x, y)
		local edge = S._edgeDrag
		if not edge then
			return x, y, self:getSize()
		end
		local w, h = S._anchorW, S._anchorH
		local minH = minWindowHeight()
		-- Use the window position the native system already moved to.
		-- Opposite edge stays locked, native clipResizeCursor handles screen bounds.
		if edge:find("n", 1, true) then
			local screenWidth, screenHeight = dxgui.GetScreenSize()
			-- Bottom is locked and must never pass the screen bottom
			local bottom = math.min(S._anchorBottom, screenHeight)
			h = bottom - y
			if h < minH then
				h = minH
				y = bottom - h
				if y < 0 then
					y = 0
					h = math.max(minH, bottom - y)
				end
			end
			if y + h > screenHeight then
				h = screenHeight - y
			end
		else
			y = S._anchorY
		end
		if edge:find("w", 1, true) then
			local screenWidth = select(1, dxgui.GetScreenSize())
			-- Right side is locked and must never pass the right boundary
			local right = math.min(S._anchorRight, screenWidth)
			w = right - x
			if w < MIN_W then
				w = MIN_W
				x = right - w
				if x < 0 then
					x = 0
					w = math.max(MIN_W, right - x)
				end
			end
			if x + w > screenWidth then
				w = screenWidth - x
			end
		else
			x = S._anchorX
		end
		if edge:find("s", 1, true) then
			local screenHeight = select(2, dxgui.GetScreenSize())
			local mouseY = y
			y = S._anchorY
			h = mouseY - S._anchorY
			if h < minH then
				h = minH
			end
			-- Bottom must never pass the bottom boundary
			if y + h > screenHeight then
				h = math.max(minH, screenHeight - y)
			end
		end
		if edge:find("e", 1, true) then
			local screenWidth = select(1, dxgui.GetScreenSize())
			local mouseX = x
			x = S._anchorX
			w = mouseX - S._anchorX
			if w < MIN_W then
				w = MIN_W
			end
			-- Right side must never pass the right boundary
			if x + w > screenWidth then
				w = math.max(MIN_W, screenWidth - x)
			end
		end
		-- Native clipResizeCursor only clips the cursor. setSize can still
		-- push the window past the boundary, especially after a min-height clamp.
		-- Shrink size only, do not move the locked opposite edge.
		local screenWidth, screenHeight = dxgui.GetScreenSize()
		if x < 0 then x = 0 end
		if y < 0 then y = 0 end
		if x + w > screenWidth then
			w = math.max(MIN_W, screenWidth - x)
		end
		if y + h > screenHeight then
			h = math.max(minH, screenHeight - y)
		end
		return x, y, w, h
	end

	local function applyOppositeEdgeLock(self, finalW, finalH)
		local x, y = self:getPosition()
		if S._edgeDrag then
			x, y = applyEdgeResize(self, x, y)
		elseif S._winX ~= nil and S._winW ~= nil and math.abs(x - S._winX) > 1 then
			x = S._winX + S._winW - finalW
		elseif S._winY ~= nil and S._winH ~= nil and math.abs(y - S._winY) > 1 then
			y = S._winY + S._winH - finalH
		end
		local screenWidth, screenHeight = dxgui.GetScreenSize()
		if x < 0 then x = 0 end
		if y < 0 then y = 0 end
		if x + finalW > screenWidth then x = screenWidth - finalW end
		if y + finalH > screenHeight then y = screenHeight - finalH end
		self:setPosition(x, y)
		return x, y
	end

	function handleResize(self)
		-- Scratchpad is only minimized, not destroyed. A size callback
		-- while hidden must not force the keyboard/toolbar visible.
		if S.isHidden and not S._layoutWhileHidden then
			return
		end

		local newWidth, newHeight = self:getSize()

		-- prevent too small size that cannot be properly interacted with anymore
		if newWidth < MIN_W then
			newWidth = MIN_W
		end

		local panelsHeight = visiblePanelsHeight()
		local minWinHeight = minWindowHeight()
		if newHeight < minWinHeight then
			newHeight = minWinHeight
		end

		local _, taH = S.textarea:getSize()
		local textH

		if S._preserveTextHeight and taH and taH >= MIN_TEXT_H then
			textH = taH
			newHeight = TITLE_H + textH + panelsHeight
		else
			textH = newHeight - TITLE_H - panelsHeight
			if textH < MIN_TEXT_H then
				newHeight = TITLE_H + MIN_TEXT_H + panelsHeight
				textH = MIN_TEXT_H
			end
		end

		S.textarea:setSize(newWidth, textH)
		app.sidebar.layout(textH)

		local y = textH
		for i = 1, #S.panels do
			local panel = S.panels[i]
			if panelCountsForLayout(panel) then
				local w, h = panelSize(panel)
				if panel == S.window.Box then
					w = newWidth
					h = 20
					layoutToolbar(newWidth)
				elseif panel._isKeyboard then
					w = newWidth
					scaleKeyboardToWidth(newWidth)
					h = select(2, panelSize(panel))
				end
				panel:setPosition(0, y)
				if w and h and w > 0 and h > 0 then
					panel:setSize(w, h)
				end
				panel:setVisible(not S.isHidden)
				y = y + (h or 0)
			else
				panel:setVisible(false)
			end
		end

		if newWidth < MIN_W then
			newWidth = MIN_W
		end
		local needH = TITLE_H + textH + panelsHeight
		if newHeight < needH then
			newHeight = needH
		end
		if newHeight < MIN_H then
			newHeight = MIN_H
			local extra = newHeight - TITLE_H - panelsHeight - textH
			if extra > 0 then
				textH = textH + extra
				S.textarea:setSize(newWidth, textH)
				app.sidebar.layout(textH)
			end
		end

		local x, y = self:getPosition()
		local screenWidth, screenHeight = dxgui.GetScreenSize()
		if S._edgeDrag and (S._edgeDrag:find("n", 1, true) or S._edgeDrag:find("s", 1, true)) then
			local maxH = screenHeight - y
			if newHeight > maxH then
				newHeight = math.max(minWindowHeight(), maxH)
			end
		end
		if S._edgeDrag and (S._edgeDrag:find("w", 1, true) or S._edgeDrag:find("e", 1, true)) then
			local maxW = screenWidth - x
			if newWidth > maxW then
				newWidth = math.max(MIN_W, maxW)
			end
		end
		self:setSize(newWidth, newHeight)
		if S._edgeDrag then
			-- keep the locked opposite edge in sync if we were clamped to minimum
			if S._edgeDrag:find("n", 1, true) then
				S._anchorBottom = math.min(S._anchorBottom, y + newHeight)
			end
			if S._edgeDrag:find("w", 1, true) then
				S._anchorRight = math.min(S._anchorRight, x + newWidth)
			end
		else
			x, y = applyOppositeEdgeLock(self, newWidth, newHeight)
		end
		rememberGeom(x, y, newWidth, newHeight)
		if S.extensionsBox and S.extensionsBox:getVisible() and S.extensionsBtn then
			local toolbar = S.window and S.window.Box
			local boxX, boxY = 0, 0
			if toolbar and toolbar.getPosition then
				boxX, boxY = toolbar:getPosition()
			end
			local bx, by = S.extensionsBtn:getPosition()
			S.extensionsBox:setPosition((x or 0) + (boxX or 0) + (bx or 0), (y or 0) + (boxY or 0) + (by or 0) + TITLE_H + 24)
		end
		app.sidebar.positionHelp()
		local prev = S.config.windowSize or {}
		if prev.w ~= newWidth or prev.h ~= newHeight then
			S.config.windowSize = {w = newWidth, h = newHeight}
			S._sizeDirty = true
			S._sizeSaveWait = 1
		end
	end

	local function clampToScreen(x, y, w, h)
		local screenWidth, screenHeight = dxgui.GetScreenSize()
		if x < 0 then x = 0 end
		if y < 0 then y = 0 end
		if x + w > screenWidth then x = screenWidth - w end
		if y + h > screenHeight then y = screenHeight - h end
		if x < 0 then x = 0 end
		if y < 0 then y = 0 end
		return x, y
	end

	function handleMove(self)
		local x, y = self:getPosition()
		local w, h = self:getSize()

		if S._edgeDrag then
			x, y, w, h = applyEdgeResize(self, x, y)
			x, y = clampToScreen(x, y, w, h)
			if S._inEdgeResize then
				self:setPosition(x, y)
				rememberGeom(x, y, w, h)
				app.sidebar.layout(select(2, S.textarea:getSize()))
				return
			end
			S._inEdgeResize = true
			self:setPosition(x, y)
			self:setSize(w, h)
			handleResize(self)
			-- handleResize may have changed the size; pull back inside the screen
			local rw, rh = self:getSize()
			local rx, ry = self:getPosition()
			local screenWidth, screenHeight = dxgui.GetScreenSize()
			rx, ry = clampToScreen(rx, ry, rw, rh)
			local needSize = false
			if rx + rw > screenWidth then
				rw = math.max(MIN_W, screenWidth - rx)
				needSize = true
			end
			if ry + rh > screenHeight then
				rh = math.max(minWindowHeight(), screenHeight - ry)
				needSize = true
			end
			if needSize then
				self:setSize(rw, rh)
			end
			self:setPosition(rx, ry)
			S._inEdgeResize = false
			if app.config.setPosition then
				app.config.setPosition({ x = x, y = y })
			end
			return
		end

		-- Always keep a move inside the simulator window.
		x, y = clampToScreen(x, y, w, h)

		self:setPosition(x, y)
		rememberGeom(x, y, w, h)
		app.sidebar.layout(select(2, S.textarea:getSize()))
		if S.extensionsBox and S.extensionsBox:getVisible() and S.extensionsBtn then
			local toolbar = S.window and S.window.Box
			local boxX, boxY = 0, 0
			if toolbar and toolbar.getPosition then
				boxX, boxY = toolbar:getPosition()
			end
			local bx, by = S.extensionsBtn:getPosition()
			S.extensionsBox:setPosition((x or 0) + (boxX or 0) + (bx or 0), (y or 0) + (boxY or 0) + (by or 0) + TITLE_H + 24)
		end
		app.sidebar.positionHelp()
		if app.config.setPosition then
			app.config.setPosition({ x = x, y = y })
		end
	end

	function updateCoordsMode()
		local canInsert = S.inMission and Export.LoIsOwnshipExportAllowed()
		if S.crosshairCheckbox then
			S.crosshairCheckbox:setVisible(true)
		end
		if S.insertCoordsBtn then
			S.insertCoordsBtn:setVisible(true)
		end
		if S.crosshairWindow then
			S.crosshairWindow:setVisible(canInsert and S.crosshairCheckbox and S.crosshairCheckbox:getState())
		end
	end

	local function clearPendingNewline()
		S._expectNewlineFrom = nil
		S._expectNewlineFrames = nil
	end

	local function rememberCaret()
		if not S.textarea or S.isHidden or S._expectNewlineFrom ~= nil then
			return
		end
		local line, col = S.textarea:getSelectionNew()
		S._stableLine = line
		S._stableCol = col
	end

	local function flushPendingNewline()
		if S._expectNewlineFrom == nil then
			rememberCaret()
			return
		end
		if not S.textarea then
			return
		end
		local line = S.textarea:getSelectionNew()
		if line ~= nil and line > S._expectNewlineFrom then
			clearPendingNewline()
			rememberCaret()
			return
		end
		S._expectNewlineFrames = (S._expectNewlineFrames or 1) - 1
		if S._expectNewlineFrames > 0 then
			return
		end
		clearPendingNewline()
		app.text.Text.new():insertNewline()
		updateSaveButton(true)
		rememberCaret()
	end

	function updateSaveButton(force)
		if not S.savePageBtn or not S.textarea then
			return
		end
		if not force then
			S._saveBtnTicks = (S._saveBtnTicks or 0) + 1
			if S._saveBtnTicks < 8 then
				return
			end
			S._saveBtnTicks = 0
		end
		local current = S.textarea:getText() or ""
		local dirty = (S.lastSavedText ~= current)
		local label = dirty and "Save" or "Saved"
		if S._saveBtnLabel ~= label then
			S.savePageBtn:setText(label)
			S._saveBtnLabel = label
		end
	end

	function flushSizeSave()
		if not S._sizeDirty then
			return
		end
		S._sizeSaveWait = (S._sizeSaveWait or 0) - 1
		if S._sizeSaveWait > 0 then
			return
		end
		S._sizeDirty = false
		app.config.save()
	end

	function saveCurrentPage()
		if not S.textarea then
			return
		end
		local text = S.textarea:getText()
		app.pages.save(S.currentPage, text, true)
		S.lastSavedText = text
		S._saveBtnTicks = 8
		updateSaveButton(true)
	end

	function blur()
		-- Unfocus only
		if S.textarea then
			S.textarea:setFocused(false)
		end
		app.keyboard.unlock()
		updateSaveButton(true)
	end

	function show()
		if S.window == nil then
			local status, err = pcall(createScratchpadWindow)
			if not status then
				net.log("[Scratchpad] Error creating window: " .. tostring(err))
				return
			end
		end

		if S.window == nil then
			return
		end

		S.window:setVisible(true)
		S.window:setSkin(S.windowDefaultSkin)
		S.textarea:setVisible(true)
		S.window:setHasCursor(true)
		S.isHidden = false
		for _, panel in pairs(S.panels) do
			if panel._isKeyboard then
				panel:setVisible(keyboardEnabled() or keypadEnabled())
			else
				panel:setVisible(true)
			end
		end
		applyKeyboardVisibility()
		applyKeypadVisibility()

		updateCoordsMode()
		if S.insertCoordsBtn then
			S.insertCoordsBtn:setVisible(true)
		end
		if S.crosshairCheckbox then
			S.crosshairCheckbox:setVisible(true)
		end
		app.sidebar.show()
		handleResize(S.window)
	end

	function hide()
		-- Cannot simply hide the window, as this would destroy it
		-- window.setVisible(false)
		S.isHidden = true
		S._edgeDrag = nil
		S._inEdgeResize = nil

		S.window:setSkin(S.windowSkinHidden)
		S.textarea:setVisible(false)
		S.window:setHasCursor(false)
		for _, panel in pairs(S.panels) do
			panel:setVisible(false)
		end
		app.sidebar.hide()
		if S.extensionsBox then
			S.extensionsBox:setVisible(false)
		end

		saveCurrentPage()
		blur()

		if S.crosshairWindow then
			S.crosshairWindow:setVisible(false)
		end

		if app.config.setPosition then
			local px, py = S.window:getPosition()
			app.config.setPosition({ x = px, y = py })
		end
		if S._sizeDirty then
			S._sizeDirty = false
			S._sizeSaveWait = 0
			app.config.save()
		end
	end

	local function spawnDialog(filename)
		local bases = {
			lfs.writedir() .. "Scripts\\Scratchpad\\Dialogs\\",
			lfs.writedir() .. "Scripts\\Scratchpad\\",
		}
		local lastErr
		for i = 1, #bases do
			local path = bases[i] .. filename
			local ok, dlg = pcall(DialogLoader.spawnDialogFromFile, path)
			if ok and dlg then
				app.log("Loaded dialog " .. path)
				return dlg
			end
			lastErr = dlg
		end
		error("Could not load " .. filename .. ": " .. tostring(lastErr))
	end

	function createCrosshairWindow()
		if S.crosshairWindow ~= nil then
			return
		end

		S.crosshairWindow = spawnDialog("CrosshairWindow.dlg")

		local screenWidth, screenHeight = dxgui.GetScreenSize()
		local x = screenWidth / 2 - 4
		local y = screenHeight / 2 - 4
		S.crosshairWindow:setBounds(math.floor(x), math.floor(y), 8, 8)

		app.log("Crosshair window created.")
	end

	local function applyFontSize()
		if not S.textarea or not S.config then
			return
		end
		local fs = S.config.fontSize
		local skin = S.textarea:getSkin()
		if skin and skin.skinData and skin.skinData.states
			and skin.skinData.states.released
			and skin.skinData.states.released[1]
			and skin.skinData.states.released[1].text then
			skin.skinData.states.released[1].text.fontSize = fs
			S.textarea:setSkin(skin)
		end
	end

	function createScratchpadWindow()
		if S.window ~= nil then
			return
		end

		createCrosshairWindow()
		S.window = spawnDialog("ScratchpadWindow.dlg")
		S.windowDefaultSkin = S.window:getSkin()
		-- Native resize-cursor clipping (helps bottom/side edges). Custom edge path still clamps in applyEdgeResize.
		pcall(function()
			S.window:setClipResizeCursor(true)
		end)
		S.textarea = S.window.ScratchpadEditBox
		local box = S.window.Box
		S.crosshairCheckbox = box.ScratchpadCrosshairCheckBox
		S.insertCoordsBtn = box.ScratchpadInsertCoordsButton
		if S.insertCoordsBtn and S.insertCoordsBtn.setText then
			S.insertCoordsBtn:setText("+L/L")
		end
		S.savePageBtn = box.SaveButton
		S.clearPageBtn = box.ClearButton
		S.briefingBtn = box.BriefingButton
		S.numLockButton = box.NumLockButton
		S.keyboardToggleBtn = box.KeyboardButton
		S.keypadToggleBtn = box.KeypadButton
		S.extensionsBtn = box.ExtensionsButton
		S.prevButton = box.ScratchpadPrevButton
		S.nextButton = box.ScratchpadNextButton

		app.sidebar.create()
		local prevButton = S.prevButton
		local nextButton = S.nextButton
		if box.ScratchpadPrevButton then
			box.ScratchpadPrevButton:setVisible(false)
		end
		if box.ScratchpadNextButton then
			box.ScratchpadNextButton:setVisible(false)
		end

		box._layoutW = 260
		box._layoutH = 20
		box:setBounds(0, 0, 260, 20)
		table.insert(S.panels, box)

		applyFontSize()

		S.textarea:addFocusCallback(
			function(self)
				if self:getFocused() then
					app.keyboard.lock()
					updateSaveButton(true)
				else
					blur()
				end
			end
		)

		function S.textarea:onChange()
			updateSaveButton(true)
		end
		S.textarea:addKeyDownCallback(function(self, keyName, unicode)
			if S.config and S.config.flashKeys and app.keyboard and app.keyboard.flashKey then
				app.keyboard.flashKey(keyName, unicode)
			end
			if keyName == "escape" then
				clearPendingNewline()
				blur()
				return
			end
			local k = string.lower(tostring(keyName or ""))
			local isEnter = k:find("return", 1, true) or k:find("enter", 1, true)
			if not isEnter then
				clearPendingNewline()
				return
			end
			local line, col = self:getSelectionNew()
			local idleAtCol0 = (col == 0 and S._stableCol == 0 and S._stableLine == line)
			if col ~= 0 or idleAtCol0 then
				S._expectNewlineFrom = line
				S._expectNewlineFrames = 3
			end
		end)

		-- setup button and checkbox callbacks
		S.crosshairCheckbox:addChangeCallback(
			function(self)
				updateCoordsMode()
			end
		)
		local function tryInsertCoords()
			if not S.crosshairCheckbox or not S.crosshairCheckbox:getState() then
				app.text.Text.new():insertTop("Crosshair not enabled.")
				updateSaveButton(true)
				return
			end
			local unit = DCS.getPlayerUnitType and DCS.getPlayerUnitType() or ""
			if unit == "" then
				app.text.Text.new():insertTop("No module detected. Please load into an aircraft.")
				updateSaveButton(true)
				return
			end
			app.coords.insert()
		end
		S.insertCoordsBtn:addMouseUpCallback(function()
			tryInsertCoords()
		end)

		prevButton:setVisible(true)
		nextButton:setVisible(true)
		app.sidebar.wirePageButtons()

		-- add extensions
		local buttonSkin = prevButton:getSkin()

		app.sidebar.createHelp()

		local function clearPage()
			if S.textarea then
				S.textarea:setText("")
				updateSaveButton(true)
			end
		end
		if S.clearPageBtn then
			S.clearPageBtn:addMouseUpCallback(function()
				clearPage()
			end)
		end

		if S.numLockButton then
			S.numLockButton:addMouseUpCallback(function()
				if _G.ScratchpadToggleNumLock then
					_G.ScratchpadToggleNumLock()
				end
			end)
		end

		if S.briefingBtn then
			S.briefingBtn:addMouseUpCallback(function()
				local desc = DCS.getMissionDescription and DCS.getMissionDescription() or ""
				if desc == "" then
					app.text.Text.new():insertTop("Mission briefing missing or not available.")
					updateSaveButton(true)
					return
				end
				app.text.Text.new():insertTop(desc)
			end)
		end

		if S.savePageBtn then
			S.savePageBtn:addMouseUpCallback(function()
				saveCurrentPage()
			end)
		end

		layoutToolbar(420)

		for extid, container in pairs(S.extensions) do
			local panel = Panel.new()
			local panelWidth = 0
			local panelHeight = 0
			for idx, child in pairs(container.children) do
				if type(child) == "table" and child.x and child.w then
					if child.x + child.w > panelWidth then
						panelWidth = child.x + child.w
					end
					if child.y and child.h and child.y + child.h > panelHeight then
						panelHeight = child.y + child.h
					end

					local button = Button.new(child.title)
					button:setBounds(child.x, child.y, child.w, child.h)
					button:setSkin(buttonSkin)
					if child.tooltip and button.setTooltipText then
						button:setTooltipText(child.tooltip)
					end
					-- Store base font size for later adjustment
					local sk = button:getSkin()
					if sk and sk.skinData and sk.skinData.states and sk.skinData.states.released and sk.skinData.states.released[1] and sk.skinData.states.released[1].text then
						child._baseFontSize = sk.skinData.states.released[1].text.fontSize or 14
					else
						child._baseFontSize = 14
					end
					-- Needs to be mouse up for the refocus of the textarea to work
					button:addMouseUpCallback(function(self)
						child.onClick(app.text.Text.new())
					end)
					container.children[idx].button = button
					panel:insertWidget(button)
				end
			end
			if container.children._minW and container.children._minW > panelWidth then
				panelWidth = container.children._minW
			end
			panel._layoutW = panelWidth
			panel._layoutH = panelHeight
			panel._scaleChildren = container.children
			panel:setBounds(0, 0, panelWidth, panelHeight)
			panel._extId = extid

			local name = tostring(extid or "")
			if string.find(string.lower(name), "qwerty", 1, true) then
				if app.keyboard and app.keyboard.setupPanel then
					app.keyboard.setupPanel(panel, container)
				end
			end

			S.window:insertWidget(panel)
			table.insert(S.panels, panel)
		end

		if S.keyboardPanel then
			if S.keyboardToggleBtn then
				S.keyboardToggleBtn:addMouseUpCallback(function()
					toggleKeyboard()
				end)
				S.keyboardToggleBtn:setVisible(true)
			end
			if S.keypadToggleBtn then
				S.keypadToggleBtn:addMouseUpCallback(function()
					toggleKeypad()
				end)
				S.keypadToggleBtn:setVisible(true)
			end
		else
			if S.keyboardToggleBtn then S.keyboardToggleBtn:setVisible(false) end
			if S.keypadToggleBtn then S.keypadToggleBtn:setVisible(false) end
		end

		applyKeyboardVisibility()
		applyKeypadVisibility()

		local extIgnore = {
			["ns430"] = true,
		}
		if not S.config.extensionsHidden then
			S.config.extensionsHidden = {}
		end
		local extList = {}
		for _, panel in ipairs(S.panels) do
			if panel._extId and not panel._isKeyboard then
				local label = tostring(panel._extId):gsub("%.lua$", "")
				local ignored = extIgnore[panel._extId] or extIgnore[label] or extIgnore[label .. ".lua"]
				if ignored then
					S.config.extensionsHidden[panel._extId] = true
				elseif not S.config.extensionsHidden[panel._extId] then
					table.insert(extList, { id = panel._extId, label = label, panel = panel })
				end
			end
		end
		table.sort(extList, function(a, b) return a.label < b.label end)
		if next(S.config.extensionsHidden) then
			app.config.save()
		end

		if #extList > 0 then
			local CheckBox = require("CheckBox")
			local Window = require("Window")
			if not S.config.extensionsEnabled then
				S.config.extensionsEnabled = {}
			end

			local rowH = 24
			local boxW = 200
			local boxH = #extList * rowH + 8
			local extWin = Window.new(0, 0, boxW, boxH, "")
			pcall(function()
				extWin:setText("")
				extWin:setHasCursor(true)
				extWin:setDraggable(false)
				extWin:setResizable(false)
				if extWin.setTransparentForUserInput then
					extWin:setTransparentForUserInput(false)
				end
				if extWin.setZOrder then
					extWin:setZOrder(1000)
				end
				local sk = Skin.windowSkin and Skin.windowSkin()
				if not sk and S.window and S.window.getSkin then
					sk = S.window:getSkin()
				end
				if sk and sk.skinData then
					if sk.skinData.params then
						sk.skinData.params.headerHeight = 0
					end
					if sk.skinData.skins then
						sk.skinData.skins.header = nil
					end
					local released = sk.skinData.states and sk.skinData.states.released and sk.skinData.states.released[1]
					if released then
						local Bkg = require("Bkg")
						released.bkg = Bkg.solid("0x202020ff")
					end
					extWin:setSkin(sk)
				end
			end)
			for i, item in ipairs(extList) do
				local enabled = S.config.extensionsEnabled[item.id]
				if enabled == nil then
					enabled = true
				end
				item.panel._extEnabled = enabled

				local cb = CheckBox.new(item.label)
				cb:setBounds(4, 4 + (i - 1) * rowH, boxW - 8, rowH - 2)
				pcall(function()
					local sk = Skin.getSkin("checkBoxSkin")
					if not sk then
						sk = buttonSkin
					end
					if sk then
						cb:setSkin(sk)
					end
				end)
				cb:setState(enabled)
				cb:addChangeCallback(function(self)
					local on = self:getState()
					item.panel._extEnabled = on
					S.config.extensionsEnabled[item.id] = on
					app.config.save()
					if S.window and not S.isHidden then
						S._preserveTextHeight = true
						handleResize(S.window)
						S._preserveTextHeight = false
					end
				end)
				extWin:insertWidget(cb)
			end
			extWin:setVisible(false)
			S.extensionsBox = extWin

			if S.extensionsBtn then
				S.extensionsBtn:addMouseUpCallback(function()
					if not S.extensionsBox then
						return
					end
					local show = not S.extensionsBox:getVisible()
					if show then
						local winX, winY = S.window:getPosition()
						local toolbar = S.window and S.window.Box
						local boxX, boxY = 0, 0
						if toolbar and toolbar.getPosition then
							boxX, boxY = toolbar:getPosition()
						end
						local bx, by = S.extensionsBtn and S.extensionsBtn:getPosition() or 0, 0
						S.extensionsBox:setPosition((winX or 0) + (boxX or 0) + (bx or 0), (winY or 0) + (boxY or 0) + (by or 0) + TITLE_H + 24)
					end
					S.extensionsBox:setVisible(show)
				end)
			end
			layoutToolbar(420)
		end

		if S.window.Box then
			if S.window.Box.setZIndex then
				S.window.Box:setZIndex(50)
			end
			prevButton:setVisible(true)
			nextButton:setVisible(true)
		end

		require("Scratchpad.hotkeys")(app, {
			show = show,
			hide = hide,
			clearPage = clearPage,
			tryInsertCoords = tryInsertCoords,
		})

		S.window:addSizeCallback(handleResize)
		S.window:addPositionCallback(handleMove)

		-- remove the focus from the textarea when clicking outside of the Scratchpad
		dxgui.AddMouseCallback("down", function(x, y)
			if S.isHidden or not S.window then
				return
			end
			local winX, winY, winW, winH = S.window:getBounds()
			local edge = hitResizeEdge(x, y, winX, winY, winW, winH)
			if edge then
				S._edgeDrag = edge
				S._anchorX = winX
				S._anchorY = winY
				S._anchorW = winW
				S._anchorH = winH
				S._anchorRight = winX + winW
				S._anchorBottom = winY + winH
				return
			end
			S._edgeDrag = nil
			S._inEdgeResize = nil
			if x < winX or x > (winX + winW) or y < winY or y > (winY + winH) then
				blur()
				if S.extensionsBox and S.extensionsBox:getVisible() then
					local ex, ey = S.extensionsBox:getPosition()
					local ew, eh = S.extensionsBox:getSize()
					local onBox = x >= ex and x <= ex + ew and y >= ey and y <= ey + eh
					if not onBox then
						S.extensionsBox:setVisible(false)
					end
				end
				app.sidebar.dismissHelpIfOutside(x, y)
			end
		end)
		pcall(function()
			dxgui.AddMouseCallback("up", function()
				S._edgeDrag = nil
				S._inEdgeResize = nil
			end)
		end)

		-- setup window
		local pos = app.config.getPosition and app.config.getPosition()
		if not pos or not pos.x or not pos.y then
			pos = { x = 200, y = 200 }
		end
		local winW = (S.config and S.config.windowSize and S.config.windowSize.w) or 450
		local winH = (S.config and S.config.windowSize and S.config.windowSize.h) or 200
		S.window:setBounds(pos.x, pos.y, winW, winH)
		rememberGeom(pos.x, pos.y, winW, winH)
		S.window:setVisible(true)
		S._layoutWhileHidden = true
		handleResize(S.window)
		S._layoutWhileHidden = false
		handleMove(S.window)
		app.pages.next()
		hide()

		app.log("Scratchpad window created.")
	end

	local function tickKeyFlash()
		if app.keyboard and app.keyboard.tickFlash then
			app.keyboard.tickFlash()
		end
	end

	return {
		create = createScratchpadWindow,
		show = show,
		hide = hide,
		blur = blur,
		save = saveCurrentPage,
		updateSaveButton = updateSaveButton,
		flushSizeSave = flushSizeSave,
		flushPendingNewline = flushPendingNewline,
		tickKeyFlash = tickKeyFlash,
		setVisible = setVisible,
		updateCoordsMode = updateCoordsMode,
		handleResize = handleResize,
		handleMove = handleMove,
		applyFontSize = applyFontSize,
	}
end
