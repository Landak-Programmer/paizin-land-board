package store

// DefaultPlayerChoices contains the houses and classes defined for heroines.
func DefaultPlayerChoices() []PlayerChoice {
	return []PlayerChoice{
		{Category: "house", ID: "pahlawan", Name: "Pahlawan"},
		{Category: "house", ID: "panglima", Name: "Panglima"},
		{Category: "house", ID: "pendekar", Name: "Pendekar"},
		{Category: "house", ID: "pewira", Name: "Pewira"},
		{Category: "class", ID: "budi", Name: "Budi"},
		{Category: "class", ID: "usaha", Name: "Usaha"},
		{Category: "class", ID: "jaya", Name: "Jaya"},
		{Category: "class", ID: "maju", Name: "Maju"},
	}
}
