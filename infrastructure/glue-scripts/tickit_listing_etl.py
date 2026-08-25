import sys
from awsglue.transforms import *
from awsglue.utils import getResolvedOptions
from pyspark.context import SparkContext
from awsglue.context import GlueContext
from awsglue.job import Job
from pyspark.sql.functions import *

args = getResolvedOptions(sys.argv, ['JOB_NAME', 'DATA_BUCKET'])

sc = SparkContext()
glueContext = GlueContext(sc)
spark = glueContext.spark_session
job = Job(glueContext)
job.init(args['JOB_NAME'], args)

bucket = args['DATA_BUCKET']

# Read from bronze folder
df = spark.read.option("header", "true").csv(f"s3://{bucket}/bronze/listing.csv")

df_clean = df.filter(col("listid").isNotNull()) \
    .withColumn("listid", col("listid").cast("integer")) \
    .withColumn("listtime", to_timestamp(col("listtime"), "yyyy-MM-dd HH:mm:ss.SSSSSS")) \
    .withColumn("sellerid", col("sellerid").cast("integer")) \
    .withColumn("eventid", col("eventid").cast("integer")) \
    .withColumn("dateid", col("dateid").cast("smallint")) \
    .withColumn("numtickets", col("numtickets").cast("smallint")) \
    .withColumn("priceperticket", col("priceperticket").cast("decimal(8,2)")) \
    .withColumn("totalprice", col("totalprice").cast("decimal(8,2)")) \
    .withColumn("process_date", current_date())

# Write to silver folder
df_clean.write.mode("overwrite").parquet(f"s3://{bucket}/silver/listing/")
job.commit()