-- Detect cycles in the manager approval chain.
--
-- Strategy:
--   Walk the manager relationship with a recursive CTE. For every employee we
--   follow manager_id upwards while tracking the ordered set of visited
--   employee_ids. As soon as we are about to step to someone already in the
--   visited list, we have closed a loop; the visited list describes it.
--
--   Emitting one row per employee on the cycle, with a canonical path rotated
--   so the lowest id appears first, collapses equivalent rotations of the
--   same cycle (e.g. 1->4->2 and 4->2->1) into identical `cycle_path` values
--   and keeps the result easy to read.
--
-- Output columns:
--   employee_id -> an employee that sits on a detected approval cycle.
--   cycle_path  -> canonical comma-separated employee_ids describing the
--                  loop, rotated so the lowest id appears first. The final
--                  step back to the starting id is implied, not repeated.

USE memory.default;

WITH RECURSIVE walk (start_id, current_id, path, closed) AS (
    SELECT
        e.employee_id,
        e.employee_id,
        ARRAY[e.employee_id],
        false
    FROM employee e

    UNION ALL

    -- Step one level up the management chain. The `closed` guard stops the
    -- walk the instant we re-enter a previously visited employee, which is
    -- what actually makes the recursion terminate for cyclical chains.
    SELECT
        w.start_id,
        e.manager_id,
        w.path || e.manager_id,
        contains(w.path, e.manager_id)
    FROM walk w
    JOIN employee e ON e.employee_id = w.current_id
    WHERE NOT w.closed
      AND e.manager_id IS NOT NULL
),
-- Keep only walks that actually closed back on the starting employee. Trim
-- the duplicated trailing id so the stored loop lists each member exactly
-- once.
closed_loops (start_id, loop_members) AS (
    SELECT
        start_id,
        slice(path, 1, cardinality(path) - 1)
    FROM walk
    WHERE closed
      AND element_at(path, cardinality(path)) = start_id
),
-- Rotate every loop so it starts at the lowest employee_id. All rotations of
-- the same cycle collapse to an identical canonical_path string.
canonical (employee_id, canonical_members) AS (
    SELECT
        start_id,
        slice(loop_members, min_pos, cardinality(loop_members) - min_pos + 1)
        || slice(loop_members, 1, min_pos - 1)
    FROM (
        SELECT
            start_id,
            loop_members,
            array_position(loop_members, array_min(loop_members)) AS min_pos
        FROM closed_loops
    ) t
)
SELECT DISTINCT
    employee_id,
    array_join(canonical_members, ',') AS cycle_path
FROM canonical
ORDER BY cycle_path, employee_id;
