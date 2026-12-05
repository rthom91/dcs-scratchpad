local Scratchpad = {
	ChangeMode = 40101,
	ClearPage = 40102,
	InsertCoords = 40103,
}

return {
	keyCommands = {
		{
			down = Scratchpad.ChangeMode,
			name = _('Change Mode'),
			category = {_('General')},
			combos = {
				{ key = 'X', reformers = {'LCtrl', 'LShift'} }
			}
		},
		{
			down = Scratchpad.ClearPage,
			name = _('Clear Page'),
			category = {_('General')},
		},
		{
			down = Scratchpad.InsertCoords,
			name = _('Insert Coordinates'),
			category = {_('General')},
		},
	},
	axisCommands = {
	}
}
