"""Validate the fairy datapack, or zip it for a look. Servers need fairies.jar instead
(tools/build_fairyworld.py): the zip alone has no flight or allay.

  python tools/build_datapack.py            -> dist/fairy.zip
  python tools/build_datapack.py --check    -> validate only

Checks: every JSON file parses, pack.mcmeta has a format range, function files
are .mcfunction, and every `function fairy:...` reference points at a file that
exists (a macro reference like `fairy:item/give/$(power)` only needs some
function under that prefix). This catches typos before they reach a server; the server log is still
the final word (see the datapack README).
"""
import argparse
import json
import os
import re
import sys
import zipfile

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "datapack", "fairy")
FUNC_REF = re.compile(r"function (fairy:[a-z0-9_/]+)(\$\()?")


def validate(root: str) -> list:
    errors = []
    mcmeta = os.path.join(root, "pack.mcmeta")
    try:
        pack = json.load(open(mcmeta, encoding="utf-8"))["pack"]
        if "min_format" not in pack or "max_format" not in pack:
            errors.append("pack.mcmeta: needs min_format and max_format")
    except Exception as e:
        errors.append(f"pack.mcmeta: {e}")

    functions = set()
    refs = []
    for dirpath, _dirs, files in os.walk(root):
        for name in files:
            path = os.path.join(dirpath, name)
            rel = os.path.relpath(path, root).replace(os.sep, "/")
            if name.endswith(".json"):
                try:
                    json.load(open(path, encoding="utf-8"))
                except Exception as e:
                    errors.append(f"{rel}: invalid JSON: {e}")
            parts = rel.split("/")
            if len(parts) > 3 and parts[0] == "data" and parts[2] == "function":
                if not name.endswith(".mcfunction"):
                    errors.append(f"{rel}: only .mcfunction files belong in function/")
                    continue
                ns = parts[1]
                fn = "/".join(parts[3:])[: -len(".mcfunction")]
                functions.add(f"{ns}:{fn}")
                for lineno, line in enumerate(open(path, encoding="utf-8"), 1):
                    if line.lstrip().startswith("#"):
                        continue
                    for ref, macro in FUNC_REF.findall(line):
                        refs.append((rel, lineno, ref, bool(macro)))
    for rel, lineno, ref, macro in refs:
        if macro:
            if not any(f.startswith(ref) for f in functions):
                errors.append(f"{rel}:{lineno}: no function matches {ref}$(...)")
        elif ref not in functions:
            errors.append(f"{rel}:{lineno}: unknown function {ref}")
    return errors


def build(root: str, out: str) -> None:
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        for dirpath, _dirs, files in os.walk(root):
            for name in sorted(f for f in files if f != "README.md"):
                path = os.path.join(dirpath, name)
                z.write(path, os.path.relpath(path, root).replace(os.sep, "/"))


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--pack", default="fairy", choices=["fairy", "fairy-zip"],
                    help="fairy-zip is the version that needs no mods")
    ap.add_argument("--check", action="store_true", help="validate only")
    ap.add_argument("--out", default=os.path.join("dist", "fairy.zip"))
    args = ap.parse_args()
    root = os.path.join(os.path.dirname(ROOT), args.pack)
    errors = validate(root)
    for e in errors:
        print("ERROR", e)
    if errors:
        return 1
    print("datapack OK")
    if not args.check:
        build(root, args.out)
        print("wrote", args.out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
