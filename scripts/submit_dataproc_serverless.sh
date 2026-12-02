#!/usr/bin/env bash
# Run hello_delta.py as a Dataproc Serverless batch; the Delta table lands in GCS.
set -euo pipefail

: "${PROJECT_ID:?set PROJECT_ID}"
: "${BUCKET:?set BUCKET (name only, no gs://)}"
REGION="${REGION:-europe-west3}"
DELTA_VERSION="${DELTA_VERSION:-3.3.2}"
TABLE_PATH="${TABLE_PATH:-gs://$BUCKET/lake/bronze/hello_delta}"

cd "$(dirname "$0")/.."

gcloud dataproc batches submit pyspark src/hello_delta.py \
  --project="$PROJECT_ID" \
  --region="$REGION" \
  --version=2.2 \
  --deps-bucket="gs://$BUCKET" \
  --jars="gs://$BUCKET/jars/delta-spark_2.12-$DELTA_VERSION.jar,gs://$BUCKET/jars/delta-storage-$DELTA_VERSION.jar" \
  --properties="spark.sql.extensions=io.delta.sql.DeltaSparkSessionExtension,spark.sql.catalog.spark_catalog=org.apache.spark.sql.delta.catalog.DeltaCatalog" \
  -- --path "$TABLE_PATH"

echo
echo "Delta log files:"
gcloud storage ls "$TABLE_PATH/_delta_log/"
