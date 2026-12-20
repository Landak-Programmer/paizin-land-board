CREATE TABLE abandonment_votes (
    room_id TEXT NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
    account_id INTEGER NOT NULL REFERENCES accounts(id),
    PRIMARY KEY (room_id, account_id)
);
CREATE INDEX rooms_host ON rooms(host);
CREATE INDEX rooms_opponent ON rooms(opponent);
CREATE INDEX middle_membership ON room_middle_seats(account_id);
CREATE INDEX account_results ON game_results(account_id, room_id);
