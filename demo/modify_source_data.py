#!/usr/bin/env python3
"""
Script to modify source data to demonstrate SCD Type 2 changes
Run this after the initial pipeline execution to create dimension changes
"""

import pandas as pd
import boto3
import os
from datetime import datetime

def modify_users_data(bucket_name):
    """Modify users data to trigger SCD Type 2 changes"""
    s3 = boto3.client('s3')
    
    # Download current users.csv
    response = s3.get_object(Bucket=bucket_name, Key='bronze/users.csv')
    df = pd.read_csv(response['Body'])
    
    # Make changes to demonstrate SCD Type 2
    # Change email for user 1
    df.loc[df['userid'] == 1, 'email'] = 'john.updated@example.com'
    
    # Change city for user 2  
    df.loc[df['userid'] == 2, 'city'] = 'San Francisco'
    df.loc[df['userid'] == 2, 'state'] = 'CA'
    
    # Change phone for user 3
    df.loc[df['userid'] == 3, 'phone'] = '555-999-8888'
    
    # Upload modified file
    csv_buffer = df.to_csv(index=False)
    s3.put_object(Bucket=bucket_name, Key='bronze/users.csv', Body=csv_buffer)
    print(f"Modified users data uploaded to s3://{bucket_name}/bronze/users.csv")

def modify_venue_data(bucket_name):
    """Modify venue data to trigger SCD Type 2 changes"""
    s3 = boto3.client('s3')
    
    # Download current venue.csv
    response = s3.get_object(Bucket=bucket_name, Key='bronze/venue.csv')
    df = pd.read_csv(response['Body'])
    
    # Make changes to demonstrate SCD Type 2
    # Change venue name for venue 1
    df.loc[df['venueid'] == 1, 'venuename'] = 'Madison Square Garden - Renovated'
    
    # Change seat capacity for venue 2
    df.loc[df['venueid'] == 2, 'venueseats'] = 25000
    
    # Change city for venue 3
    df.loc[df['venueid'] == 3, 'venuecity'] = 'Brooklyn'
    
    # Upload modified file
    csv_buffer = df.to_csv(index=False)
    s3.put_object(Bucket=bucket_name, Key='bronze/venue.csv', Body=csv_buffer)
    print(f"Modified venue data uploaded to s3://{bucket_name}/bronze/venue.csv")

def modify_event_data(bucket_name):
    """Modify event data to trigger SCD Type 2 changes"""
    s3 = boto3.client('s3')
    
    # Download current event.csv
    response = s3.get_object(Bucket=bucket_name, Key='bronze/event.csv')
    df = pd.read_csv(response['Body'])
    
    # Make changes to demonstrate SCD Type 2
    # Change event name for event 1
    df.loc[df['eventid'] == 1, 'eventname'] = 'Hamilton - Extended Run'
    
    # Change start time for event 2
    df.loc[df['eventid'] == 2, 'starttime'] = '2008-01-15 20:00:00'
    
    # Upload modified file
    csv_buffer = df.to_csv(index=False)
    s3.put_object(Bucket=bucket_name, Key='bronze/event.csv', Body=csv_buffer)
    print(f"Modified event data uploaded to s3://{bucket_name}/bronze/event.csv")

if __name__ == "__main__":
    # Get account ID for bucket name
    sts = boto3.client('sts')
    account_id = sts.get_caller_identity()['Account']
    bucket_name = f'ent-dw-ticket-sales-{account_id}'
    
    print(f"Modifying source data in bucket: {bucket_name}")
    print("This will trigger SCD Type 2 changes in the next pipeline run...")
    
    modify_users_data(bucket_name)
    modify_venue_data(bucket_name)
    modify_event_data(bucket_name)
    
    print("\nSource data modifications complete!")
    print("Run the Step Function again to see SCD Type 2 changes in action.")
    print("Then run the queries in scd_demo_queries.sql to verify the changes.")