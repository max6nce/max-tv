"""Review the license inventory against the resolved Flutter and Gradle graphs."""
import argparse
import hashlib
import json
import os
import re
import xml.etree.ElementTree as ET
from pathlib import Path
from urllib.parse import urlparse
from urllib.request import url2pathname

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / ".dart_tool"
DOCS = ROOT / "docs"


def file_uri(value):
    parsed = urlparse(value)
    if parsed.scheme != "file" or parsed.netloc:
        raise ValueError("URI de dépendance locale attendue")
    return Path(url2pathname(parsed.path))


def package_roots():
    config = json.loads((CACHE / "package_config.json").read_text(encoding="utf-8"))
    roots = {p["name"]: file_uri(p["rootUri"]) for p in config["packages"]
             if p["name"] != "max_tv"}
    return roots, file_uri(config["flutterRoot"])


def identify(name, text):
    flat = " ".join(text.lower().split())
    if name == "sky_engine" and "flutter" in flat and "icu" in flat:
        return "LicenseRef-Flutter-Engine-Notices"
    if "redistribution and use in source and binary forms" in flat:
        if "neither the name" in flat or "names of its contributors" in flat:
            if "apache license" in flat:
                return "BSD-3-Clause AND Apache-2.0"
            return "BSD-3-Clause"
    if "permission is hereby granted, free of charge" in flat:
        return "MIT"
    if "apache license" in flat and "version 2.0" in flat:
        return "Apache-2.0"
    if flat.startswith("mozilla public license version 2.0"):
        return "MPL-2.0"
    raise ValueError(f"Licence à examiner pour {name}")


def dart():
    graph = json.loads((CACHE / "package_graph.json").read_text(encoding="utf-8"))
    packages = {p["name"]: p for p in graph["packages"]}
    production = set()
    queue = list(graph["roots"])
    while queue:
        name = queue.pop()
        if name not in production:
            production.add(name)
            queue.extend(packages[name]["dependencies"])
    roots, sdk = package_roots()
    locked = set(re.findall(r"^  ([a-z0-9_]+):$", (ROOT / "pubspec.lock").read_text(), re.M))
    if locked != set(roots) or set(packages) != locked | {"max_tv"}:
        raise ValueError("Graphe incohérent, relancer flutter pub get --enforce-lockfile")
    inventory = ["package\tversion\tscope\tlicense\tsha256-normalized-notices"]
    texts = {}
    for name, folder in sorted(roots.items()):
        files = sorted(f for f in folder.iterdir() if f.is_file() and
                       f.name.upper().split(".")[0] in ("LICENSE", "NOTICE", "COPYING"))
        if not files and folder.is_relative_to(sdk / "packages"):
            files = [sdk / "LICENSE"]
        if not files:
            raise ValueError(f"Licence absente pour {name}")
        content = "\n\n".join(f.read_text(encoding="utf-8-sig").strip() for f in files)
        spdx = identify(name, content)
        digest = hashlib.sha256(content.encode()).hexdigest()
        version = packages[name]["version"]
        scope = "app" if name in production else "dev"
        inventory.append(f"{name}\t{version}\t{scope}\t{spdx}\t{digest}")
        texts.setdefault(content, []).append(f"{name} {version}")
    notices = "\n\n".join(f"{', '.join(names)}\n{'-' * 60}\n{body}"
                           for body, names in texts.items())
    return "\n".join(inventory) + "\n", notices + "\n"


def android():
    modules = (ROOT / "build/app/reports/release-modules.txt").read_text().splitlines()
    home = Path(os.environ.get("GRADLE_USER_HOME", Path.home() / ".gradle"))
    base = home / "caches/modules-2/files-2.1"
    rows = ["module\tlicense\tsource"]
    for module in sorted(modules):
        group, artifact, version = module.split(":")
        if group == "io.flutter":
            license_id, origin = "BSD-3-Clause AND LicenseRef-Flutter-Engine-Notices", "Flutter SDK"
        elif module == "com.google.guava:listenablefuture:1.0":
            license_id, origin = "Apache-2.0", "https://github.com/google/guava/blob/master/LICENSE"
        else:
            folder = base / group / artifact / version
            path = next(folder.glob(f"*/{artifact}-{version}.pom"), None)
            if path is None:
                raise ValueError(f"POM absent pour {module}")
            names = [e.text or "" for e in ET.parse(path).findall(
                "./{*}licenses/{*}license/{*}name")]
            if len(names) != 1 or not re.fullmatch(
                r"(?:The )?Apache(?: Software)?(?: License,?(?: Version)?)?[ -]2\.0",
                names[0], re.I
            ):
                raise ValueError(f"Licence Maven à examiner pour {module} {names}")
            license_id, origin = "Apache-2.0", "Maven POM"
        rows.append(f"{module}\t{license_id}\t{origin}")
    if not modules:
        raise ValueError("Rapport Gradle vide")
    return "\n".join(rows) + "\n"


def check(kind, contents, candidate=False):
    name = f"licenses-{kind}.tsv"
    if candidate:
        (CACHE / name).write_text(contents, encoding="utf-8", newline="\n")
    elif contents != (DOCS / name).read_text(encoding="utf-8"):
        raise ValueError(f"Inventaire modifié. Examiner {name} via --candidate avant validation.")
    print(f"{kind}: {len(contents.splitlines()) - 1} dépendances")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--candidate", action="store_true", help="Écrit dans .dart_tool uniquement")
    parser.add_argument("--android", action="store_true")
    args = parser.parse_args()
    check("dart", dart()[0], args.candidate)
    if args.android:
        check("android", android(), args.candidate)
