-- Build the EXPENSE table for SExI.
--
-- Data source: finance/receipts_from_last_night/*.txt
-- Each receipt file lists the employee by full name, unit price and quantity.
-- The test spec defines the column types explicitly, so we mirror them here.
-- employee_id values are resolved from the EMPLOYEE table populated by
-- create_employees.sql; running this script in isolation requires that script
-- to have been executed first.

USE memory.default;

DROP TABLE IF EXISTS expense;

CREATE TABLE expense (
    employee_id TINYINT,
    unit_price  DECIMAL(8, 2),
    quantity    TINYINT
);

-- Receipts inlined from finance/receipts_from_last_night/.
-- The join on full name keeps the mapping explicit and readable in case we
-- need to audit back to the source file.
INSERT INTO expense (employee_id, unit_price, quantity)
SELECT
    e.employee_id,
    CAST(r.unit_price AS DECIMAL(8, 2)) AS unit_price,
    CAST(r.quantity   AS TINYINT)       AS quantity
FROM (
    VALUES
        -- drinks.txt
        ('Alex',    'Jacobson',  DECIMAL  '6.50', TINYINT '14'),
        -- drinkies.txt
        ('Alex',    'Jacobson',  DECIMAL '11.00', TINYINT '20'),
        -- drinkss.txt
        ('Alex',    'Jacobson',  DECIMAL '22.00', TINYINT '18'),
        -- duh_i_think_i_got_too_many.txt
        ('Alex',    'Jacobson',  DECIMAL '13.00', TINYINT '75'),
        -- we_stopped_for_a_kebabs.txt
        ('Umberto', 'Torrielli', DECIMAL '17.50', TINYINT  '4'),
        -- ubers.txt
        ('Darren',  'Poynton',   DECIMAL '40.00', TINYINT  '9'),
        -- i_got_lost_on_the_way_home_and_now_im_in_mexico.txt
        ('Andrea',  'Ghibaudi',  DECIMAL '300.00', TINYINT  '1')
) AS r(first_name, last_name, unit_price, quantity)
JOIN employee e
    ON  e.first_name = r.first_name
    AND e.last_name  = r.last_name;
