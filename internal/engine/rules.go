package engine

type Rules struct {
	Rounds, StartingReputation int
	Houses, Classes, Heroines  map[string]string
	Abilities, Cards           map[string]Event
	SessionCatalog             map[string]Event
	Seats                      []Seat
	Board                      []Space
	Finale                     string
}

type Seat struct{ House, Class, Ability string }
type Space struct {
	ID, Name, Kind string
	Price          int
	Deck           []string
}

type Event struct {
	Title, Category, Heroine, Target string
	GlobalOrder, DrawWeight          int
	Requires                         Requirement
	Effects                          []Effect
	Choices                          []Choice
}

type Choice struct {
	ID, Label string
	Requires  Requirement
	Effects   []Effect
}

type Requirement struct {
	Reputation, Minimum int
	House, Class, Stat  string
}

type Effect struct {
	Type, ID, Stat         string
	Amount, Base, PerPoint int
	Turns                  *int
	Win, Lose              []Effect
}
