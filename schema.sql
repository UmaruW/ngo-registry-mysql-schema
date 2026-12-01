-- NGO beneficiary registry: reference schema
-- Target: MySQL 8.0+ (also runs on MariaDB 10.5+). All data in this repo is synthetic.

CREATE DATABASE IF NOT EXISTS ngo_registry
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE ngo_registry;

-- Geography ------------------------------------------------------------
CREATE TABLE district (
  district_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name        VARCHAR(80) NOT NULL,
  UNIQUE KEY uq_district_name (name)
) ENGINE=InnoDB;

CREATE TABLE community (
  community_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  district_id  SMALLINT UNSIGNED NOT NULL,
  name         VARCHAR(100) NOT NULL,
  latitude     DECIMAL(9,6) NULL,
  longitude    DECIMAL(9,6) NULL,
  UNIQUE KEY uq_community (district_id, name),
  CONSTRAINT fk_community_district FOREIGN KEY (district_id) REFERENCES district (district_id),
  CONSTRAINT ck_community_lat CHECK (latitude  IS NULL OR latitude  BETWEEN  -90 AND  90),
  CONSTRAINT ck_community_lon CHECK (longitude IS NULL OR longitude BETWEEN -180 AND 180)
) ENGINE=InnoDB;

-- People ---------------------------------------------------------------
CREATE TABLE household (
  household_id  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  community_id  INT UNSIGNED NOT NULL,
  head_name     VARCHAR(120) NOT NULL,
  contact_phone VARCHAR(20) NULL,
  created_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY ix_household_community (community_id),
  CONSTRAINT fk_household_community FOREIGN KEY (community_id) REFERENCES community (community_id)
) ENGINE=InnoDB;

CREATE TABLE person (
  person_id     INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  household_id  INT UNSIGNED NOT NULL,
  first_name    VARCHAR(60) NOT NULL,
  last_name     VARCHAR(60) NOT NULL,
  sex           CHAR(1) NOT NULL,
  date_of_birth DATE NOT NULL,
  status        VARCHAR(10) NOT NULL DEFAULT 'active',
  created_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  -- Normalised name, kept in sync by the database, used to find likely duplicates.
  name_key      VARCHAR(130) GENERATED ALWAYS AS
                (CONCAT(LOWER(TRIM(first_name)), '|', LOWER(TRIM(last_name)))) STORED,
  KEY ix_person_household (household_id),
  KEY ix_person_dupe (name_key, date_of_birth),
  KEY ix_person_status (status),
  CONSTRAINT fk_person_household FOREIGN KEY (household_id) REFERENCES household (household_id),
  CONSTRAINT ck_person_sex    CHECK (sex IN ('F', 'M')),
  CONSTRAINT ck_person_status CHECK (status IN ('active', 'graduated', 'exited')),
  CONSTRAINT ck_person_dob    CHECK (date_of_birth >= '1900-01-01')
) ENGINE=InnoDB;

CREATE TABLE staff (
  staff_id  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  full_name VARCHAR(120) NOT NULL,
  job_role  VARCHAR(60) NOT NULL,
  is_active TINYINT(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB;

-- Programmes and delivery ---------------------------------------------
CREATE TABLE programme (
  programme_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name         VARCHAR(80) NOT NULL,
  pillar       VARCHAR(40) NOT NULL,
  UNIQUE KEY uq_programme_name (name)
) ENGINE=InnoDB;

CREATE TABLE enrolment (
  enrolment_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  person_id    INT UNSIGNED NOT NULL,
  programme_id SMALLINT UNSIGNED NOT NULL,
  start_date   DATE NOT NULL,
  end_date     DATE NULL,
  end_reason   VARCHAR(60) NULL,
  UNIQUE KEY uq_enrolment (person_id, programme_id, start_date),
  KEY ix_enrolment_programme (programme_id),
  CONSTRAINT fk_enrolment_person    FOREIGN KEY (person_id)    REFERENCES person (person_id),
  CONSTRAINT fk_enrolment_programme FOREIGN KEY (programme_id) REFERENCES programme (programme_id),
  CONSTRAINT ck_enrolment_dates CHECK (end_date IS NULL OR end_date >= start_date)
) ENGINE=InnoDB;

CREATE TABLE intervention (
  intervention_id   INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  person_id         INT UNSIGNED NOT NULL,
  programme_id      SMALLINT UNSIGNED NOT NULL,
  staff_id          INT UNSIGNED NOT NULL,
  intervention_date DATE NOT NULL,
  intervention_type VARCHAR(40) NOT NULL,
  notes             VARCHAR(500) NULL,
  KEY ix_intervention_person_date (person_id, intervention_date),
  KEY ix_intervention_programme (programme_id),
  CONSTRAINT fk_intervention_person    FOREIGN KEY (person_id)    REFERENCES person (person_id),
  CONSTRAINT fk_intervention_programme FOREIGN KEY (programme_id) REFERENCES programme (programme_id),
  CONSTRAINT fk_intervention_staff     FOREIGN KEY (staff_id)     REFERENCES staff (staff_id)
) ENGINE=InnoDB;

-- Audit trail ------------------------------------------------------------
CREATE TABLE audit_log (
  audit_id   BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  table_name VARCHAR(40) NOT NULL,
  record_id  INT UNSIGNED NOT NULL,
  action     VARCHAR(10) NOT NULL,
  changed_by VARCHAR(100) NOT NULL,
  changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  old_values VARCHAR(500) NULL,
  new_values VARCHAR(500) NULL,
  KEY ix_audit_record (table_name, record_id)
) ENGINE=InnoDB;

CREATE TRIGGER trg_person_audit AFTER UPDATE ON person
FOR EACH ROW
  INSERT INTO audit_log (table_name, record_id, action, changed_by, old_values, new_values)
  VALUES ('person', OLD.person_id, 'UPDATE', CURRENT_USER(),
          CONCAT('status=', OLD.status, ';household=', OLD.household_id),
          CONCAT('status=', NEW.status, ';household=', NEW.household_id));

-- Reporting view ---------------------------------------------------------
CREATE VIEW v_active_beneficiaries AS
SELECT p.person_id, p.first_name, p.last_name, p.sex, p.date_of_birth,
       TIMESTAMPDIFF(YEAR, p.date_of_birth, CURDATE()) AS age_years,
       c.name AS community, d.name AS district
FROM person p
JOIN household h  ON h.household_id = p.household_id
JOIN community c  ON c.community_id = h.community_id
JOIN district d   ON d.district_id  = c.district_id
WHERE p.status = 'active';
