"""Synthetic tests for week05_safe_output (temporary files only; never canonical raw data)."""
import hashlib
import os
import tempfile
import unittest
from pathlib import Path
from unittest import mock
import week05_safe_output as so

digest = lambda p: hashlib.sha256(Path(p).read_bytes()).hexdigest()


class SafeOutputTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = Path(self.tmp.name)
        self.raw = self.dir / 'synthetic_input.BIN'
        self.raw.write_bytes(b'\xa3\x95synthetic raw bytes')
        self.raw_hash = digest(self.raw)

    def tearDown(self):
        self.tmp.cleanup()

    def assertRawUnchanged(self):
        self.assertEqual(digest(self.raw), self.raw_hash)

    def test_new_output_is_written(self):
        out = so.write_new(self.dir / 'rows.csv', b'a,b\n1,2\n', [self.raw])
        self.assertEqual(out.read_bytes(), b'a,b\n1,2\n')
        self.assertRawUnchanged()

    def test_same_path_and_relative_spelling_are_refused(self):
        for spelling in (self.raw, Path(os.path.relpath(self.raw)),
                         self.dir / 'sub' / '..' / self.raw.name):
            if 'sub' in spelling.parts:
                (self.dir / 'sub').mkdir(exist_ok=True)
            with self.assertRaisesRegex(ValueError, 'OUTPUT_IS_INPUT'):
                so.write_new(spelling, b'csv', [self.raw])
            self.assertRawUnchanged()

    def test_existing_output_is_refused_and_kept(self):
        existing = self.dir / 'old.csv'
        existing.write_bytes(b'keep me')
        with self.assertRaisesRegex(ValueError, 'OUTPUT_EXISTS'):
            so.write_new(existing, b'new', [self.raw])
        self.assertEqual(existing.read_bytes(), b'keep me')

    def test_extension_is_not_the_criterion(self):
        so.write_new(self.dir / 'new_output.BIN', b'csv text', [self.raw])  # new file: allowed
        self.assertRawUnchanged()

    def test_symlink_to_input_is_refused(self):
        link = self.dir / 'link.csv'
        try:
            os.symlink(self.raw, link)
        except (OSError, NotImplementedError, AttributeError) as error:
            self.skipTest(f'SKIPPED: symlink not supported here ({error})')
        with self.assertRaisesRegex(ValueError, 'OUTPUT_IS_INPUT'):
            so.write_new(link, b'csv', [self.raw])
        self.assertRawUnchanged()

    def test_dangling_symlink_is_refused_and_target_not_created(self):
        link, target = self.dir / 'dangling.csv', self.dir / 'target_not_created.csv'
        try:
            os.symlink(target, link)
        except (OSError, NotImplementedError, AttributeError) as error:
            self.skipTest(f'SKIPPED: symlink not supported here ({error})')
        with self.assertRaisesRegex(ValueError, 'OUTPUT_EXISTS'):
            so.write_new(link, b'csv', [self.raw])
        self.assertFalse(target.exists())

    def test_hard_link_to_input_is_refused(self):
        link = self.dir / 'hardlink.csv'
        try:
            os.link(self.raw, link)
        except (OSError, NotImplementedError, AttributeError) as error:
            self.skipTest(f'SKIPPED: hard link not supported here ({error})')
        with self.assertRaisesRegex(ValueError, 'OUTPUT_IS_INPUT'):
            so.write_new(link, b'csv', [self.raw])
        self.assertRawUnchanged()

    def test_file_created_after_check_is_not_overwritten(self):
        out = self.dir / 'race.csv'

        def racing_check(path, protected=()):
            Path(path).write_bytes(b'appeared during race')
            return Path(path)

        with mock.patch.object(so, 'check_new_output', side_effect=racing_check):
            with self.assertRaisesRegex(ValueError, 'OUTPUT_EXISTS'):
                so.write_new(out, b'new', [self.raw])
        self.assertEqual(out.read_bytes(), b'appeared during race')

    def test_write_failure_removes_only_the_new_file(self):
        out = self.dir / 'partial.csv'
        with mock.patch.object(so.os, 'write', side_effect=OSError('disk full')):
            with self.assertRaises(OSError):
                so.write_new(out, b'payload', [self.raw])
        self.assertFalse(out.exists())
        self.assertRawUnchanged()


if __name__ == '__main__':
    unittest.main()
