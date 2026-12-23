"""The picker's list, from Unicode's emoji order and CLDR's names and keywords.

  generate.py EMOJI_TEST ANNOTATIONS_DIR > list

One row per emoji without its skin tone variants, then the symbols CLDR names (arrows,
currencies, mathematics, punctuation). A row is what `dms dmenu` reads: the text it returns,
then its metadata: the line shown, and words that are searched but not shown.
"""

import sys
import unicodedata
import xml.etree.ElementTree as xml

LANGUAGES = ("en", "vi")


def annotations(folder, language):
    names, keywords = {}, {}
    for part in ("annotationsDerived", "annotations"):
        for entry in xml.parse(f"{folder}/{part}/{language}.xml").iter("annotation"):
            target = names if entry.get("type") == "tts" else keywords
            target[entry.get("cp")] = entry.text
    return names, keywords


def plain(text):
    """Without diacritics, for typing without an input method: trái tim -> trai tim."""
    letters = unicodedata.normalize("NFD", text.replace("đ", "d").replace("Đ", "D"))
    return "".join(c for c in letters if not unicodedata.combining(c))


def main():
    emoji_test, folder = sys.argv[1:]
    data = [annotations(folder, language) for language in LANGUAGES]
    order = []
    with open(emoji_test, encoding="utf-8") as lines:
        for line in lines:
            if "; fully-qualified" in line and "skin tone" not in line:
                codes = line.split(";", 1)[0].split()
                order.append("".join(chr(int(code, 16)) for code in codes))
    known = {emoji.replace("\ufe0f", "") for emoji in order}
    symbols = [c for c in data[0][0] if len(c) == 1 and c not in known and c.isprintable()]

    for character in order + sorted(symbols):
        key = character.replace("\ufe0f", "")
        names = [names.get(key) for names, _ in data]
        if not names[0]:
            continue
        words = " ".join(k.get(key, "").replace(" | ", " ") for _, k in data)
        shown = " · ".join(filter(None, names))
        # Dux ranks rows that begin with what was typed first: "trai tim" finds the red heart.
        searched = f"{plain(names[1] or '')} {names[0]} {words} {plain(words)}"
        print(f"{character}\0display\x1f{character}  {shown}\x1fmeta\x1f{searched}")


main()
