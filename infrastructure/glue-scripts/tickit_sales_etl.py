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
df = spark.read.option("header", "true").csv(f"s3://{bucket}/bronze/sales.csv")

# Transform sales data
df_clean = df.filter(col("salesid").isNotNull()) \
    .withColumn("salesid", col("salesid").cast("integer")) \
    .withColumn("listid", col("listid").cast("integer")) \
    .withColumn("sellerid", col("sellerid").cast("integer")) \
    .withColumn("buyerid", col("buyerid").cast("integer")) \
    .withColumn("eventid", col("eventid").cast("integer")) \
    .withColumn("dateid", col("dateid").cast("smallint")) \
    .withColumn("saletime", to_timestamp(col("saletime"), "yyyy-MM-dd HH:mm:ss.SSSSSS")) \
    .withColumn("qtysold", col("qtysold").cast("smallint")) \
    .withColumn("pricepaid", col("pricepaid").cast("decimal(8,2)")) \
    .withColumn("commission", col("commission").cast("decimal(8,2)")) \
    .withColumn("process_date", current_date())

# Write to silver folder
df_clean.write.mode("overwrite").parquet(f"s3://{bucket}/silver/sales/")

job.commit()