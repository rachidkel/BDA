\set ON_ERROR_STOP on
-- Executed ONCE by the postgres container on first start (empty volume).
-- ./sql is mounted at /sql by docker-compose.yml.
\i /sql/schema_and_data.sql
\i /sql/plpgsql.sql
\i /sql/views.sql
\i /sql/security.sql
-- Part C: generates the realistic volume (~100k patients, ~1M appointments).
-- No tuning index is created here: the study itself (sql/part_c.sql) adds them.
\i /sql/volume.sql
