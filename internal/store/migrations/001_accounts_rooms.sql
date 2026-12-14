CREATE TABLE accounts (
    id INTEGER PRIMARY KEY,
    name TEXT UNIQUE NOT NULL COLLATE NOCASE,
    token_hash BLOB UNIQUE
);

CREATE TABLE rooms (
    id TEXT PRIMARY KEY,
    host INTEGER NOT NULL REFERENCES accounts(id),
    opponent INTEGER REFERENCES accounts(id),
    snapshot BLOB,
    CHECK (host <> opponent),
    CHECK ((opponent IS NULL) = (snapshot IS NULL))
);
