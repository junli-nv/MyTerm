#!/usr/bin/env python3
import subprocess
import unittest
from unittest.mock import patch
from x11_window_tree import read_window_tree


class WindowTreeChecks(unittest.TestCase):
    def query(self, code, output='', error=''):
        result = subprocess.CompletedProcess([], code, output, error)
        with patch('x11_window_tree.subprocess.run', return_value=result):
            return read_window_tree('/fixture/xwininfo', {})

    def test_complete_tree_retains_real_title(self):
        self.assertEqual(self.query(0, 'root\n  MyTerm-X11-fixture\n'), 'root\n  MyTerm-X11-fixture\n')

    def test_disappearing_window_is_not_an_empty_tree(self):
        self.assertIsNone(self.query(1, error='X Error: 3: Bad Window\n'))
        self.assertIsNone(self.query(1, error='X Error: 9: Bad Drawable\nX Error: 3: Bad Window\n'))
        self.assertEqual(self.query(0, ''), '')  # Only a successful empty tree proves absence.

    def test_partial_stdout_is_not_presence_evidence(self):
        self.assertIsNone(self.query(1, 'MyTerm-X11-fixture', 'X Error: 3: Bad Window\n'))

    def test_unrecognized_and_mixed_errors_fail(self):
        for error in ['Cannot open display', 'Authorization required', 'X Error: 2: Bad Value\n', 'X Error: 3: Bad Window\nX Error: 2: Bad Value\n']:
            with self.subTest(error=error), self.assertRaises(subprocess.CalledProcessError):
                self.query(1, error=error)


if __name__ == '__main__':
    unittest.main()
