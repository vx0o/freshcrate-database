SECURITY IMPLEMENTATION  (up2507999)
--ROLES

--Create roles
CREATE ROLE fc_driver NOLOGIN;
CREATE ROLE fc_packer NOLOGIN;
CREATE ROLE fc_packing_supervisor NOLOGIN;
CREATE ROLE fc_route_coordinator NOLOGIN;
CREATE ROLE fc_warehouse_staff NOLOGIN;
CREATE ROLE fc_quality_inspector NOLOGIN;
CREATE ROLE finance_staff NOLOGIN;
CREATE ROLE management NOLOGIN;
CREATE ROLE db_admin NOLOGIN;


--Remove default connection privilidges
REVOKE CONNECT ON DATABASE cw1 FROM PUBLIC;

-- Allow operational roles ot conncect
GRANT CONNECT ON DATABASE cw1 
TO fc_driver, fc_packer, fc_packing_supervisor,
 fc_route_coordinator, fc_warehouse_staff,
  fc_quality_inspector, finance_staff, management;

GRANT USAGE ON SCHEMA public
TO fc_driver, fc_packer, fc_packing_supervisor,
 fc_route_coordinator, fc_warehouse_staff,
  fc_quality_inspector, finance_staff, management;


--Removes any schemma creation permission granted to every role through public
REVOKE CREATE ON SCHEMA public FROM PUBLIC;

--DRIVER PRIVILEGES

--read delivery_rounds table
GRANT SELECT ON delivery_rounds TO fc_driver;

-- read the runstops
GRANT SELECT ON run_stops TO fc_driver;

--restrict  update only to certain collumns of use  
GRANT UPDATE (stop_status, actual_arrival_time)
ON run_stops TO fc_driver;

--read addresses
GRANT SELECT (customer_d_address_id, address_line_1, address_line_2, postcode)
ON customer_delivery_addresses TO fc_driver;



--PACKER PRIVILEGES
GRANT SELECT ON boxes, box_plan_items, box_items, product_batches, products TO fc_packer;

GRANT UPDATE (box_status) ON boxes TO fc_packer;

GRANT INSERT (box_id, batch_id, quantity, box_item_status) 
ON box_items
to fc_packer;

--box_item_id is SERIAL and uses a sequence to generate IDs automatically.
--The packer needs usage on this sequence to insert new box_items
--without manually provding a box_item_id

GRANT USAGE ON SEQUENCE box_items_box_item_id_seq
TO fc_packer;




--PACKER SUPERVISOR

--Inherit perms
GRANT fc_packer TO fc_packing_supervisor;

--Allow supervisors to correct quantities and assigned batches 

GRANT UPDATE (batch_id, quantity, box_item_status)
ON box_items
TO fc_packing_supervisor;

--Route coordinator perms
GRANT SELECT ON delivery_rounds, run_stops, boxes, customer_delivery_addresses, vehicles, staff
TO fc_route_coordinator;


--Schedule delivery rounds
GRANT INSERT (staff_id, delivery_area_id, planned_start_time, planned_end_time, run_status)
ON delivery_rounds TO fc_route_coordinator;


--Allow rescheduling

GRANT UPDATE (staff_id, delivery_area_id, planned_start_time, planned_end_time, run_status)
ON delivery_rounds TO fc_route_coordinator;

--Manage the delivery stops

--Create delivery stops
GRANT INSERT (delivery_round_id, customer_address_id, stop_sequence, planned_arrival_time, stop_status)
ON run_stops to fc_route_coordinator;

--Reassigned and reschedule stops
GRANT UPDATE (delivery_round_id, customer_address_id, stop_sequence, planned_arrival_time, stop_status)
ON run_stops to fc_route_coordinator;

GRANT USAGE ON SEQUENCE delivery_rounds_delivery_round_id_seq, run_stops_run_stop_id_seq
TO fc_route_coordinator;


--WAREHOUSE STAFF PRIVILEGES

--view products, suppliers and inventory
GRANT SELECT ON products, producers, producer_products, product_batches
TO fc_warehouse_staff;


-- record newly received product batches
GRANT INSERT (producer_product_id, supplier_batch_code, received_date, quantity_received, 
expiry_date, batch_status)
ON product_batches TO fc_warehouse_staff;


--  update inventory batch status
GRANT UPDATE (batch_status)
ON product_batches TO fc_warehouse_staff;

GRANT USAGE ON SEQUENCE product_batches_batch_id_seq
TO fc_warehouse_staff;

--quality inspector

-- view products, batches, packed box contents and customer complaints
GRANT SELECT ON products, producer_products, product_batches, boxes, box_items, customer_feedback
TO fc_quality_inspector;

--  change batch availability when products fail quality inspection
GRANT UPDATE (batch_status)
ON product_batches TO fc_quality_inspector;

-- update complaint investigations
GRANT UPDATE (issue_status, resolution_details, resolved_date)
ON customer_feedback TO fc_quality_inspector;

--FINANCE STAFF PRIVILEGES

--view payments and subscription information
GRANT SELECT ON payments, subscriptions, box_plans 
TO finance_staff;

-- insert payments transactions
GRANT INSERT (subscription_id, payment_date, amount, payment_method, payment_status, transaction_type)
ON payments TO finance_staff;

-- update payment proccessing status
GRANT UPDATE (payment_status)
ON payments TO finance_staff;

GRANT USAGE ON SEQUENCE payments_payment_id_seq
TO finance_staff;

--MANAGMENT PRIVILEGES
--managment requires read-only access to buinsess informartion for monitioring  and suprt decsion making.

--view delivery areas and subscription plan information
GRANT SELECT ON delivery_areas, box_plans 
TO management;

--Management reporting views
--customer dissatisfactipon and cancellations
--this is to present aggrated result without the individual customer details

CREATE VIEW management_customer_retention AS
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


--uses the existing query to display failed delivery attemots and rates by area
CREATE VIEW management_delivery_performance AS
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
GROUP BY da.area_name;


--uses the exisitng payments_total iew to display revenue by box plan without individual payment details

CREATE VIEW management_revenue AS
SELECT bp.plan_name AS "Plan Name", SUM (pt."Net Amount") AS "Net Amount"
FROM payments_total pt
JOIN subscriptions s ON pt."Subscription ID" = s.subscription_id
JOIN box_plans bp ON s.box_plan_id = bp.box_plan_id
GROUP BY bp.plan_name; 


-- Grant acces to the view to the managers

GRANT SELECT ON management_customer_retention, management_delivery_performance, management_revenue
TO management;

--- no INSERT DELETE or UPDATE are granted as managemnt does nto require acces to individual customer 
records, feedback or payments transacrions.


-- DB administrator
--allow the dba to connect to the FreshCrate database

GRANT CONNECT ON DATABASE cw1
to db_admin;

--alow access to the public schema and creation of new objects

GRANT USAGE, CREATE ON SCHEMA public
to db_admin;

--grant full data priviledges on existing tables

GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA PUBLIC
TO db_admin;

--grant full priviledges on all sequences
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public
TO db_admin;

--ACCOUNT SET UP
--run from terminal 1

--driver test account
CREATE ROLE test_driver LOGIN;
GRANT fc_driver TO test_driver;

-- management test account
CREATE ROLE test_manager LOGIN;
GRANT management TO test_manager;

-- Verify the connected user
SELECT current_user, session_user;

-- TEST 1A: Authorised Access
--Drivers should be able to view delivery stop information
SELECT run_stop_id, stop_status
FROM run_stops
LIMIT 5;

-- TEST 1B: Unathorised access
--Drivers should not be able to view financial information
SELECT * 
FROM payments;

-- TEST 2A: Authorised access
-- Management should be able to read aggregated customer reports
SELECT *
FROM management_customer_retention;

-- TEST 2B: Unauthorised access
-- Management should NOT be able to read individual payment records
SELECT *
FROM payments;

*/

