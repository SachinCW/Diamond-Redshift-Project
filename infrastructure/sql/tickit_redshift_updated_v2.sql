-- Complete TICKIT Database Setup Script
-- Run this script as admin user to set up the entire database

-- Create schemas first
CREATE SCHEMA IF NOT EXISTS stage;
CREATE SCHEMA IF NOT EXISTS dim;
CREATE SCHEMA IF NOT EXISTS fact;

-- STAGING TABLES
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

-- TARGET TABLES
CREATE TABLE IF NOT EXISTS dim.users (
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

CREATE TABLE IF NOT EXISTS dim.venue (
    venue_key BIGINT IDENTITY(1,1) PRIMARY KEY,
    venueid SMALLINT NOT NULL,
    venuename VARCHAR(100),
    venuecity VARCHAR(30),
    venuestate CHAR(2),
    venueseats INTEGER,
    effective_date DATE NOT NULL,
    expiry_date DATE,
    is_current BOOLEAN DEFAULT TRUE,
    created_ts TIMESTAMP DEFAULT GETDATE(),
    updated_ts TIMESTAMP DEFAULT GETDATE()
) DISTKEY(venueid) SORTKEY(venueid, effective_date);

CREATE TABLE IF NOT EXISTS dim.category (
    catid SMALLINT PRIMARY KEY,
    catgroup VARCHAR(10),
    catname VARCHAR(10),
    catdesc VARCHAR(50),
    updated_ts TIMESTAMP DEFAULT GETDATE()
) DISTSTYLE ALL;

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

CREATE TABLE IF NOT EXISTS dim.event (
    event_key BIGINT IDENTITY(1,1) PRIMARY KEY,
    eventid INTEGER NOT NULL,
    venueid SMALLINT,
    catid SMALLINT,
    dateid SMALLINT,
    eventname VARCHAR(200),
    starttime TIMESTAMP,
    effective_date DATE NOT NULL,
    expiry_date DATE,
    is_current BOOLEAN DEFAULT TRUE,
    created_ts TIMESTAMP DEFAULT GETDATE(),
    updated_ts TIMESTAMP DEFAULT GETDATE()
) DISTKEY(eventid) SORTKEY(eventid, effective_date);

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

-- POPULATE DATE DIMENSION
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
    -- Load Category (SCD Type 1)
    DELETE FROM dim.category WHERE catid IN (SELECT catid FROM stage.category);
    INSERT INTO dim.category (catid, catgroup, catname, catdesc)
    SELECT catid, catgroup, catname, catdesc FROM stage.category;
    
    -- Load Users (SCD Type 2)
    UPDATE dim.users 
    SET expiry_date = CURRENT_DATE - 1, is_current = FALSE, updated_ts = GETDATE()
    WHERE userid IN (
        SELECT s.userid FROM stage.users s
        INNER JOIN dim.users d ON s.userid = d.userid AND d.is_current = TRUE
        WHERE s.username != d.username OR s.firstname != d.firstname OR s.lastname != d.lastname
           OR s.city != d.city OR s.state != d.state OR s.email != d.email OR s.phone != d.phone
    );
    
    INSERT INTO dim.users (userid, username, firstname, lastname, city, state, email, phone,
                          likesports, liketheatre, likeconcerts, likejazz, likeclassical,
                          likeopera, likerock, likevegas, likebroadway, likemusicals,
                          created_date, effective_date, expiry_date, is_current)
    SELECT s.userid, s.username, s.firstname, s.lastname, s.city, s.state, s.email, s.phone,
           s.likesports, s.liketheatre, s.likeconcerts, s.likejazz, s.likeclassical,
           s.likeopera, s.likerock, s.likevegas, s.likebroadway, s.likemusicals,
           s.created_date, CURRENT_DATE, '9999-12-31', TRUE
    FROM stage.users s
    LEFT JOIN dim.users d ON s.userid = d.userid AND d.is_current = TRUE
    WHERE d.userid IS NULL OR s.username != d.username OR s.firstname != d.firstname 
       OR s.lastname != d.lastname OR s.city != d.city OR s.state != d.state 
       OR s.email != d.email OR s.phone != d.phone;
    
    -- Load Venue (SCD Type 2)
    UPDATE dim.venue 
    SET expiry_date = CURRENT_DATE - 1, is_current = FALSE, updated_ts = GETDATE()
    WHERE venueid IN (
        SELECT s.venueid FROM stage.venue s
        INNER JOIN dim.venue d ON s.venueid = d.venueid AND d.is_current = TRUE
        WHERE s.venuename != d.venuename OR s.venuecity != d.venuecity 
           OR s.venuestate != d.venuestate OR s.venueseats != d.venueseats
    );
    
    INSERT INTO dim.venue (venueid, venuename, venuecity, venuestate, venueseats,
                          effective_date, expiry_date, is_current)
    SELECT s.venueid, s.venuename, s.venuecity, s.venuestate, s.venueseats,
           CURRENT_DATE, '9999-12-31', TRUE
    FROM stage.venue s
    LEFT JOIN dim.venue d ON s.venueid = d.venueid AND d.is_current = TRUE
    WHERE d.venueid IS NULL OR s.venuename != d.venuename OR s.venuecity != d.venuecity 
       OR s.venuestate != d.venuestate OR s.venueseats != d.venueseats;
    
    -- Load Event (SCD Type 2)
    UPDATE dim.event 
    SET expiry_date = CURRENT_DATE - 1, is_current = FALSE, updated_ts = GETDATE()
    WHERE eventid IN (
        SELECT s.eventid FROM stage.event s
        INNER JOIN dim.event d ON s.eventid = d.eventid AND d.is_current = TRUE
        WHERE s.eventname != d.eventname OR s.starttime != d.starttime
           OR s.venueid != d.venueid OR s.catid != d.catid
    );
    
    INSERT INTO dim.event (eventid, venueid, catid, dateid, eventname, starttime,
                          effective_date, expiry_date, is_current)
    SELECT s.eventid, s.venueid, s.catid, s.dateid, s.eventname, s.starttime,
           CURRENT_DATE, '9999-12-31', TRUE
    FROM stage.event s
    LEFT JOIN dim.event d ON s.eventid = d.eventid AND d.is_current = TRUE
    WHERE d.eventid IS NULL OR s.eventname != d.eventname OR s.starttime != d.starttime
       OR s.venueid != d.venueid OR s.catid != d.catid;
END;
$$ LANGUAGE plpgsql;

-- STORED PROCEDURE 3: Load Fact Tables
CREATE OR REPLACE PROCEDURE sp_load_facts()
AS $$
BEGIN
    -- Load Sales Fact (append-only)
    INSERT INTO fact.sales (salesid, listid, seller_key, buyer_key, event_key, dateid,
                           qtysold, pricepaid, commission, saletime)
    SELECT s.salesid, s.listid, 
           seller.user_key, buyer.user_key, evt.event_key, s.dateid,
           s.qtysold, s.pricepaid, s.commission, s.saletime
    FROM stage.sales s
    INNER JOIN dim.users seller ON s.sellerid = seller.userid AND seller.is_current = TRUE
    INNER JOIN dim.users buyer ON s.buyerid = buyer.userid AND buyer.is_current = TRUE  
    INNER JOIN dim.event evt ON s.eventid = evt.eventid AND evt.is_current = TRUE
    LEFT JOIN fact.sales f ON s.salesid = f.salesid
    WHERE f.salesid IS NULL;
    
    -- Load Listing Fact (append-only)
    INSERT INTO fact.listing (listid, seller_key, event_key, dateid,
                             numtickets, priceperticket, totalprice, listtime)
    SELECT s.listid, u.user_key, evt.event_key, s.dateid,
           s.numtickets, s.priceperticket, s.totalprice, s.listtime
    FROM stage.listing s
    INNER JOIN dim.users u ON s.sellerid = u.userid AND u.is_current = TRUE
    INNER JOIN dim.event evt ON s.eventid = evt.eventid AND evt.is_current = TRUE
    LEFT JOIN fact.listing f ON s.listid = f.listid
    WHERE f.listid IS NULL;
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- ANALYTICAL VIEWS
-- ============================================

-- Top selling events
CREATE OR REPLACE VIEW v_top_events AS
SELECT 
    e.eventname,
    c.catname,
    v.venuename,
    v.venuecity,
    COUNT(DISTINCT s.salesid) as total_sales,
    SUM(s.qtysold) as total_tickets_sold,
    SUM(s.pricepaid) as total_revenue,
    AVG(s.pricepaid) as avg_sale_price
FROM fact.sales s
JOIN dim.event e ON s.event_key = e.event_key AND e.is_current = TRUE
JOIN dim.venue v ON e.venueid = v.venueid AND v.is_current = TRUE
JOIN dim.category c ON e.catid = c.catid
GROUP BY e.eventname, c.catname, v.venuename, v.venuecity
ORDER BY total_revenue DESC;

COMMENT ON VIEW v_top_events IS 'Top performing events by revenue';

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
JOIN dim.users u ON s.seller_key = u.user_key AND u.is_current = TRUE
GROUP BY u.username, seller_name, u.city, u.state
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

-- ============================================
-- IAM USER AND PERMISSIONS
-- ============================================

-- CREATE IAM USER AND GRANT PERMISSIONS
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
