package engine_test

import (
	"encoding/json"
	"testing"

	"paizin.land/board/internal/engine"
)

func TestPlayerSetupAndChanges(t *testing.T) {
	r := gameRules()
	r.PlayerChoices = []engine.PlayerChoice{{Category: "ability", ID: "a", Name: "Ability"}, {Category: "house", ID: "h", Name: "House"}, {Category: "house", ID: "h2", Name: "Other house"}, {Category: "class", ID: "c", Name: "Class"}, {Category: "class", ID: "c2", Name: "Other class"}}
	s := start(t, r)
	if _, err := engine.Execute(s, 0, s.Version, "roll"); err != engine.ErrInvalid {
		t.Fatal(err)
	}
	for _, actor := range []int{1, 3, 2, 0} {
		for _, cmd := range []string{"select:ability:a", "select:house:h", "select:class:c"} {
			var err error
			s, err = engine.Execute(s, actor, s.Version, cmd)
			if err != nil {
				t.Fatal(err)
			}
			raw, err := json.Marshal(s)
			if err != nil {
				t.Fatal(err)
			}
			if err = json.Unmarshal(raw, &s); err != nil {
				t.Fatal(err)
			}
		}
	}
	if s.Phase != "roll" || s.Active != 0 {
		t.Fatal(s)
	}
	for _, cmd := range []string{"select:house:h2", "select:class:c2"} {
		if _, err := engine.Execute(s, 1, s.Version, cmd); err != engine.ErrInvalid {
			t.Fatal(err)
		}
		var err error
		s, err = engine.Execute(s, 0, s.Version, cmd)
		if err != nil {
			t.Fatal(err)
		}
	}
	if s.Players[0].House != "h2" || s.Players[0].Class != "c2" || s.Phase != "roll" {
		t.Fatal(s)
	}
	if _, err := engine.Execute(s, 0, s.Version, "select:ability:a"); err != engine.ErrInvalid {
		t.Fatal(err)
	}
	if _, err := engine.Execute(s, 0, s.Version-1, "roll"); err != engine.ErrInvalid {
		t.Fatal(err)
	}
}

func TestConfirmStudent(t *testing.T) {
	r := gameRules()
	r.PlayerChoices = []engine.PlayerChoice{{Category: "ability", ID: "rich-kid", Name: "Rich Kid"}, {Category: "house", ID: "h", Name: "H"}, {Category: "class", ID: "c", Name: "C"}}
	initial := start(t, r)
	v := initial.View(0)
	if v.SetupStats["rich-kid"].Reputation != initial.Players[0].Reputation+300 {
		t.Fatal("wrong preview")
	}
	for _, bad := range []string{`setup:["rich-kid","","h","missing"]`, `setup:["rich-kid","yaz","h","c"]`, `setup:[]`} {
		if _, err := engine.Execute(initial, 0, initial.Version, bad); err != engine.ErrInvalid {
			t.Fatal("accepted invalid student")
		}
	}
	const command = `setup:["rich-kid","","h","c"]`
	next, err := engine.Execute(initial, 0, initial.Version, command)
	if err != nil || next.Version != initial.Version+1 || next.Players[0].Reputation != v.SetupStats["rich-kid"].Reputation || initial.Players[0].Ability != "" {
		t.Fatal("setup was not atomic", err)
	}
	if _, err := engine.Execute(next, 0, next.Version, command); err != engine.ErrInvalid {
		t.Fatal("accepted second confirmation")
	}
}
