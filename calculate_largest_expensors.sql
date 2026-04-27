-- Report the employees who expensed more than 1000 of goods or services.
--
-- Per spec:
--   * expensed_amount       = EXPENSE.unit_price * EXPENSE.quantity
--   * total_expensed_amount = SUM(expensed_amount) grouped by employee_id
--   * employee_name         = first_name || ' ' || last_name
--   * manager_name          = same concatenation for the employee whose
--                             employee_id equals manager_id
--
-- A LEFT JOIN is used to resolve the manager so employees without a manager
-- (or with a dangling manager_id) still show up with NULL manager fields,
-- rather than being silently dropped from the result.

USE memory.default;

SELECT
    emp.employee_id,
    emp.first_name || ' ' || emp.last_name           AS employee_name,
    emp.manager_id,
    mgr.first_name || ' ' || mgr.last_name           AS manager_name,
    SUM(ex.unit_price * ex.quantity)                 AS total_expensed_amount
FROM expense ex
JOIN employee emp  ON emp.employee_id = ex.employee_id
LEFT JOIN employee mgr ON mgr.employee_id = emp.manager_id
GROUP BY
    emp.employee_id,
    emp.first_name,
    emp.last_name,
    emp.manager_id,
    mgr.first_name,
    mgr.last_name
HAVING SUM(ex.unit_price * ex.quantity) > 1000
ORDER BY total_expensed_amount DESC;
