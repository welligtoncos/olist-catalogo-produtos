import sys

from awsglue.context import GlueContext
from awsglue.job import Job
from awsglue.utils import getResolvedOptions
from pyspark.context import SparkContext
from pyspark.sql import functions as F

args = getResolvedOptions(
    sys.argv,
    [
        "JOB_NAME",
        "INPUT_PRODUCTS",
        "INPUT_ORDER_ITEMS",
        "INPUT_TRANSLATION",
        "OUTPUT_PATH",
    ],
)

sc = SparkContext()
glue_context = GlueContext(sc)
spark = glue_context.spark_session
job = Job(glue_context)
job.init(args["JOB_NAME"], args)

csv_opts = {"header": True, "quote": '"', "escape": '"'}

products = spark.read.parquet(args["INPUT_PRODUCTS"])
order_items = spark.read.parquet(args["INPUT_ORDER_ITEMS"])
translation = spark.read.options(**csv_opts).csv(
    f"{args['INPUT_TRANSLATION']}product_category_name_translation.csv"
)

print(f"[catalog_product_dp] Products: {products.count()} registros")
print(f"[catalog_product_dp] Order items: {order_items.count()} registros")
print(f"[catalog_product_dp] Translation: {translation.count()} registros")

joined_items = products.join(order_items, on="product_id", how="left")
print(f"[catalog_product_dp] Após join products + order_items: {joined_items.count()} registros")

joined_translation = joined_items.join(
    translation, on="product_category_name", how="left"
)
print(
    f"[catalog_product_dp] Após join + translation: {joined_translation.count()} registros"
)

catalog = joined_translation.groupBy(
    "product_id",
    F.col("product_category_name").alias("categoria_pt"),
    F.col("product_category_name_english").alias("categoria_en"),
    F.col("product_weight_g").alias("peso_g"),
).agg(
    F.avg("price").alias("preco_medio"),
    F.count("*").alias("qtd_vendida"),
)

print(f"[catalog_product_dp] Após groupBy: {catalog.count()} registros")
catalog.printSchema()

catalog.write.mode("overwrite").partitionBy("categoria_en").parquet(
    args["OUTPUT_PATH"]
)

job.commit()
