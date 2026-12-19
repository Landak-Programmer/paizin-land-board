CREATE TABLE card_types (code TEXT PRIMARY KEY NOT NULL);
CREATE TABLE action_cards (
    id TEXT PRIMARY KEY NOT NULL,
    type_code TEXT NOT NULL REFERENCES card_types(code),
    definition TEXT NOT NULL
);
