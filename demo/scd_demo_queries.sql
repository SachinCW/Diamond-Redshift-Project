-- SCD Type 2 Demonstration Queries
-- Run these queries to see dimension changes over time

-- 1. Check current state of users dimension
SELECT userid, username, firstname, lastname, city, state, email,
       effective_date, expiry_date, is_current, created_ts, updated_ts
FROM dim.users 
WHERE userid IN (1, 2, 3, 4, 5)
ORDER BY userid, effective_date;

-- 2. Check current state of venues dimension  
SELECT venueid, venuename, venuecity, venuestate, venueseats,
       effective_date, expiry_date, is_current, created_ts, updated_ts
FROM dim.venue
WHERE venueid IN (1, 2, 3, 4, 5)
ORDER BY venueid, effective_date;

-- 3. Check current state of events dimension
SELECT eventid, eventname, venueid, catid, starttime,
       effective_date, expiry_date, is_current, created_ts, updated_ts
FROM dim.event
WHERE eventid IN (1, 2, 3, 4, 5)
ORDER BY eventid, effective_date;

-- 4. Count total records per dimension
SELECT 'Users' as dimension, COUNT(*) as total_records, COUNT(CASE WHEN is_current = TRUE THEN 1 END) as current_records
FROM dim.users
UNION ALL
SELECT 'Venues' as dimension, COUNT(*) as total_records, COUNT(CASE WHEN is_current = TRUE THEN 1 END) as current_records
FROM dim.venue
UNION ALL
SELECT 'Events' as dimension, COUNT(*) as total_records, COUNT(CASE WHEN is_current = TRUE THEN 1 END) as current_records
FROM dim.event;

-- 5. Show users with multiple versions (SCD Type 2 changes)
SELECT userid, COUNT(*) as version_count
FROM dim.users
GROUP BY userid
HAVING COUNT(*) > 1
ORDER BY version_count DESC, userid;

-- 6. Show venues with multiple versions
SELECT venueid, COUNT(*) as version_count
FROM dim.venue
GROUP BY venueid
HAVING COUNT(*) > 1
ORDER BY version_count DESC, venueid;

-- 7. Show events with multiple versions
SELECT eventid, COUNT(*) as version_count
FROM dim.event
GROUP BY eventid
HAVING COUNT(*) > 1
ORDER BY version_count DESC, eventid;