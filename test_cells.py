import unittest
from lxml import etree as E
from scripts.cells import edit


class Cells(unittest.TestCase):
    def setUp(self):
        self.root = E.fromstring('<doc xmlns="urn:test"><tbl/></doc>')
        for row, value in enumerate(["same", "same", ""]):
            self.root[0].append(E.fromstring(f"""<tr xmlns="urn:test"><tc>
            <subList><p paraPrIDRef="0"><run charPrIDRef="{row}"><t>{value}</t></run></p></subList>
            <cellAddr rowAddr="{row}" colAddr="0"/>
            <cellSpan rowSpan="1" colSpan="1"/><cellSz height="100"/>
            </tc></tr>"""))
        self.change = dict(table=1, row=2, col=1, expected="same", value="new")

    def test_duplicate_and_empty(self):
        edit(self.root, [self.change, dict(self.change, row=3, expected="", value="filled")])
        self.assertEqual([t.text for t in self.root.findall(".//{*}t")], ["same", "new", "filled"])

    def test_clear_style_height(self):
        edit(self.root, [dict(self.change, value="", styleRow=1, height=200)])
        row = self.root[0][1]
        self.assertIsNone(row.find(".//{*}t"))
        self.assertEqual(row.find(".//{*}run").get("charPrIDRef"), "0")
        self.assertEqual(row.find(".//{*}cellSz").get("height"), "200")

    def test_wrong_target(self):
        with self.assertRaises(ValueError):
            edit(self.root, [dict(self.change, expected="missing")])

    def test_merged_cell(self):
        self.root[0][1].find(".//{*}cellSpan").set("rowSpan", "2")
        with self.assertRaises(ValueError):
            edit(self.root, [self.change])
