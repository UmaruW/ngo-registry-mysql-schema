-- Synthetic seed data. Names, places and dates are invented for demonstration.
USE ngo_registry;

INSERT INTO district (name) VALUES ('Jinja'), ('Buikwe');
INSERT INTO community (district_id, name, latitude, longitude) VALUES
  (1, 'Kimaka',    0.4400, 33.2100),
  (1, 'Walukuba',  0.4250, 33.2280),
  (2, 'Njeru',     0.4300, 33.1500),
  (2, 'Lugazi',    0.3800, 32.9400);

INSERT INTO household (community_id, head_name, contact_phone) VALUES
  (1, 'Sarah Namuli',   '+256772000001'),
  (1, 'John Mugisha',   NULL),
  (2, 'Rose Auma',      '+256701000002'),
  (3, 'Peter Okello',   '+256755000003'),
  (4, 'Agnes Nabirye',  '+256772000004');

INSERT INTO person (household_id, first_name, last_name, sex, date_of_birth, status) VALUES
  (1, 'Grace',   'Namuli',  'F', '2012-03-14', 'active'),
  (1, 'grace ',  'NAMULI',  'F', '2012-03-14', 'active'),   -- likely duplicate of row 1
  (2, 'Moses',   'Mugisha', 'M', '2010-11-02', 'active'),
  (3, 'Esther',  'Auma',    'F', '2013-05-09', 'active'),
  (3, 'David',   'Auma',    'M', '2009-08-21', 'graduated'),
  (4, 'Brian',   'Okello',  'M', '2011-01-30', 'active'),
  (4, 'Joy',     'Okello',  'F', '2014-07-19', 'active'),
  (5, 'Ritah',   'Nabirye', 'F', '2012-12-05', 'exited');

INSERT INTO staff (full_name, job_role) VALUES ('Staff Member A', 'Mentor'), ('Staff Member B', 'Nurse');
INSERT INTO programme (name, pillar) VALUES
  ('School Sponsorship', 'Education'), ('Clinic Visits', 'Primary healthcare'), ('Mentorship', 'Mentorship');

INSERT INTO enrolment (person_id, programme_id, start_date, end_date, end_reason) VALUES
  (1, 1, '2022-01-10', NULL, NULL),
  (3, 1, '2021-01-12', NULL, NULL),
  (3, 3, '2023-02-01', NULL, NULL),
  (4, 1, '2022-01-10', NULL, NULL),
  (5, 1, '2019-01-14', '2024-11-30', 'Graduated'),
  (6, 1, '2023-01-09', NULL, NULL),
  (8, 1, '2020-01-13', '2023-06-30', 'Moved away');

INSERT INTO intervention (person_id, programme_id, staff_id, intervention_date, intervention_type) VALUES
  (1, 2, 2, '2026-01-15', 'Check-up'),
  (1, 2, 2, '2026-03-20', 'Check-up'),
  (1, 3, 1, '2026-04-02', 'Mentor visit'),
  (3, 3, 1, '2026-01-22', 'Mentor visit'),
  (3, 3, 1, '2026-02-26', 'Mentor visit'),
  (3, 3, 1, '2026-04-30', 'Mentor visit'),
  (4, 2, 2, '2026-02-11', 'Check-up'),
  (6, 3, 1, '2026-03-05', 'Mentor visit');
