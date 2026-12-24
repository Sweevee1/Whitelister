"""Compile the Fairy World server mod with plain javac (26.3 is not obfuscated).

  python tools/build_fairyworld.py --server SERVER_DIR [--java JDK_25_HOME] [--out dist/fairyworld-1.0.0.jar]

SERVER_DIR is a Fabric 26.3 server that has been started once: its libraries/ and
versions/ folders hold everything to compile against.
"""
import argparse
import glob
import json
import os
import subprocess
import sys
import tempfile
import zipfile

MOD = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "datapack", "mods", "fairyworld")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--server", required=True)
    ap.add_argument("--java", default="")
    ap.add_argument("--out", default="")
    args = ap.parse_args()
    version = json.load(open(os.path.join(MOD, "resources", "fabric.mod.json"), encoding="utf-8"))["version"]
    out = args.out or os.path.join("dist", f"fairyworld-{version}.jar")
    jars = []
    for folder in ("libraries", "versions"):
        jars += glob.glob(os.path.join(args.server, folder, "**", "*.jar"), recursive=True)
    if not any("server-" in os.path.basename(j) for j in jars) or not any("sponge-mixin" in j for j in jars):
        print("no server/mixin jars found: start that Fabric server once first", file=sys.stderr)
        return 1
    javac = os.path.join(args.java, "bin", "javac") if args.java else "javac"
    sources = glob.glob(os.path.join(MOD, "src", "**", "*.java"), recursive=True)
    with tempfile.TemporaryDirectory() as tmp:
        argfile = os.path.join(tmp, "args")
        with open(argfile, "w", encoding="utf-8") as f:
            for a in ["-proc:none", "-encoding", "UTF-8", "-d", os.path.join(tmp, "classes"),
                      "-cp", os.pathsep.join(jars)] + sources:
                f.write('"%s"\n' % a.replace("\\", "/"))
        if subprocess.run([javac, "@" + argfile]).returncode:
            return 1
        os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
        with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
            for root in (os.path.join(tmp, "classes"), os.path.join(MOD, "resources")):
                for d, _dirs, files in os.walk(root):
                    for name in sorted(files):
                        path = os.path.join(d, name)
                        z.write(path, os.path.relpath(path, root).replace(os.sep, "/"))
    print("built", out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
