CREATE TABLE DELIVERY_STOP_STATUS_HISTORY (
    history_id SERIAL PRIMARY KEY,
    run_stop_id INT NOT NULL REFERENCES run_stops(run_stop_id),
    old_status run_stop_status NOT NULL,
    new_status run_stop_status NOT NULL, 
    changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, 
    changed_by VARCHAR(100)
);


--1. Delivery Status Validation
--function
CREATE OR REPLACE FUNCTION validate_delivery_status()
RETURNS TRIGGER AS $$
BEGIN 
--allow update if the delivery status hasnt changed
    IF OLD.stop_status = NEW.stop_status THEN 
        RETURN NEW;
    END IF;

-- Prevent changes to final delivery statuses
    IF OLD.stop_status IN ('completed', 'failed', 'skipped') THEN
        RAISE EXCEPTION 'Delivery status cannot be changed';
    END IF;

--validate transitions from arrived
    IF OLD.stop_status = 'arrived'
    AND NEW.stop_status NOT IN ('completed', 'failed') THEN
        RAISE EXCEPTION 'Invalid status change from arrived';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_validate_delivery_status
BEFORE UPDATE OF stop_status
ON run_stops
FOR EACH ROW
EXECUTE FUNCTION validate_delivery_status();

--Auditing function
CREATE OR REPLACE FUNCTION audit_delivery_status_change()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO delivery_stop_status_history (run_stop_id, old_status, new_status, changed_by)
    VALUES (NEW.run_stop_id, OLD.stop_status, NEW.stop_status, SESSION_USER);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_audit_delivery_status_change
AFTER UPDATE OF stop_status
ON run_stops
FOR EACH ROW
WHEN (OLD.stop_status IS DISTINCT FROM NEW.stop_status)
EXECUTE FUNCTION audit_delivery_status_change();


--DRIVER ELIGIBILITY VALIDATION

CREATE OR REPLACE FUNCTION fn_round_driver_guard()
RETURNS TRIGGER AS $$
DECLARE 
        v_lic BOOLEAN; --whether the employee has a license
        v_hire DATE; --the employee's hiring date
BEGIN
    SELECT has_license, date_hired
    INTO v_lic, v_hire
    FROM staff
    WHERE staff_id = NEW.staff_id;
    --validate the license 
    IF v_lic IS NOT TRUE THEN
        RAISE EXCEPTION 'Staff member % has no driving license',
        NEW.staff_id;
    END IF;

    IF NEW.planned_start_time IS NOT NULL
    AND NEW.planned_start_time :: date < v_hire THEN -- :: convert to time
    RAISE EXCEPTION 'Staff % was not hired until %',
    NEW.staff_id, v_hire;
    END IF;

    RETURN NEW;

END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER trg_round_driver_guard
BEFORE INSERT OR UPDATE OF staff_id, planned_start_time
ON delivery_rounds
FOR EACH ROW
EXECUTE FUNCTION fn_round_driver_guard();

--box to delivery validation
--does the box belong to the customer associated with the delivery address
--does the box's scheduled delivery date match the delivery round date

CREATE OR REPLACE FUNCTION fn_box_stop_guard()
RETURNS TRIGGER AS $$
DECLARE v_stop_customer INT; -- customer associated with the delivery stop
        v_sub_customer INT; -- customer assocated with the subscription box
        v_round_date DATE; -- date of the scheduled delivery round
BEGIN
 -- only validate boxes assigned to a delivery stop
    IF NEW.run_stop_id IS NOT NULL THEN
        SELECT a.customer_id, dr.planned_start_time::date
            INTO v_stop_customer, v_round_date
            FROM run_stops rs
            JOIN customer_delivery_addresses a ON a.customer_d_address_id = rs.customer_address_id
            JOIN delivery_rounds dr ON dr.delivery_round_id = rs.delivery_round_id
            WHERE rs.run_stop_id = NEW.run_stop_id;
            SELECT customer_id INTO v_sub_customer FROM subscriptions WHERE subscription_id = NEW.subscription_id;
            IF v_stop_customer IS DISTINCT FROM v_sub_customer THEN
                RAISE EXCEPTION 'Box % belongs to customer % but stop % is at an address of customer %',
                    NEW.box_id, v_sub_customer, NEW.run_stop_id, v_stop_customer;
            END IF;
    -- validating the delivery date
    IF v_round_date IS DISTINCT FROM NEW.scheduled_delivery_date THEN
        RAISE EXCEPTION 'Box delivery date does not match the delivery round date';
    END IF;
END IF;
RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_box_stop_guard
BEFORE INSERT OR UPDATE OF run_stop_id, subscription_id, scheduled_delivery_date
ON boxes
FOR EACH ROW EXECUTE FUNCTION fn_box_stop_guard();


CREATE OR REPLACE FUNCTION fn_stop_outcome_sync()
RETURNS TRIGGER AS $$
BEGIN 
--when a delivery stop is completed
    IF NEW.stop_status = 'completed' THEN

    --Update all the associated boxes to delivered
        UPDATE boxes 
        SET box_status = 'delivered'
        WHERE run_stop_id = NEW.run_stop_id
        AND box_status IN ('packed', 'out_for_delivery');

    END IF;

    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_stop_outcome_sync
AFTER UPDATE OF stop_status 
ON run_stops
FOR EACH ROW
WHEN (OLD.stop_status IS DISTINCT FROM NEW.stop_status)
EXECUTE FUNCTION fn_stop_outcome_sync();


--index 1

CREATE INDEX idx_run_stops_round
ON run_stops(delivery_round_id);

CREATE INDEX idx_delivery_rounds_staff_date
ON delivery_rounds(staff_id, planned_start_time);

CREATE INDEX idx_feedback_customer
ON customer_feedback(customer_id);

CREATE INDEX IF NOT EXISTS idx_cancelled_subscriptions_customer
ON subscriptions (customer_id)
WHERE status ='cancelled';

CREATE INDEX idx_product_batches_status_expiry
    ON product_batches (batch_status, expiry_date);
