"""Build fairies.jar: the one file a server needs for the fairy role.

  python tools/build_fairyworld.py --server SERVER_DIR --disguises JAR --fabric-api JAR [--java JDK_25_HOME] [--out dist/fairies.jar]

It contains our mod (compiled with plain javac: 26.3 is not obfuscated), the fairy data
pack, the patched Disguises mod (see datapack/mods/disguises) and Fabric API.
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

import build_datapack

HERE = os.path.dirname(os.path.abspath(__file__))
MOD = os.path.join(HERE, "..", "datapack", "mods", "fairyworld")


def add_folder(z, root, prefix=""):
    for folder, _dirs, files in os.walk(root):
        for name in sorted(files):
            path = os.path.join(folder, name)
            z.write(path, prefix + os.path.relpath(path, root).replace(os.sep, "/"))


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--server", required=True)
    ap.add_argument("--disguises", required=True, help="the patched Disguises jar")
    ap.add_argument("--fabric-api", required=True)
    ap.add_argument("--java", default="")
    ap.add_argument("--out", default=os.path.join("dist", "fairies.jar"))
    args = ap.parse_args()

    errors = build_datapack.validate(build_datapack.ROOT)
    for e in errors:
        print("ERROR", e, file=sys.stderr)
    if errors:
        return 1
    with zipfile.ZipFile(args.disguises) as z:
        if not any(b"disguiseYOffsets" in z.read(n) for n in z.namelist() if n.endswith("DisguisesConfig.class")):
            print("that Disguises jar doesn't have the fairy patch", file=sys.stderr)
            return 1

    jars = []
    for folder in ("libraries", "versions"):
        jars += glob.glob(os.path.join(args.server, folder, "**", "*.jar"), recursive=True)
    if not any("server-" in os.path.basename(j) for j in jars) or not any("sponge-mixin" in j for j in jars):
        print("no server/mixin jars found: start that Fabric server once first", file=sys.stderr)
        return 1
    javac = os.path.join(args.java, "bin", "javac") if args.java else "javac"
    sources = glob.glob(os.path.join(MOD, "src", "**", "*.java"), recursive=True)
    nested = [args.disguises, args.fabric_api]
    with tempfile.TemporaryDirectory() as tmp:
        argfile = os.path.join(tmp, "args")
        classes = os.path.join(tmp, "classes")
        with open(argfile, "w", encoding="utf-8") as f:
            for a in ["-proc:none", "-encoding", "UTF-8", "-d", classes,
                      "-cp", os.pathsep.join(jars)] + sources:
                f.write('"%s"\n' % a.replace("\\", "/"))
        if subprocess.run([javac, "@" + argfile]).returncode:
            return 1
        meta = json.load(open(os.path.join(MOD, "resources", "fabric.mod.json"), encoding="utf-8"))
        meta["jars"] = [{"file": "META-INF/jars/" + os.path.basename(j)} for j in nested]
        os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
        with zipfile.ZipFile(args.out, "w", zipfile.ZIP_DEFLATED) as z:
            z.writestr("fabric.mod.json", json.dumps(meta, indent=2))
            z.write(os.path.join(MOD, "resources", "fairyworld.mixins.json"), "fairyworld.mixins.json")
            add_folder(z, classes)
            add_folder(z, os.path.join(build_datapack.ROOT, "data"), "data/")
            for jar, entry in zip(nested, meta["jars"]):
                z.write(jar, entry["file"])
                with zipfile.ZipFile(jar) as inner:
                    for name in inner.namelist():
                        if "/" not in name and name.upper().startswith("LICENSE"):
                            z.writestr("META-INF/licenses/" + name, inner.read(name))
    print("built", args.out, meta["version"])
    return 0


if __name__ == "__main__":
    sys.exit(main())
