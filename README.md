# gcp-lake

Hello world for **Delta Lake on GCP**: open-source Delta (`delta-spark`) on Spark,
with tables stored in **Google Cloud Storage** and jobs run on **Dataproc Serverless**.

```
GCS bucket (gs://<bucket>/lake/...)   <- Delta tables (parquet + _delta_log)
        ^
Dataproc Serverless (Spark 3.5)       <- runs src/hello_delta.py
  + delta-spark / delta-storage jars from gs://<bucket>/jars/
```

AWS equivalent: S3 + EMR Serverless + Delta.

## What the script does

`src/hello_delta.py` walks through the Delta basics on a tiny `customers` table:

1. create the table (version 0)
2. append a row (version 1)
3. `MERGE` / upsert (version 2)
4. time travel: read version 0
5. show the table history

## Run locally

Needs Java 11 or 17 and Python 3.10–3.12.

```bash
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
python src/hello_delta.py --path ./_data/hello_delta
```

The first run downloads the Delta jars from Maven Central.

## Run on GCP (Dataproc Serverless)

```bash
export PROJECT_ID=my-project
export BUCKET=my-project-lake
export REGION=europe-west3

bash scripts/setup_gcp.sh                 # once: bucket, Private Google Access, Delta jars to GCS
bash scripts/submit_dataproc_serverless.sh
```

The table ends up in `gs://$BUCKET/lake/bronze/hello_delta`, and its transaction log is in `_delta_log/`.

## Next steps

- Query from BigQuery: create a BigLake table over the GCS path (`format = 'DELTA_LAKE'`).
- Orchestration: Cloud Composer (Airflow) with `DataprocCreateBatchOperator`.
- Medallion layout: `lake/bronze`, `lake/silver`, `lake/gold`.
- Infrastructure as code: Terraform for the bucket, service account and IAM.
