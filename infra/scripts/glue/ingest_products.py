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

raw_df = spark.read.options(**csv_opts).csv(
    f"{input_path}olist_products_dataset.csv"
)

total_lido = raw_df.count()
filtered_df = raw_df.filter(F.col("product_id").isNotNull())
total_apos_filtro = filtered_df.count()
removidos = total_lido - total_apos_filtro
pct_removidos = (removidos / total_lido * 100) if total_lido else 0.0

print(f"[ingest_products] Total lido: {total_lido}")
print(f"[ingest_products] Total após filtro: {total_apos_filtro}")
print(f"[ingest_products] % removidos: {pct_removidos:.2f}%")

trusted_df = filtered_df.withColumn("ingestion_ts", F.current_timestamp())

trusted_df.write.mode("overwrite").parquet(output_path)

job.commit()
