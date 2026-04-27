-- Build the EMPLOYEE table for SExI (Silverbullet Expenses and Invoices).
--
-- Data source: hr/employee_index.csv
-- The test spec pins employee_id and manager_id to TINYINT; the remaining
-- columns are stored as VARCHAR since the CSV values are free-form strings.
--
-- The Trino `memory` connector does not read files directly, so we inline the
-- CSV contents as literal rows. A dedicated DROP keeps the script re-runnable.

USE memory.default;

DROP TABLE IF EXISTS employee;

CREATE TABLE employee (
    employee_id TINYINT,
    first_name  VARCHAR,
    last_name   VARCHAR,
    job_title   VARCHAR,
    manager_id  TINYINT
);

INSERT INTO employee (employee_id, first_name, last_name, job_title, manager_id) VALUES
    (TINYINT '1', 'Ian',     'James',     'CEO',           TINYINT '4'),
    (TINYINT '2', 'Umberto', 'Torrielli', 'CSO',           TINYINT '1'),
    (TINYINT '3', 'Alex',    'Jacobson',  'MD EMEA',       TINYINT '2'),
    (TINYINT '4', 'Darren',  'Poynton',   'CFO',           TINYINT '2'),
    (TINYINT '5', 'Tim',     'Beard',     'MD APAC',       TINYINT '2'),
    (TINYINT '6', 'Gemma',   'Dodd',      'COS',           TINYINT '1'),
    (TINYINT '7', 'Lisa',    'Platten',   'CHR',           TINYINT '6'),
    (TINYINT '8', 'Stefano', 'Camisaca',  'GM Activation', TINYINT '2'),
    (TINYINT '9', 'Andrea',  'Ghibaudi',  'MD NAM',        TINYINT '2');
