--QUERIES
-- Vero
-- How do subscription rates compare between customers who have been reported dissatisfaction and those who have not?

/*
SELECT COUNT(s.subscription_id), s.status
FROM subscriptions s
GROUP BY s.status;

SELECT COUNT(DISTINCT cf.customer_id)
FROM customer_feedback cf
WHERE (cf.rating IN (1, 2)) OR cf.issue_status IN ('open', 'in_progress');

SELECT COUNT(DISTINCT cf.customer_id)
FROM customer_feedback cf
WHERE ((cf.rating IN (1, 2)) OR cf.issue_status IN ('open', 'in_progress')) 
AND EXISTS (SELECT s.customer_id
            FROM subscriptions s
            WHERE s.status = 'cancelled' AND s.customer_id = cf.customer_id);


SELECT COUNT(c.customer_id)
FROM customers c;


SELECT COUNT(c.customer_id)
FROM customers c
WHERE NOT EXISTS (SELECT cf.customer_id
                FROM customer_feedback cf
                WHERE c.customer_id = cf.customer_id AND ((cf.rating IN (1, 2)) OR cf.issue_status IN ('open', 'in_progress')))
AND EXISTS (SELECT s.customer_id
            FROM subscriptions s
            WHERE s.status = 'cancelled' AND s.customer_id = c.customer_id);


-- FINAL QUERY

SELECT c.customer_id,
CASE 
    WHEN EXISTS ( 
        SELECT 1
        FROM customer_feedback cf
        WHERE cf.customer_id = c.customer_id AND ((cf.rating IN (1, 2)) OR cf.issue_status IN ('open', 'in_progress'))
    ) THEN 'Disatisfied'
ELSE 'No recorded disatisfaction'
END AS customer_group 
FROM customers c;
*/

CREATE VIEW customer_dissatisfaction_classification AS
SELECT c.customer_id,
CASE 
    WHEN EXISTS ( 
        SELECT 1
        FROM customer_feedback cf
        WHERE cf.customer_id = c.customer_id AND ((cf.rating IN (1, 2)) OR cf.issue_status IN ('open', 'in_progress'))
    ) THEN 'Dissatisfied'
ELSE 'No recorded dissatisfaction'
END AS customer_group 
FROM customers c;

/*
SELECT * FROM customer_dissatisfaction_classification;

SELECT cdc.customer_id, cdc.customer_group,
CASE 
    WHEN EXISTS (
        SELECT 1
        FROM subscriptions s
        WHERE s.status = 'cancelled' AND s.customer_id = cdc.customer_id
    ) THEN 1
ELSE 0 
END has_cancelled
FROM customer_dissatisfaction_classification cdc;
*/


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


--Vero
--Which  delivery areas have the highest proportion of failed delivery attempts, and how do they compare to the overal average

-- \dt run_stops

/*SELECT rs.stop_status, COUNT(rs.stop_status) AS "Total Stops"
FROM run_stops rs
WHERE rs.stop_status IN ('completed', 'failed')
GROUP BY rs.stop_status

SELECT da.area_name, COUNT(rs.stop_status) AS "Attempted Stops"
FROM delivery_areas da
JOIN delivery_rounds dr ON da.delivery_area_id = dr.delivery_area_id
JOIN run_stops rs ON dr.delivery_round_id = rs.delivery_round_id
WHERE rs.stop_status IN ('completed', 'failed')
GROUP BY da.area_name;
*/



/*SELECT da.area_name, COUNT(rs.stop_status) AS "Attempted Stops",
SUM(CASE WHEN rs.stop_status = 'failed' THEN 1 ELSE 0 END) AS "Failed Stops"
FROM delivery_areas da
JOIN delivery_rounds dr ON da.delivery_area_id = dr.delivery_area_id
JOIN run_stops rs ON dr.delivery_round_id = rs.delivery_round_id
WHERE rs.stop_status IN ('completed', 'failed')
GROUP BY da.area_name;
*/

--calculate failure rate

SELECT da.area_name, COUNT(rs.stop_status) AS "Attempted Stops",
SUM(CASE WHEN rs.stop_status = 'failed' THEN 1 ELSE 0 END) AS "Failed Stops",
ROUND(SUM(CASE WHEN rs.stop_status = 'failed' THEN 1 ELSE 0 END) * 100.0 / COUNT(rs.stop_status), 2) AS "Failure Rate",
(
 SELECT ROUND(SUM(CASE WHEN rs2.stop_status = 'failed' THEN 1 ELSE 0 END) * 100.0 / COUNT(rs2.stop_status), 2)
 FROM run_stops rs2
 WHERE rs2.stop_status IN ('completed', 'failed')
) AS "Overall Failure Rate"
FROM delivery_areas da
JOIN delivery_rounds dr ON da.delivery_area_id = dr.delivery_area_id
JOIN run_stops rs ON dr.delivery_round_id = rs.delivery_round_id
WHERE rs.stop_status IN ('completed', 'failed')
GROUP BY da.area_name
ORDER BY "Failure Rate" DESC;



/*
--ATTENTION these commented out queries are not for the submission
they were candidates for the final 5 of the showcase

--Muhamed 
--Which box plans have the most active subscriptions?

SELECT
    p.box_plan_id,
    p.plan_name,
    COUNT(s.subscription_id) AS active_subscriptions
FROM box_plans AS p
LEFT JOIN subscriptions AS s
    ON s.box_plan_id = p.box_plan_id
    AND s.status = 'active'
    AND s.start_date <= CURRENT_DATE
GROUP BY p.box_plan_id, p.plan_name
ORDER BY active_subscriptions DESC, p.box_plan_id;

--Which boxes should the packing team prioritise?

SELECT
    b.box_id,
    p.plan_name,
    b.scheduled_delivery_date,
    CURRENT_DATE - b.scheduled_delivery_date AS days_overdue
FROM boxes AS b
JOIN subscriptions AS s ON s.subscription_id = b.subscription_id
JOIN box_plans AS p ON p.box_plan_id = s.box_plan_id
WHERE b.box_status = 'pending'
  AND b.scheduled_delivery_date <= CURRENT_DATE + 2
ORDER BY b.scheduled_delivery_date, b.box_id;
*/

--Which available batches should packers use first to reduce waste?

/*
SELECT
    b.batch_id,
    p.product_name,
    pr.producer_name,
    b.supplier_batch_code,
    b.expiry_date,
    b.expiry_date - CURRENT_DATE AS days_until_expiry
FROM product_batches AS b
JOIN producer_products AS pp
    ON pp.producer_product_id = b.producer_product_id
JOIN products AS p ON p.product_id = pp.product_id
JOIN producers AS pr ON pr.producer_id = pp.producer_id
WHERE b.batch_status = 'available'
  AND b.expiry_date BETWEEN CURRENT_DATE AND CURRENT_DATE + 6
ORDER BY b.expiry_date, p.product_name, b.batch_id;
*/
