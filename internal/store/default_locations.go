package store

// DefaultLocations is the shipped board, in play order.
func DefaultLocations() []Location {
	rows := []struct {
		id, name, kind string
		price          int
	}{
		{"gate", "Gate", "special", 0},
		{"surau-lelaki", "Surau Lelaki", "neutral", 100},
		{"blok-d", "Blok D", "neutral", 300},
		{"ampaian", "Ampaian", "neutral", 100},
		{"taman-gallantry", "Taman Gallantry", "neutral", 150},
		{"blok-a", "Blok A", "neutral", 300},
		{"bilik-sakit", "Bilik Sakit", "neutral", 50},
		{"b-02-03", "B-02-03", "neutral", 1000},
		{"blok-b", "Blok B", "neutral", 300},
		{"tangki-air", "Tangki Air", "neutral", 100},
		{"dm", "DM", "special", 0},
		{"dobi", "Dobi", "neutral", 50},
		{"blok-c", "Blok C", "neutral", 1000},
		{"kantin", "Kantin", "neutral", 200},
		{"koperasi", "Koperasi", "neutral", 50},
		{"bilik-band", "Bilik Band", "neutral", 150},
		{"blok-teknikal", "Blok Teknikal", "neutral", 200},
		{"bilik-gym", "Bilik Gym", "sports", 50},
		{"parking-bas", "Parking Bas", "neutral", 100},
		{"bilik-saka", "Bilik Saka", "neutral", 100},
		{"grand-stand", "Grand Stand", "special", 0},
		{"rumah-paizin", "Rumah Paizin", "neutral", 500},
		{"padang-sahara", "Padang Sahara", "sports", 200},
		{"court-basketball", "Court Basketball", "sports", 150},
		{"padang-oasis", "Padang Oasis", "sports", 200},
		{"kolam-kura-kura", "Kolam Kura-kura", "neutral", 50},
		{"makmal-sains", "Makmal Sains", "academic", 50},
		{"bilik-guru", "Bilik Guru", "neutral", 150},
		{"library", "Library", "academic", 100},
		{"bilik-paizin", "Bilik Paizin", "neutral", 2000},
		{"bilik-disiplin", "Bilik Disiplin", "special", 0},
		{"bilik-robotik", "Bilik Robotik", "academic", 50},
		{"bilik-kaunseling", "Bilik Kaunseling", "neutral", 50},
		{"blok-oren", "Blok Oren", "academic", 200},
		{"blok-usm", "Blok USM", "neutral", 100},
		{"parking-kereta", "Parking Kereta", "neutral", 150},
		{"galeria-smss", "Galeria SMSS", "neutral", 50},
		{"gazebo", "Gazebo", "neutral", 50},
		{"dataran-perhimpunan", "Dataran Perhimpunan", "neutral", 200},
		{"dewan", "Dewan", "neutral", 250},
	}
	locations := make([]Location, len(rows))
	for i, row := range rows {
		locations[i] = Location{ID: row.id, Name: row.name, Kind: row.kind, Position: i, Price: row.price}
	}
	return locations
}
