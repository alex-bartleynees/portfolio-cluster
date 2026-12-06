#!/usr/bin/env python3
import glob
import os
import subprocess
import sys
import tempfile
import yaml

KUBE_VERSION = "1.37.0"


def render_app(path, doc):
    name = doc["metadata"]["name"]
    ns = doc["spec"].get("destination", {}).get("namespace", "default")
    src = doc["spec"]["source"]
    chart = src["chart"]
    repo = src["repoURL"]
    version = str(src["targetRevision"])
    values = src.get("helm", {}).get("values")

    if repo.rstrip("/") == "https://charts.bitnami.com/bitnami":
        repo = "oci://registry-1.docker.io/bitnamicharts"

    if repo.startswith(("http://", "https://")):
        cmd = [
            "helm",
            "template",
            name,
            chart,
            "--repo",
            repo,
            "--version",
            version,
            "-n",
            ns,
            "--kube-version",
            KUBE_VERSION,
        ]
    else:
        oci_ref = repo if repo.startswith("oci://") else f"oci://{repo}"
        cmd = [
            "helm",
            "template",
            name,
            f"{oci_ref.rstrip('/')}/{chart}",
            "--version",
            version,
            "-n",
            ns,
            "--kube-version",
            KUBE_VERSION,
        ]

    values_file = None
    try:
        if values:
            with tempfile.NamedTemporaryFile("w", suffix=".yaml", delete=False) as tf:
                tf.write(values)
                values_file = tf.name
            cmd.extend(["-f", values_file])

        print(f"Rendering {name} ({chart}@{version}) from {path}...")
        result = subprocess.run(cmd, capture_output=True, text=True)
        if result.returncode != 0:
            print(f"FAILED {name}:\n{result.stderr}", file=sys.stderr)
            return False
        return True
    finally:
        if values_file and os.path.exists(values_file):
            os.remove(values_file)


def main():
    failed = []
    for path in sorted(glob.glob("components/**/*.yaml", recursive=True)):
        if path.endswith("secrets.encrypted.yaml"):
            continue
        with open(path) as f:
            for doc in yaml.safe_load_all(f):
                if not doc or doc.get("kind") != "Application":
                    continue
                src = doc.get("spec", {}).get("source")
                if not src or "chart" not in src:
                    continue
                if not render_app(path, doc):
                    failed.append(f"{path}:{doc['metadata']['name']}")

    if failed:
        print(f"\nFailed Helm renders ({len(failed)}): {', '.join(failed)}", file=sys.stderr)
        sys.exit(1)

    print("\nAll Helm Application manifests rendered cleanly.")


if __name__ == "__main__":
    main()
