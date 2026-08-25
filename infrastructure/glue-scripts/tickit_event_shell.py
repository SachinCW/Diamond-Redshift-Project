import sys
import boto3
import pandas as pd
from datetime import datetime
from awsglue.utils import getResolvedOptions

args = getResolvedOptions(sys.argv, ['DATA_BUCKET'])

s3 = boto3.client('s3')
bucket = args['DATA_BUCKET']

# Read from bronze folder
response = s3.get_object(Bucket=bucket, Key='bronze/event.csv')
df = pd.read_csv(response['Body'])

# Transform data
df = df.dropna(subset=['eventid'])
df['eventid'] = pd.to_numeric(df['eventid'], errors='coerce').astype('int32')
df['eventname'] = df['eventname'].str.strip()
df['starttime'] = pd.to_datetime(df['starttime'])
df['venueid'] = pd.to_numeric(df['venueid'], errors='coerce').astype('int16')
df['catid'] = pd.to_numeric(df['catid'], errors='coerce').astype('int16')
df['dateid'] = pd.to_numeric(df['dateid'], errors='coerce').astype('int16')
df['process_date'] = datetime.now().date()

# Write to silver folder
df.to_parquet(f's3://{bucket}/silver/event/event.parquet', index=False)