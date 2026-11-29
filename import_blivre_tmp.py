import argparse
import io
import json
import os
import re
import urllib.error
import urllib.parse
import urllib.request
import zipfile
import xml.etree.ElementTree as ET


SOURCE_URL = (
    "https://github.com/blivre/BibliaLivre/releases/download/"
    "2018.2.0/bliv-n4_osis.zip"
)
OSIS_NS = {"osis": "http://www.bibletechnologies.net/2003/OSIS/namespace"}
ABBREVIATIONS = {
    "Gen": "Gn", "Exod": "Ex", "Lev": "Lv", "Num": "Nm", "Deut": "Dt",
    "Josh": "Js", "Judg": "Jz", "Ruth": "Rt", "1Sam": "1Sm", "2Sam": "2Sm",
    "1Kgs": "1Rs", "2Kgs": "2Rs", "1Chr": "1Cr", "2Chr": "2Cr", "Ezra": "Esd",
    "Neh": "Ne", "Esth": "Est", "Job": "Jó", "Ps": "Sl", "Prov": "Pr",
    "Eccl": "Ecl", "Song": "Ct", "Isa": "Is", "Jer": "Jr", "Lam": "Lm",
    "Ezek": "Ez", "Dan": "Dn", "Hos": "Os", "Joel": "Jl", "Amos": "Am",
    "Obad": "Ob", "Jonah": "Jn", "Mic": "Mq", "Nah": "Na", "Hab": "Hab",
    "Zeph": "Sf", "Hag": "Ag", "Zech": "Zc", "Mal": "Ml", "Matt": "Mt",
    "Mark": "Mc", "Luke": "Lc", "John": "Jo", "Acts": "At", "Rom": "Rm",
    "1Cor": "1Cor", "2Cor": "2Cor", "Gal": "Gl", "Eph": "Ef", "Phil": "Fl",
    "Col": "Cl", "1Thess": "1Ts", "2Thess": "2Ts", "1Tim": "1Tm",
    "2Tim": "2Tm", "Titus": "Tt", "Phlm": "Fm", "Heb": "Hb", "Jas": "Tg",
    "1Pet": "1Pe", "2Pet": "2Pe", "1John": "1Jo", "2John": "2Jo",
    "3John": "3Jo", "Jude": "Jd", "Rev": "Ap",
}


def local_name(element):
    return element.tag.rsplit("}", 1)[-1]


def parse_source():
    request = urllib.request.Request(SOURCE_URL, headers={"User-Agent": "estudo-biblico-import/1.0"})
    with urllib.request.urlopen(request, timeout=60) as response:
        archive = zipfile.ZipFile(io.BytesIO(response.read()))
    xml_name = next(name for name in archive.namelist() if name.endswith(".xml"))
    root = ET.fromstring(archive.read(xml_name))

    books = []
    verses = []
    book_nodes = root.findall(".//osis:div[@type='book']", OSIS_NS)
    for book_order, book in enumerate(book_nodes, 1):
        book_code = book.attrib["osisID"]
        title = book.find("osis:title", OSIS_NS)
        name = (title.attrib.get("short") if title is not None else None) or (
            "".join(title.itertext()).strip() if title is not None else book_code
        )
        chapters = [
            node for node in book.iter()
            if local_name(node) == "chapter" and node.attrib.get("n")
        ]
        books.append({
            "edition_id": "blivre-n4",
            "book_code": book_code,
            "book_order": book_order,
            "name": name,
            "abbreviation": ABBREVIATIONS.get(book_code, book_code),
            "testament": "old" if book_order <= 39 else "new",
            "is_deuterocanonical": False,
            "chapter_count": len(chapters),
        })

        active_id = None
        text_parts = []

        def finish_verse():
            nonlocal active_id, text_parts
            if active_id is None:
                return
            parts = active_id.split()
            reference = parts[0].split(".")
            if len(reference) != 3:
                raise ValueError(f"Unexpected OSIS verse reference: {active_id}")
            verse_text = re.sub(r"\s+", " ", "".join(text_parts)).strip()
            # Quebras de linha do XML deixam espaços soltos antes da pontuação.
            verse_text = re.sub(r" +([,.;!?])", r"\1", verse_text)
            verse_text = re.sub(r" :(?=\w)", ": ", verse_text)
            if not verse_text:
                raise ValueError(f"Empty verse: {active_id}")
            verses.append({
                "edition_id": "blivre-n4",
                "book_code": book_code,
                "chapter_number": int(reference[1]),
                "verse_number": int(reference[2]),
                "verse_text": verse_text,
            })
            active_id = None
            text_parts = []

        def visit(node):
            nonlocal active_id, text_parts
            tag = local_name(node)
            if tag == "note":
                # Notas de rodapé e referências cruzadas não são texto bíblico.
                # O que vem depois delas (tail) é anexado pelo nó pai.
                return
            if tag == "verse" and node.attrib.get("eID"):
                finish_verse()
                return
            if tag == "verse" and node.attrib.get("sID"):
                if active_id is not None:
                    raise ValueError(f"Nested verse start in {book_code}")
                active_id = node.attrib.get("osisID") or node.attrib["sID"]
                text_parts = []
            if active_id is not None and node.text:
                text_parts.append(node.text)
            for child in node:
                visit(child)
                if active_id is not None and child.tail:
                    text_parts.append(child.tail)

        visit(book)
        finish_verse()

    if len(books) != 66:
        raise ValueError(f"Expected 66 BLIVRE books, found {len(books)}")
    keys = {
        (row["book_code"], row["chapter_number"], row["verse_number"])
        for row in verses
    }
    if len(keys) != len(verses):
        raise ValueError("Duplicate verse references found in BLIVRE source")
    return books, verses


def post_rows(base_url, api_key, import_token, table, rows, conflict_columns):
    if not rows:
        return
    query = urllib.parse.urlencode({"on_conflict": conflict_columns})
    url = f"{base_url.rstrip('/')}/rest/v1/{table}?{query}"
    payload = json.dumps(rows, ensure_ascii=False).encode("utf-8")
    request = urllib.request.Request(
        url,
        data=payload,
        method="POST",
        headers={
            "apikey": api_key,
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "application/json",
            "Prefer": "resolution=merge-duplicates,return=minimal",
            "x-bible-import-token": import_token,
        },
    )
    try:
        with urllib.request.urlopen(request, timeout=90) as response:
            if response.status not in (200, 201, 204):
                raise RuntimeError(f"Unexpected HTTP status {response.status}")
    except urllib.error.HTTPError as error:
        body = error.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"Supabase import failed ({error.code}): {body}") from error


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--limit-verses", type=int)
    args = parser.parse_args()

    books, verses = parse_source()
    if args.dry_run:
        print(f"Validated {len(books)} books and {len(verses)} verses.")
        return

    base_url = os.environ["SUPABASE_URL"]
    api_key = os.environ["SUPABASE_PUBLISHABLE_KEY"]
    import_token = os.environ["BIBLE_IMPORT_TOKEN"]

    post_rows(
        base_url,
        api_key,
        import_token,
        "bible_books",
        books,
        "edition_id,book_code",
    )
    selected_verses = verses[:args.limit_verses] if args.limit_verses else verses
    for offset in range(0, len(selected_verses), 750):
        post_rows(
            base_url,
            api_key,
            import_token,
            "bible_verses",
            selected_verses[offset:offset + 750],
            "edition_id,book_code,chapter_number,verse_number",
        )
    print(f"Imported {len(books)} books and {len(selected_verses)} verses.")


if __name__ == "__main__":
    main()
