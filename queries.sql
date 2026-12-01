-- Example analytical queries (MySQL 8.0+ window functions). Run after schema.sql and seed.sql.
USE ngo_registry;

-- 1. Likely duplicate people: same normalised name and date of birth
SELECT person_id, first_name, last_name, date_of_birth, dup_count, rn
FROM (
  SELECT p.*,
         COUNT(*)     OVER (PARTITION BY name_key, date_of_birth) AS dup_count,
         ROW_NUMBER() OVER (PARTITION BY name_key, date_of_birth ORDER BY created_at, person_id) AS rn
  FROM person p
) x
WHERE dup_count > 1
ORDER BY name_key, rn;

-- 2. Most recent enrolment for each person
SELECT person_id, programme_id, start_date, end_date
FROM (
  SELECT e.*, ROW_NUMBER() OVER (PARTITION BY person_id ORDER BY start_date DESC, enrolment_id DESC) AS rn
  FROM enrolment e
) x
WHERE rn = 1;

-- 3. Communities ranked by active beneficiaries within each district
SELECT district, community, active_beneficiaries,
       RANK() OVER (PARTITION BY district ORDER BY active_beneficiaries DESC) AS rank_in_district
FROM (
  SELECT district, community, COUNT(*) AS active_beneficiaries
  FROM v_active_beneficiaries
  GROUP BY district, community
) t
ORDER BY district, rank_in_district;

-- 4. Gender disaggregation by district, with subtotals and a grand total
SELECT district, sex, COUNT(*) AS beneficiaries
FROM v_active_beneficiaries
GROUP BY district, sex WITH ROLLUP;

-- 5. Days between consecutive interventions for each person
SELECT person_id, intervention_date,
       DATEDIFF(intervention_date,
                LAG(intervention_date) OVER (PARTITION BY person_id ORDER BY intervention_date)) AS days_since_previous
FROM intervention
ORDER BY person_id, intervention_date;

-- 6. Monthly interventions with a running total
SELECT month, interventions, SUM(interventions) OVER (ORDER BY month) AS running_total
FROM (
  SELECT DATE_FORMAT(intervention_date, '%Y-%m') AS month, COUNT(*) AS interventions
  FROM intervention
  GROUP BY DATE_FORMAT(intervention_date, '%Y-%m')
) m
ORDER BY month;

-- 7. Data-quality check: active beneficiaries whose household has no contact phone
SELECT p.person_id, p.first_name, p.last_name, h.head_name
FROM person p
JOIN household h ON h.household_id = p.household_id
WHERE p.status = 'active' AND h.contact_phone IS NULL;
