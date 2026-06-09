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

order_items = (
    spark.read.options(**csv_opts)
    .csv(f"{input_path}olist_order_items_dataset.csv")
    .dropDuplicates(["order_item_id"])
    .withColumn("price", F.col("price").cast("double"))
    .withColumn("freight_value", F.col("freight_value").cast("double"))
)

order_items.write.mode("overwrite").parquet(output_path)

job.commit()
