-- TICKIT Database DDL Only (No Stored Procedures)
-- For Lab Session 2: DBA deploys tables, students write stored procedures themselves
-- Run this script as admin user

-- Create schemas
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
-- DIMENSION TABLES (STAR SCHEMA)
-- ============================================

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
    eventname VARCHAR(200),
    starttime TIMESTAMP,
    venue_source_id SMALLINT,
    venuename VARCHAR(100),
    venuecity VARCHAR(30),
    venuestate CHAR(2),
    venueseats INTEGER,
    category_source_id SMALLINT,
    catgroup VARCHAR(10),
    catname VARCHAR(10),
    catdesc VARCHAR(50),
    effective_date DATE NOT NULL,
    expiry_date DATE,
    is_current BOOLEAN DEFAULT TRUE,
    created_ts TIMESTAMP DEFAULT GETDATE(),
    updated_ts TIMESTAMP DEFAULT GETDATE()
) DISTKEY(eventid) SORTKEY(eventid, effective_date);

-- ============================================
-- FACT TABLES
-- ============================================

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

-- ============================================
-- POPULATE DATE DIMENSION
-- ============================================

INSERT INTO dim.date (
    dateid, caldate, day_name, day_of_week, day_of_month, day_of_year,
    week_of_year, month_name, month_num, quarter, year, is_weekend, is_holiday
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
    CASE WHEN TO_CHAR(caldate, 'MM-DD') IN ('01-01', '07-04', '12-25') THEN TRUE ELSE FALSE END as is_holiday
FROM (
    SELECT '2008-01-01'::date + (p1.n + p2.n*10 + p3.n*100 + p4.n*1000 + p5.n*10000) as caldate
    FROM 
        (SELECT 0 as n UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) p1,
        (SELECT 0 as n UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) p2,
        (SELECT 0 as n UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) p3,
        (SELECT 0 as n UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) p4,
        (SELECT 0 as n UNION SELECT 1) p5
    WHERE (p1.n + p2.n*10 + p3.n*100 + p4.n*1000 + p5.n*10000) <= 15340
      AND '2008-01-01'::date + (p1.n + p2.n*10 + p3.n*100 + p4.n*1000 + p5.n*10000) <= '2050-12-31'
) dates;

-- ============================================
-- IAM USER AND PERMISSIONS
-- ============================================

CREATE USER "IAMR:TickitStepFunctionsRole" PASSWORD DISABLE;

GRANT USAGE ON SCHEMA stage TO "IAMR:TickitStepFunctionsRole";
GRANT USAGE ON SCHEMA dim TO "IAMR:TickitStepFunctionsRole";
GRANT USAGE ON SCHEMA fact TO "IAMR:TickitStepFunctionsRole";

GRANT ALL ON ALL TABLES IN SCHEMA stage TO "IAMR:TickitStepFunctionsRole";
GRANT ALL ON ALL TABLES IN SCHEMA dim TO "IAMR:TickitStepFunctionsRole";
GRANT ALL ON ALL TABLES IN SCHEMA fact TO "IAMR:TickitStepFunctionsRole";
