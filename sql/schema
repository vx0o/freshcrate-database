CREATE TYPE issue_status_enum AS ENUM (
    'open',
    'in_progress',
    'resolved',
    'closed'
);

CREATE TYPE subscription_status_type AS ENUM (
    'active',
    'paused',
    'cancelled'
);

CREATE TYPE box_item_status_enum AS ENUM (
    'pending',
    'packed',
    'removed'
);

CREATE TYPE batch_status_type AS ENUM (
    'available',
    'depleted',
    'expired'
);

CREATE TYPE vehicle_status_enum AS ENUM (
    'available',
    'in_use',
    'maintenance',
    'retired'
);

CREATE TYPE box_plan_status_type AS ENUM (
    'active',
    'inactive',
    'discontinued'
);

CREATE TYPE change_type_enum AS ENUM (
    'plan_change',
    'pause',
    'resume',
    'cancel',
    'address_change'
);

CREATE TYPE payment_status_enum AS ENUM (
    'pending',
    'completed',
    'failed',
    'refunded'
);

CREATE TYPE transaction_type_enum AS ENUM (
    'charge',
    'refund',
    'credit'
);

CREATE TYPE swap_status_enum AS ENUM(
    'requested',
    'approved',
    'rejected',
    'completed'
);

CREATE TYPE delivery_round_status AS ENUM (
    'planned',
    'in_progress',
    'completed',
    'cancelled'
);

CREATE TYPE run_stop_status AS ENUM (
    'pending',
    'arrived',
    'completed',
    'failed',
    'skipped'
);

CREATE TYPE box_status AS ENUM (
    'pending',
    'packed',
    'out_for_delivery',
    'delivered',
    'returned',
    'cancelled'
);

CREATE TYPE return_status AS ENUM (
    'requested',
    'approved',
    'received',
    'rejected',
    'completed'
);


CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    description VARCHAR(500),
    category VARCHAR(50) NOT NULL,
    unit_of_measure VARCHAR(20) NOT NULL,
    season_start DATE,
    season_end DATE,
    CHECK (season_end >= season_start)
);

CREATE TABLE producers (
    producer_id SERIAL PRIMARY KEY,
    producer_name VARCHAR(50) NOT NULL,
    contact_name VARCHAR(50) NOT NULL,
    email VARCHAR(250) NOT NULL UNIQUE,
    phone VARCHAR(25),
    address_line_1 VARCHAR(150) NOT NULL,
    address_line_2 VARCHAR(150),
    city VARCHAR(100) NOT NULL,
    postcode VARCHAR(10) NOT NULL
);

CREATE TABLE producer_products (
    producer_product_id SERIAL PRIMARY KEY,
    producer_id INT NOT NULL REFERENCES producers(producer_id),
    product_id INT NOT NULL REFERENCES products(product_id),
    UNIQUE (producer_id, product_id) --so the combination of the two can be unique otherwise if it was line by line eveeyr product could appear only one and each proucer only once
);

CREATE TABLE product_batches (
    batch_id SERIAL PRIMARY KEY,
    producer_product_id INT NOT NULL REFERENCES producer_products(producer_product_id),
    supplier_batch_code VARCHAR(40) NOT NULL,
    received_date DATE NOT NULL,
    quantity_received DECIMAL(10, 3) NOT NULL CHECK (quantity_received > 0),
    expiry_date DATE,
    batch_status batch_status_type NOT NULL,
    CHECK (expiry_date >= received_date)
);

CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    phone VARCHAR(25) NOT NULL
);

CREATE TABLE customer_delivery_addresses (
    customer_d_address_id SERIAL PRIMARY KEY,
    customer_id INT NOT NULL REFERENCES customers(customer_id),
    address_line_1 VARCHAR(100) NOT NULL,
    address_line_2 VARCHAR(100),
    postcode VARCHAR(10) NOT NULL
);

CREATE TABLE box_plans (
    box_plan_id SERIAL PRIMARY KEY,
    plan_name VARCHAR(100) NOT NULL,
    description VARCHAR(255),
    price DECIMAL(10, 2) NOT NULL CHECK (price >= 0),
    status box_plan_status_type NOT NULL,
    max_swaps_allowed INT NOT NULL CHECK (max_swaps_allowed >= 0),
    size VARCHAR(20) NOT NULL,
    frequency VARCHAR(20) NOT NULL
);

CREATE TABLE box_plan_items (
    box_plan_item_id SERIAL PRIMARY KEY,
    box_plan_id INT NOT NULL REFERENCES box_plans(box_plan_id),
    product_id INT NOT NULL REFERENCES products(product_id),
    planned_quantity DECIMAL(10, 2) NOT NULL CHECK (planned_quantity > 0),
    week_start_date DATE NOT NULL,
    UNIQUE (box_plan_id, product_id, week_start_date)
);

CREATE TABLE subscriptions (
    subscription_id SERIAL PRIMARY KEY,
    customer_id INT NOT NULL REFERENCES customers(customer_id),
    box_plan_id INT NOT NULL REFERENCES box_plans(box_plan_id),
    start_date DATE NOT NULL,
    status subscription_status_type NOT NULL
);

CREATE TABLE subscription_changes (
    change_id SERIAL PRIMARY KEY,
    subscription_id INT NOT NULL REFERENCES subscriptions(subscription_id),
    change_type change_type_enum NOT NULL,
    change_date DATE NOT NULL,
    effective_date DATE NOT NULL,
    notes TEXT
);

CREATE TABLE staff (
    staff_id SERIAL PRIMARY KEY,
    staff_first_name VARCHAR(50) NOT NULL,
    staff_last_name VARCHAR(50) NOT NULL,
    dob DATE,
    staff_contact_number VARCHAR(25),
    staff_email VARCHAR(100),
    date_hired DATE NOT NULL,
    has_license BOOLEAN NOT NULL DEFAULT FALSE,
    license_number VARCHAR(20)
);

CREATE TABLE skills (
    skill_id SERIAL PRIMARY KEY,
    skill_name VARCHAR(50) NOT NULL UNIQUE,
    description VARCHAR(200)
);

CREATE TABLE roles (
    role_id SERIAL PRIMARY KEY,
    role_name VARCHAR(50) NOT NULL UNIQUE,
    role_description VARCHAR(300)
);

CREATE TABLE skill_staff (
    skill_staff_id SERIAL PRIMARY KEY,
    skill_id INT NOT NULL REFERENCES skills(skill_id),
    staff_id INT NOT NULL REFERENCES staff(staff_id),

    UNIQUE (skill_id, staff_id)
);

CREATE TABLE staff_assignments (
    assignment_id SERIAL PRIMARY KEY,
    staff_id INT NOT NULL REFERENCES staff(staff_id),
    role_id INT NOT NULL REFERENCES roles(role_id),
    assignment_date DATE NOT NULL,

    UNIQUE (staff_id, role_id, assignment_date)
);

CREATE TABLE vehicles (
    vehicle_id SERIAL PRIMARY KEY,
    vehicle_reg VARCHAR(20) NOT NULL UNIQUE,
    vehicle_capacity_kg INT CHECK (vehicle_capacity_kg > 0),
    vehicle_model VARCHAR(50),
    fuel_type VARCHAR(30),
    mot_expiry_date DATE,
    last_service_date DATE,
    vehicle_status vehicle_status_enum NOT NULL DEFAULT 'available'
);

CREATE TABLE vehicle_assignments (
    vehicle_assignment_id SERIAL PRIMARY KEY,
    vehicle_id INT NOT NULL REFERENCES vehicles(vehicle_id),
    staff_id INT NOT NULL REFERENCES staff(staff_id),
    assigned_from DATE NOT NULL,
    assigned_to DATE,

    CHECK (assigned_to IS NULL OR assigned_to >= assigned_from)
);

CREATE TABLE delivery_areas (
    delivery_area_id SERIAL PRIMARY KEY,
    area_name VARCHAR(100) NOT NULL,
    region VARCHAR(100) NOT NULL
);

CREATE TABLE delivery_rounds (
    delivery_round_id SERIAL PRIMARY KEY,
    staff_id INT NOT NULL REFERENCES staff(staff_id),
    delivery_area_id INT NOT NULL
        REFERENCES delivery_areas(delivery_area_id),
    planned_start_time TIMESTAMP,
    actual_start_time TIMESTAMP,
    planned_end_time TIMESTAMP,
    actual_end_time TIMESTAMP,
    run_status delivery_round_status NOT NULL DEFAULT 'planned',

    CHECK (planned_end_time >= planned_start_time),
    CHECK (actual_end_time >= actual_start_time)
);

CREATE TABLE run_stops (
    run_stop_id SERIAL PRIMARY KEY,
    delivery_round_id INT NOT NULL
        REFERENCES delivery_rounds(delivery_round_id),
    customer_address_id INT NOT NULL
        REFERENCES customer_delivery_addresses(customer_d_address_id),
    stop_sequence INT NOT NULL CHECK (stop_sequence > 0),
    planned_arrival_time TIMESTAMP,
    actual_arrival_time TIMESTAMP,
    stop_status run_stop_status NOT NULL DEFAULT 'pending',

    UNIQUE (delivery_round_id, stop_sequence)
);

CREATE TABLE boxes (
    box_id SERIAL PRIMARY KEY,
    subscription_id INT NOT NULL
        REFERENCES subscriptions(subscription_id),
    run_stop_id INT REFERENCES run_stops(run_stop_id),
    packed_date DATE,
    scheduled_delivery_date DATE NOT NULL,
    box_status box_status NOT NULL DEFAULT 'pending'
);

CREATE TABLE box_items (
    box_item_id SERIAL PRIMARY KEY,
    box_id INT NOT NULL REFERENCES boxes(box_id),
    batch_id INT NOT NULL REFERENCES product_batches(batch_id),
    quantity DECIMAL(10, 3) NOT NULL CHECK (quantity > 0),
    box_item_status box_item_status_enum NOT NULL

);

CREATE TABLE box_swaps (
    swap_id SERIAL PRIMARY KEY,
    box_id INT NOT NULL REFERENCES boxes(box_id),
    original_p_id INT NOT NULL REFERENCES products(product_id),
    replacement_p_id INT NOT NULL REFERENCES products(product_id),
    swap_date DATE NOT NULL DEFAULT CURRENT_DATE,
    swap_status swap_status_enum NOT NULL DEFAULT 'requested',

    CHECK (original_p_id <> replacement_p_id)
);

CREATE TABLE returns (
    return_id SERIAL PRIMARY KEY,
    box_id INT NOT NULL REFERENCES boxes(box_id),
    return_date DATE NOT NULL DEFAULT CURRENT_DATE,
    return_reason VARCHAR(150) NOT NULL,
    return_status return_status NOT NULL DEFAULT 'requested',
    return_notes TEXT
);

CREATE TABLE payments (
    payment_id SERIAL PRIMARY KEY,
    subscription_id INT NOT NULL REFERENCES subscriptions(subscription_id),
    payment_date DATE NOT NULL,
    amount DECIMAL(10, 2) NOT NULL CHECK (amount > 0 ),
    payment_method VARCHAR(30) NOT NULL,
    payment_status payment_status_enum NOT NULL,
    transaction_type transaction_type_enum NOT NULL
);

CREATE TABLE customer_feedback (
    feedback_id SERIAL PRIMARY KEY,
    customer_id INT NOT NULL REFERENCES customers(customer_id),
    box_id INT REFERENCES boxes(box_id),
    comments TEXT,
    rating INT CHECK (rating BETWEEN 1 AND 5),
    issue_status issue_status_enum,
    resolution_details VARCHAR(150),
    resolved_date DATE
);
