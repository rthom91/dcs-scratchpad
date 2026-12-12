local DialogLoader = require("DialogLoader")
local Skin = require("Skin")
local dxgui = require("dxgui")
local lfs = require("lfs")

return function(app)
	local S = app.state
	local SIDEBAR_W = 36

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
				return dlg
			end
			lastErr = dlg
		end
		error("Could not load " .. filename .. ": " .. tostring(lastErr))
	end

	local function stripChrome(win, solid)
		if not win then
			return
		end
		pcall(function() win:setText("") end)
		pcall(function() win:setHasCursor(true) end)
		pcall(function()
			local sk = win:getSkin()
			if not sk and Skin.windowSkin then
				sk = Skin.windowSkin()
			end
			if not sk or not sk.skinData then
				return
			end
			if sk.skinData.params then
				sk.skinData.params.headerHeight = 0
			end
			if sk.skinData.skins then
				sk.skinData.skins.header = nil
			end
			if solid then
				local released = sk.skinData.states and sk.skinData.states.released and sk.skinData.states.released[1]
				if released then
					local Bkg = require("Bkg")
					released.bkg = Bkg.solid("0x202020ff")
				end
			end
			win:setSkin(sk)
		end)
	end

	local function create()
		local dlg = spawnDialog("SidebarWindow.dlg")
		S.sidebar = dlg
		S.sidebar:setBounds(0, 0, SIDEBAR_W, 70)
		stripChrome(S.sidebar)

		local map = {
			{ widget = "PagePrevButton", field = "prevButton" },
			{ widget = "PageNextButton", field = "nextButton" },
			{ widget = "AddPageButton", field = "addPageBtn" },
			{ widget = "DeletePageButton", field = "deletePageBtn" },
			{ widget = "ReloadPagesButton", field = "reloadPagesBtn" },
			{ widget = "HelpButton", field = "helpBtn" },
		}
		for _, item in ipairs(map) do
			if S.sidebar[item.widget] then
				S[item.field] = S.sidebar[item.widget]
			end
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
		local screenWidth, screenHeight = dxgui.GetScreenSize()
		local sx = winX + winW
		local sy = winY + 20
		-- Keep the sidebar inside the simulator window
		if sx + SIDEBAR_W > screenWidth then
			sx = screenWidth - SIDEBAR_W
		end
		if sx < 0 then sx = 0 end
		if sy < 0 then sy = 0 end
		if sy + h > screenHeight then
			h = math.max(70, screenHeight - sy)
		end
		panel:setBounds(sx, sy, SIDEBAR_W, h)
		panel:setVisible(not S.isHidden)

		local btnH = 28
		local gap = 4
		local step = btnH + gap
		local buttons = {
			{ btn = S.nextButton, slot = 0 },
			{ btn = S.prevButton, slot = 1 },
			{ btn = S.addPageBtn, slot = 2 },
			{ btn = S.deletePageBtn, slot = 3 },
			{ btn = S.reloadPagesBtn, slot = 4 },
			{ btn = S.helpBtn, slot = 5 },
		}
		for _, item in ipairs(buttons) do
			if item.btn then
				item.btn:setBounds(2, 4 + item.slot * step, SIDEBAR_W - 4, btnH)
				item.btn:setVisible(true)
			end
		end
	end

	local function positionHelp()
		if not S.helpBox or not S.helpBox:getVisible() or not S.helpBtn or not S.sidebar then
			return
		end
		local sx, sy = S.sidebar:getPosition()
		local bx, by = S.helpBtn:getPosition()
		local hx = (sx or 0) + (bx or 0) + SIDEBAR_W + 4
		local hy = (sy or 0) + (by or 0)
		local screenWidth = select(1, dxgui.GetScreenSize())
		local hw = S.helpBox:getSize()
		if hx + (hw or 0) > screenWidth then
			hx = math.max(0, screenWidth - (hw or 0))
		end
		S.helpBox:setPosition(hx, hy)
	end

	local function createHelp()
		local helpSections = {
			{
				title = "Pages",
				items = {
					{ key = "← / →", desc = "next / previous page" },
					{ key = "P+", desc = "add page" },
					{ key = "P-", desc = "delete page" },
					{ key = "↻", desc = "reload pages from directory" },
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
			rowCount = rowCount + 2 -- title + blank
			for _, item in ipairs(sec.items) do
				if #item.key > maxKeyLen then
					maxKeyLen = #item.key
				end
				rowCount = rowCount + 1
			end
			rowCount = rowCount + 1 -- blank after section
		end
		local keyColW = maxKeyLen * keyCharW + 4
		local keyShift = math.floor(keyColW * 0.10 + 0.5)
		local descColW = 220
		local descShift = math.floor(descColW * 0.10 + 0.5)
		local helpW = helpPad * 2 + keyShift + keyColW + helpGap + descColW - descShift
		local helpH = rowCount * helpRowH + helpPad * 2
		local helpWin = Window.new(0, 0, helpW, helpH, "")
		pcall(function()
			helpWin:setDraggable(false)
			helpWin:setResizable(false)
			if helpWin.setTransparentForUserInput then
				helpWin:setTransparentForUserInput(false)
			end
			if helpWin.setZOrder then
				helpWin:setZOrder(1000)
			end
		end)
		stripChrome(helpWin, true)

		local function addLabel(text, x, y, w)
			local st = Static.new(text)
			st:setBounds(x, y, w, helpRowH)
			helpWin:insertWidget(st)
		end

		local y = helpPad
		for _, sec in ipairs(helpSections) do
			addLabel(sec.title, helpPad, y, helpW - helpPad * 2)
			y = y + helpRowH * 2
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
		local actions = {
			{ btn = S.prevButton, fn = function() app.pages.prev() end },
			{ btn = S.nextButton, fn = function() app.pages.next() end },
			{ btn = S.addPageBtn, fn = function() app.pages.add() end },
			{ btn = S.deletePageBtn, fn = function() app.pages.delete() end },
			{ btn = S.reloadPagesBtn, fn = function() app.pages.reload() end },
		}
		for _, item in ipairs(actions) do
			if item.btn then
				item.btn:addMouseUpCallback(function()
					item.fn()
					refocus()
				end)
			end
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
		if x < hx or x > hx + hw or y < hy or y > hy + hh then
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
