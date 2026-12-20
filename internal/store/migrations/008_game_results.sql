CREATE TABLE game_results (
    room_id TEXT NOT NULL,
    account_id INTEGER NOT NULL REFERENCES accounts(id),
    final_view BLOB NOT NULL,
    PRIMARY KEY (room_id, account_id)
);
