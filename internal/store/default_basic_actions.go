package store

// DefaultActionCards returns the complete shipped basic Action card catalog.
func DefaultActionCards() []Card {
	cards := DefaultBasicInstantActions()
	cards = append(cards, DefaultBasicPassiveActions()...)
	return append(cards, DefaultBasicUsableActions()...)
}

// DefaultBasicInstantActions returns the instant Action cards.
func DefaultBasicInstantActions() []Card {
	return []Card{
		{ID: "action-jalan-pintas", Type: "action", Definition: `{"Category":"action","Title":"Jalan Pintas","Target":"self","DrawWeight":3,"Effects":[{"Type":"move","Amount":5}],"Description":"Move forward 5 spaces."}`},
		{ID: "action-tertinggal-buku", Type: "action", Definition: `{"Category":"action","Title":"Tertinggal Buku","Target":"self","DrawWeight":3,"Effects":[{"Type":"move","Amount":-3}],"Description":"Move backward 3 spaces."}`},
		{ID: "action-bas-sekolah", Type: "action", Definition: `{"Category":"action","Title":"Bas Sekolah","Target":"self","DrawWeight":3,"Choices":[{"ID":"4","Label":"Move forward 4 spaces","Effects":[{"Type":"move","Amount":4}]},{"ID":"8","Label":"Move forward 8 spaces","Effects":[{"Type":"move","Amount":8}]}],"Description":"Choose to move forward 4 or 8 spaces."}`},
		{ID: "action-salah-jalan", Type: "action", Definition: `{"Category":"action","Title":"Salah Jalan","Target":"self","DrawWeight":3,"Choices":[{"ID":"forward","Label":"Move forward 5 spaces","Effects":[{"Type":"move","Amount":5}]},{"ID":"backward","Label":"Move backward 5 spaces","Effects":[{"Type":"move","Amount":-5}]}],"Description":"Choose to move forward or backward 5 spaces."}`},
		{ID: "action-bantu-junior", Type: "action", Definition: `{"Category":"action","Title":"Bantu Junior","Target":"self","DrawWeight":3,"Effects":[{"Type":"reputation","Amount":30}],"Description":"Gain 30 reputation."}`},
		{ID: "action-pelajar-contoh", Type: "action", Definition: `{"Category":"action","Title":"Pelajar Contoh","Target":"self","DrawWeight":3,"Effects":[{"Type":"reputation","Amount":50}],"Description":"Gain 50 reputation."}`},
		{ID: "action-wakil-sekolah", Type: "action", Definition: `{"Category":"action","Title":"Wakil Sekolah","Target":"self","DrawWeight":3,"Effects":[{"Type":"reputation","Amount":80}],"Description":"Gain 80 reputation."}`},
		{ID: "action-kantoi-tidur", Type: "action", Definition: `{"Category":"action","Title":"Kantoi Tidur","Target":"self","DrawWeight":3,"Effects":[{"Type":"reputation","Amount":-30}],"Description":"Lose 30 reputation."}`},
		{ID: "action-ponteng-prep", Type: "action", Definition: `{"Category":"action","Title":"Ponteng Prep","Target":"self","DrawWeight":3,"Effects":[{"Type":"reputation","Amount":-50}],"Description":"Lose 50 reputation."}`},
		{ID: "action-kantoi-bawa-phone", Type: "action", Definition: `{"Category":"action","Title":"Kantoi Bawa Phone","Target":"self","DrawWeight":3,"Effects":[{"Type":"reputation","Amount":-80}],"Description":"Lose 80 reputation."}`},
		{ID: "action-anugerah-pengetua", Type: "action", Definition: `{"Category":"action","Title":"Anugerah Pengetua","Target":"self","DrawWeight":1,"Effects":[{"Type":"reputation","Amount":300}],"Description":"Gain 300 reputation."}`},
		{ID: "action-kebanggaan-sekolah", Type: "action", Definition: `{"Category":"action","Title":"Kebanggaan Sekolah","Target":"self","DrawWeight":1,"Effects":[{"Type":"reputation-percent","Amount":20,"Cap":500}],"Description":"Gain 20% of usable reputation, up to 500."}`},
		{ID: "action-kes-disiplin-berat", Type: "action", Definition: `{"Category":"action","Title":"Kes Disiplin Berat","Target":"self","DrawWeight":1,"Effects":[{"Type":"reputation","Amount":-200}],"Description":"Lose 200 reputation."}`},
		{ID: "action-skandal-satu-sekolah", Type: "action", Definition: `{"Category":"action","Title":"Skandal Satu Sekolah","Target":"self","DrawWeight":1,"Effects":[{"Type":"reputation-percent","Amount":-20,"Cap":500}],"Description":"Lose 20% of usable reputation, up to 500."}`},
		{ID: "action-workout-petang", Type: "action", Definition: `{"Category":"action","Title":"Workout Petang","Target":"self","DrawWeight":5,"Effects":[{"Type":"strength","Amount":2}],"Description":"Gain 2 Strength for the match."}`},
		{ID: "action-study-sampai-malam", Type: "action", Definition: `{"Category":"action","Title":"Study Sampai Malam","Target":"self","DrawWeight":5,"Effects":[{"Type":"intelligence","Amount":2}],"Description":"Gain 2 Intelligence for the match."}`},
		{ID: "action-kem-motivasi", Type: "action", Definition: `{"Category":"action","Title":"Kem Motivasi","Target":"self","DrawWeight":5,"Effects":[{"Type":"strength","Amount":1},{"Type":"intelligence","Amount":1}],"Description":"Gain 1 Strength and 1 Intelligence for the match."}`},
		{ID: "action-pilih-aktiviti-kokurikulum", Type: "action", Definition: `{"Category":"action","Title":"Pilih Aktiviti Kokurikulum","Target":"self","DrawWeight":5,"Choices":[{"ID":"strength","Label":"Gain 3 Strength","Effects":[{"Type":"strength","Amount":3}]},{"ID":"intelligence","Label":"Gain 3 Intelligence","Effects":[{"Type":"intelligence","Amount":3}]}],"Description":"Choose 3 Strength or 3 Intelligence for the match."}`},
	}
}

// DefaultBasicPassiveActions returns the automatic protection cards.
func DefaultBasicPassiveActions() []Card {
	return []Card{
		{ID: "action-kad-kebal", Type: "action", Definition: `{"Category":"action","Title":"Kad Kebal","Target":"self","DrawWeight":3,"ActionMode":"passive","Description":"Automatically cancel the next negative basic Action card."}`},
		{ID: "action-surat-doktor", Type: "action", Definition: `{"Category":"action","Title":"Surat Doktor","Target":"self","DrawWeight":3,"ActionMode":"passive","Description":"Automatically prevent the next punishment for three consecutive doubles."}`},
		{ID: "action-geng-dorm", Type: "action", Definition: `{"Category":"action","Title":"Geng Dorm","Target":"self","DrawWeight":4,"ActionMode":"passive","Description":"Automatically gain 8 defense power in the next attack on your property."}`},
		{ID: "action-nama-baik", Type: "action", Definition: `{"Category":"action","Title":"Nama Baik","Target":"self","DrawWeight":3,"ActionMode":"passive","Description":"Automatically block the next hostile Action card targeting you."}`},
	}
}

// DefaultBasicUsableActions returns the stored usable cards.
func DefaultBasicUsableActions() []Card {
	return []Card{
		{ID: "action-hak-istimewa", Type: "action", Definition: `{"Category":"action","Title":"Hak Istimewa","Target":"self","DrawWeight":4,"ActionMode":"usable","Description":"Before attacking, reduce the entry requirement to 30% of the location price."}`},
		{ID: "action-energy-drink", Type: "action", Definition: `{"Category":"action","Title":"Energy Drink","Target":"self","DrawWeight":4,"ActionMode":"usable","Description":"Before attacking, gain 5 Strength for that fight."}`},
		{ID: "action-nota-bocor", Type: "action", Definition: `{"Category":"action","Title":"Nota Bocor","Target":"self","DrawWeight":4,"ActionMode":"usable","Description":"Before attacking, gain 5 Intelligence for that fight."}`},
		{ID: "action-cuti-kecemasan", Type: "action", Definition: `{"Category":"action","Title":"Cuti Kecemasan","Target":"self","DrawWeight":3,"ActionMode":"usable","Description":"Before rolling, skip movement and the landing event."}`},
		{ID: "action-tukar-dorm", Type: "action", Definition: `{"Category":"action","Title":"Tukar Dorm","Target":"self","DrawWeight":3,"ActionMode":"usable","Description":"Before rolling, swap positions with another player."}`},
		{ID: "action-ajak-sparring", Type: "action", Definition: `{"Category":"action","Title":"Ajak Sparring","Target":"self","DrawWeight":3,"ActionMode":"usable","Description":"Before rolling, challenge another player for 50 reputation using only permanent Strength and Intelligence."}`},
		{ID: "action-kawasan-larangan", Type: "action", Definition: `{"Category":"action","Title":"Kawasan Larangan","Target":"self","DrawWeight":4,"ActionMode":"usable","Description":"Protect one owned location from attacks until your next turn."}`},
		{ID: "action-kunci-pendua", Type: "action", Definition: `{"Category":"action","Title":"Kunci Pendua","Target":"self","DrawWeight":2,"ActionMode":"usable","Description":"Arm before rolling or at turn end to prevent the next property takeover."}`},
		{ID: "action-peta-sekolah", Type: "action", Definition: `{"Category":"action","Title":"Peta Sekolah","Target":"self","DrawWeight":3,"ActionMode":"usable","Description":"Before rolling, move anticlockwise this turn."}`},
		{ID: "action-slow-and-steady", Type: "action", Definition: `{"Category":"action","Title":"Slow and Steady","Target":"self","DrawWeight":3,"ActionMode":"usable","Description":"Before rolling, choose to move 1 to 4 spaces."}`},
		{ID: "action-kasut-sukan", Type: "action", Definition: `{"Category":"action","Title":"Kasut Sukan","Target":"self","DrawWeight":3,"ActionMode":"usable","Description":"After rolling, add 3 movement spaces."}`},
		{ID: "action-beg-berat", Type: "action", Definition: `{"Category":"action","Title":"Beg Berat","Target":"self","DrawWeight":3,"ActionMode":"usable","Description":"After rolling, subtract 3 movement spaces, minimum 1."}`},
		{ID: "action-double-ticket", Type: "action", Definition: `{"Category":"action","Title":"Double Ticket","Target":"self","DrawWeight":2,"ActionMode":"usable","Description":"Before crossing Gate, gain 200 extra reputation."}`},
		{ID: "action-semangat-membara", Type: "action", Definition: `{"Category":"action","Title":"Semangat Membara","Target":"self","DrawWeight":4,"ActionMode":"usable","Description":"After losing an attack, retry the fight once."}`},
		{ID: "action-bendera-putih", Type: "action", Definition: `{"Category":"action","Title":"Bendera Putih","Target":"self","DrawWeight":4,"ActionMode":"usable","Description":"After losing an attack, halve the loss payment."}`},
		{ID: "action-second-chance", Type: "action", Definition: `{"Category":"action","Title":"Second Chance","Target":"self","DrawWeight":3,"ActionMode":"usable","Description":"Reroll the first throw once using the same number of dice. Keep the replacement throw."}`},
		{ID: "action-langkah-terancang", Type: "action", Definition: `{"Category":"action","Title":"Langkah Terancang","Target":"self","DrawWeight":3,"ActionMode":"usable","Description":"Before rolling, roll one die instead."}`},
		{ID: "action-sabotaj", Type: "action", Definition: `{"Category":"action","Title":"Sabotaj","Target":"self","DrawWeight":3,"ActionMode":"usable","Description":"Before rolling, remove one opponent’s public Action effect."}`},
		{ID: "action-copy-homework", Type: "action", Definition: `{"Category":"action","Title":"Copy Homework","Target":"self","DrawWeight":3,"ActionMode":"usable","Description":"Before rolling, copy one opponent’s public Action effect."}`},
		{ID: "action-walkie-talkie", Type: "action", Definition: `{"Category":"action","Title":"Walkie Talkie","Target":"self","DrawWeight":3,"ActionMode":"usable","Description":"Before rolling, privately inspect an opponent’s usable Action cards."}`},
		{ID: "action-surat-rayuan", Type: "action", Definition: `{"Category":"action","Title":"Surat Rayuan","Target":"self","DrawWeight":3,"ActionMode":"usable","Description":"During debt reconciliation, reduce your outstanding debt by up to 100."}`},
		{ID: "action-buang-sial", Type: "action", Definition: `{"Category":"action","Title":"Buang Sial","Target":"self","DrawWeight":2,"ActionMode":"usable","Description":"After a basic Action card is revealed, discard it."}`},
		{ID: "action-peluang-kedua", Type: "action", Definition: `{"Category":"action","Title":"Peluang Kedua","Target":"self","DrawWeight":2,"ActionMode":"usable","Description":"Before rolling, reserve this card to choose between two basic Action draws."}`},
		{ID: "action-nasib-berganda", Type: "action", Definition: `{"Category":"action","Title":"Nasib Berganda","Target":"self","DrawWeight":2,"ActionMode":"usable","Description":"Before rolling, reserve this card to resolve two basic Action cards."}`},
		{ID: "action-senior-backup", Type: "action", Definition: `{"Category":"action","Title":"Senior Backup","Target":"self","DrawWeight":4,"ActionMode":"usable","Description":"Before attacking, gain 8 attack power for the fight."}`},
		{ID: "action-kabel-kuat", Type: "action", Definition: `{"Category":"action","Title":"Kabel Kuat","Target":"self","DrawWeight":4,"ActionMode":"usable","Description":"Before conquering an unowned location, reduce its cost by 25%."}`},
		{ID: "action-surat-kebenaran", Type: "action", Definition: `{"Category":"action","Title":"Surat Kebenaran","Target":"self","DrawWeight":4,"ActionMode":"usable","Description":"At an opponent’s location, leave without paying."}`},
		{ID: "action-sijil-penyertaan", Type: "action", Definition: `{"Category":"action","Title":"Sijil Penyertaan","Target":"self","DrawWeight":4,"ActionMode":"usable","Description":"Before conquest, reduce the price by 50 reputation, minimum zero."}`},
	}
}
