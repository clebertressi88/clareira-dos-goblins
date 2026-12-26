-- Dedicated D1 database only. No external SQL API, no public SELECT.
-- D1 is accessible only by the bound Worker or authorized account connector.
CREATE TABLE installs (
  install_id TEXT PRIMARY KEY CHECK(length(install_id)=32 AND install_id NOT GLOB '*[^0-9a-f]*'),
  token_sha256 TEXT NOT NULL CHECK(length(token_sha256)=64 AND token_sha256 NOT GLOB '*[^0-9a-f]*'),
  created_at INTEGER NOT NULL,
  revoked_at INTEGER,
  last_received INTEGER NOT NULL DEFAULT 0,
  quota_day INTEGER NOT NULL DEFAULT -1,
  daily_accepted INTEGER NOT NULL DEFAULT 0 CHECK(daily_accepted BETWEEN 0 AND 300)
) WITHOUT ROWID;
CREATE TABLE global_daily_quota (
  utc_day INTEGER PRIMARY KEY,
  accepted INTEGER NOT NULL CHECK(accepted BETWEEN 0 AND 1000)
);
CREATE TABLE batches (
  install_id TEXT NOT NULL REFERENCES installs(install_id),
  batch_id TEXT NOT NULL CHECK(length(batch_id)=32 AND batch_id NOT GLOB '*[^0-9a-f]*'),
  received_at INTEGER NOT NULL,
  version TEXT NOT NULL CHECK(length(version)<=24),
  hardware_json TEXT NOT NULL CHECK(json_valid(hardware_json) AND length(hardware_json)<=1200),
  samples_json TEXT NOT NULL CHECK(json_valid(samples_json) AND json_type(samples_json)='array' AND json_array_length(samples_json) BETWEEN 1 AND 12 AND length(samples_json)<=16384),
  PRIMARY KEY(install_id,batch_id)
) WITHOUT ROWID;
CREATE INDEX batches_received_at ON batches(received_at);
-- Counter updates occur in the very same SQLite transaction as the guarded INSERT.
CREATE TRIGGER batches_quota_after_insert AFTER INSERT ON batches
BEGIN
  UPDATE installs SET
    daily_accepted=CASE WHEN quota_day=CAST(NEW.received_at/86400 AS INTEGER) THEN daily_accepted+1 ELSE 1 END,
    quota_day=CAST(NEW.received_at/86400 AS INTEGER),
    last_received=NEW.received_at
  WHERE install_id=NEW.install_id;
  INSERT INTO global_daily_quota(utc_day,accepted)
  VALUES(CAST(NEW.received_at/86400 AS INTEGER),1)
  ON CONFLICT(utc_day) DO UPDATE SET accepted=accepted+1;
END;
-- Administrative pairing guard: maximum 8 currently enabled devices.
CREATE TRIGGER installs_capacity_before_insert BEFORE INSERT ON installs
WHEN NEW.revoked_at IS NULL AND (SELECT count(*) FROM installs WHERE revoked_at IS NULL)>=8
BEGIN SELECT RAISE(ABORT,'diagnostic installation limit'); END;
CREATE TRIGGER installs_capacity_before_enable BEFORE UPDATE OF revoked_at ON installs
WHEN OLD.revoked_at IS NOT NULL AND NEW.revoked_at IS NULL AND (SELECT count(*) FROM installs WHERE revoked_at IS NULL)>=8
BEGIN SELECT RAISE(ABORT,'diagnostic installation limit'); END;
