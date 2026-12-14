package content

import (
	"bytes"
	_ "embed"
	"encoding/json"

	"paizin.land/board/internal/engine"
)

//go:embed campus.json
var campus []byte

func Campus() engine.Rules {
	var r engine.Rules
	d := json.NewDecoder(bytes.NewReader(campus))
	d.DisallowUnknownFields()
	if err := d.Decode(&r); err != nil {
		panic(err)
	}
	for id, card := range r.Cards {
		seen := map[string]bool{}
		for _, choice := range card.Choices {
			if choice.ID == "" || seen[choice.ID] {
				panic("missing or duplicate choice ID on " + id)
			}
			seen[choice.ID] = true
		}
		if len(card.Choices) > 0 && len(card.Effects) > 0 {
			panic("ambiguous effects on " + id)
		}
	}
	return r
}
