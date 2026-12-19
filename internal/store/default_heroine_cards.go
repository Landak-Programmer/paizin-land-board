package store

// DefaultHeroineCards returns the authored heroine and romantic cards. Location
// requirements remain unset until their intended location types are chosen.
func DefaultHeroineCards() []Card {
	return []Card{
		{ID: "heroine-yaz", Type: "heroine", Definition: `{"Category":"heroine","Title":"Meet Yaz","Target":"self","DrawWeight":2,"Heroine":"yaz","HeroineConfig":{"Name":"Yaz","HouseModifiers":{"pahlawan":1},"ClassModifiers":{"budi":1},"House":"Pahlawan","Class":"Budi","Intelligence":15,"Heart4Item":"pensil","Heart4ItemCount":3,"Heart5Intelligence":20,"MiniBuff":"Adjust one die of the final throw by up to 1.","MajorBuff":"Adjust one die of the final throw by up to 2."}}`},
		{ID: "heroine-alyaa", Type: "heroine", Definition: `{"Category":"heroine","Title":"Meet Alyaa","Target":"self","DrawWeight":2,"Heroine":"alyaa","HeroineConfig":{"Name":"Alyaa","HouseModifiers":{"panglima":1},"ClassModifiers":{"usaha":1},"House":"Panglima","Class":"Usaha","Strength":15,"Heart4Item":"bola","Heart4ItemCount":3,"Heart5Strength":20,"MiniBuff":"+5 attacking power, or +8 at sports locations.","MajorBuff":"+15 attacking power, or +18 at sports locations. Fight entry and victory cost 35% of price, with at most 100 reputation in savings."}}`},
		{ID: "heroine-roze", Type: "heroine", Definition: `{"Category":"heroine","Title":"Meet Roze","Target":"self","DrawWeight":2,"Heroine":"roze","HeroineConfig":{"Name":"Roze","HouseModifiers":{"pendekar":1},"ClassModifiers":{"jaya":1},"House":"Pendekar","Class":"Jaya","Intelligence":15,"Heart4Item":"buku-nota","Heart4ItemCount":3,"Heart5Intelligence":20,"MiniBuff":"Unowned properties cost 20% less, or 30% less at academic locations.","MajorBuff":"Earn 3 usable reputation per owned property at turn end, doubled for academic properties and capped at 30."}}`},
		{ID: "heroine-honey", Type: "heroine", Definition: `{"Category":"heroine","Title":"Meet Honey","Target":"self","DrawWeight":2,"Heroine":"honey","HeroineConfig":{"Name":"Honey","HouseModifiers":{"pewira":1},"ClassModifiers":{"maju":1},"House":"Pewira","Class":"Maju","Strength":15,"Heart4Item":"nasi-goreng","Heart4ItemCount":3,"Heart5Strength":20,"MiniBuff":"Earn 25 usable reputation per natural double that grants another throw.","MajorBuff":"Dice differing by one grant an extra throw once per turn."}}`},
		{ID: "date-invitation", Type: "action", Definition: `{"Category":"action","Title":"Date Invitation","Target":"self","RomanticCard":"date-invitation"}`},
		{ID: "confession", Type: "action", Definition: `{"Category":"action","Title":"Confession","Target":"self","RomanticCard":"confession"}`},
	}
}
