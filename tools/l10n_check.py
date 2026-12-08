"""Checks the doctor app's language files (lib/localization/language/*.json).

  python3 tools/l10n_check.py

Every language the app offers (lib/localization/language_model.dart) must
have exactly English's keys, each value non-empty and with the same
{placeholders} as English. Lines still equal to English in some languages
but translated in others are listed too (a new string written in only a
few languages). Exit 1 on any problem.

ar.json is an old partial file that the app does not offer; it is skipped.
"""
import json
import os
import re
import sys

APP = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
LANG_DIR = os.path.join(APP, "lib", "localization", "language")
MODEL = os.path.join(APP, "lib", "localization", "language_model.dart")

_PH = re.compile(r"\{(\w*)\}")
# Same in every language on purpose (lab test names, units).
SAME_EVERYWHERE = {"ayur_f_spo2", "copilot_r_hba1c", "copilot_r_tsh"}


def offered():
    src = open(MODEL, encoding="utf-8").read()
    return re.findall(r"Language\(\d+, '[^']*', '[^']*', '(\w+)'\)", src)


def load(lang):
    with open(os.path.join(LANG_DIR, f"{lang}.json"), encoding="utf-8-sig") as f:
        return json.load(f)


def placeholders(text):
    return sorted(_PH.findall(text))


def main():
    langs = offered()
    if "en" not in langs:
        print("English missing from language_model.dart")
        return 1
    en = load("en")
    files = {lang: load(lang) for lang in langs}
    problems = []
    for lang, table in files.items():
        for k in sorted(set(en) - set(table)):
            problems.append(f"{lang}: missing {k}")
        for k in sorted(set(table) - set(en)):
            problems.append(f"{lang}: not in English {k}")
        for k, v in table.items():
            if k not in en:
                continue
            if not isinstance(v, str) or not v.strip():
                problems.append(f"{lang}: empty {k}")
            elif placeholders(v) != placeholders(en[k]):
                problems.append(f"{lang}: placeholders differ in {k}: {v!r}")
    others = [lang for lang in langs if lang != "en"]
    for k, v in en.items():
        if k in SAME_EVERYWHERE or not re.search(r"[A-Za-z]", v):
            continue
        same = [lang for lang in others if files[lang].get(k) == v]
        if same and len(same) < len(others):
            problems.append(f"{k}: still English in {', '.join(same)}")
    for p in problems:
        print(p)
    print(f"{len(en)} keys x {len(langs)} languages ({', '.join(langs)}); "
          f"{len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
