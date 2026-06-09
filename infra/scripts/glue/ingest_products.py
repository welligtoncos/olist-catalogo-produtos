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

products = (
    spark.read.options(**csv_opts)
    .csv(f"{input_path}olist_products_dataset.csv")
    .dropDuplicates(["product_id"])
    .withColumn("product_weight_g", F.col("product_weight_g").cast("double"))
    .withColumn("product_length_cm", F.col("product_length_cm").cast("double"))
    .withColumn("product_height_cm", F.col("product_height_cm").cast("double"))
    .withColumn("product_width_cm", F.col("product_width_cm").cast("double"))
)

products.write.mode("overwrite").parquet(output_path)

job.commit()
