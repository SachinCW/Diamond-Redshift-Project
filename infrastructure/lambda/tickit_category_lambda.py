import json
import boto3
import pandas as pd
from datetime import datetime
import io

def lambda_handler(event, context):
    s3 = boto3.client('s3')
    
    input_bucket = event['input_bucket']
    input_key = event['input_key']
    output_bucket = event['output_bucket']
    output_key = event['output_key']
    
    try:
        response = s3.get_object(Bucket=input_bucket, Key=input_key)
        df = pd.read_csv(io.BytesIO(response['Body'].read()))
        
        df = df.dropna(subset=['catid'])
        df['catid'] = pd.to_numeric(df['catid'], errors='coerce').astype('int16')
        df['catgroup'] = df['catgroup'].str.strip()
        df['catname'] = df['catname'].str.strip()
        df['catdesc'] = df['catdesc'].str.strip()
        df['process_date'] = datetime.now().date()
        
        parquet_buffer = io.BytesIO()
        df.to_parquet(parquet_buffer, index=False)
        parquet_buffer.seek(0)
        
        s3.put_object(Bucket=output_bucket, Key=output_key, Body=parquet_buffer.getvalue())
        
        return {'statusCode': 200, 'body': json.dumps(f'Processed {len(df)} records')}
    except Exception as e:
        return {'statusCode': 500, 'body': json.dumps(f'Error: {str(e)}')}