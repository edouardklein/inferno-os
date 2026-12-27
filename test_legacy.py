import io
import unittest
from legacy_import import tree_id, digest, ident, dump_records


class ImportTests(unittest.TestCase):
    def test_identity(self):
        self.assertEqual(ident("unknown"), "unknown <unknown@history.invalid>")
        self.assertEqual(ident("A B <a@b.c>"), "A B <a@b.c>")
        self.assertEqual(
            ident("Dmitry Kabak (userdima@gmail.com)"),
            "Dmitry Kabak <userdima@gmail.com>",
        )

    def test_nested_tree_and_modes(self):
        file = digest(b"blob", b"abc")
        inner = digest(b"tree", b"100755 exec\0" + file)
        sub = digest(b"tree", b"40000 b\0" + inner + b"120000 link\0" + file)
        expected = digest(b"tree", b"100644 a.c\0" + file + b"40000 a\0" + sub)
        files = {
            b"a/b/exec": (b"100755", file),
            b"a.c": (b"100644", file),
            b"a/link": (b"120000", file),
        }
        self.assertEqual(tree_id(files), expected.hex())

    def test_dump_binary_and_multiline(self):
        props = b"K 7\nsvn:log\nV 3\na\nb\nPROPS-END\n"
        text = b"\0\nNode-path: not a header\n"
        stream = io.BytesIO(
            b"Node-path: trunk/a\nProp-content-length: %d\nText-content-length: %d\n\n"
            % (len(props), len(text))
            + props
            + text
        )
        self.assertEqual(
            [(h["Node-path"], p, b) for h, p, b in dump_records(stream)],
            [("trunk/a", {"svn:log": "a\nb"}, text)],
        )
