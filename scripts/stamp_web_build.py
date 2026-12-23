#!/usr/bin/env python3
"""Stamp a built Flutter web directory with a unique cache-busting buildId.

Actions performed:
  1. Generates buildId = YYYYMMDD-HHMMSS-<short_git_sha> (UTC).
  2. Writes <build-dir>/noor_build.json for live auto-update checks.
  3. Patches <build-dir>/index.html with window.__NOOR_BUILD_ID__ and
     src="flutter_bootstrap.js?v=<buildId>".
  4. Patches <build-dir>/flutter_bootstrap.js with
     "mainJsPath":"main.dart.js?v=<buildId>".
  5. Copies web/flutter_service_worker.js (cleanup worker) into <build-dir>/.
  6. Deletes any stray *.apk / *.aab files inside <build-dir>/.
"""

import argparse
import datetime as dt
import json
import os
import shutil
import subprocess
import sys


def get_short_git_sha(repo_root: str) -> str:
    try:
        out = subprocess.check_output(
            ["git", "rev-parse", "--short=7", "HEAD"],
            cwd=repo_root,
            stderr=subprocess.DEVNULL,
            text=True,
        ).strip()
        if out:
            return out
    except Exception:
        pass
    return "nogit"


def replace_required(text: str, old: str, new: str, label: str) -> str:
    if old not in text:
        raise RuntimeError(f"Expected marker not found in {label}: {old!r}")
    return text.replace(old, new, 1)


def main() -> int:
    parser = argparse.ArgumentParser(description="Stamp Flutter web build with cache-busting buildId.")
    parser.add_argument("--build-dir", default="build/web", help="Path to built Flutter web directory.")
    args = parser.parse_args()

    repo_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    build_dir = args.build_dir if os.path.isabs(args.build_dir) else os.path.join(repo_root, args.build_dir)

    if not os.path.isdir(build_dir):
        print(f"ERROR: build directory does not exist: {build_dir}", file=sys.stderr)
        return 1

    now_utc = dt.datetime.now(dt.timezone.utc)
    sha = get_short_git_sha(repo_root)
    build_id = f"{now_utc.strftime('%Y%m%d-%H%M%S')}-{sha}"
    built_at = now_utc.strftime("%Y-%m-%dT%H:%M:%SZ")

    # 1. Remove any stray APK/AAB binaries from web output.
    removed = 0
    for root, _, files in os.walk(build_dir):
        for name in files:
            if name.lower().endswith((".apk", ".aab")):
                os.remove(os.path.join(root, name))
                removed += 1
    if removed:
        print(f"REMOVED_STRAY_BINARIES={removed}")

    # 2. Write noor_build.json.
    manifest_path = os.path.join(build_dir, "noor_build.json")
    manifest = {
        "buildId": build_id,
        "builtAt": built_at,
        "version": "1.0.0",
    }
    with open(manifest_path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(manifest, f, indent=2)
        f.write("\n")

    # 3. Patch index.html.
    index_path = os.path.join(build_dir, "index.html")
    with open(index_path, "r", encoding="utf-8") as f:
        index_html = f.read()
    index_html = replace_required(
        index_html,
        "__NOOR_BUILD_ID_PLACEHOLDER__",
        build_id,
        index_path,
    )
    index_html = replace_required(
        index_html,
        'src="flutter_bootstrap.js"',
        f'src="flutter_bootstrap.js?v={build_id}"',
        index_path,
    )
    with open(index_path, "w", encoding="utf-8", newline="\n") as f:
        f.write(index_html)

    # 4. Patch flutter_bootstrap.js.
    bootstrap_path = os.path.join(build_dir, "flutter_bootstrap.js")
    with open(bootstrap_path, "r", encoding="utf-8") as f:
        bootstrap_js = f.read()
    bootstrap_js = replace_required(
        bootstrap_js,
        '"mainJsPath":"main.dart.js"',
        f'"mainJsPath":"main.dart.js?v={build_id}"',
        bootstrap_path,
    )
    with open(bootstrap_path, "w", encoding="utf-8", newline="\n") as f:
        f.write(bootstrap_js)

    # 4b. Version-stamp MaterialIcons-Regular.otf and FontManifest.json filenames
    # so browsers holding a legacy 1-year immutable cache entry fetch fresh glyphs.
    icons_src = os.path.join(build_dir, "assets", "fonts", "MaterialIcons-Regular.otf")
    font_manifest_path = os.path.join(build_dir, "assets", "FontManifest.json")
    main_js_path = os.path.join(build_dir, "main.dart.js")
    if os.path.isfile(icons_src) and os.path.isfile(font_manifest_path) and os.path.isfile(main_js_path):
        stamped_icons_name = f"MaterialIcons-Regular.{build_id}.otf"
        stamped_icons_dst = os.path.join(build_dir, "assets", "fonts", stamped_icons_name)
        shutil.copyfile(icons_src, stamped_icons_dst)

        with open(font_manifest_path, "r", encoding="utf-8") as f:
            font_manifest = f.read()
        if "fonts/MaterialIcons-Regular.otf" in font_manifest:
            font_manifest = font_manifest.replace(
                "fonts/MaterialIcons-Regular.otf",
                f"fonts/{stamped_icons_name}",
            )
            with open(font_manifest_path, "w", encoding="utf-8", newline="\n") as f:
                f.write(font_manifest)

        stamped_manifest_name = f"FontManifest.{build_id}.json"
        stamped_manifest_dst = os.path.join(build_dir, "assets", stamped_manifest_name)
        with open(stamped_manifest_dst, "w", encoding="utf-8", newline="\n") as f:
            f.write(font_manifest)

        with open(main_js_path, "r", encoding="utf-8") as f:
            main_js = f.read()
        if '"FontManifest.json"' in main_js:
            main_js = main_js.replace('"FontManifest.json"', f'"{stamped_manifest_name}"')
            with open(main_js_path, "w", encoding="utf-8", newline="\n") as f:
                f.write(main_js)
        print(f"STAMPED_FONT_MANIFEST={stamped_manifest_name}")
        print(f"STAMPED_MATERIAL_ICONS={stamped_icons_name}")

    # 5. Copy self-destructing cleanup service worker.
    src_sw = os.path.join(repo_root, "web", "flutter_service_worker.js")
    dst_sw = os.path.join(build_dir, "flutter_service_worker.js")
    if not os.path.isfile(src_sw):
        print(f"ERROR: missing cleanup service worker at {src_sw}", file=sys.stderr)
        return 1
    shutil.copyfile(src_sw, dst_sw)

    print(f"STAMPED_BUILD_ID={build_id}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
