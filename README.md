# DCS Scratchpad

Resizable and movable DCS World in-game Scratchpad for quick persistent notes - especially useful in VR.

## Installation

Copy `Mods` and `Scripts` folders into Saved Games\DCS\ directory. Or delete and replace `Scratchpad` folders if updating.

## Usage

- Toggle the scratchpad with `Ctrl+Shift+X` (default)
- Use `Esc` to unfocus the text field while keeping the scratchpad open
- Page controls (← / → / P+ / P-) sit on the sidebar next to the window
- `?` opens the help legend

## Settings

Scratchpad options live in the DCS plugin options tab (Special → Scratchpad):

- **Show updates** - check for updates on DCS main menu load
- **Flash keys while typing** - highlight virtual keys when you type on the physical keyboard
- **Ignore airframe coordinates** - show all coordinate formats instead of the airframe-specific set
- **Font size** - textarea font size (10-20 pixels)

Window position and size, plus keyboard/keypad visibility, are saved automatically to `Saved Games\DCS\Config\ScratchpadConfig.lua`.

## Hotkeys

Bindable commands are found in the 'Scratchpad' category on the native Controls option page.

| Command | Default | Action |
| --- | --- | --- |
| Change Mode | Ctrl+Shift+X | Show / hide the scratchpad |
| Clear Page | (none) | Clear the current page |
| Insert Coordinates | (none) | Insert F10 map coordinates |

**Note:** Only keyboard hotkeys are supported. Joystick and mouse binds are ignored.

## Scratchpad Content

Pages are stored as `.txt` files in `Saved Games\DCS\Scratchpad\pages\`. On first load Scratchpad creates `0001.txt`.

- Switch pages with the sidebar arrows or by adding/deleting pages (P+/P-)
- Extension pages live under `Scratchpad\ext\` and are inserted into the page cycle
- Files over 1 MB are ignored

You can edit the text files outside DCS. Reload total pages by restarting DCS or clicking `P+/P-`.

## Insert Coordinates from F10 map

Available in single player, or on multiplayer servers with **Allow Player Export** enabled.

1. Enable the **Box** checkbox
2. A white dot appears at the center of the screen
3. Open the F10 map and center the dot on the location
4. Click **+L/L**

Coordinates are formatted for the currently loaded airframe `(units.lua)`. If airframe is unsupported, all formats are shown. The line is inserted below the cursor.

## Extensions

Scratchpad supports extensions. Examples live in `Scripts\Scratchpad\Extensions\Disabled\`. To enable, move the `.lua` file into `Scripts\Scratchpad\Extensions\`.

Use the **Ext** button to show or hide loaded extension panels.

### Extension API

```lua
-- Log to Saved Games\DCS\Logs\Scratchpad.log
log(text)

-- Format coordinates are "DMS", "DDM", "DD", "MGRS", or "METRIC".
-- isLat is true for latitude. opts may include precision, lonDegreesWidth, showNegative.
formatCoord(format, isLat, d, opts)

-- Called whenever the user inserts coordinates via +L/L.
addCoordinateListener(function(text, lat, lon, alt) end)

-- Add a button relative to the extension panel.
addButton(left, top, width, height, title, onClick, tooltip)

-- Page helpers
switchPage(path)       -- switch to a native page; no arg returns the current path
switchExtPage(path)    -- switch to (or create) an extension page
prevPage()
nextPage()
getSelection()         -- selection offsets into the current text
getTextarea()          -- raw textarea widget
isHidden()             -- true when the scratchpad is minimized
```

The `text` object passed to listeners and button callbacks supports:

```lua
text:getText()
text:setText(text)
text:insert(text)          -- insert at the caret / replace selection
text:insertBelow(text)
text:insertTop(text)
text:insertBottom(text)
text:insertNewline()
text:deleteBackward()
text:deleteForward()
```

## Kudos

- to [DCS-SimpleRadioStandalone](https://github.com/ciribob/DCS-SimpleRadioStandalone) which acted as a good reference of how to set up a simple window in DCS
