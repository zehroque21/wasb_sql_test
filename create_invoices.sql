-- Build the SUPPLIER and INVOICE tables for SExI.
--
-- Data sources:
--   * finance/invoices_due/*.txt (one file per invoice)
--
-- Notes on the spec:
--   * Supplier ids are not present in the source data. The test asks for ids
--     assigned in alphabetical order of the supplier name, so we materialise
--     a small staging set and call row_number() once. That way the supplier
--     id values are deterministic and survive re-runs.
--   * Each invoice due date in the source files is written as "N months from
--     now". We interpret that as "the last day of the month N months after
--     today" so the script keeps working even if executed on a later date,
--     which matches the spec "we always pay invoices on the last day of the
--     month".
--   * last_day_of_month(d) is a Trino built-in; we add (N - 1) months to the
--     end-of-this-month anchor to land on the Nth end-of-month.

USE memory.default;

DROP TABLE IF EXISTS invoice;
DROP TABLE IF EXISTS supplier;

CREATE TABLE supplier (
    supplier_id TINYINT,
    name        VARCHAR
);

CREATE TABLE invoice (
    supplier_id     TINYINT,
    invoice_ammount DECIMAL(8, 2),
    due_date        DATE
);

-- Populate the supplier table. The row_number() assignment is computed over
-- the distinct supplier names in alphabetical order, which matches the spec
-- and guarantees a stable id even across re-runs.
INSERT INTO supplier (supplier_id, name)
SELECT
    CAST(row_number() OVER (ORDER BY name) AS TINYINT) AS supplier_id,
    name
FROM (
    SELECT DISTINCT name FROM (VALUES
        -- crazy_catering.txt
        ('Catering Plus'),
        -- brilliant_bottles.txt
        ('Catering Plus'),
        -- disco_dj.txt
        ('Dave''s Discos'),
        -- excellent_entertainment.txt
        ('Entertainment tonight'),
        -- fantastic_ice_sculptures.txt
        ('Ice Ice Baby'),
        -- awesome_animals.txt
        ('Party Animals')
    ) AS t(name)
) d;

-- Now that the suppliers are persisted, join back on name to resolve each
-- invoice and translate the relative due date into an absolute end-of-month.
INSERT INTO invoice (supplier_id, invoice_ammount, due_date)
SELECT
    s.supplier_id,
    r.amount,
    last_day_of_month(
        DATE_ADD('month', CAST(r.months_from_now AS INTEGER), CURRENT_DATE)
    ) AS due_date
FROM (VALUES
    ('Catering Plus',         DECIMAL '1500.00', TINYINT '3'),
    ('Catering Plus',         DECIMAL '2000.00', TINYINT '2'),
    ('Dave''s Discos',        DECIMAL  '500.00', TINYINT '1'),
    ('Entertainment tonight', DECIMAL '6000.00', TINYINT '3'),
    ('Ice Ice Baby',          DECIMAL '4000.00', TINYINT '6'),
    ('Party Animals',         DECIMAL '6000.00', TINYINT '3')
) AS r(name, amount, months_from_now)
JOIN supplier s ON s.name = r.name;
