#!/usr/bin/env bash
# One-time setup: bucket for the lake + Delta jars uploaded to GCS.
# Run on your machine (needs gcloud logged in and internet access to Maven Central).
set -euo pipefail

: "${PROJECT_ID:?set PROJECT_ID}"
: "${BUCKET:?set BUCKET (name only, no gs://)}"
REGION="${REGION:-europe-west3}"          # Frankfurt
DELTA_VERSION="${DELTA_VERSION:-3.3.2}"   # matches Spark 3.5 / Dataproc Serverless runtime 2.2

gcloud config set project "$PROJECT_ID"
gcloud services enable dataproc.googleapis.com storage.googleapis.com

# Bucket for tables, jars and job deps
gcloud storage buckets describe "gs://$BUCKET" >/dev/null 2>&1 || \
  gcloud storage buckets create "gs://$BUCKET" --location="$REGION" --uniform-bucket-level-access

# Dataproc Serverless needs Private Google Access on the subnet to reach GCS
gcloud compute networks subnets update default --region="$REGION" --enable-private-ip-google-access

# Delta jars -> GCS (Serverless batches usually have no internet, so no spark.jars.packages)
TMP=$(mktemp -d)
MAVEN=https://repo1.maven.org/maven2/io/delta
curl -fsSL -o "$TMP/delta-spark_2.12-$DELTA_VERSION.jar" "$MAVEN/delta-spark_2.12/$DELTA_VERSION/delta-spark_2.12-$DELTA_VERSION.jar"
curl -fsSL -o "$TMP/delta-storage-$DELTA_VERSION.jar"    "$MAVEN/delta-storage/$DELTA_VERSION/delta-storage-$DELTA_VERSION.jar"
gcloud storage cp "$TMP"/*.jar "gs://$BUCKET/jars/"
rm -rf "$TMP"

echo "Done. Jars in gs://$BUCKET/jars/"
