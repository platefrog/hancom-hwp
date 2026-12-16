"""Edit simple HWPX cells by 1-based logical coordinates."""
import json
import sys
from copy import deepcopy
from zipfile import ZipFile
from lxml import etree as E


def check(condition, message):
    if not condition:
        raise ValueError(message)


def edit(root, changes):
    tables = root.findall(".//{*}tbl")
    seen = set()
    for item in changes:
        key = tuple(item[k] for k in ("table", "row", "col"))
        check(all(type(n) is int and n > 0 for n in key), "Use positive coordinates")
        check(key not in seen, "Duplicate target")
        seen.add(key)
        table, row, col = key
        tbl = tables[table - 1]
        check(not tbl.findall(".//{*}tbl"), "Nested table")

        def locate(r):
            for c in tbl.findall("./{*}tr/{*}tc"):
                addr = c.find("{*}cellAddr")
                if (int(addr.get("rowAddr")), int(addr.get("colAddr"))) == (r-1, col-1):
                    span = c.find("{*}cellSpan")
                    check(span.get("rowSpan") == span.get("colSpan") == "1", "Merged cell")
                    sub = c.find("{*}subList")
                    allowed = {"subList", "p", "run", "t", "linesegarray", "lineseg"}
                    check(all(E.QName(n).localname in allowed for n in sub.iter()), "Complex cell")
                    check(len(sub.findall("{*}p")) == 1, "Multiple paragraphs")
                    return c, sub
            raise ValueError("Cell missing")

        cell, old = locate(row)
        text = "".join(n.text or "" for n in old.findall(".//{*}t"))
        check(text == item["expected"], f"Unexpected value at {key}")
        value = item["value"]
        check(isinstance(value, str) and not any(ord(c)<32 for c in value), "Single line only")
        sub = deepcopy(old)
        if "styleRow" in item:
            ref = item["styleRow"]
            check(type(ref) is int and ref > 0, "Invalid style row")
            model = locate(ref)[1]
            sub.find("{*}p").set("paraPrIDRef", model.find("{*}p").get("paraPrIDRef"))
            sub.find(".//{*}run").set("charPrIDRef", model.find(".//{*}run").get("charPrIDRef"))
        runs = sub.findall(".//{*}run")
        for n in runs[1:] + sub.findall(".//{*}linesegarray"):
            n.getparent().remove(n)
        run = runs[0]
        for n in list(run):
            run.remove(n)
        if value:
            E.SubElement(run, E.QName(E.QName(run).namespace, "t")).text = value
        cell.replace(old, sub)
        if "height" in item:
            height = item["height"]
            check(type(height) is int and height > 0, "Invalid HWPUNIT height")
            cell.find("{*}cellSz").set("height", str(height))


def main(src, dst, spec):
    with open(spec, encoding="utf-8-sig") as stream:
        changes = json.load(stream)
    check(isinstance(changes, list) and changes, "Expected nonempty JSON array")
    with ZipFile(src) as z:
        name = "Contents/section0.xml"
        check([n for n in z.namelist() if n.startswith("Contents/section") and n.endswith(".xml")] == [name], "Single section only")
        root = E.fromstring(z.read(name), E.XMLParser(resolve_entities=False, no_network=True))
        edit(root, changes)
        with ZipFile(dst, "x") as out:
            for entry in z.infolist():
                data = E.tostring(root, encoding="UTF-8", xml_declaration=True) if entry.filename == name else z.read(entry)
                out.writestr(entry, data)


if __name__ == "__main__":
    main(*sys.argv[1:])

