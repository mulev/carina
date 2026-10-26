#!/usr/bin/env python3
"""Provision per-locale .lproj string resources in a consumer app's Runner.

Carina has no ios/Runner of its own, so every path is a required argument and
so is the UUID seed: a shared default would rewrite UUIDs an app had already
applied. Pass the app's own seed and its already-provisioned project stays
byte-stable.

Reads CFBundleLocalizations from the app's Info.plist, then idempotently
provisions each resource in RESOURCES (InfoPlist.strings, Localizable.strings):
  1. Appends missing locales to knownRegions in project.pbxproj
  2. Adds a PBXFileReference per locale for <locale>.lproj/<resource>
  3. Builds a PBXVariantGroup named after the resource
  4. Adds the variant group to the Runner PBXGroup
  5. Adds a PBXBuildFile + resources build phase entry on the Runner target
  6. Creates <runner-dir>/<locale>.lproj/<resource> (empty) when missing

Content is owned by the app — this script never overwrites an existing strings
file.

Usage:
  python3 scripts/add_ios_lproj.py \\
    --info-plist <app>/ios/Runner/Info.plist \\
    --pbxproj <app>/ios/Runner.xcodeproj/project.pbxproj \\
    --runner-dir <app>/ios/Runner \\
    --seed <app-specific-seed>
  python3 scripts/add_ios_lproj.py ... --dry-run
"""

import argparse
import hashlib
import re
from pathlib import Path

RESOURCES_PHASE_UUID = "97C146EC1CF9000F007C117D"

FILE_REF_SLOT = "file-ref"
LOCALIZABLE_FILE_REF_SLOT = "file-ref-localizable"
VARIANT_GROUP_SLOT = "variant-group"
BUILD_FILE_SLOT = "build-file"

# Each resource is provisioned as its own variant group. InfoPlist.strings keeps
# the legacy file-ref slot so its already-applied UUIDs stay byte-stable.
RESOURCES = (
    ("InfoPlist.strings", FILE_REF_SLOT),
    ("Localizable.strings", LOCALIZABLE_FILE_REF_SLOT),
)


def uuid_for(seed: str, slot: str, locale: str) -> str:
    value = f"{seed}|{slot}|{locale}".encode()
    return hashlib.md5(value).hexdigest()[:24].upper()


def parse_locales(info_plist_text: str) -> list[str]:
    match = re.search(
        r"<key>CFBundleLocalizations</key>\s*<array>(.*?)</array>",
        info_plist_text,
        re.DOTALL,
    )
    if not match:
        raise SystemExit("CFBundleLocalizations not found in Info.plist")

    locales = re.findall(r"<string>([^<]+)</string>", match.group(1))
    return [locale for locale in locales if locale != "en"]


def add_known_regions(pbxproj: str, locales: list[str]) -> str:
    match = re.search(
        r"(?P<header>(?P<indent>[ \t]*)knownRegions = \(\n)"
        r"(?P<body>.*?)"
        r"(?P<close>[ \t]*\);\n)",
        pbxproj,
        re.DOTALL,
    )
    if not match:
        raise SystemExit("knownRegions block not found in project.pbxproj")

    body = match.group("body")
    existing = {_known_region_value(line) for line in body.splitlines() if line.strip()}
    missing = [locale for locale in locales if locale not in existing]
    if not missing:
        return pbxproj

    entry_indent = _entry_indent(body, match.group("indent") + "\t")
    insertion = "".join(f"{entry_indent}{_pbx_token(locale)},\n" for locale in missing)
    close_start = match.start("close")
    return pbxproj[:close_start] + insertion + pbxproj[close_start:]


def add_file_refs(
    pbxproj: str,
    locales: list[str],
    uuid_for_locale,
    resource: str = "InfoPlist.strings",
    file_ref_slot: str = FILE_REF_SLOT,
) -> str:
    lines = []
    for locale in locales:
        path = f"{locale}.lproj/{resource}"
        if _has_pbx_path(pbxproj, path):
            continue
        file_uuid = uuid_for_locale(file_ref_slot, locale)
        lines.append(
            f"\t\t{file_uuid} /* {locale} */ = "
            "{isa = PBXFileReference; lastKnownFileType = text.plist.strings; "
            f"name = {_pbx_token(locale)}; path = {_pbx_token(path)}; "
            'sourceTree = "<group>"; };\n'
        )

    return _insert_before_section_end(pbxproj, "PBXFileReference", lines)


def build_variant_group(
    pbxproj: str,
    locales: list[str],
    uuid_for_locale,
    resource: str = "InfoPlist.strings",
    file_ref_slot: str = FILE_REF_SLOT,
) -> str:
    if re.search(rf"name = {re.escape(resource)};", pbxproj):
        return pbxproj

    group_uuid = uuid_for_locale(VARIANT_GROUP_SLOT, resource)
    children = "".join(
        f"\t\t\t\t{uuid_for_locale(file_ref_slot, locale)} /* {locale} */,\n" for locale in locales
    )
    lines = [
        f"\t\t{group_uuid} /* {resource} */ = {{\n",
        "\t\t\tisa = PBXVariantGroup;\n",
        "\t\t\tchildren = (\n",
        children,
        "\t\t\t);\n",
        f"\t\t\tname = {resource};\n",
        '\t\t\tsourceTree = "<group>";\n',
        "\t\t};\n",
    ]
    return _insert_before_section_end(pbxproj, "PBXVariantGroup", lines)


def add_variant_group_to_runner_group(
    pbxproj: str, group_uuid: str, resource: str = "InfoPlist.strings"
) -> str:
    entry = f"{group_uuid} /* {resource} */,"
    if entry in pbxproj:
        return pbxproj

    for match in re.finditer(
        r"(?P<block>\t\t[A-F0-9]+ /\* Runner \*/ = \{\n(?P<body>.*?)\n\t\t\};)",
        pbxproj,
        re.DOTALL,
    ):
        block = match.group("block")
        if "\n\t\t\tpath = Runner;\n" not in block:
            continue

        children_match = re.search(
            r"(?P<header>\t\t\tchildren = \(\n)(?P<body>.*?)(?P<close>\t\t\t\);\n)",
            block,
            re.DOTALL,
        )
        if not children_match:
            raise SystemExit("Runner PBXGroup has no children block")

        entry_indent = _entry_indent(children_match.group("body"), "\t\t\t\t")
        insertion = f"{entry_indent}{entry}\n"
        close_start = children_match.start("close")
        new_block = block[:close_start] + insertion + block[close_start:]
        return pbxproj[: match.start("block")] + new_block + pbxproj[match.end("block") :]

    raise SystemExit("Runner PBXGroup not found in project.pbxproj")


def add_to_resources_phase(
    pbxproj: str, vg_uuid: str, build_uuid: str, resource: str = "InfoPlist.strings"
) -> str:
    if f"/* {resource} in Resources */ = {{isa = PBXBuildFile;" not in pbxproj:
        build_file = [
            f"\t\t{build_uuid} /* {resource} in Resources */ = "
            f"{{isa = PBXBuildFile; fileRef = {vg_uuid} /* {resource} */; }};\n"
        ]
        pbxproj = _insert_before_section_end(pbxproj, "PBXBuildFile", build_file)

    phase_start = pbxproj.find(f"\t\t{RESOURCES_PHASE_UUID} /* Resources */ = {{")
    if phase_start == -1:
        raise SystemExit(f"Resources phase {RESOURCES_PHASE_UUID} not found in project.pbxproj")

    phase_end = pbxproj.find("\n\t\t};", phase_start)
    if phase_end == -1:
        raise SystemExit(f"Resources phase {RESOURCES_PHASE_UUID} has no closing brace")

    phase_end += len("\n\t\t};")
    phase = pbxproj[phase_start:phase_end]
    entry = f"{build_uuid} /* {resource} in Resources */,"
    if entry in phase:
        return pbxproj

    files_match = re.search(
        r"(?P<header>[ \t]*files = \(\n)(?P<body>.*?)(?P<close>[ \t]*\);\n)",
        phase,
        re.DOTALL,
    )
    if not files_match:
        raise SystemExit(f"Resources phase {RESOURCES_PHASE_UUID} has no files block")

    entry_indent = _entry_indent(files_match.group("body"), "\t\t\t\t")
    insertion = f"{entry_indent}{entry}\n"
    close_start = files_match.start("close")
    new_phase = phase[:close_start] + insertion + phase[close_start:]
    return pbxproj[:phase_start] + new_phase + pbxproj[phase_end:]


def apply(pbxproj_text: str, locales: list[str], runner_dir, uuid_seed: str) -> str:
    for resource, _ in RESOURCES:
        _provision_lproj_files(Path(runner_dir), locales, resource)
    return _mutate_pbxproj(pbxproj_text, locales, uuid_seed)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--info-plist", type=Path, required=True)
    parser.add_argument("--pbxproj", type=Path, required=True)
    parser.add_argument("--runner-dir", type=Path, required=True)
    parser.add_argument("--seed", required=True)
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()

    locales = parse_locales(args.info_plist.read_text(encoding="utf-8"))
    original = args.pbxproj.read_text(encoding="utf-8")

    if args.dry_run:
        updated = _mutate_pbxproj(original, locales, args.seed)
    else:
        updated = apply(original, locales, args.runner_dir, args.seed)

    if args.dry_run:
        print("project.pbxproj would change" if updated != original else "project.pbxproj unchanged")
    elif updated != original:
        args.pbxproj.write_text(updated, encoding="utf-8")


def _mutate_pbxproj(pbxproj_text: str, locales: list[str], uuid_seed: str) -> str:
    def uuid_for_locale(slot, locale):
        return uuid_for(uuid_seed, slot, locale)

    updated = add_known_regions(pbxproj_text, locales)
    for resource, file_ref_slot in RESOURCES:
        group_uuid = uuid_for_locale(VARIANT_GROUP_SLOT, resource)
        build_uuid = uuid_for_locale(BUILD_FILE_SLOT, resource)
        updated = add_file_refs(updated, locales, uuid_for_locale, resource, file_ref_slot)
        updated = build_variant_group(updated, locales, uuid_for_locale, resource, file_ref_slot)
        updated = add_variant_group_to_runner_group(updated, group_uuid, resource)
        updated = add_to_resources_phase(updated, group_uuid, build_uuid, resource)
    return updated


def _provision_lproj_files(
    runner_dir: Path, locales: list[str], resource: str = "InfoPlist.strings"
) -> None:
    for locale in locales:
        strings_file = runner_dir / f"{locale}.lproj" / resource
        strings_file.parent.mkdir(parents=True, exist_ok=True)
        if not strings_file.exists():
            strings_file.write_text("", encoding="utf-8")


def _insert_before_section_end(pbxproj: str, section: str, lines: list[str]) -> str:
    if not lines:
        return pbxproj

    marker = f"/* End {section} section */"
    index = pbxproj.find(marker)
    if index == -1:
        raise SystemExit(f"{section} section not found in project.pbxproj")
    return pbxproj[:index] + "".join(lines) + pbxproj[index:]


def _pbx_token(value: str) -> str:
    if re.search(r"[^A-Za-z0-9_./]", value):
        return f'"{value}"'
    return value


def _known_region_value(line: str) -> str:
    return line.strip().rstrip(",").strip('"')


def _entry_indent(body: str, fallback: str) -> str:
    for line in body.splitlines():
        if line.strip():
            return re.match(r"[ \t]*", line).group(0)
    return fallback


def _has_pbx_path(pbxproj: str, path: str) -> bool:
    return f"path = {path};" in pbxproj or f'path = "{path}";' in pbxproj


if __name__ == "__main__":
    main()
