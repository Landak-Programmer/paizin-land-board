CREATE TABLE player_choices (
    category TEXT NOT NULL CHECK(category IN ('ability', 'house', 'class')),
    id TEXT NOT NULL CHECK(length(trim(id)) > 0),
    name TEXT NOT NULL CHECK(length(trim(name)) > 0),
    PRIMARY KEY(category, id)
);
