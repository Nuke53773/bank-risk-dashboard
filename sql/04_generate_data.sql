PRAGMA foreign_keys = ON;

BEGIN TRANSACTION;

-- 0) wipe existing data (order matters because of foreign keys)
DELETE FROM defaults;
DELETE FROM payments;
DELETE FROM loans;
DELETE FROM customers;

-- 1) parameters
-- We'll use a fixed "report date" so results are reproducible.
-- Payments will be generated for the 6 months BEFORE this date.
WITH
params AS (
  SELECT
    500 AS n_loans,
    date('2026-02-01') AS report_date
),

-- 2) generate numbers 1..500
nums(n) AS (
  SELECT 1
  UNION ALL
  SELECT n + 1 FROM nums, params WHERE n < params.n_loans
)

-- 3) insert customers (1 per loan for simplicity)
INSERT INTO customers (customer_id, full_name, birth_year, country, city, employment_type, annual_income)
SELECT
  n AS customer_id,
  'Customer ' || n AS full_name,
  1965 + (abs(random()) % 36) AS birth_year, -- 1965..2000
  CASE WHEN (abs(random()) % 10) = 0 THEN 'GE' ELSE 'CH' END AS country,
  CASE (abs(random()) % 5)
    WHEN 0 THEN 'Zurich'
    WHEN 1 THEN 'Geneva'
    WHEN 2 THEN 'Lausanne'
    WHEN 3 THEN 'Zug'
    ELSE 'Basel'
  END AS city,
  CASE (abs(random()) % 4)
    WHEN 0 THEN 'salaried'
    WHEN 1 THEN 'self-employed'
    WHEN 2 THEN 'student'
    ELSE 'unemployed'
  END AS employment_type,
  -- income: ~20k - 180k (biased upward a bit)
  ROUND(20000 + (abs(random()) % 160001), 0) AS annual_income
FROM nums;

-- 4) insert loans (1 per customer)
WITH
params AS (
  SELECT 500 AS n_loans
),
nums(n) AS (
  SELECT 1
  UNION ALL
  SELECT n + 1 FROM nums, params WHERE n < params.n_loans
)
INSERT INTO loans (
  loan_id, customer_id, product_type, origination_date,
  principal_chf, interest_rate, term_months,
  collateral_type, region, industry, status
)
SELECT
  1000 + n AS loan_id,
  n AS customer_id,

  -- product distribution (approx):
  -- 15% mortgage, 25% auto, 35% personal, 25% credit_line
  CASE
    WHEN (abs(random()) % 100) < 15 THEN 'mortgage'
    WHEN (abs(random()) % 100) < 40 THEN 'auto'
    WHEN (abs(random()) % 100) < 75 THEN 'personal'
    ELSE 'credit_line'
  END AS product_type,

  -- origination date: within last ~3 years
  date('2026-02-01', '-' || (abs(random()) % 1095) || ' days') AS origination_date,

  -- principal depends on product type (set below with a second CASE)
  CASE
    WHEN (abs(random()) % 100) < 15 THEN ROUND(250000 + (abs(random()) % 750001), 0) -- 250k..1,000k
    WHEN (abs(random()) % 100) < 40 THEN ROUND(12000 + (abs(random()) % 48001), 0)   -- 12k..60k
    WHEN (abs(random()) % 100) < 75 THEN ROUND(5000 + (abs(random()) % 45001), 0)    -- 5k..50k
    ELSE ROUND(1000 + (abs(random()) % 19001), 0)                                     -- 1k..20k
  END AS principal_chf,

  -- interest rate depends on product type (roughly)
  CASE
    WHEN (abs(random()) % 100) < 15 THEN ROUND(0.015 + (abs(random()) % 16) / 1000.0, 4) -- 1.5%..3.0%
    WHEN (abs(random()) % 100) < 40 THEN ROUND(0.030 + (abs(random()) % 41) / 1000.0, 4) -- 3.0%..7.0%
    WHEN (abs(random()) % 100) < 75 THEN ROUND(0.050 + (abs(random()) % 81) / 1000.0, 4) -- 5.0%..13.0%
    ELSE ROUND(0.060 + (abs(random()) % 121) / 1000.0, 4)                                -- 6.0%..18.0%
  END AS interest_rate,

  -- term months depends on product
  CASE
    WHEN (abs(random()) % 100) < 15 THEN 240 + (abs(random()) % 121)  -- 240..360
    WHEN (abs(random()) % 100) < 40 THEN 36 + (abs(random()) % 49)    -- 36..84
    WHEN (abs(random()) % 100) < 75 THEN 12 + (abs(random()) % 49)    -- 12..60
    ELSE 6 + (abs(random()) % 19)                                     -- 6..24
  END AS term_months,

  -- collateral
  CASE
    WHEN (abs(random()) % 100) < 15 THEN 'property'
    WHEN (abs(random()) % 100) < 40 THEN 'car'
    ELSE 'none'
  END AS collateral_type,

  -- region
  CASE (abs(random()) % 6)
    WHEN 0 THEN 'Zurich'
    WHEN 1 THEN 'Geneva'
    WHEN 2 THEN 'Vaud'
    WHEN 3 THEN 'Basel'
    WHEN 4 THEN 'Zug'
    ELSE 'Bern'
  END AS region,

  -- industry (simple categories)
  CASE (abs(random()) % 6)
    WHEN 0 THEN 'services'
    WHEN 1 THEN 'manufacturing'
    WHEN 2 THEN 'public'
    WHEN 3 THEN 'retail'
    WHEN 4 THEN 'tech'
    ELSE 'n/a'
  END AS industry,

  -- default status (~4% defaulted)
  CASE WHEN (abs(random()) % 100) < 4 THEN 'defaulted' ELSE 'active' END AS status
FROM nums;

-- 5) insert payments (6 months per loan)
WITH
params AS (SELECT date('2026-02-01') AS report_date),
loans_base AS (
  SELECT loan_id, principal_chf, interest_rate, term_months, status
  FROM loans
),
months(m) AS (
  SELECT 1
  UNION ALL
  SELECT m + 1 FROM months WHERE m < 6
)
INSERT INTO payments (loan_id, due_date, paid_date, amount_due_chf, amount_paid_chf)
SELECT
  lb.loan_id,
  date((SELECT report_date FROM params), '-' || m || ' months') AS due_date,

  -- paid_date logic:
  -- if defaulted: more likely unpaid
  -- if active: mostly paid, sometimes late
  CASE
    WHEN lb.status = 'defaulted' AND (abs(random()) % 100) < 60 THEN NULL
    WHEN lb.status = 'active' AND (abs(random()) % 100) < 10 THEN NULL
    ELSE date((SELECT report_date FROM params), '-' || m || ' months', '+' || (abs(random()) % 16) || ' days')
  END AS paid_date,

  -- amount due: simple amort-like proxy (principal/term + monthly interest)
  ROUND((lb.principal_chf / lb.term_months) + (lb.principal_chf * lb.interest_rate / 12.0), 2) AS amount_due_chf,

  -- amount paid: 0 if unpaid, else full amount
  CASE
    WHEN (
      (lb.status = 'defaulted' AND (abs(random()) % 100) < 60)
      OR (lb.status = 'active' AND (abs(random()) % 100) < 10)
    ) THEN 0
    ELSE ROUND((lb.principal_chf / lb.term_months) + (lb.principal_chf * lb.interest_rate / 12.0), 2)
  END AS amount_paid_chf
FROM loans_base lb
CROSS JOIN months;

-- 6) defaults table for defaulted loans (loss/recovery)
INSERT INTO defaults (loan_id, default_date, recovery_chf, writeoff_chf)
SELECT
  l.loan_id,
  date('2026-02-01', '-' || (30 + abs(random()) % 180) || ' days') AS default_date,
  ROUND(l.principal_chf * (0.05 + (abs(random()) % 26) / 100.0), 2) AS recovery_chf,   -- 5%..30%
  ROUND(l.principal_chf * (0.10 + (abs(random()) % 51) / 100.0), 2) AS writeoff_chf    -- 10%..60%
FROM loans l
WHERE l.status = 'defaulted';

COMMIT;
