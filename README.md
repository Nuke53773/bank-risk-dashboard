# This project was developed as part of my preparation for data science and quantitative finance roles.

# Bank loan risk dashboard (SQL based)

# This project simulates a retail banking and computes risk metrics using SQL.

# It demonstrates how payment behavior, delinquency, and defaults can be analyzed
# to monitor portfolio risk.

# Database structure

# This database contains 4 tables:
# Customers with borrow information (location, income, employment)
# Payments shows montly payments
# Loans shows contracsts and exposure informaiton
# Defaults: losses and default events
# Relationships: Customers -> loans -> Payments/Defaults

# This project calculates:

# TOtal portfolio exposure
# Customer level risk rankings
# Loans in arrears
# Deliquency buckets
# Default rate by region and by product type
# Portfolio losses and recoveries

# Customer risk score

# Customer are ranked using:
# Empoyment type
# Income level
# Default events
# Unpaid arrears amount
# Worst payment delinquency

# How to Run

# Create schema:
# sqlite3 database/bank.db ".read sql/01_schema.sql"

# Generate data:
# sqlite3 database/bank.db ".read sql/04_generate_data.sql"

# Run metrics:
# sqlite3 database/bank.db ".read sql/03_metrics.sql"

# Run customer risk ranking:
# sqlite3 database/bank.db ".read sql/05_customer_risk.sql"







