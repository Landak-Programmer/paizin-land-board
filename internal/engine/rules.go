package engine

type Rules struct {
	Rounds, StartingReputation int
	RequireGlobalCalendar      bool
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
	GlobalType                       string
	MinGlobalOrder, MaxGlobalOrder   int
	RomanticCard                     string
	HeroineMode                      string
	ActionMode                       string
	Description                      string
	HeroineConfig                    *HeroineConfig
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
	Type            string
	Item            string
	Amount          int
	Cap             int
	ExpiresAtGlobal int
}

type PlayerChoice struct {
	Category, ID, Name string
}

// HeroineConfig is authored on a heroine encounter card. Empty location lists
// deliberately leave the corresponding progression step unavailable.
type HeroineConfig struct {
	Name, Portrait, Class, House                        string
	HouseModifiers, ClassModifiers, LocationModifiers   map[string]int
	Strength, Intelligence                              int
	Heart4Item                                          string
	Heart4ItemCount, Heart5Strength, Heart5Intelligence int
	Heart3Locations, Heart4Locations, Heart5Locations   []string
	MiniBuff, MajorBuff                                 string
}
