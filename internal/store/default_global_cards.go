package store

import (
	"encoding/json"
	"fmt"
)

// DefaultGlobalCards supplies the school calendar without changing existing rows.
func DefaultGlobalCards() []Card {
	type effect struct {
		Type            string
		Item            string `json:",omitempty"`
		Amount          int    `json:",omitempty"`
		Cap             int    `json:",omitempty"`
		ExpiresAtGlobal int    `json:",omitempty"`
	}
	type event struct {
		Category, Title, Target, GlobalType, Description        string
		GlobalOrder, MinGlobalOrder, MaxGlobalOrder, DrawWeight int
		Effects                                                 []effect
	}
	e := func(kind string, amount int) effect { return effect{Type: kind, Amount: amount} }
	item := func(id string, amount int) effect { return effect{Type: "inventory", Item: id, Amount: amount} }
	board := func(kind string, amount, until int) effect {
		return effect{Type: kind, Amount: amount, ExpiresAtGlobal: until}
	}
	random := func(mode string, count int) effect {
		return effect{Type: "global-random-card", Item: mode, Amount: count}
	}
	move := func(id string) effect { return effect{Type: "global-relocate", Item: id} }
	var cards []Card
	descriptions := map[string]string{
		"global-akademik-antara-sekolah":       "Represent your school in academic competitions.",
		"global-sukan-antara-sekolah":          "Compete for individual sporting honours.",
		"global-perhimpunan-pertama":           "Everyone receives a random usable Action card.",
		"global-larian-jalan-raya":             "A random house gains 150 reputation and 1 Strength per member.",
		"global-hari-sukan-tahunan":            "The house with the highest average Strength gains 275 reputation and an Energy Drink per member.",
		"global-peperiksaan-pertengahan-tahun": "Intelligence 18 or higher gains 200 reputation and Nota Bocor. Intelligence 15–17 gains 100 reputation. Others receive one Buku Nota.",
		"global-cuti-pertengahan-tahun":        "Everyone moves to Gate and gains 200 reputation.",
		"global-hari-kantin":                   "Property visit payments double until the final examination.",
		"global-peperiksaan-akhir-tahun":       "Intelligence 20 or higher gains 250 reputation, 15–19 gains 100. The best class gains 150 and Kad Kebal. Eligible players receive missing romantic cards and may use romantic actions anywhere until school ends.",
		"global-majlis-perpisahan":             "Gain non-usable reputation for each heroine friendship.",
		"global-habis-sekolah":                 "School ends immediately and final standings are calculated.",
	}
	randomDescriptions := []string{
		"Each player randomly gains 2 Strength or 2 Intelligence.", "Everyone receives two Pensil and one Buku Nota.", "Everyone gains 1 Strength and 50 reputation.", "Everyone moves to a random academic location.", "Everyone receives Nama Baik.", "A random class receives Kabel Kuat and Sijil Penyertaan per member.",
		"Everyone gains 2 Strength and one Bola.", "A random house receives Energy Drink and Senior Backup per member.", "Each player uses one die on their next ordinary roll.", "Everyone gains 1 Strength and one Bola.", "Attackers gain 5 power until Hari Sukan Tahunan.", "A random house receives Kasut Sukan and Double Ticket per member.",
		"Everyone gains 2 Intelligence.", "A random class gains 1 Intelligence and Nota Bocor per member.", "Gain 1 Intelligence per classmate, up to 2.", "Everyone receives Langkah Terancang.", "Everyone moves to Library and gains 1 Intelligence.", "A random class receives two random usable Action cards per member.",
		"Everyone loses one random usable Action card if they have one.", "Gain 40 reputation per Buku Nota, up to 120. Keep the books.", "Everyone passes one random usable Action card clockwise.", "Everyone gains 1 Strength and 1 Intelligence.", "Everyone receives Surat Doktor.", "Advance one random eligible friendship by one heart, up to Heart 3.",
		"Players randomly exchange board positions.", "Owned locations are protected from takeover until Hari Kantin.", "Everyone moves to Bilik Disiplin.", "Eligible players receive a Date Invitation if they do not hold one.", "Everyone receives Second Chance.", "A random class receives a random passive Action card per member.",
		"Unowned locations cost 30% less until the final examination.", "A random class receives three Nasi Goreng per member.", "Each player randomly receives a passive, two usable cards, or 200 reputation.", "Gain 30 reputation per owned location, up to 300.", "Three random locations collect no visit payments until the final examination.", "Movement is anticlockwise until the final examination.", "Everyone passes one random usable Action card anticlockwise.", "A random house receives Geng Dorm and Kunci Pendua per member.", "A random class gains 2 Intelligence and one Buku Nota per member.", "A random class receives two random usable Action cards per member.", "Everyone gains 1 Intelligence and one Pensil.",
		"Gain 50 reputation per Buku Nota, up to 200. Keep the books.", "Receive one required item per heroine at Heart 3 or higher.", "The lowest-scoring players receive two random usable cards and 150 reputation.", "Unowned locations cost 50% less until Majlis Perpisahan.", "Eligible players receive a Confession card if they do not hold one.", "Advance one random eligible friendship by one heart, up to Heart 3.",
		"Everyone gains 2 Strength.", "Everyone gains 1 Strength and one Bola.", "Everyone gains 1 Strength. A random house gains another 1 Strength per member.",
	}
	for i, description := range randomDescriptions {
		descriptions[fmt.Sprintf("global-r%02d", i+1)] = description
	}
	add := func(id, title, target, kind string, order, first, last int, effects ...effect) {
		definition, err := json.Marshal(event{Category: "global", Title: title, Target: target, GlobalType: kind, Description: descriptions[id], GlobalOrder: order, MinGlobalOrder: first, MaxGlobalOrder: last, DrawWeight: 1, Effects: effects})
		if err != nil {
			panic(err)
		}
		cards = append(cards, Card{ID: id, Type: "global", Definition: string(definition)})
	}
	s := func(id, title, target string, order int, effects ...effect) {
		add("global-"+id, title, target, "scheduled", order, 0, 0, effects...)
	}
	r := func(n int, title, target string, first, last int, effects ...effect) {
		add(fmt.Sprintf("global-r%02d", n), title, target, "random", 0, first, last, effects...)
	}
	s("perhimpunan-pertama", "Perhimpunan Pertama", "all", 1, random("usable", 1))
	s("larian-jalan-raya", "Larian Jalan Raya", "random-house", 4, e("reputation", 150), e("strength", 1))
	s("hari-sukan-tahunan", "Hari Sukan Tahunan", "strongest-house", 7, e("reputation", 275), item("action-energy-drink", 1))
	s("peperiksaan-pertengahan-tahun", "Peperiksaan Pertengahan Tahun", "all", 10, e("global-exam-mid", 0))
	s("cuti-pertengahan-tahun", "Cuti Pertengahan Tahun", "all", 13, move("gate"), e("reputation", 200))
	s("akademik-antara-sekolah", "Pertandingan Akademik Antara Sekolah", "all", 15)
	s("sukan-antara-sekolah", "Kejohanan Sukan Antara Sekolah", "all", 19)
	s("hari-kantin", "Hari Kantin", "board", 16, board("visit-payment-multiplier", 2, 21))
	s("peperiksaan-akhir-tahun", "Peperiksaan Akhir Tahun", "board", 21, e("global-final-exam", 0))
	s("majlis-perpisahan", "Majlis Perpisahan", "all", 24, e("global-farewell", 0))
	s("habis-sekolah", "Habis Sekolah", "board", 25)
	r(1, "Pendaftaran Kelab", "all", 2, 3, e("global-random-stat", 2))
	r(2, "Pembahagian Alat Tulis", "all", 2, 3, item("pensil", 2), item("buku-nota", 1))
	r(3, "Gotong-Royong Perdana", "all", 2, 3, e("strength", 1), e("reputation", 50))
	r(4, "Sesat Cari Kelas", "all", 2, 3, move("academic"))
	r(5, "Pemeriksaan Uniform", "all", 2, 3, item("action-nama-baik", 1))
	r(6, "Pertandingan Kelas Terbersih", "random-class", 2, 3, item("action-kabel-kuat", 1), item("action-sijil-penyertaan", 1))
	r(7, "Latihan Rumah Sukan", "all", 5, 6, e("strength", 2), item("bola", 1))
	r(8, "Pertandingan Tarik Tali", "random-house", 5, 6, item("action-energy-drink", 1), item("action-senior-backup", 1))
	r(9, "Kecederaan Semasa Latihan", "board", 5, 6, e("global-one-die", 0))
	r(10, "Kejohanan Bola Keranjang", "all", 5, 6, e("strength", 1), item("bola", 1))
	r(11, "Semangat Kesukanan", "board", 5, 6, board("attack-power", 5, 7))
	r(12, "Perbarisan Rumah Sukan", "random-house", 5, 6, item("action-kasut-sukan", 1), item("action-double-ticket", 1))
	r(13, "Kelas Tambahan", "all", 8, 9, e("intelligence", 2))
	r(14, "Soalan Bocor", "random-class", 8, 9, e("intelligence", 1), item("action-nota-bocor", 1))
	r(15, "Study Group", "all", 8, 9, e("global-study-group", 0))
	r(16, "Cikgu Tak Masuk Kelas", "all", 8, 9, item("action-langkah-terancang", 1))
	r(17, "Lawatan Perpustakaan", "all", 8, 9, move("library"), e("intelligence", 1))
	r(18, "Pertandingan Debat", "random-class", 8, 9, random("usable", 2))
	r(19, "Spot Check", "board", 11, 12, e("global-spot-check", 0))
	r(20, "Jualan Buku Terpakai", "all", 11, 12, effect{Type: "global-book-reward", Amount: 40, Cap: 120})
	r(21, "Pertukaran Hadiah", "board", 11, 12, e("global-transfer-clockwise", 0))
	r(22, "Kem Motivasi", "all", 11, 12, e("strength", 1), e("intelligence", 1))
	r(23, "Pemeriksaan Asrama", "all", 11, 12, item("action-surat-doktor", 1))
	r(24, "Program Mentor Mentee", "all", 11, 12, e("global-friendship", 0))
	r(25, "Blackout Asrama", "board", 14, 15, e("global-shuffle-positions", 0))
	r(26, "Sambutan Hari Guru", "board", 14, 15, board("takeover-protection", 0, 16))
	r(27, "Pergaduhan Besar", "all", 14, 15, move("bilik-disiplin"))
	r(28, "Surat Cinta Tersebar", "all", 14, 15, effect{Type: "global-romantic-card", Item: "date-invitation"})
	r(29, "Hari Tanpa Kerja Rumah", "all", 14, 15, item("action-second-chance", 1))
	r(30, "Pertandingan Menghias Kelas", "random-class", 14, 15, random("passive", 1))
	r(31, "Jualan Murah", "board", 17, 20, board("conquest-discount", 30, 21))
	r(32, "Pertandingan Memasak", "random-class", 17, 20, item("nasi-goreng", 3))
	r(33, "Cabutan Bertuah", "all", 17, 20, e("global-raffle", 0))
	r(34, "Pengunjung VIP", "all", 17, 20, effect{Type: "global-property-reward", Amount: 30, Cap: 300})
	r(35, "Banjir Kilat", "board", 17, 20, e("global-flood", 0))
	r(36, "Jalan Ditutup", "board", 17, 20, board("reverse-movement", 0, 21))
	r(37, "Rompakan Locker", "board", 17, 20, e("global-transfer-anticlockwise", 0))
	r(38, "Pertandingan Kawad Kaki", "random-house", 17, 20, item("action-geng-dorm", 1), item("action-kunci-pendua", 1))
	r(39, "Karnival Sains", "random-class", 17, 20, e("intelligence", 2), item("buku-nota", 1))
	r(40, "Sambutan Hari Kemerdekaan", "random-class", 17, 20, random("usable", 2))
	r(41, "Minggu Ulang Kaji", "all", 17, 20, e("intelligence", 1), item("pensil", 1))
	r(42, "Pemulangan Buku Teks", "all", 22, 23, effect{Type: "global-book-reward", Amount: 50, Cap: 200})
	r(43, "Kenangan Bersama", "all", 22, 23, e("global-relationship-items", 0))
	r(44, "Anugerah Pelajar Harapan", "lowest-score", 22, 23, random("usable", 2), e("reputation", 150))
	r(45, "Jualan Akhir Tahun", "board", 22, 23, board("conquest-discount", 50, 24))
	r(46, "Pengakuan Terakhir", "all", 22, 23, effect{Type: "global-romantic-card", Item: "confession"})
	r(47, "Sesi Bergambar", "all", 22, 23, e("global-friendship", 0))
	r(48, "Latihan Intensif", "all", 17, 20, e("strength", 2))
	r(49, "Riadah Petang", "all", 17, 20, e("strength", 1), item("bola", 1))
	r(50, "Kem Sukan", "board", 17, 20, e("global-sports-camp", 0))
	return cards
}
