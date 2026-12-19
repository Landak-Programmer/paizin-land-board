CREATE TABLE locations (
    id TEXT PRIMARY KEY NOT NULL,
    position INTEGER UNIQUE NOT NULL CHECK(position >= 0),
    name TEXT NOT NULL,
    kind TEXT NOT NULL,
    price INTEGER NOT NULL CHECK(price > 0)
);
