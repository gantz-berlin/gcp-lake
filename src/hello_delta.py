"""Hello world for Delta Lake on GCP.

Writes a small Delta table, appends to it, MERGEs (upserts) into it,
and reads an older version back with time travel.

Usage:
    # local run (table goes to ./_data)
    python src/hello_delta.py --path ./_data/hello_delta

    # on GCP (Dataproc / Dataproc Serverless), table goes to GCS
    python src/hello_delta.py --path gs://<your-bucket>/lake/bronze/hello_delta
"""

import argparse

from pyspark.sql import SparkSession


def build_spark(local: bool) -> SparkSession:
    builder = (
        SparkSession.builder.appName("hello-delta")
        .config("spark.sql.extensions", "io.delta.sql.DeltaSparkSessionExtension")
        .config(
            "spark.sql.catalog.spark_catalog",
            "org.apache.spark.sql.delta.catalog.DeltaCatalog",
        )
    )
    if local:
        # Locally, pull the Delta jars that match the installed delta-spark pip package.
        # On Dataproc, the jars are passed with --jars instead (see scripts/).
        from delta import configure_spark_with_delta_pip

        builder = configure_spark_with_delta_pip(builder.master("local[*]"))
    return builder.getOrCreate()


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--path", required=True, help="Table location: local path or gs://bucket/...")
    args = parser.parse_args()

    path = args.path
    spark = build_spark(local=not path.startswith("gs://"))

    from delta.tables import DeltaTable

    # 1. Create the table (version 0)
    customers = spark.createDataFrame(
        [(1, "Anna", "Berlin"), (2, "Ben", "Hamburg")],
        ["id", "name", "city"],
    )
    customers.write.format("delta").mode("overwrite").save(path)
    print("== v0: created")
    spark.read.format("delta").load(path).orderBy("id").show()

    # 2. Append (version 1)
    spark.createDataFrame([(3, "Clara", "Munich")], ["id", "name", "city"]) \
        .write.format("delta").mode("append").save(path)
    print("== v1: appended")

    # 3. MERGE / upsert (version 2): Ben moved, Dirk is new
    updates = spark.createDataFrame(
        [(2, "Ben", "Berlin"), (4, "Dirk", "Cologne")],
        ["id", "name", "city"],
    )
    (
        DeltaTable.forPath(spark, path).alias("t")
        .merge(updates.alias("s"), "t.id = s.id")
        .whenMatchedUpdateAll()
        .whenNotMatchedInsertAll()
        .execute()
    )
    print("== v2: merged")
    spark.read.format("delta").load(path).orderBy("id").show()

    # 4. Time travel back to version 0
    print("== time travel: versionAsOf 0")
    spark.read.format("delta").option("versionAsOf", 0).load(path).orderBy("id").show()

    # 5. Table history
    print("== history")
    DeltaTable.forPath(spark, path).history() \
        .select("version", "timestamp", "operation").orderBy("version").show(truncate=False)

    spark.stop()


if __name__ == "__main__":
    main()
