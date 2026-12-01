-- PostgreSQL 16 + PostGIS 3 variant of the core registry tables.
-- Shows what PostgreSQL adds for a national registry: native spatial types and indexes.
-- Synthetic data only.

CREATE EXTENSION IF NOT EXISTS postgis;

CREATE TABLE district (
  district_id smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name        text NOT NULL UNIQUE
);

CREATE TABLE community (
  community_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  district_id  smallint NOT NULL REFERENCES district,
  name         text NOT NULL,
  location     geography(Point, 4326),            -- longitude, latitude
  UNIQUE (district_id, name)
);
CREATE INDEX ix_community_location ON community USING gist (location);

CREATE TABLE household (
  household_id  integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  community_id  integer NOT NULL REFERENCES community,
  head_name     text NOT NULL,
  contact_phone text
);

CREATE TABLE person (
  person_id     integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  household_id  integer NOT NULL REFERENCES household,
  first_name    text NOT NULL,
  last_name     text NOT NULL,
  sex           char(1) NOT NULL CHECK (sex IN ('F', 'M')),
  date_of_birth date NOT NULL CHECK (date_of_birth >= DATE '1900-01-01'),
  status        text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'graduated', 'exited')),
  created_at    timestamptz NOT NULL DEFAULT now(),
  name_key      text GENERATED ALWAYS AS (lower(btrim(first_name)) || '|' || lower(btrim(last_name))) STORED
);
CREATE INDEX ix_person_dupe ON person (name_key, date_of_birth);

-- Synthetic seed ---------------------------------------------------------
INSERT INTO district (name) VALUES ('Jinja'), ('Buikwe');
INSERT INTO community (district_id, name, location) VALUES
  (1, 'Kimaka',   ST_SetSRID(ST_MakePoint(33.2100, 0.4400), 4326)::geography),
  (1, 'Walukuba', ST_SetSRID(ST_MakePoint(33.2280, 0.4250), 4326)::geography),
  (2, 'Njeru',    ST_SetSRID(ST_MakePoint(33.1500, 0.4300), 4326)::geography),
  (2, 'Lugazi',   ST_SetSRID(ST_MakePoint(32.9400, 0.3800), 4326)::geography);
INSERT INTO household (community_id, head_name, contact_phone) VALUES
  (1, 'Sarah Namuli', '+256772000001'), (2, 'Rose Auma', '+256701000002'), (3, 'Peter Okello', '+256755000003');
INSERT INTO person (household_id, first_name, last_name, sex, date_of_birth) VALUES
  (1, 'Grace',  'Namuli', 'F', '2012-03-14'),
  (1, 'grace ', 'NAMULI', 'F', '2012-03-14'),
  (2, 'Esther', 'Auma',   'F', '2013-05-09'),
  (3, 'Brian',  'Okello', 'M', '2011-01-30');

-- Example 1: communities within 10 km of a point, nearest first (uses the GiST index)
SELECT name,
       round((ST_Distance(location, ST_SetSRID(ST_MakePoint(33.2000, 0.4300), 4326)::geography) / 1000)::numeric, 1) AS km
FROM community
WHERE ST_DWithin(location, ST_SetSRID(ST_MakePoint(33.2000, 0.4300), 4326)::geography, 10000)
ORDER BY km;

-- Example 2: likely duplicate people (same window-function pattern as the MySQL version)
SELECT person_id, first_name, last_name, date_of_birth, dup_count
FROM (
  SELECT p.*, count(*) OVER (PARTITION BY name_key, date_of_birth) AS dup_count
  FROM person p
) x
WHERE dup_count > 1
ORDER BY name_key, person_id;
