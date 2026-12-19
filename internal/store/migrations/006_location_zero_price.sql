CREATE TABLE locations_new (
    id TEXT PRIMARY KEY NOT NULL,
    position INTEGER UNIQUE NOT NULL CHECK(position >= 0),
    name TEXT NOT NULL,
    kind TEXT NOT NULL,
    price INTEGER NOT NULL CHECK(price >= 0)
);
INSERT INTO locations_new SELECT id, position, name, kind, price FROM locations;
DROP TABLE locations;
ALTER TABLE locations_new RENAME TO locations;
