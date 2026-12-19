package store

// DefaultLocations is the shipped board, in play order.
func DefaultLocations() []Location {
	rows := []struct {
		id, name, kind string
		price          int
	}{
		{"gate", "Gate", "special", 0},
		{"surau-lelaki", "Surau Lelaki", "", 100},
		{"blok-d", "Blok D", "", 300},
		{"ampaian", "Ampaian", "", 100},
		{"taman-gallantry", "Taman Gallantry", "", 150},
		{"blok-a", "Blok A", "", 300},
		{"bilik-sakit", "Bilik Sakit", "", 50},
		{"b-02-03", "B-02-03", "", 1000},
		{"blok-b", "Blok B", "", 300},
		{"tangki-air", "Tangki Air", "", 100},
		{"dm", "DM", "", 0},
		{"dobi", "Dobi", "", 50},
		{"blok-c", "Blok C", "", 1000},
		{"kantin", "Kantin", "", 200},
		{"koperasi", "Koperasi", "", 50},
		{"bilik-band", "Bilik Band", "", 150},
		{"blok-teknikal", "Blok Teknikal", "", 200},
		{"bilik-gym", "Bilik Gym", "", 50},
		{"parking-bas", "Parking Bas", "", 100},
		{"bilik-saka", "Bilik Saka", "", 100},
		{"grand-stand", "Grand Stand", "", 0},
		{"rumah-paizin", "Rumah Paizin", "", 500},
		{"padang-sahara", "Padang Sahara", "", 200},
		{"court-basketball", "Court Basketball", "", 150},
		{"padang-oasis", "Padang Oasis", "", 200},
		{"kolam-kura-kura", "Kolam Kura-kura", "", 50},
		{"makmal-sains", "Makmal Sains", "", 50},
		{"bilik-guru", "Bilik Guru", "", 150},
		{"library", "Library", "", 100},
		{"bilik-paizin", "Bilik Paizin", "", 2000},
		{"bilik-disiplin", "Bilik Disiplin", "", 0},
		{"bilik-robotik", "Bilik Robotik", "", 50},
		{"bilik-kaunseling", "Bilik Kaunseling", "", 50},
		{"blok-oren", "Blok Oren", "", 200},
		{"blok-usm", "Blok USM", "", 100},
		{"parking-kereta", "Parking Kereta", "", 150},
		{"galeria-smss", "Galeria SMSS", "", 50},
		{"gazebo", "Gazebo", "", 50},
		{"dataran-perhimpunan", "Dataran Perhimpunan", "", 200},
		{"dewan", "Dewan", "", 250},
	}
	locations := make([]Location, len(rows))
	for i, row := range rows {
		locations[i] = Location{ID: row.id, Name: row.name, Kind: row.kind, Position: i, Price: row.price}
	}
	return locations
}
