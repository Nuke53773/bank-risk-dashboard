INSERT INTO customers (customer_id, full_name, birth_year, country, city, employment_type, annual_income)
VALUES
(1, 'Ana Müller', 1996, 'CH', 'Zurich', 'salaried', 95000),
(2, 'Luca Rossi', 1988, 'CH', 'Geneva', 'self-employed', 120000),
(3, 'Mariam Beridze', 2001, 'GE', 'Zurich', 'student', 18000),
(4, 'Thomas Keller', 1979, 'CH', 'Lausanne', 'salaried', 78000);

INSERT INTO loans (loan_id, customer_id, product_type, origination_date, principal_chf,
interest_rate, term_months, collateral_type, region, industry, status)
VALUES
(101, 1, 'personal', '2024-01-10', 15000, 0.079, 36, 'none', 'Zurich', 'services', 'active'),
(102, 2, 'mortgage', '2022-06-01', 600000, 0.022, 300, 'property', 'Geneva', 'n/a', 'active'),
(103, 3, 'credit_line', '2023-09-15', 5000, 0.120, 24, 'none', 'Zurich', 'n/a', 'active'),
(104, 4, 'auto', '2023-03-01', 28000, 0.055, 60, 'car', 'Vaud', 'manufacturing', 'active');

INSERT INTO payments (loan_id, due_date, paid_date, amount_due_chf, amount_paid_chf)
VALUES
(101, '2024-11-01', '2024-11-01', 460, 460),
(101, '2024-12-01', '2024-12-10', 460, 460),
(101, '2025-01-01', '2025-01-01', 460, 460),

(102, '2024-11-01', '2024-11-01', 2400, 2400),
(102, '2024-12-01', '2024-12-01', 2400, 2400),

(103, '2024-11-15', NULL, 250, 0),
(103, '2024-12-15', NULL, 250, 0),

(104, '2024-11-01', '2024-11-05', 540, 540),
(104, '2024-12-01', '2024-12-03', 540, 540);

UPDATE loans SET status = 'defaulted' WHERE loan_id = 103;

INSERT INTO defaults (loan_id, default_date, recovery_chf, writeoff_chf)
VALUES (103, '2025-02-01', 300, 800);
--just some sample data