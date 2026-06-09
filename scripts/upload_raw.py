#!/usr/bin/env python3
"""Upload Olist source CSVs to the S3 raw zone and write a manifest."""

from __future__ import annotations

import hashlib
import json
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path

import boto3
from boto3.s3.transfer import TransferConfig
from botocore.exceptions import ClientError

ROOT_DIR = Path(__file__).resolve().parent.parent
INFRA_DIR = ROOT_DIR / "infra"
DATA_DIR = INFRA_DIR / "data"

RAW_FILES = [
    {
        "local_name": "olist_products_dataset.csv",
        "s3_key": "raw/products/olist_products_dataset.csv",
    },
    {
        "local_name": "olist_order_items_dataset.csv",
        "s3_key": "raw/order_items/olist_order_items_dataset.csv",
    },
    {
        "local_name": "product_category_name_translation.csv",
        "s3_key": "raw/category_translation/product_category_name_translation.csv",
    },
]


def md5_file(path: Path) -> str:
    digest = hashlib.md5()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(8 * 1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def get_bucket_name() -> str:
    result = subprocess.run(
        ["terraform", "output", "-json"],
        cwd=INFRA_DIR,
        capture_output=True,
        text=True,
        check=True,
    )
    outputs = json.loads(result.stdout)
    return outputs["bucket_name"]["value"]


def upload_file(s3_client, bucket: str, local_path: Path, s3_key: str) -> dict:
    file_size = local_path.stat().st_size
    local_md5 = md5_file(local_path)
    uploaded_bytes = 0

    def progress(bytes_amount: int) -> None:
        nonlocal uploaded_bytes
        uploaded_bytes += bytes_amount
        progress_mb = uploaded_bytes / (1024 * 1024)
        total_mb = file_size / (1024 * 1024)
        print(f"  progress: {progress_mb:.2f} MB / {total_mb:.2f} MB", end="\r")

    print(f"Uploading {local_path.name} -> s3://{bucket}/{s3_key}")

    transfer_config = TransferConfig(multipart_threshold=100 * 1024 * 1024)
    s3_client.upload_file(
        str(local_path),
        bucket,
        s3_key,
        Config=transfer_config,
        Callback=progress,
    )
    print()

    response = s3_client.head_object(Bucket=bucket, Key=s3_key)
    remote_etag = response["ETag"].strip('"')

    if response["ContentLength"] != file_size:
        raise RuntimeError(
            f"Size mismatch for {local_path.name}: "
            f"local={file_size} remote={response['ContentLength']}"
        )

    if remote_etag != local_md5:
        raise RuntimeError(
            f"MD5 mismatch for {local_path.name}: local={local_md5} remote={remote_etag}"
        )

    print(f"  MD5 verified: {local_md5}")

    return {
        "name": local_path.name,
        "s3_key": s3_key,
        "size_bytes": file_size,
        "size_mb": round(file_size / (1024 * 1024), 2),
        "md5": local_md5,
    }


def write_manifest(s3_client, bucket: str, entries: list[dict]) -> None:
    manifest = {
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "bucket": bucket,
        "files": entries,
    }
    manifest_body = json.dumps(manifest, indent=2).encode("utf-8")

    s3_client.put_object(
        Bucket=bucket,
        Key="raw/manifest.json",
        Body=manifest_body,
        ContentType="application/json",
    )
    print(f"Manifest written to s3://{bucket}/raw/manifest.json")


def main() -> int:
    missing = [item["local_name"] for item in RAW_FILES if not (DATA_DIR / item["local_name"]).exists()]
    if missing:
        print(f"Missing files in {DATA_DIR}: {', '.join(missing)}", file=sys.stderr)
        return 1

    try:
        bucket = get_bucket_name()
    except (subprocess.CalledProcessError, KeyError, json.JSONDecodeError) as exc:
        print(f"Failed to read terraform output bucket_name: {exc}", file=sys.stderr)
        return 1

    print(f"Target bucket: {bucket}")

    s3_client = boto3.client("s3")
    entries: list[dict] = []

    try:
        for item in RAW_FILES:
            local_path = DATA_DIR / item["local_name"]
            entries.append(upload_file(s3_client, bucket, local_path, item["s3_key"]))
        write_manifest(s3_client, bucket, entries)
    except (ClientError, RuntimeError, OSError) as exc:
        print(f"Upload failed: {exc}", file=sys.stderr)
        return 1

    print("Upload completed successfully.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
