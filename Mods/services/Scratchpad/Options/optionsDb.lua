local DbOption = require("Options.DbOption")

return {
	showUpdates = DbOption.new():setValue(true):checkbox(),
	flashKeys = DbOption.new():setValue(true):checkbox(),
	ignoreAirframeCoords = DbOption.new():setValue(false):checkbox(),
	fontSize = DbOption.new():setValue(14):slider(DbOption.Range(10, 20)),
}
