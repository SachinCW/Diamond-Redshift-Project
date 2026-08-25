-- STORED PROCEDURE: Load Fact Tables
-- Purpose: Look up current surrogate keys from dimensions and append new fact records
-- Called by: Step Functions after dimension load completes
-- Pattern: Idempotent — skips records that already exist (LEFT JOIN + WHERE NULL check)

CREATE OR REPLACE PROCEDURE sp_load_facts()
AS $$
BEGIN
    -- ==========================================
    -- Load SALES Fact (append-only, idempotent)
    -- ==========================================
    INSERT INTO fact.sales (
        salesid, listid, seller_key, buyer_key, event_key, dateid,
        qtysold, pricepaid, commission, saletime
    )
    SELECT 
        s.salesid, 
        s.listid, 
        seller.user_key,   -- Surrogate key lookup (seller)
        buyer.user_key,    -- Surrogate key lookup (buyer)
        evt.event_key,     -- Surrogate key lookup (event)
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
    WHERE f.salesid IS NULL;  -- Only insert if not already loaded
    
    -- ==========================================
    -- Load LISTING Fact (append-only, idempotent)
    -- ==========================================
    INSERT INTO fact.listing (
        listid, seller_key, event_key, dateid,
        numtickets, priceperticket, totalprice, listtime
    )
    SELECT 
        s.listid, 
        u.user_key,        -- Surrogate key lookup (seller)
        evt.event_key,     -- Surrogate key lookup (event)
        s.dateid,
        s.numtickets, 
        s.priceperticket, 
        s.totalprice, 
        s.listtime
    FROM stage.listing s
    INNER JOIN dim.users u ON s.sellerid = u.userid AND u.is_current = TRUE
    INNER JOIN dim.event evt ON s.eventid = evt.eventid AND evt.is_current = TRUE
    LEFT JOIN fact.listing f ON s.listid = f.listid
    WHERE f.listid IS NULL;  -- Only insert if not already loaded
END;
$$ LANGUAGE plpgsql;
