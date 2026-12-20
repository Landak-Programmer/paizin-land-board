package store

// DefaultPlayerChoices contains the houses and classes defined for heroines.
func DefaultPlayerChoices() []PlayerChoice {
	return []PlayerChoice{
		{Category: "ability", ID: "the-scholar", Name: "The Scholar"},
		{Category: "ability", ID: "the-athlete", Name: "The Athlete"},
		{Category: "ability", ID: "high-roller", Name: "High Roller"},
		{Category: "ability", ID: "one-and-only", Name: "One and Only"},
		{Category: "ability", ID: "social-butterfly", Name: "Social Butterfly"},
		{Category: "ability", ID: "rich-kid", Name: "Rich Kid"},
		{Category: "ability", ID: "king-of-the-hill", Name: "King of the Hill"},
		{Category: "ability", ID: "school-bully", Name: "School Bully"},
		{Category: "ability", ID: "comeback-kid", Name: "Comeback Kid"},
		{Category: "ability", ID: "teachers-pet", Name: "Teacher’s Pet"},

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
