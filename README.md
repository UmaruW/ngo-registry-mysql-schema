# NGO Registry: reference database schema (MySQL, with a PostgreSQL/PostGIS variant)

A small, documented reference design for a beneficiary registry: geography, households, people, programme enrolments, interventions, an audit trail, least-privilege roles and a backup routine.

It is a **portfolio sample built on synthetic data**. Names, places and dates are invented, and no real organisation's records are used. It shows how I approach structure, integrity, access control and recovery in a relational database.

## Entity relationships

```mermaid
erDiagram
  DISTRICT  ||--o{ COMMUNITY    : contains
  COMMUNITY ||--o{ HOUSEHOLD    : has
  HOUSEHOLD ||--o{ PERSON       : includes
  PERSON    ||--o{ ENROLMENT    : "enrolled in"
  PROGRAMME ||--o{ ENROLMENT    : has
  PERSON    ||--o{ INTERVENTION : receives
  PROGRAMME ||--o{ INTERVENTION : delivers
  STAFF     ||--o{ INTERVENTION : records
```

## What is in the repo

| File | Purpose |
|---|---|
| `schema.sql` | Tables, keys, indexes, CHECK constraints, a generated duplicate-matching key, an audit trigger and a reporting view |
| `seed.sql` | Synthetic data, including one deliberate near-duplicate person |
| `queries.sql` | Seven analytical queries using window functions, `WITH ROLLUP` and a data-quality check |
| `roles.sql` | Three least-privilege roles: read-only (views only), data entry (no deletes, no audit access), admin |
| `backup.sh` | Logical backup with `--single-transaction`, integrity check and 14-day retention |
| `postgres/schema_postgis.sql` | PostgreSQL 16 + PostGIS variant of the core tables with a spatial index and a distance query |

## Design decisions

- **Integrity in the database, not only the application.** Foreign keys, `CHECK` constraints (sex, status, date ranges, coordinate bounds) and unique keys reject bad data however it arrives.
- **Duplicate detection built in.** `person.name_key` is a stored generated column (trimmed, lower-cased first and last name) with an index on `(name_key, date_of_birth)`, so duplicate checks are cheap and consistent.
- **Audit trail.** An `AFTER UPDATE` trigger records who changed a person's status or household, and what the old and new values were.
- **Least privilege.** Analysts query views only. Data-entry users can insert and update but cannot delete or read the audit log.
- **Recoverability.** `backup.sh` takes a consistent dump, verifies the archive and prunes old files. A backup is only trusted once it has been restored somewhere, so restore it to a scratch database from time to time.

## Run it

```bash
mysql < schema.sql
mysql < seed.sql
mysql -t < queries.sql
mysql < roles.sql          # review and set real passwords first
BACKUP_DIR=./backups bash backup.sh   # credentials via ~/.my.cnf

# PostgreSQL variant
createdb registry_pg
psql -d registry_pg -v ON_ERROR_STOP=1 -f postgres/schema_postgis.sql
```

## Testing status

Written for MySQL 8.0+. I ran every script end to end on **MariaDB 10.11** (same SQL dialect for these features) and the PostgreSQL file on **PostgreSQL 16 with PostGIS 3.4**. Re-run `schema.sql` on your own MySQL 8 instance before relying on it.

## MySQL or PostgreSQL?

MySQL 8.0 and later support window functions (`ROW_NUMBER`, `RANK`, `LAG` and others), so the queries here run unchanged on both engines. PostgreSQL's advantages for a national registry are elsewhere: PostGIS for spatial analysis (see the distance query in the variant), richer index types and strict standards compliance.

## Licence

MIT. See `LICENSE`.
