-- Generate a monthly payment plan for each supplier.
--
-- Rules (distilled from the spec and the worked example in the README):
--   * The first payment is always on the last day of the current month, and
--     every subsequent payment falls on the last day of a following month.
--   * Each invoice is paid in equal monthly instalments, with the final
--     instalment landing on the last day of the invoice's due month. For an
--     invoice whose due date sits `m` calendar months after the first
--     payment date, the plan is `m` uniform instalments of
--     `invoice_ammount / m`. This matches the worked example in the README
--     (a 2000 invoice two months out => 2 payments of 1000, a 1500 invoice
--     three months out => 3 payments of 500).
--   * Suppliers with multiple invoices receive a single blended payment per
--     month equal to the sum of the still-active instalments across their
--     invoices. This naturally produces uneven monthly totals once the
--     shortest invoice is fully paid off, matching the Catering Plus
--     schedule in the README (1500, 1500, 500).
--   * `balance_outstanding` is the supplier-level balance remaining AFTER
--     the monthly payment has been applied, so the final month always ends
--     at zero.
--
-- Output columns (per spec): supplier_id, supplier_name, payment_amount,
--   balance_outstanding, payment_date.

USE memory.default;

WITH
-- Anchor the plan to the last day of the current month. Every invoice
-- becomes `number_of_payments = months_between(first_payment, due_date) + 1`
-- so that the due-month itself counts as the last instalment.
plan_anchor (first_payment) AS (
    SELECT last_day_of_month(CURRENT_DATE)
),
invoice_instalments AS (
    SELECT
        i.supplier_id,
        i.invoice_ammount,
        i.due_date,
        -- Both anchors are end-of-month, so date_diff gives an exact integer
        -- number of calendar months between first_payment and due_date, which
        -- is exactly the number of monthly instalments we need.
        date_diff('month', pa.first_payment, i.due_date) AS num_payments,
        i.invoice_ammount
            / date_diff('month', pa.first_payment, i.due_date) AS monthly_instalment
    FROM invoice i
    CROSS JOIN plan_anchor pa
),
-- Expand each invoice into one row per scheduled payment. payment_index 1
-- is the first payment (end of current month).
payment_schedule AS (
    SELECT
        ii.supplier_id,
        ii.invoice_ammount,
        ii.monthly_instalment,
        seq.payment_index,
        last_day_of_month(
            DATE_ADD('month', seq.payment_index - 1, pa.first_payment)
        ) AS payment_date
    FROM invoice_instalments ii
    CROSS JOIN plan_anchor pa
    CROSS JOIN UNNEST(sequence(1, CAST(ii.num_payments AS INTEGER))) AS seq(payment_index)
),
-- Aggregate back to one payment per supplier per month. This is where the
-- uneven monthly totals appear for suppliers holding multiple invoices with
-- different tenors.
supplier_monthly_payments AS (
    SELECT
        supplier_id,
        payment_date,
        SUM(monthly_instalment) AS payment_amount
    FROM payment_schedule
    GROUP BY supplier_id, payment_date
),
-- Compute the supplier-level running balance and subtract the current month's
-- payment to land on balance_outstanding AFTER the payment.
supplier_totals (supplier_id, total_amount) AS (
    SELECT supplier_id, SUM(invoice_ammount)
    FROM invoice
    GROUP BY supplier_id
),
running_balance AS (
    SELECT
        smp.supplier_id,
        smp.payment_date,
        smp.payment_amount,
        st.total_amount
            - SUM(smp.payment_amount) OVER (
                PARTITION BY smp.supplier_id
                ORDER BY smp.payment_date
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
              ) AS balance_outstanding
    FROM supplier_monthly_payments smp
    JOIN supplier_totals st ON st.supplier_id = smp.supplier_id
)
SELECT
    rb.supplier_id,
    s.name                              AS supplier_name,
    CAST(rb.payment_amount      AS DECIMAL(10, 2)) AS payment_amount,
    CAST(rb.balance_outstanding AS DECIMAL(10, 2)) AS balance_outstanding,
    rb.payment_date
FROM running_balance rb
JOIN supplier s ON s.supplier_id = rb.supplier_id
ORDER BY rb.supplier_id, rb.payment_date;
