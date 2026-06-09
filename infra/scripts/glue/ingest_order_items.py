import sys

from awsglue.context import GlueContext
from awsglue.job import Job
from awsglue.utils import getResolvedOptions
from pyspark.context import SparkContext
from pyspark.sql import functions as F

args = getResolvedOptions(sys.argv, ["JOB_NAME", "INPUT_PATH", "OUTPUT_PATH"])

sc = SparkContext()
glue_context = GlueContext(sc)
spark = glue_context.spark_session
job = Job(glue_context)
job.init(args["JOB_NAME"], args)

csv_opts = {"header": True, "quote": '"', "escape": '"'}
input_path = args["INPUT_PATH"]
output_path = args["OUTPUT_PATH"]

raw_df = (
    spark.read.options(**csv_opts)
    .csv(f"{input_path}olist_order_items_dataset.csv")
    .withColumn("price", F.col("price").cast("double"))
)

total_lido = raw_df.count()
filtered_df = raw_df.filter(
    F.col("order_id").isNotNull() & (F.col("price") > 0)
)
total_apos_filtro = filtered_df.count()

print(f"[ingest_order_items] Total lido: {total_lido}")
print(f"[ingest_order_items] Total após filtro: {total_apos_filtro}")

trusted_df = filtered_df.withColumn("ingestion_ts", F.current_timestamp())

trusted_df.write.mode("overwrite").parquet(output_path)

job.commit()
