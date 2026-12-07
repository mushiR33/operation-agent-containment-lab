#!/usr/bin/env python3
"""Search EVERY layer and the image config for a string. Deleted files still live in lower layers.
usage: layerscan.py <image> <needle>   exit 0 = clean, 1 = found, 2 = error"""
import gzip, io, os, subprocess, sys, tarfile, tempfile

def main(image, needle):
    needle = needle.encode()
    hits = []
    with tempfile.TemporaryDirectory() as td:
        path = os.path.join(td, "image.tar")
        r = subprocess.run(["docker", "save", "-o", path, image], capture_output=True, text=True)
        if r.returncode != 0:
            print("docker save failed: " + r.stderr.strip()); return 2
        with tarfile.open(path) as t:
            for m in t.getmembers():
                if not m.isfile():
                    continue
                data = t.extractfile(m).read()
                views = [("blob", data)]
                if data[:2] == b"\x1f\x8b":
                    try: views.append(("blob", gzip.decompress(data)))
                    except Exception: pass
                for _, b in views:
                    if needle in b:
                        hits.append(m.name)
                    try:
                        with tarfile.open(fileobj=io.BytesIO(b)) as lt:
                            for im in lt.getmembers():
                                if im.isfile() and im.size < 20_000_000:
                                    if needle in lt.extractfile(im).read():
                                        hits.append("%s -> /%s" % (m.name.split("/")[-1][:12], im.name.lstrip("./")))
                    except Exception:
                        pass
    hits = sorted(set(hits))
    for h in hits:
        print("FOUND in " + h)
    return 1 if hits else 0

if __name__ == "__main__":
    sys.exit(main(sys.argv[1], sys.argv[2]))
