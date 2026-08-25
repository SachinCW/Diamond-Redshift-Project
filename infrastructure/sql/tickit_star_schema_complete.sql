-- This is to be used for our development and testing.

-- Complete TICKIT Database Setup Script - PURE STAR SCHEMA
-- Run this script as admin user to set up the entire database

-- Create schemas first
CREATE SCHEMA IF NOT EXISTS stage;
CREATE SCHEMA IF NOT EXISTS dim;
CREATE SCHEMA IF NOT EXISTS fact;

-- ============================================
-- STAGING TABLES
-- ============================================

CREATE TABLE IF NOT EXISTS stage.users (
    userid INTEGER,
    username VARCHAR(8),
    firstname VARCHAR(30),
    lastname VARCHAR(30),
    city VARCHAR(30),
    state CHAR(2),
    email VARCHAR(100),
    phone CHAR(14),
    likesports BOOLEAN,
    liketheatre BOOLEAN,
    likeconcerts BOOLEAN,
    likejazz BOOLEAN,
    likeclassical BOOLEAN,
    likeopera BOOLEAN,
    likerock BOOLEAN,
    likevegas BOOLEAN,
    likebroadway BOOLEAN,
    likemusicals BOOLEAN,
    created_date DATE,
    process_date DATE
) DISTKEY(userid) SORTKEY(userid);

CREATE TABLE IF NOT EXISTS stage.venue (
    venueid SMALLINT,
    venuename VARCHAR(100),
    venuecity VARCHAR(30),
    venuestate CHAR(2),
    venueseats INTEGER,
    process_date DATE
) DISTKEY(venueid) SORTKEY(venueid);

CREATE TABLE IF NOT EXISTS stage.category (
    catid SMALLINT,
    catgroup VARCHAR(10),
    catname VARCHAR(10),
    catdesc VARCHAR(50),
    process_date DATE
) DISTSTYLE ALL;

CREATE TABLE IF NOT EXISTS stage.event (
    eventid INTEGER,
    venueid SMALLINT,
    catid SMALLINT,
    dateid SMALLINT,
    eventname VARCHAR(200),
    starttime TIMESTAMP,
    process_date DATE
) DISTKEY(eventid) SORTKEY(eventid);

CREATE TABLE IF NOT EXISTS stage.sales (
    salesid INTEGER,
    listid INTEGER,
    sellerid INTEGER,
    buyerid INTEGER,
    eventid INTEGER,
    dateid SMALLINT,
    qtysold SMALLINT,
    pricepaid DECIMAL(8,2),
    commission DECIMAL(8,2),
    saletime TIMESTAMP,
    process_date DATE
) DISTKEY(eventid) SORTKEY(saletime);

CREATE TABLE IF NOT EXISTS stage.listing (
    listid INTEGER,
    sellerid INTEGER,
    eventid INTEGER,
    dateid SMALLINT,
    numtickets SMALLINT,
    priceperticket DECIMAL(8,2),
    totalprice DECIMAL(8,2),
    listtime TIMESTAMP,
    process_date DATE
) DISTKEY(eventid) SORTKEY(listtime);

-- ============================================
-- DIMENSION TABLES (STAR SCHEMA - FULLY DENORMALIZED)
-- ============================================

-- DIM_USERS: User dimension with SCD Type 2
CREATE TABLE IF NOT EXISTS  dim.users(
    user_key BIGINT IDENTITY(1,1) PRIMARY KEY,
    userid INTEGER NOT NULL,
    username VARCHAR(8),
    firstname VARCHAR(30),
    lastname VARCHAR(30),
    city VARCHAR(30),
    state CHAR(2),
    email VARCHAR(100),
    phone CHAR(14),
    likesports BOOLEAN,
    liketheatre BOOLEAN,
    likeconcerts BOOLEAN,
    likejazz BOOLEAN,
    likeclassical BOOLEAN,
    likeopera BOOLEAN,
    likerock BOOLEAN,
    likevegas BOOLEAN,
    likebroadway BOOLEAN,
    likemusicals BOOLEAN,
    created_date DATE,
    effective_date DATE NOT NULL,
    expiry_date DATE,
    is_current BOOLEAN DEFAULT TRUE,
    created_ts TIMESTAMP DEFAULT GETDATE(),
    updated_ts TIMESTAMP DEFAULT GETDATE()
) DISTKEY(userid) SORTKEY(userid, effective_date);

COMMENT ON TABLE dim.users IS 'User dimension with SCD Type 2 tracking for historical changes';
COMMENT ON COLUMN dim.users.user_key IS 'Surrogate key - unique identifier for each version';
COMMENT ON COLUMN dim.users.userid IS 'Natural key from source system';
COMMENT ON COLUMN dim.users.effective_date IS 'Date this version became active';
COMMENT ON COLUMN dim.users.expiry_date IS 'Date this version expired (9999-12-31 for current)';
COMMENT ON COLUMN dim.users.is_current IS 'Flag indicating current active version';

-- DIM_DATE: Pre-populated date dimension
CREATE TABLE IF NOT EXISTS dim.date (
    dateid SMALLINT PRIMARY KEY,
    caldate DATE NOT NULL,
    day_name VARCHAR(9),
    day_of_week SMALLINT,
    day_of_month SMALLINT,
    day_of_year SMALLINT,
    week_of_year SMALLINT,
    month_name VARCHAR(9),
    month_num SMALLINT,
    quarter SMALLINT,
    year SMALLINT,
    is_weekend BOOLEAN,
    is_holiday BOOLEAN
) DISTSTYLE ALL;

COMMENT ON TABLE dim.date IS 'Pre-populated date dimension with calendar attributes';
COMMENT ON COLUMN dim.date.dateid IS 'Surrogate key for date';
COMMENT ON COLUMN dim.date.is_weekend IS 'Flag for Saturday/Sunday';
COMMENT ON COLUMN dim.date.is_holiday IS 'Flag for major US holidays';

-- DIM_EVENT: Fully denormalized event dimension with venue and category attributes
CREATE TABLE IF NOT EXISTS dim.event (
    event_key BIGINT IDENTITY(1,1) PRIMARY KEY,
    eventid INTEGER NOT NULL,
    eventname VARCHAR(200),
    starttime TIMESTAMP,
    -- Venue attributes (DENORMALIZED from source venue table)
    venue_source_id SMALLINT,
    venuename VARCHAR(100),
    venuecity VARCHAR(30),
    venuestate CHAR(2),
    venueseats INTEGER,
    -- Category attributes (DENORMALIZED from source category table)
    category_source_id SMALLINT,
    catgroup VARCHAR(10),
    catname VARCHAR(10),
    catdesc VARCHAR(50),
    -- SCD Type 2 tracking
    effective_date DATE NOT NULL,
    expiry_date DATE,
    is_current BOOLEAN DEFAULT TRUE,
    created_ts TIMESTAMP DEFAULT GETDATE(),
    updated_ts TIMESTAMP DEFAULT GETDATE()
) DISTKEY(eventid) SORTKEY(eventid, effective_date);

COMMENT ON TABLE dim.event IS 'Event dimension with denormalized venue and category attributes (SCD Type 2)';
COMMENT ON COLUMN dim.event.event_key IS 'Surrogate key - unique identifier for each version';
COMMENT ON COLUMN dim.event.eventid IS 'Natural key from source system';
COMMENT ON COLUMN dim.event.venue_source_id IS 'Source venue ID for ETL reference (not a FK)';
COMMENT ON COLUMN dim.event.venuename IS 'Denormalized venue name';
COMMENT ON COLUMN dim.event.category_source_id IS 'Source category ID for ETL reference (not a FK)';
COMMENT ON COLUMN dim.event.catname IS 'Denormalized category name';

-- ============================================
-- FACT TABLES
-- ============================================

-- FACT_SALES: Sales transactions (grain: one sale)
CREATE TABLE IF NOT EXISTS fact.sales (
    salesid INTEGER PRIMARY KEY,
    listid INTEGER,
    seller_key BIGINT,
    buyer_key BIGINT,
    event_key BIGINT,
    dateid SMALLINT,
    qtysold SMALLINT,
    pricepaid DECIMAL(8,2),
    commission DECIMAL(8,2),
    saletime TIMESTAMP,
    created_ts TIMESTAMP DEFAULT GETDATE()
) DISTKEY(event_key) SORTKEY(saletime);

COMMENT ON TABLE fact.sales IS 'Sales fact table - grain: one sale transaction';
COMMENT ON COLUMN fact.sales.salesid IS 'Primary key - unique sale identifier';
COMMENT ON COLUMN fact.sales.listid IS 'Degenerate dimension - reference to listing';
COMMENT ON COLUMN fact.sales.seller_key IS 'Foreign key to dim.users (seller)';
COMMENT ON COLUMN fact.sales.buyer_key IS 'Foreign key to dim.users (buyer)';
COMMENT ON COLUMN fact.sales.event_key IS 'Foreign key to dim.event';
COMMENT ON COLUMN fact.sales.qtysold IS 'Measure: quantity of tickets sold';
COMMENT ON COLUMN fact.sales.pricepaid IS 'Measure: total price paid';
COMMENT ON COLUMN fact.sales.commission IS 'Measure: commission earned';
COMMENT ON COLUMN fact.sales.saletime IS 'Degenerate dimension - exact sale timestamp';

-- FACT_LISTING: Ticket listings (grain: one listing)
CREATE TABLE IF NOT EXISTS fact.listing (
    listid INTEGER PRIMARY KEY,
    seller_key BIGINT,
    event_key BIGINT,
    dateid SMALLINT,
    numtickets SMALLINT,
    priceperticket DECIMAL(8,2),
    totalprice DECIMAL(8,2),
    listtime TIMESTAMP,
    created_ts TIMESTAMP DEFAULT GETDATE()
) DISTKEY(event_key) SORTKEY(listtime);

COMMENT ON TABLE fact.listing IS 'Listing fact table - grain: one ticket listing';
COMMENT ON COLUMN fact.listing.listid IS 'Primary key - unique listing identifier';
COMMENT ON COLUMN fact.listing.seller_key IS 'Foreign key to dim.users';
COMMENT ON COLUMN fact.listing.event_key IS 'Foreign key to dim.event';
COMMENT ON COLUMN fact.listing.numtickets IS 'Measure: number of tickets listed';
COMMENT ON COLUMN fact.listing.priceperticket IS 'Measure: price per ticket';
COMMENT ON COLUMN fact.listing.totalprice IS 'Measure: total listing price';

-- ============================================
-- POPULATE DATE DIMENSION
-- ============================================

INSERT INTO dim.date (
    dateid,
    caldate,
    day_name,
    day_of_week,
    day_of_month,
    day_of_year,
    week_of_year,
    month_name,
    month_num,
    quarter,
    year,
    is_weekend,
    is_holiday
)
SELECT 
    ROW_NUMBER() OVER (ORDER BY caldate) as dateid,
    caldate,
    TRIM(TO_CHAR(caldate, 'Day')) as day_name,
    EXTRACT(dow FROM caldate) as day_of_week,
    EXTRACT(day FROM caldate) as day_of_month,
    EXTRACT(doy FROM caldate) as day_of_year,
    EXTRACT(week FROM caldate) as week_of_year,
    TRIM(TO_CHAR(caldate, 'Month')) as month_name,
    EXTRACT(month FROM caldate) as month_num,
    EXTRACT(quarter FROM caldate) as quarter,
    EXTRACT(year FROM caldate) as year,
    CASE WHEN EXTRACT(dow FROM caldate) IN (0,6) THEN TRUE ELSE FALSE END as is_weekend,
    CASE 
        WHEN TO_CHAR(caldate, 'MM-DD') IN ('01-01', '07-04', '12-25') THEN TRUE
        ELSE FALSE 
    END as is_holiday
FROM (
    SELECT 
        '2008-01-01'::date + (p1.n + p2.n*10 + p3.n*100 + p4.n*1000 + p5.n*10000) as caldate
    FROM 
        (SELECT 0 as n UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) p1,
        (SELECT 0 as n UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) p2,
        (SELECT 0 as n UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) p3,
        (SELECT 0 as n UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) p4,
        (SELECT 0 as n UNION SELECT 1) p5
    WHERE 
        (p1.n + p2.n*10 + p3.n*100 + p4.n*1000 + p5.n*10000) <= 15340
        AND '2008-01-01'::date + (p1.n + p2.n*10 + p3.n*100 + p4.n*1000 + p5.n*10000) <= '2050-12-31'
) dates;

-- ============================================
-- ETL STORED PROCEDURES
-- ============================================

-- STORED PROCEDURE 1: Load Staging Tables
CREATE OR REPLACE PROCEDURE sp_load_staging(bucket_name VARCHAR(100), role_arn VARCHAR(200))
AS $$
BEGIN
    -- Truncate staging tables
    TRUNCATE stage.users;
    TRUNCATE stage.venue;
    TRUNCATE stage.category;
    TRUNCATE stage.event;
    TRUNCATE stage.sales;
    TRUNCATE stage.listing;
    
    -- Load from S3 silver layer to staging tables
    EXECUTE 'COPY stage.users FROM ''s3://' || bucket_name || '/silver/users/'' IAM_ROLE ''' || role_arn || ''' FORMAT AS PARQUET';
    EXECUTE 'COPY stage.venue FROM ''s3://' || bucket_name || '/silver/venue/'' IAM_ROLE ''' || role_arn || ''' FORMAT AS PARQUET';
    EXECUTE 'COPY stage.category FROM ''s3://' || bucket_name || '/silver/category/'' IAM_ROLE ''' || role_arn || ''' FORMAT AS PARQUET';
    EXECUTE 'COPY stage.event FROM ''s3://' || bucket_name || '/silver/event/'' IAM_ROLE ''' || role_arn || ''' FORMAT AS PARQUET';
    EXECUTE 'COPY stage.sales FROM ''s3://' || bucket_name || '/silver/sales/'' IAM_ROLE ''' || role_arn || ''' FORMAT AS PARQUET';
    EXECUTE 'COPY stage.listing FROM ''s3://' || bucket_name || '/silver/listing/'' IAM_ROLE ''' || role_arn || ''' FORMAT AS PARQUET';
END;
$$ LANGUAGE plpgsql;



-- STORED PROCEDURE 2: Load Dimension Tables
CREATE OR REPLACE PROCEDURE sp_load_dimensions()
AS $$
BEGIN
    -- ==========================================
    -- Load USERS Dimension (SCD Type 2)
    -- ==========================================
    
    -- Step 1: Expire changed records
    UPDATE dim.users 
    SET expiry_date = CURRENT_DATE - 1, 
        is_current = FALSE, 
        updated_ts = GETDATE()
    WHERE userid IN (
        SELECT s.userid FROM stage.users s
        INNER JOIN dim.users d ON s.userid = d.userid AND d.is_current = TRUE
        WHERE s.username != d.username 
           OR s.firstname != d.firstname 
           OR s.lastname != d.lastname
           OR s.city != d.city 
           OR s.state != d.state 
           OR s.email != d.email 
           OR s.phone != d.phone
    );
    
    -- Step 2: Insert new and changed records
    INSERT INTO dim.users (
        userid, username, firstname, lastname, city, state, email, phone,
        likesports, liketheatre, likeconcerts, likejazz, likeclassical,
        likeopera, likerock, likevegas, likebroadway, likemusicals,
        created_date, effective_date, expiry_date, is_current
    )
    SELECT 
        s.userid, s.username, s.firstname, s.lastname, s.city, s.state, s.email, s.phone,
        s.likesports, s.liketheatre, s.likeconcerts, s.likejazz, s.likeclassical,
        s.likeopera, s.likerock, s.likevegas, s.likebroadway, s.likemusicals,
        s.created_date, CURRENT_DATE, '9999-12-31', TRUE
    FROM stage.users s
    LEFT JOIN dim.users d ON s.userid = d.userid AND d.is_current = TRUE
    WHERE d.userid IS NULL 
       OR s.username != d.username 
       OR s.firstname != d.firstname 
       OR s.lastname != d.lastname 
       OR s.city != d.city 
       OR s.state != d.state 
       OR s.email != d.email 
       OR s.phone != d.phone;
    
    -- ==========================================
    -- Load EVENT Dimension (SCD Type 2 with DENORMALIZATION)
    -- ==========================================
    
    -- Step 1: Expire changed records
    UPDATE dim.event 
    SET expiry_date = CURRENT_DATE - 1, 
        is_current = FALSE, 
        updated_ts = GETDATE()
    WHERE eventid IN (
        SELECT s.eventid FROM stage.event s
        INNER JOIN stage.venue v ON s.venueid = v.venueid
        INNER JOIN stage.category c ON s.catid = c.catid
        INNER JOIN dim.event d ON s.eventid = d.eventid AND d.is_current = TRUE
        WHERE s.eventname != d.eventname 
           OR s.starttime != d.starttime
           OR v.venuename != d.venuename 
           OR v.venuecity != d.venuecity
           OR v.venuestate != d.venuestate 
           OR v.venueseats != d.venueseats
           OR c.catgroup != d.catgroup 
           OR c.catname != d.catname
           OR c.catdesc != d.catdesc
    );
    
    -- Step 2: Insert new and changed records with DENORMALIZED attributes
    INSERT INTO dim.event (
        eventid, eventname, starttime,
        venue_source_id, venuename, venuecity, venuestate, venueseats,
        category_source_id, catgroup, catname, catdesc,
        effective_date, expiry_date, is_current
    )
    SELECT 
        e.eventid,
        e.eventname,
        e.starttime,
        -- Denormalized venue attributes
        v.venueid,
        v.venuename,
        v.venuecity,
        v.venuestate,
        v.venueseats,
        -- Denormalized category attributes
        c.catid,
        c.catgroup,
        c.catname,
        c.catdesc,
        -- SCD Type 2 fields
        CURRENT_DATE,
        '9999-12-31',
        TRUE
    FROM stage.event e
    INNER JOIN stage.venue v ON e.venueid = v.venueid
    INNER JOIN stage.category c ON e.catid = c.catid
    LEFT JOIN dim.event d ON e.eventid = d.eventid AND d.is_current = TRUE
    WHERE d.eventid IS NULL 
       OR e.eventname != d.eventname 
       OR e.starttime != d.starttime
       OR v.venuename != d.venuename 
       OR v.venuecity != d.venuecity
       OR v.venuestate != d.venuestate 
       OR v.venueseats != d.venueseats
       OR c.catgroup != d.catgroup 
       OR c.catname != d.catname
       OR c.catdesc != d.catdesc;
       
END;
$$ LANGUAGE plpgsql;



-- STORED PROCEDURE 3: Load Fact Tables
CREATE OR REPLACE PROCEDURE sp_load_facts()
AS $$
BEGIN
    -- ==========================================
    -- Load SALES Fact (append-only)
    -- ==========================================
    INSERT INTO fact.sales (
        salesid, listid, seller_key, buyer_key, event_key, dateid,
        qtysold, pricepaid, commission, saletime
    )
    SELECT 
        s.salesid, 
        s.listid, 
        seller.user_key, 
        buyer.user_key, 
        evt.event_key, 
        s.dateid,
        s.qtysold, 
        s.pricepaid, 
        s.commission, 
        s.saletime
    FROM stage.sales s
    INNER JOIN dim.users seller ON s.sellerid = seller.userid AND seller.is_current = TRUE
    INNER JOIN dim.users buyer ON s.buyerid = buyer.userid AND buyer.is_current = TRUE  
    INNER JOIN dim.event evt ON s.eventid = evt.eventid AND evt.is_current = TRUE
    LEFT JOIN fact.sales f ON s.salesid = f.salesid
    WHERE f.salesid IS NULL;
    
    -- ==========================================
    -- Load LISTING Fact (append-only)
    -- ==========================================
    INSERT INTO fact.listing (
        listid, seller_key, event_key, dateid,
        numtickets, priceperticket, totalprice, listtime
    )
    SELECT 
        s.listid, 
        u.user_key, 
        evt.event_key, 
        s.dateid,
        s.numtickets, 
        s.priceperticket, 
        s.totalprice, 
        s.listtime
    FROM stage.listing s
    INNER JOIN dim.users u ON s.sellerid = u.userid AND u.is_current = TRUE
    INNER JOIN dim.event evt ON s.eventid = evt.eventid AND evt.is_current = TRUE
    LEFT JOIN fact.listing f ON s.listid = f.listid
    WHERE f.listid IS NULL;
END;
$$ LANGUAGE plpgsql;



-- ============================================
-- ANALYTICAL VIEWS (UPDATED FOR STAR SCHEMA)
-- ============================================

-- Top selling events (using denormalized attributes)
CREATE OR REPLACE VIEW v_top_events AS
SELECT 
    e.eventname,
    e.catname,           -- Denormalized attribute
    e.venuename,         -- Denormalized attribute
    e.venuecity,         -- Denormalized attribute
    COUNT(DISTINCT s.salesid) as total_sales,
    SUM(s.qtysold) as total_tickets_sold,
    SUM(s.pricepaid) as total_revenue,
    AVG(s.pricepaid) as avg_sale_price
FROM fact.sales s
JOIN dim.event e ON s.event_key = e.event_key 
WHERE e.is_current = TRUE
GROUP BY e.eventname, e.catname, e.venuename, e.venuecity
ORDER BY total_revenue DESC;

COMMENT ON VIEW v_top_events IS 'Top performing events by revenue - uses denormalized event dimension';

-- Seller performance
CREATE OR REPLACE VIEW v_seller_performance AS
SELECT 
    u.username,
    u.firstname || ' ' || u.lastname as seller_name,
    u.city,
    u.state,
    COUNT(DISTINCT s.salesid) as total_sales,
    SUM(s.qtysold) as total_tickets_sold,
    SUM(s.pricepaid) as total_revenue,
    SUM(s.commission) as total_commission_paid
FROM fact.sales s
JOIN dim.users u ON s.seller_key = u.user_key 
WHERE u.is_current = TRUE
GROUP BY u.username, u.firstname, u.lastname, u.city, u.state
ORDER BY total_revenue DESC;

COMMENT ON VIEW v_seller_performance IS 'Seller performance metrics';

-- Monthly sales trends
CREATE OR REPLACE VIEW v_monthly_sales AS
SELECT 
    d.year,
    d.month_num,
    d.month_name,
    COUNT(DISTINCT s.salesid) as total_sales,
    SUM(s.qtysold) as total_tickets_sold,
    SUM(s.pricepaid) as total_revenue,
    AVG(s.pricepaid) as avg_sale_price
FROM fact.sales s
JOIN dim.date d ON s.dateid = d.dateid
GROUP BY d.year, d.month_num, d.month_name
ORDER BY d.year, d.month_num;

COMMENT ON VIEW v_monthly_sales IS 'Monthly sales trends and KPIs';

-- Category performance (using denormalized attributes)
CREATE OR REPLACE VIEW v_category_performance AS
SELECT 
    e.catgroup,          -- Denormalized attribute
    e.catname,           -- Denormalized attribute
    COUNT(DISTINCT s.salesid) as total_sales,
    SUM(s.qtysold) as total_tickets_sold,
    SUM(s.pricepaid) as total_revenue,
    AVG(s.pricepaid) as avg_sale_price
FROM fact.sales s
JOIN dim.event e ON s.event_key = e.event_key
WHERE e.is_current = TRUE
GROUP BY e.catgroup, e.catname
ORDER BY total_revenue DESC;

COMMENT ON VIEW v_category_performance IS 'Performance metrics by event category';

-- Venue performance (using denormalized attributes)
CREATE OR REPLACE VIEW v_venue_performance AS
SELECT 
    e.venuename,         -- Denormalized attribute
    e.venuecity,         -- Denormalized attribute
    e.venuestate,        -- Denormalized attribute
    COUNT(DISTINCT s.salesid) as total_sales,
    SUM(s.qtysold) as total_tickets_sold,
    SUM(s.pricepaid) as total_revenue,
    AVG(s.pricepaid) as avg_sale_price
FROM fact.sales s
JOIN dim.event e ON s.event_key = e.event_key
WHERE e.is_current = TRUE
GROUP BY e.venuename, e.venuecity, e.venuestate
ORDER BY total_revenue DESC;

COMMENT ON VIEW v_venue_performance IS 'Performance metrics by venue';

-- ============================================
-- IAM USER AND PERMISSIONS
-- ============================================

CREATE USER "IAMR:TickitStepFunctionsRole" PASSWORD DISABLE;

-- Grant schema access
GRANT USAGE ON SCHEMA stage TO "IAMR:TickitStepFunctionsRole";
GRANT USAGE ON SCHEMA dim TO "IAMR:TickitStepFunctionsRole";
GRANT USAGE ON SCHEMA fact TO "IAMR:TickitStepFunctionsRole";

-- Grant table permissions
GRANT ALL ON ALL TABLES IN SCHEMA stage TO "IAMR:TickitStepFunctionsRole";
GRANT ALL ON ALL TABLES IN SCHEMA dim TO "IAMR:TickitStepFunctionsRole";
GRANT ALL ON ALL TABLES IN SCHEMA fact TO "IAMR:TickitStepFunctionsRole";

-- Grant procedure permissions
GRANT EXECUTE ON PROCEDURE sp_load_staging(VARCHAR(100), VARCHAR(200)) TO "IAMR:TickitStepFunctionsRole";
GRANT EXECUTE ON PROCEDURE sp_load_dimensions() TO "IAMR:TickitStepFunctionsRole";
GRANT EXECUTE ON PROCEDURE sp_load_facts() TO "IAMR:TickitStepFunctionsRole";
