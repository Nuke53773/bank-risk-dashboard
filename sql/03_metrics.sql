-- 0) Build a reusable view: loan_delinquency_view
DROP VIEW IF EXISTS loan_delinquency_view;

CREATE VIEW loan_delinquency_view AS
WITH params AS (
  SELECT date('2025-02-01') AS as_of
),
payment_status AS (
  SELECT
    p.loan_id,
    p.due_date,
    p.paid_date,
    p.amount_due_chf,
    p.amount_paid_chf,
    CASE
      WHEN p.paid_date IS NULL THEN CAST(julianday((SELECT as_of FROM params)) - julianday(p.due_date) AS INTEGER)
      ELSE CAST(julianday(p.paid_date) - julianday(p.due_date) AS INTEGER)
    END AS dpd
  FROM payments p
)
SELECT
  l.loan_id,
  l.customer_id,
  l.product_type,
  l.region,
  l.collateral_type,
  l.principal_chf,
  l.status,
  MAX(COALESCE(ps.dpd, 0)) AS max_dpd,
  SUM(CASE WHEN ps.paid_date IS NULL THEN (ps.amount_due_chf - ps.amount_paid_chf) ELSE 0 END) AS arrears_chf
FROM loans l
LEFT JOIN payment_status ps ON ps.loan_id = l.loan_id
GROUP BY l.loan_id;

-- 1) Portfolio snapshot
SELECT
  COUNT(*) AS loans_total,
  SUM(principal_chf) AS exposure_chf,
  SUM(CASE WHEN arrears_chf > 0 THEN 1 ELSE 0 END) AS loans_with_arrears,
  SUM(arrears_chf) AS total_arrears_chf,
  SUM(CASE WHEN status='defaulted' THEN 1 ELSE 0 END) AS defaulted_loans
FROM loan_delinquency_view;

-- 2) DPD buckets
SELECT
  CASE
    WHEN max_dpd <= 0 THEN '0 (on time)'
    WHEN max_dpd BETWEEN 1 AND 30 THEN '1-30 days'
    WHEN max_dpd BETWEEN 31 AND 60 THEN '31-60 days'
    WHEN max_dpd BETWEEN 61 AND 90 THEN '61-90 days'
    ELSE '90+ days'
  END AS dpd_bucket,
  COUNT(*) AS loans,
  SUM(principal_chf) AS exposure_chf,
  SUM(arrears_chf) AS arrears_chf
FROM loan_delinquency_view
GROUP BY dpd_bucket
ORDER BY
  CASE dpd_bucket
    WHEN '0 (on time)' THEN 1
    WHEN '1-30 days' THEN 2
    WHEN '31-60 days' THEN 3
    WHEN '61-90 days' THEN 4
    ELSE 5
  END;

-- 3) Default rate by region
SELECT
  region,
  COUNT(*) AS loans,
  SUM(principal_chf) AS exposure_chf,
  SUM(CASE WHEN status='defaulted' THEN 1 ELSE 0 END) AS defaulted_loans,
  ROUND(100.0 * SUM(CASE WHEN status='defaulted' THEN 1 ELSE 0 END) / COUNT(*), 2) AS default_rate_percent
FROM loan_delinquency_view
GROUP BY region
ORDER BY exposure_chf DESC;

-- 4) Default rate by product type
SELECT
  product_type,
  COUNT(*) AS loans,
  SUM(principal_chf) AS exposure_chf,
  SUM(CASE WHEN status='defaulted' THEN 1 ELSE 0 END) AS defaulted_loans,
  ROUND(100.0 * SUM(CASE WHEN status='defaulted' THEN 1 ELSE 0 END) / COUNT(*), 2) AS default_rate_percent
FROM loan_delinquency_view
GROUP BY product_type
ORDER BY exposure_chf DESC;

-- 5) Loss summary
SELECT
  COUNT(*) AS default_events,
  SUM(recovery_chf) AS total_recovery_chf,
  SUM(writeoff_chf) AS total_writeoff_chf
FROM defaults;
