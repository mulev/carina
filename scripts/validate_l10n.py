#!/usr/bin/env python3
"""Carina ARB translation validator — runner for an agent session.

OPERATOR CONSTRAINTS (the agent reading this):
  - Do ALL reviews in the current session. No Agent / subagent spawning.
  - Process locales SEQUENTIALLY, one at a time. No parallel tool calls for review work.
  - Small subscription budget — keep responses tight. Write JSON via the Write tool;
    do NOT echo the full review back into chat.
  - After each `--prompt <locale>` run, immediately write l10n_reviews/{locale}.json,
    then move to the next locale. Do not summarize between locales.

Workflow:

  1. python3 scripts/validate_l10n.py --list
     -> prints locales pending review (no l10n_reviews/{locale}.json yet) and done.

  2. For each pending locale (sequentially, in main session):
       python3 scripts/validate_l10n.py --prompt <locale>
       Read the printed prompt, do the review in-session, write l10n_reviews/{locale}.json.

  3. python3 scripts/validate_l10n.py --apply-suggested
     -> reads every l10n_reviews/{locale}.json, merges non-null "suggested" rewrites
     into the matching carina_{locale}.arb. Preserves @-metadata and key order.

  4. python3 scripts/validate_l10n.py --summary
     -> prints roll-up of ship_ready + weakest dimensions from existing reviews.

Flags:
  --only <locales>      Comma-separated filter for --list, --summary, --apply-suggested.
  --force               Include already-reviewed locales in --list output.
"""

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
L10N_DIR = ROOT / "lib" / "l10n"
REVIEWS_DIR = Path(__file__).resolve().parent / "l10n_reviews"
EN_ARB = L10N_DIR / "carina_en.arb"

LANGUAGE_NAMES = {
    "ar": "Arabic",
    "be": "Belarusian",
    "bg": "Bulgarian",
    "bs": "Bosnian",
    "ca": "Catalan",
    "cs": "Czech",
    "cy": "Welsh",
    "da": "Danish",
    "de": "German",
    "el": "Greek",
    "es": "Spanish",
    "et": "Estonian",
    "eu": "Basque",
    "fi": "Finnish",
    "fr": "French",
    "ga": "Irish",
    "gl": "Galician",
    "he": "Hebrew",
    "hi": "Hindi",
    "hr": "Croatian",
    "hu": "Hungarian",
    "id": "Indonesian",
    "is": "Icelandic",
    "it": "Italian",
    "ja": "Japanese",
    "ko": "Korean",
    "lb": "Luxembourgish",
    "lt": "Lithuanian",
    "lv": "Latvian",
    "mk": "Macedonian",
    "mt": "Maltese",
    "nb": "Norwegian Bokmål",
    "nl": "Dutch",
    "pl": "Polish",
    "pt": "Portuguese (Portugal)",
    "pt_BR": "Portuguese (Brazil)",
    "ro": "Romanian",
    "ru": "Russian",
    "sk": "Slovak",
    "sl": "Slovenian",
    "sq": "Albanian",
    "sr": "Serbian",
    "sv": "Swedish",
    "th": "Thai",
    "tr": "Turkish",
    "uk": "Ukrainian",
    "ur": "Urdu",
    "vi": "Vietnamese",
    "zh": "Chinese (Simplified)",
    "zh_TW": "Chinese (Traditional)",
}

PROMPT_TEMPLATE = """<role>
You are a senior bilingual mobile-app localization editor. Native fluency in {language} and English. You have shipped UI copy for consumer apps and know what reads as native vs translated. You also know Flutter ARB / ICU placeholder syntax cold.
</role>

<task>
Audit the {language} translation of Carina's framework UI strings ({locale}) against the English source. Flag every key with a real problem. For passing keys, say nothing. Score the locale overall on three dimensions and write the result to {output_path}.
</task>

<inputs>
<english_source>
{english_json}
</english_source>

<key_descriptions>
{descriptions_json}
</key_descriptions>

<translation locale="{locale}">
{translation_json}
</translation>
</inputs>

<dimensions>
1. accuracy — same meaning and scope as EN. Flag omissions, additions, drift, softened/strengthened claims, wrong UI action verbs.
2. nativeness — reads as if a native UI writer wrote it. Flag calques, EN word order, unnatural punctuation/casing, register mismatch (too formal/informal for a consumer app), awkward collocations.
3. ui_fit — fits a mobile UI: ICU placeholders preserved exactly, plural forms correct for the target language, length reasonable for a button/label/toast, punctuation/casing matches platform UI norms.
</dimensions>

<rules>
- These are framework strings shared by every app built on Carina. They must stay generic: no product name, no domain wording, nothing that reads as if it belongs to one app.
- Keep these tokens untranslated everywhere they appear: Carina, URL, PIN.
- ICU placeholders like {{count}}, {{title}}, {{count, plural, =1{{...}} other{{...}}}} MUST be preserved verbatim in structure. Plural categories must match the target language's CLDR rules (e.g., Russian needs =1/few/many/other; Chinese needs only "other").
- Score the locale overall on each dimension 1–5. 5 = ship as-is. 4 = minor nits only. 3 = passable but weak. 2 = several noticeable issues. 1 = needs broad rewrite. Be strict on nativeness — pervasive calques get ≤3.
- Every English key is guaranteed to exist in the translation (key sets are identical). Do not flag "missing key".
- Provide "suggested" full replacement string ONLY when the existing translation is wrong or weak. Suggested must preserve placeholders verbatim and respect the untranslated-token rule. If a key is fine, do NOT include it in "issues".
- If a translation is left identical to EN when it should be localized, flag it with "suggested" set to a proper translation.
- Do not flag idiomatic divergence from EN if the UI intent lands equally or better.
- Do not invent issues to fill the report. Empty issues map is a valid output.
</rules>

<output_format>
Return ONE JSON object. No prose before or after. Schema:

{{
  "locale": "{locale}",
  "issues": {{
    "<keyName>": {{
      "issues": [string],
      "suggested": string|null
    }}
  }},
  "overall": {{
    "accuracy": int,
    "nativeness": int,
    "ui_fit": int,
    "ship_ready": bool,
    "weakest_dimension": "accuracy" | "nativeness" | "ui_fit",
    "summary": string
  }}
}}

Write this JSON to {output_path} using the Write tool. ship_ready = true only when every overall dimension is ≥4 AND no listed key issue is severe (broken placeholder, wrong meaning, untranslated EN where it should be local).
</output_format>

<example>
<input_excerpt>
EN commonLoading: "Loading..."
DE commonLoading: "Loading..."
EN commonDownloadFailedRetry: "Download failed. Double tap to retry."
DE commonDownloadFailedRetry: "Download fehlgeschlagen. Doppeltippen."
</input_excerpt>
<output_excerpt>
"issues": {{
  "commonLoading": {{
    "issues": ["Left in English. German UI says \\"Wird geladen…\\" for an in-progress load."],
    "suggested": "Wird geladen…"
  }},
  "commonDownloadFailedRetry": {{
    "issues": ["Drops the purpose of the double tap. This is a screen-reader label, so the action it announces has to be explicit."],
    "suggested": "Download fehlgeschlagen. Zum Wiederholen doppeltippen."
  }}
}}
</output_excerpt>
</example>

Begin."""


def load_arb(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def split_arb(arb: dict) -> tuple[dict, dict]:
    """Return (strings, descriptions) — strings drops @-keys; descriptions maps key→description."""
    strings = {}
    descriptions = {}
    for k, v in arb.items():
        if k.startswith("@@"):
            continue
        if k.startswith("@"):
            if isinstance(v, dict) and "description" in v:
                descriptions[k[1:]] = v["description"]
            continue
        strings[k] = v
    return strings, descriptions


def discover_locales() -> list[str]:
    out = []
    for p in sorted(L10N_DIR.glob("carina_*.arb")):
        name = p.stem[len("carina_"):]
        if name == "en":
            continue
        out.append(name)
    return out


def cmd_list(only: list[str] | None, force: bool) -> None:
    locales = only if only else discover_locales()
    pending, done = [], []
    for loc in locales:
        arb_path = L10N_DIR / f"carina_{loc}.arb"
        if not arb_path.exists():
            print(f"MISSING-ARB  {loc}", file=sys.stderr)
            continue
        review = REVIEWS_DIR / f"{loc}.json"
        if review.exists() and not force:
            done.append(loc)
        else:
            pending.append(loc)
    print(json.dumps({
        "pending": pending,
        "done": done,
        "pendingCount": len(pending),
        "doneCount": len(done),
    }, ensure_ascii=False, indent=2))


def cmd_prompt(locale: str) -> None:
    arb_path = L10N_DIR / f"carina_{locale}.arb"
    if not arb_path.exists():
        print(f"ERROR: {arb_path} not found", file=sys.stderr)
        sys.exit(1)
    language = LANGUAGE_NAMES.get(locale)
    if not language:
        print(f"ERROR: no language name for '{locale}' in LANGUAGE_NAMES", file=sys.stderr)
        sys.exit(1)

    en_arb = load_arb(EN_ARB)
    tr_arb = load_arb(arb_path)
    en_strings, descriptions = split_arb(en_arb)
    tr_strings, _ = split_arb(tr_arb)

    output_path = (REVIEWS_DIR / f"{locale}.json").as_posix()
    print(PROMPT_TEMPLATE.format(
        locale=locale,
        language=language,
        english_json=json.dumps(en_strings, ensure_ascii=False, indent=2),
        descriptions_json=json.dumps(descriptions, ensure_ascii=False, indent=2),
        translation_json=json.dumps(tr_strings, ensure_ascii=False, indent=2),
        output_path=output_path,
    ))


def cmd_summary(only: list[str] | None) -> None:
    locales = only if only else discover_locales()
    rows = []
    for loc in locales:
        review = REVIEWS_DIR / f"{loc}.json"
        if not review.exists():
            rows.append({"locale": loc, "status": "missing"})
            continue
        try:
            data = json.loads(review.read_text(encoding="utf-8"))
        except (OSError, ValueError) as e:
            rows.append({"locale": loc, "status": "parse_error", "error": str(e)})
            continue
        ov = data.get("overall", {})
        rows.append({
            "locale": loc,
            "ship_ready": ov.get("ship_ready"),
            "accuracy": ov.get("accuracy"),
            "nativeness": ov.get("nativeness"),
            "ui_fit": ov.get("ui_fit"),
            "weakest": ov.get("weakest_dimension"),
            "issueCount": len(data.get("issues", {}) or {}),
            "summary": ov.get("summary"),
        })
    ready = sum(1 for r in rows if r.get("ship_ready") is True)
    print(json.dumps({
        "reviewed": sum(1 for r in rows if r.get("ship_ready") is not None),
        "ship_ready": ready,
        "locales": rows,
    }, ensure_ascii=False, indent=2))


# ICU placeholder skeleton check — compare {name} tokens at top level only.
_PH_RE = re.compile(r"\{([a-zA-Z_][a-zA-Z0-9_]*)")


def _placeholder_names(s: str) -> set[str]:
    return set(_PH_RE.findall(s)) if isinstance(s, str) else set()


def cmd_apply(only: list[str] | None) -> None:
    locales = only if only else discover_locales()
    applied = []
    skipped = []
    en_strings, _ = split_arb(load_arb(EN_ARB))

    for loc in locales:
        arb_path = L10N_DIR / f"carina_{loc}.arb"
        review_path = REVIEWS_DIR / f"{loc}.json"
        if not arb_path.exists() or not review_path.exists():
            continue
        try:
            data = json.loads(review_path.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            continue

        arb = load_arb(arb_path)
        changed = False
        for key, info in (data.get("issues") or {}).items():
            sug = info.get("suggested") if isinstance(info, dict) else None
            if not (isinstance(sug, str) and sug.strip()):
                continue
            if key not in arb:
                skipped.append({"locale": loc, "key": key, "reason": "key_not_in_arb"})
                continue
            en_val = en_strings.get(key)
            if isinstance(en_val, str):
                en_ph = _placeholder_names(en_val)
                sug_ph = _placeholder_names(sug)
                if en_ph != sug_ph:
                    skipped.append({
                        "locale": loc,
                        "key": key,
                        "reason": "placeholder_mismatch",
                        "expected": sorted(en_ph),
                        "got": sorted(sug_ph),
                    })
                    continue
            if arb[key] != sug:
                arb[key] = sug
                changed = True
                applied.append({"locale": loc, "key": key})

        if changed:
            arb_path.write_text(
                json.dumps(arb, ensure_ascii=False, indent=2) + "\n",
                encoding="utf-8",
            )

    print(json.dumps({
        "appliedCount": len(applied),
        "applied": applied,
        "skippedCount": len(skipped),
        "skipped": skipped,
        "nextStep": "run `flutter gen-l10n` and re-run `flutter test test/l10n`",
    }, ensure_ascii=False, indent=2))


def main() -> None:
    ap = argparse.ArgumentParser()
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--list", action="store_true", help="List pending vs done locales (JSON)")
    g.add_argument("--prompt", metavar="LOCALE", help="Print validation prompt for one locale")
    g.add_argument("--summary", action="store_true", help="Roll up existing reviews (JSON)")
    g.add_argument("--apply-suggested", action="store_true", dest="apply", help="Merge suggested rewrites into carina_{locale}.arb")
    ap.add_argument("--only", help="Comma-separated locale filter")
    ap.add_argument("--force", action="store_true", help="Treat reviewed locales as pending in --list")
    args = ap.parse_args()

    REVIEWS_DIR.mkdir(exist_ok=True)
    only = [s.strip() for s in args.only.split(",")] if args.only else None

    if args.list:
        cmd_list(only, args.force)
    elif args.prompt:
        cmd_prompt(args.prompt)
    elif args.summary:
        cmd_summary(only)
    elif args.apply:
        cmd_apply(only)


if __name__ == "__main__":
    main()
