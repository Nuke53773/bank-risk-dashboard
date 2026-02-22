-- Customer risk ranking

WITH customer_base AS (
  SELECT
    c.customer_id,
    c.full_name,
    c.city,
    c.employment_type,
    c.annual_income
  FROM customers c
),

customer_portfolio AS (
  SELECT
    l.customer_id,
    COUNT(*) AS loans_count,
    SUM(l.principal_chf) AS exposure_chf,
    SUM(CASE WHEN l.status = 'defaulted' THEN 1 ELSE 0 END) AS defaulted_loans,
    MAX(ld.max_dpd) AS worst_dpd,
    SUM(COALESCE(ld.arrears_chf, 0)) AS total_arrears_chf
  FROM loans l
  LEFT JOIN loan_delinquency_view ld ON ld.loan_id = l.loan_id
  GROUP BY l.customer_id
),

scored AS (
  SELECT
    cb.customer_id,
    cb.full_name,
    cb.city,
    cb.employment_type,
    cb.annual_income,

    cp.loans_count,
    cp.exposure_chf,
    cp.defaulted_loans,
    cp.worst_dpd,
    cp.total_arrears_chf,

    -- Simple explainable score (0..~200+)
    (
      -- Delinquency severity
      CASE
        WHEN cp.worst_dpd >= 90 THEN 70
        WHEN cp.worst_dpd >= 60 THEN 50
        WHEN cp.worst_dpd >= 31 THEN 35
        WHEN cp.worst_dpd >= 1  THEN 15
        ELSE 0
      END
      +
      -- Arrears size
      CASE
        WHEN cp.total_arrears_chf >= 5000 THEN 40
        WHEN cp.total_arrears_chf >= 2000 THEN 30
        WHEN cp.total_arrears_chf >= 500  THEN 20
        WHEN cp.total_arrears_chf >  0    THEN 10
        ELSE 0
      END
      +
      -- Default is a big red flag
      CASE WHEN cp.defaulted_loans > 0 THEN 80 ELSE 0 END
      +
      -- Income risk (lower income = higher risk)
      CASE
        WHEN cb.annual_income < 25000 THEN 25
        WHEN cb.annual_income < 40000 THEN 15
        WHEN cb.annual_income < 60000 THEN 8
        ELSE 0
      END
      +
      -- Employment risk
      CASE cb.employment_type
        WHEN 'unemployed' THEN 25
        WHEN 'student' THEN 12
        WHEN 'self-employed' THEN 8
        ELSE 0
      END
    ) AS risk_score
  FROM customer_base cb
  JOIN customer_portfolio cp ON cp.customer_id = cb.customer_id
)

SELECT
  customer_id,
  full_name,
  city,
  employment_type,
  annual_income,
  loans_count,
  ROUND(exposure_chf, 0) AS exposure_chf,
  defaulted_loans,
  worst_dpd,
  ROUND(total_arrears_chf, 2) AS total_arrears_chf,
  risk_score
FROM scored
ORDER BY risk_score DESC, total_arrears_chf DESC
LIMIT 20;
