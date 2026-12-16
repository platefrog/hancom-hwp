"""Check grid geometry and target values in Hancom PDF output."""
import json
import sys
import pdfplumber


def read(path):
    with pdfplumber.open(path) as doc:
        grid = [sorted(tuple(round(e[k], 2) for k in ("x0","top","x1","bottom"))
                       for e in page.edges) for page in doc.pages]
        tables = [t for page in doc.pages for t in page.extract_tables()]
    return grid, tables


def verify(before, after, spec):
    grid, expected = read(before)
    other, actual = read(after)
    if grid != other or not expected:
        print(len(grid[0]),len(other[0]),sorted(set(grid[0])-set(other[0]))[:4],sorted(set(other[0])-set(grid[0]))[:4])
        raise ValueError("PDF grid changed or missing")
    with open(spec, encoding="utf-8-sig") as stream:
        for item in json.load(stream):
            row = expected[item["table"]-1][item["row"]-1]
            row[item["col"]-1] = item["value"]

    def normalize(tables):
        return [[["".join((v or "").split()) for v in row] for row in t] for t in tables]
    if normalize(expected) != normalize(actual):
        raise ValueError("PDF cell values differ")


if __name__ == "__main__":
    verify(*sys.argv[1:])
