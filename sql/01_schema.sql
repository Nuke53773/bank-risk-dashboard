PRAGMA foreign_keys = ON;

-- Customers
CREATE TABLE IF NOT EXISTS customers (
  customer_id     INTEGER PRIMARY KEY,
  full_name       TEXT NOT NULL,
  birth_year      INTEGER,
  country         TEXT,
  city            TEXT,
  employment_type TEXT,           
  annual_income   REAL,          
  created_at      TEXT NOT NULL DEFAULT (datetime('now'))
);

-- Loans
CREATE TABLE IF NOT EXISTS loans (
  loan_id          INTEGER PRIMARY KEY,
  customer_id      INTEGER NOT NULL,
  product_type     TEXT NOT NULL,  
  origination_date TEXT NOT NULL,  
  principal_chf    REAL NOT NULL,
  interest_rate    REAL NOT NULL,  
  term_months      INTEGER NOT NULL,
  collateral_type  TEXT,           
  region           TEXT,           
  industry         TEXT,           
  status           TEXT NOT NULL DEFAULT 'active', 
  FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

-- Payments
CREATE TABLE IF NOT EXISTS payments (
  payment_id      INTEGER PRIMARY KEY,
  loan_id         INTEGER NOT NULL,
  due_date        TEXT NOT NULL,  
  paid_date       TEXT,           
  amount_due_chf  REAL NOT NULL,
  amount_paid_chf REAL NOT NULL DEFAULT 0,
  FOREIGN KEY (loan_id) REFERENCES loans(loan_id)
);

-- Default events
CREATE TABLE IF NOT EXISTS defaults (
  default_id    INTEGER PRIMARY KEY,
  loan_id       INTEGER NOT NULL UNIQUE,
  default_date  TEXT NOT NULL,
  recovery_chf  REAL NOT NULL DEFAULT 0,
  writeoff_chf  REAL NOT NULL DEFAULT 0,
  FOREIGN KEY (loan_id) REFERENCES loans(loan_id)
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_loans_customer ON loans(customer_id);
CREATE INDEX IF NOT EXISTS idx_payments_loan ON payments(loan_id);
CREATE INDEX IF NOT EXISTS idx_payments_due ON payments(due_date);
