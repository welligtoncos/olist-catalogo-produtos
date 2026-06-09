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

order_stats = order_items.groupBy("product_id").agg(
    F.count("order_item_id").alias("qtd_pedidos"),
    F.sum("price").alias("receita_total"),
    F.avg("price").alias("preco_medio"),
)

catalog = (
    products.join(order_stats, on="product_id", how="left")
    .join(translation, on="product_category_name", how="left")
    .fillna({"qtd_pedidos": 0, "receita_total": 0.0, "preco_medio": 0.0})
)

catalog.write.mode("overwrite").parquet(args["OUTPUT_PATH"])

job.commit()
