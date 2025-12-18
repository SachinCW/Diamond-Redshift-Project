import sys
import boto3
import pandas as pd
from datetime import datetime
from awsglue.utils import getResolvedOptions

args = getResolvedOptions(sys.argv, ['DATA_BUCKET'])

s3 = boto3.client('s3')
bucket = args['DATA_BUCKET']

# Read from bronze folder
response = s3.get_object(Bucket=bucket, Key='bronze/users.csv')
df = pd.read_csv(response['Body'])

# Transform data
df = df.dropna(subset=['userid'])
df['userid'] = pd.to_numeric(df['userid'], errors='coerce').astype('int32')
df['username'] = df['username'].str.strip()
df['firstname'] = df['firstname'].str.strip()
df['lastname'] = df['lastname'].str.strip()
df['city'] = df['city'].str.strip()
df['state'] = df['state'].str.strip().str.upper()
df['email'] = df['email'].str.strip().str.lower()
df['phone'] = df['phone'].str.strip()
# Convert boolean columns
boolean_cols = ['likesports', 'liketheatre', 'likeconcerts', 'likejazz', 'likeclassical', 'likeopera', 'likerock', 'likevegas', 'likebroadway', 'likemusicals']
for col in boolean_cols:
    df[col] = df[col].astype('boolean')
df['created_date'] = pd.to_datetime(df['created_date']).dt.date
df['process_date'] = datetime.now().date()

# Write to silver folder
df.to_parquet(f's3://{bucket}/silver/users/users.parquet', index=False)