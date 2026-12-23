CREATE TABLE accounts (
    id INTEGER PRIMARY KEY,
    name TEXT UNIQUE NOT NULL COLLATE NOCASE,
    token_hash BLOB UNIQUE
);

CREATE TABLE rooms (
    id TEXT PRIMARY KEY,
    snapshot BLOB
);

CREATE TABLE location_kinds (
    code TEXT PRIMARY KEY NOT NULL,
    label TEXT NOT NULL
);

CREATE TABLE card_types (code TEXT PRIMARY KEY NOT NULL);
CREATE TABLE action_cards (
    id TEXT PRIMARY KEY NOT NULL,
    type_code TEXT NOT NULL REFERENCES card_types(code),
    definition TEXT NOT NULL
);

CREATE TABLE locations (
    id TEXT PRIMARY KEY NOT NULL,
    position INTEGER UNIQUE NOT NULL CHECK(position >= 0),
    name TEXT NOT NULL,
    kind TEXT NOT NULL REFERENCES location_kinds(code),
    price INTEGER NOT NULL CHECK(price >= 0)
);

CREATE TABLE player_choices (
    category TEXT NOT NULL CHECK(category IN ('ability', 'house', 'class')),
    id TEXT NOT NULL CHECK(length(trim(id)) > 0),
    name TEXT NOT NULL CHECK(length(trim(name)) > 0),
    PRIMARY KEY(category, id)
);

CREATE TABLE room_seats (
    room_id TEXT NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
    seat INTEGER NOT NULL CHECK (seat BETWEEN 0 AND 3),
    account_id INTEGER NOT NULL REFERENCES accounts(id),
    PRIMARY KEY (room_id, seat),
    UNIQUE (room_id, account_id)
);

CREATE TABLE game_results (
    room_id TEXT NOT NULL,
    account_id INTEGER NOT NULL REFERENCES accounts(id),
    final_view BLOB NOT NULL,
    PRIMARY KEY (room_id, account_id)
);

CREATE TABLE abandonment_votes (
    room_id TEXT NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
    account_id INTEGER NOT NULL REFERENCES accounts(id),
    PRIMARY KEY (room_id, account_id)
);
CREATE INDEX room_membership ON room_seats(account_id, room_id);
CREATE INDEX account_results ON game_results(account_id, room_id);
