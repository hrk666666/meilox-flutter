#!/usr/bin/env python3
"""Independent cross-check of the eapi implementation.

Recomputes the eapi payload with md5sum + openssl (no shared code with the
Dart implementation) and prints the hex ciphertext for comparison.
"""
import hashlib
import json
import subprocess
import sys


def sorted_json(obj):
    if isinstance(obj, dict):
        return "{" + ",".join(
            f'{json.dumps(k, ensure_ascii=False)}:{sorted_json(obj[k])}'
            for k in sorted(obj.keys())
        ) + "}"
    if isinstance(obj, list):
        return "[" + ",".join(sorted_json(v) for v in obj) + "]"
    return json.dumps(obj, ensure_ascii=False, separators=(",", ":"))


def eapi(uri: str, data: dict) -> str:
    body = sorted_json(data)
    message = f"nobody{uri}use{body}md5forencrypt"
    digest = hashlib.md5(message.encode()).hexdigest()
    payload = f"{uri}-36cd479b6b5-{body}-36cd479b6b5-{digest}"
    key_hex = "e82ckenh8dichen8".encode().hex()
    out = subprocess.run(
        ["openssl", "enc", "-aes-128-ecb", "-K", key_hex, "-nosalt"],
        input=payload.encode(), capture_output=True, check=True,
    ).stdout
    return out.hex().upper()


if __name__ == "__main__":
    cases = json.load(sys.stdin)
    for c in cases:
        print(eapi(c["uri"], c["data"]))
