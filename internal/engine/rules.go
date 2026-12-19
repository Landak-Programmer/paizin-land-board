package engine

type Rules struct {
	Rounds, StartingReputation int
	Board                      []Space
	Cards                      map[string]Event
	PlayerChoices              []PlayerChoice
}

type Space struct {
	ID, Name, Kind string
	Price          int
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
	Reputation int
}

type Effect struct {
	Type   string
	Item   string
	Amount int
}

type PlayerChoice struct {
	Category, ID, Name string
}
