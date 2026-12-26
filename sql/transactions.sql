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
