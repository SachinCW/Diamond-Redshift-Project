-- STORED PROCEDURE: Load Staging Tables
-- Purpose: Truncate all staging tables and COPY fresh Parquet data from S3 Silver layer
-- Called by: Step Functions orchestration after all ETL jobs complete

CREATE OR REPLACE PROCEDURE sp_load_staging(bucket_name VARCHAR(100), role_arn VARCHAR(200))
AS $$
BEGIN
    -- Truncate staging tables (full reload pattern — tonight's batch replaces yesterday's)
    TRUNCATE stage.users;
    TRUNCATE stage.venue;
    TRUNCATE stage.category;
    TRUNCATE stage.event;
    TRUNCATE stage.sales;
    TRUNCATE stage.listing;
    
    -- COPY Parquet from S3 Silver layer into Redshift staging tables
    EXECUTE 'COPY stage.users FROM ''s3://' || bucket_name || '/silver/users/'' IAM_ROLE ''' || role_arn || ''' FORMAT AS PARQUET';
    EXECUTE 'COPY stage.venue FROM ''s3://' || bucket_name || '/silver/venue/'' IAM_ROLE ''' || role_arn || ''' FORMAT AS PARQUET';
    EXECUTE 'COPY stage.category FROM ''s3://' || bucket_name || '/silver/category/'' IAM_ROLE ''' || role_arn || ''' FORMAT AS PARQUET';
    EXECUTE 'COPY stage.event FROM ''s3://' || bucket_name || '/silver/event/'' IAM_ROLE ''' || role_arn || ''' FORMAT AS PARQUET';
    EXECUTE 'COPY stage.sales FROM ''s3://' || bucket_name || '/silver/sales/'' IAM_ROLE ''' || role_arn || ''' FORMAT AS PARQUET';
    EXECUTE 'COPY stage.listing FROM ''s3://' || bucket_name || '/silver/listing/'' IAM_ROLE ''' || role_arn || ''' FORMAT AS PARQUET';
END;
$$ LANGUAGE plpgsql;
