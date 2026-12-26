--Transaction 1 (up2507999)

SELECT run_stop_id, stop_status, actual_arrival_time
FROM run_stops
WHERE stop_status = 'pending'
ORDER BY run_stop_id
LIMIT 5;

BEGIN;
UPDATE run_stops
SET
    stop_status = 'completed',
    actual_arrival_time = CURRENT_TIMESTAMP
    WHERE run_stop_id = 141
    AND stop_status IN ('pending', 'arrived')
    RETURNING run_stop_id, delivery_round_id, stop_status, actual_arrival_time;

ROLLBACK; 

BEGIN;

EXPLAIN ANALYZE
UPDATE run_stops
SET
    stop_status = 'completed',
    actual_arrival_time = COALESCE(actual_arrival_time, CURRENT_TIMESTAMP)
WHERE run_stop_id = 141
  AND stop_status IN ('pending', 'arrived');

ROLLBACK;

EXPLAIN ANALYZE
WITH customer_cancellation_status AS (
    SELECT cdc.customer_id, cdc.customer_group,
    CASE 
    WHEN EXISTS (
        SELECT 1
        FROM subscriptions s
        WHERE s.status = 'cancelled' AND s.customer_id = cdc.customer_id
    ) THEN 1
    ELSE 0 
    END has_cancelled
    FROM customer_dissatisfaction_classification cdc 
)
SELECT ccs.customer_group AS "Customer Group",
    COUNT(ccs.customer_id) AS "Total Customers",
    SUM(ccs.has_cancelled) AS "Cancelled Customers",
    ROUND(SUM(ccs.has_cancelled) * 100.0 / COUNT(ccs.customer_id), 2)  || '%' AS "Cancellation Percenatge"
FROM customer_cancellation_status ccs
GROUP BY ccs.customer_group;

-- Checking whether the index on customer feedback already exists
SELECT indexname, indexdef
FROM pg_indexes
WHERE tablename = 'customer_feedback';

--Transaction from appendix that was not used for the demonstartion (up2507999)

SELECT dr.*
FROM delivery_rounds dr
WHERE dr.staff_id = 10 AND planned_start_time >= '2026-11-19' AND planned_start_time < '2026-11-20'

SELECT dr.delivery_round_id, dr.staff_id, rs.run_stop_id, rs.stop_sequence, rs.planned_arrival_time, rs.stop_status
FROM delivery_rounds dr
JOIN run_stops rs ON dr.delivery_round_id = rs.delivery_round_id
WHERE dr.staff_id = 10 AND dr.planned_start_time >= '2026-11-19' AND dr.planned_start_time < '2026-11-20'

EXPLAIN ANALYZE
SELECT dr.delivery_round_id, dr.staff_id, rs.run_stop_id, rs.stop_sequence, cda.address_line_1, cda.postcode, rs.planned_arrival_time, rs.stop_status
FROM delivery_rounds dr
JOIN run_stops rs ON dr.delivery_round_id = rs.delivery_round_id
JOIN customer_delivery_addresses cda ON rs.customer_address_id = cda.customer_d_address_id
WHERE dr.staff_id = 10 AND dr.planned_start_time >= '2026-11-19' AND dr.planned_start_time < '2026-11-20'
ORDER BY dr.planned_start_time, dr.delivery_round_id, rs.stop_sequence;

WHERE dr.staff_id = 10
  AND dr.planned_start_time >= CURRENT_DATE
  AND dr.planned_start_time < CURRENT_DATE + INTERVAL '1 day'

*/

