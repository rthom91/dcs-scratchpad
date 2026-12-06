local DialogLoader = require("DialogLoader")
local Skin = require("Skin")
local lfs = require("lfs")

return function(app)
	local S = app.state
	local SIDEBAR_W = 36

	local function create()
		local bases = {
			lfs.writedir() .. "Scripts\\Scratchpad\\Dialogs\\",
			lfs.writedir() .. "Scripts\\Scratchpad\\",
		}
		local dlg, lastErr
		for i = 1, #bases do
			local path = bases[i] .. "SidebarWindow.dlg"
			local ok, result = pcall(DialogLoader.spawnDialogFromFile, path)
			if ok and result then
				dlg = result
				break
			end
			lastErr = result
		end
		if not dlg then
			error("Could not load SidebarWindow.dlg: " .. tostring(lastErr))
		end

		S.sidebar = dlg
		S.sidebar:setBounds(0, 0, SIDEBAR_W, 70)
		pcall(function() S.sidebar:setText("") end)
		pcall(function() S.sidebar:setHasCursor(true) end)
		pcall(function()
			local sk = S.sidebar:getSkin()
			if sk and sk.skinData and sk.skinData.params then
				sk.skinData.params.headerHeight = 0
				if sk.skinData.skins then
					sk.skinData.skins.header = nil
				end
				S.sidebar:setSkin(sk)
			end
		end)

		if S.sidebar.PagePrevButton then
			S.prevButton = S.sidebar.PagePrevButton
		end
		if S.sidebar.PageNextButton then
			S.nextButton = S.sidebar.PageNextButton
		end
		if S.sidebar.AddPageButton then
			S.addPageBtn = S.sidebar.AddPageButton
		end
		if S.sidebar.DeletePageButton then
			S.deletePageBtn = S.sidebar.DeletePageButton
		end
		if S.sidebar.HelpButton then
			S.helpBtn = S.sidebar.HelpButton
		end
		S.sidebar:setVisible(false)
	end

	local function layout(textH)
		local panel = S.sidebar
		if not panel or not S.window then
			return
		end
		local winX, winY = S.window:getPosition()
		local winW = S.window:getSize()
		local h = math.max(textH or 0, 70)
		panel:setBounds(winX + winW, winY + 20, SIDEBAR_W, h)
		panel:setVisible(not S.isHidden)
		local btnH = 28
		local gap = 4
		local y = 4
		if S.nextButton then
			S.nextButton:setBounds(2, y, SIDEBAR_W - 4, btnH)
			S.nextButton:setVisible(true)
		end
		if S.prevButton then
			S.prevButton:setBounds(2, y + btnH + gap, SIDEBAR_W - 4, btnH)
			S.prevButton:setVisible(true)
		end
		local y2 = y + (btnH + gap) * 2
		if S.addPageBtn then
			S.addPageBtn:setBounds(2, y2, SIDEBAR_W - 4, btnH)
			S.addPageBtn:setVisible(true)
		end
		if S.deletePageBtn then
			S.deletePageBtn:setBounds(2, y2 + btnH + gap, SIDEBAR_W - 4, btnH)
			S.deletePageBtn:setVisible(true)
		end
		local y3 = y2 + (btnH + gap) * 2
		if S.helpBtn then
			S.helpBtn:setBounds(2, y3, SIDEBAR_W - 4, btnH)
			S.helpBtn:setVisible(true)
		end
	end

	local function positionHelp()
		if not S.helpBox or not S.helpBox:getVisible() or not S.helpBtn or not S.sidebar then
			return
		end
		local sx, sy = S.sidebar:getPosition()
		local bx, by = S.helpBtn:getPosition()
		S.helpBox:setPosition((sx or 0) + (bx or 0) + SIDEBAR_W + 4, (sy or 0) + (by or 0))
	end

	local function createHelp()
		local helpSections = {
			{
				title = "Pages",
				items = {
					{ key = "← / →", desc = "next / previous page" },
					{ key = "P+", desc = "add page" },
					{ key = "P-", desc = "delete page" },
					{ key = "CLR", desc = "clear current page" },
					{ key = "Save", desc = "save current page" },
				},
			},
			{
				title = "Tools",
				items = {
					{ key = "Box", desc = "enable/disable coordinate crosshair" },
					{ key = "+L/L", desc = "insert coordinates from F10 map" },
					{ key = "+Brief", desc = "insert current mission briefing" },
					{ key = "NL", desc = "toggle numlock" },
					{ key = "ABC", desc = "show/hide keyboard" },
					{ key = "123", desc = "show/hide keypad" },
					{ key = "Ext", desc = "show/hide extension buttons" },
				},
			},
		}
		local Static = require("Static")
		local Window = require("Window")
		local helpRowH = 16
		local helpPad = 8
		local helpGap = 10
		local keyCharW = 8
		local maxKeyLen = 0
		local rowCount = 0
		for _, sec in ipairs(helpSections) do
			rowCount = rowCount + 1
			rowCount = rowCount + 1
			for _, item in ipairs(sec.items) do
				if #item.key > maxKeyLen then
					maxKeyLen = #item.key
				end
				rowCount = rowCount + 1
			end
			rowCount = rowCount + 1
		end
		local keyColW = maxKeyLen * keyCharW + 4
		local keyShift = math.floor(keyColW * 0.10 + 0.5)
		local descColW = 220
		local descShift = math.floor(descColW * 0.10 + 0.5)
		local helpW = helpPad * 2 + keyShift + keyColW + helpGap + descColW - descShift
		local helpH = rowCount * helpRowH + helpPad * 2
		local helpWin = Window.new(0, 0, helpW, helpH, "")
		pcall(function()
			helpWin:setText("")
			helpWin:setHasCursor(true)
			helpWin:setDraggable(false)
			helpWin:setResizable(false)
			if helpWin.setTransparentForUserInput then
				helpWin:setTransparentForUserInput(false)
			end
			if helpWin.setZOrder then
				helpWin:setZOrder(1000)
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
				helpWin:setSkin(sk)
			end
		end)

		local function addLabel(text, x, y, w)
			local st = Static.new(text)
			st:setBounds(x, y, w, helpRowH)
			helpWin:insertWidget(st)
			return st
		end

		local y = helpPad
		for _, sec in ipairs(helpSections) do
			addLabel(sec.title, helpPad, y, helpW - helpPad * 2)
			y = y + helpRowH
			y = y + helpRowH
			for _, item in ipairs(sec.items) do
				addLabel(item.key, helpPad + keyShift, y, keyColW)
				addLabel(item.desc, helpPad + keyShift + keyColW + helpGap - descShift, y, descColW)
				y = y + helpRowH
			end
			y = y + helpRowH
		end
		helpWin:setVisible(false)
		S.helpBox = helpWin

		if S.helpBtn then
			S.helpBtn:addMouseUpCallback(function()
				if not S.helpBox then
					return
				end
				local show = not S.helpBox:getVisible()
				S.helpBox:setVisible(show)
				if show then
					positionHelp()
				end
			end)
		end
	end

	local function wirePageButtons()
		local function refocus()
			if S.textarea and S.textarea.setFocused then
				S.textarea:setFocused(true)
			end
		end
		if S.prevButton then
			S.prevButton:addMouseUpCallback(function()
				app.pages.prev()
				refocus()
			end)
		end
		if S.nextButton then
			S.nextButton:addMouseUpCallback(function()
				app.pages.next()
				refocus()
			end)
		end
		if S.addPageBtn then
			S.addPageBtn:addMouseUpCallback(function()
				app.pages.add()
				refocus()
			end)
		end
		if S.deletePageBtn then
			S.deletePageBtn:addMouseUpCallback(function()
				app.pages.delete()
				refocus()
			end)
		end
	end

	local function show()
		if S.sidebar then
			S.sidebar:setVisible(true)
		end
	end

	local function hide()
		if S.sidebar then
			S.sidebar:setVisible(false)
		end
		if S.helpBox then
			S.helpBox:setVisible(false)
		end
	end

	local function dismissHelpIfOutside(x, y)
		if not S.helpBox or not S.helpBox:getVisible() then
			return
		end
		local hx, hy = S.helpBox:getPosition()
		local hw, hh = S.helpBox:getSize()
		local onHelp = x >= hx and x <= hx + hw and y >= hy and y <= hy + hh
		if not onHelp then
			S.helpBox:setVisible(false)
		end
	end

	return {
		create = create,
		layout = layout,
		createHelp = createHelp,
		positionHelp = positionHelp,
		wirePageButtons = wirePageButtons,
		show = show,
		hide = hide,
		dismissHelpIfOutside = dismissHelpIfOutside,
		width = SIDEBAR_W,
	}
end
