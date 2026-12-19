CREATE TABLE room_middle_seats (
    room_id TEXT NOT NULL REFERENCES rooms(id),
    seat INTEGER NOT NULL CHECK (seat IN (1, 2)),
    account_id INTEGER NOT NULL REFERENCES accounts(id),
    PRIMARY KEY (room_id, seat),
    UNIQUE (room_id, account_id)
);
