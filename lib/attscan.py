#!/usr/bin/env python3
"""Report which BuildKit attestations an image carries.
usage: attscan.py <image>   prints JSON: {"sbom":bool,"provenance":bool,"provenance_max":bool}"""
import json, os, subprocess, sys, tarfile, tempfile

def main(image):
    res = {"sbom": False, "provenance": False, "provenance_max": False}
    with tempfile.TemporaryDirectory() as td:
        path = os.path.join(td, "image.tar")
        r = subprocess.run(["docker", "save", "-o", path, image], capture_output=True, text=True)
        if r.returncode != 0:
            print(json.dumps({"error": r.stderr.strip()})); return 2
        t = tarfile.open(path)
        blobs = {}
        for m in t.getmembers():
            if m.isfile() and m.name.startswith("blobs/sha256/") and m.size < 8_000_000:
                blobs[m.name.split("/")[-1]] = t.extractfile(m).read()
        for raw in blobs.values():
            try: doc = json.loads(raw)
            except Exception: continue
            if not isinstance(doc, dict):
                continue
            pt = doc.get("predicateType", "")
            if pt.startswith("https://spdx.dev/Document"):
                res["sbom"] = True
            if pt.startswith("https://slsa.dev/provenance"):
                res["provenance"] = True
                params = doc.get("predicate", {}).get("buildDefinition", {}).get("internalParameters", {})
                if "buildConfig" in params:
                    res["provenance_max"] = True
    print(json.dumps(res)); return 0

if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
