-- STORED PROCEDURE: Load Dimension Tables (SCD Type 2)
-- Purpose: Compare staging data against current dimensions, expire changed records, insert new versions
-- Called by: Step Functions after staging load completes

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
        e.eventid, e.eventname, e.starttime,
        v.venueid, v.venuename, v.venuecity, v.venuestate, v.venueseats,
        c.catid, c.catgroup, c.catname, c.catdesc,
        CURRENT_DATE, '9999-12-31', TRUE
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
