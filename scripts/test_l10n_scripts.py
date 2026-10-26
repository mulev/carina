#!/usr/bin/env python3
"""Self-check for the three locale-pipeline scripts.

Plain asserts, no pytest, no fixtures on disk. Exits non-zero on the first
failure, which is what makes it runnable from a validator row.

Usage:
  python3 scripts/test_l10n_scripts.py
"""

import json
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import add_ios_lproj  # noqa: E402
import update_locales  # noqa: E402
import validate_l10n  # noqa: E402

# A Runner project trimmed to the five places add_ios_lproj writes into. The
# Resources phase keeps the UUID every Flutter template ships with, because the
# script finds the phase by that UUID.
PBXPROJ_FIXTURE = """// !$*UTF8*$!
{
/* Begin PBXBuildFile section */
\t\t97C146FC1CF9000F007C117D /* Main.storyboard in Resources */ = {isa = PBXBuildFile; fileRef = 97C146FA1CF9000F007C117D /* Main.storyboard */; };
/* End PBXBuildFile section */

/* Begin PBXFileReference section */
\t\t97C146FA1CF9000F007C117D /* Main.storyboard */ = {isa = PBXFileReference; lastKnownFileType = file.storyboard; name = Main.storyboard; path = Base.lproj/Main.storyboard; sourceTree = "<group>"; };
/* End PBXFileReference section */

/* Begin PBXGroup section */
\t\t97C146F01CF9000F007C117D /* Runner */ = {
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t97C146FA1CF9000F007C117D /* Main.storyboard */,
\t\t\t);
\t\t\tpath = Runner;
\t\t\tsourceTree = "<group>";
\t\t};
/* End PBXGroup section */

/* Begin PBXResourcesBuildPhase section */
\t\t97C146EC1CF9000F007C117D /* Resources */ = {
\t\t\tisa = PBXResourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t\t97C146FC1CF9000F007C117D /* Main.storyboard in Resources */,
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t};
/* End PBXResourcesBuildPhase section */

/* Begin PBXVariantGroup section */
/* End PBXVariantGroup section */

/* Begin XCConfigurationList section */
\t\t97C146E91CF9000F007C117D /* Build configuration list */ = {
\t\t\tisa = XCConfigurationList;
\t\t\tknownRegions = (
\t\t\t\ten,
\t\t\t\tBase,
\t\t\t);
\t\t};
/* End XCConfigurationList section */
}
"""

INFO_PLIST_FIXTURE = """<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
\t<key>CFBundleLocalizations</key>
\t<array>
\t\t<string>en</string>
\t\t<string>de</string>
\t\t<string>pt_BR</string>
\t</array>
</dict>
</plist>
"""


def test_upsert_arb_adds_updates_and_leaves_alone():
    with tempfile.TemporaryDirectory() as tmp:
        arb = Path(tmp) / "carina_de.arb"
        arb.write_text(
            json.dumps(
                {"@@locale": "de", "commonRetry": "Erneut versuchen"},
                ensure_ascii=False,
                indent=2,
            )
            + "\n",
            encoding="utf-8",
        )

        added, updated = update_locales.upsert_arb(
            arb, {"commonError": "Fehler", "commonRetry": "Nochmal"}
        )
        assert (added, updated) == (1, 1), (added, updated)

        data = json.loads(arb.read_text(encoding="utf-8"))
        assert data["commonError"] == "Fehler", data
        assert data["commonRetry"] == "Nochmal", data
        assert data["@@locale"] == "de", data

        again = update_locales.upsert_arb(
            arb, {"commonError": "Fehler", "commonRetry": "Nochmal"}
        )
        assert again == (0, 0), again


def test_upsert_arb_preserves_the_trailing_newline():
    with tempfile.TemporaryDirectory() as tmp:
        with_newline = Path(tmp) / "with.arb"
        without_newline = Path(tmp) / "without.arb"
        body = json.dumps({"@@locale": "de"}, ensure_ascii=False, indent=2)
        with_newline.write_text(body + "\n", encoding="utf-8")
        without_newline.write_text(body, encoding="utf-8")

        for path in (with_newline, without_newline):
            update_locales.upsert_arb(path, {"commonError": "Fehler"})

        assert with_newline.read_text(encoding="utf-8").endswith("}\n")
        assert not without_newline.read_text(encoding="utf-8").endswith("\n")


def test_placeholder_names_flags_a_dropped_icu_placeholder():
    english = "Downloading {title}, {count} left"
    kept = "Lade {title} herunter, {count} übrig"
    dropped = "Lade herunter, {count} übrig"

    assert validate_l10n._placeholder_names(english) == {"title", "count"}
    assert validate_l10n._placeholder_names(kept) == validate_l10n._placeholder_names(
        english
    )
    assert validate_l10n._placeholder_names(dropped) != validate_l10n._placeholder_names(
        english
    )
    assert validate_l10n._placeholder_names(None) == set()


def test_add_ios_lproj_is_idempotent():
    with tempfile.TemporaryDirectory() as tmp:
        runner = Path(tmp) / "Runner"
        locales = add_ios_lproj.parse_locales(INFO_PLIST_FIXTURE)
        assert locales == ["de", "pt_BR"], locales

        first = add_ios_lproj.apply(PBXPROJ_FIXTURE, locales, runner, "carina-test")
        assert first != PBXPROJ_FIXTURE, "the first run changed nothing"
        assert "de.lproj/InfoPlist.strings" in first
        assert "pt_BR.lproj/Localizable.strings" in first
        assert (runner / "de.lproj" / "InfoPlist.strings").exists()
        assert (runner / "pt_BR.lproj" / "Localizable.strings").exists()

        second = add_ios_lproj.apply(first, locales, runner, "carina-test")
        assert second == first, "the second run was not a no-op"


def test_add_ios_lproj_never_overwrites_content():
    with tempfile.TemporaryDirectory() as tmp:
        runner = Path(tmp) / "Runner"
        strings = runner / "de.lproj" / "InfoPlist.strings"
        strings.parent.mkdir(parents=True)
        strings.write_text('"CFBundleName" = "Carina";\n', encoding="utf-8")

        add_ios_lproj.apply(PBXPROJ_FIXTURE, ["de"], runner, "carina-test")

        assert strings.read_text(encoding="utf-8") == '"CFBundleName" = "Carina";\n'


def main():
    tests = [value for name, value in sorted(globals().items()) if name.startswith("test_")]
    for test in tests:
        test()
        print(f"  ok  {test.__name__}")
    print(f"\n{len(tests)} checks passed.")


if __name__ == "__main__":
    main()
