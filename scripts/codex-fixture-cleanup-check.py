#!/usr/bin/env python3
"""Check cleanup races without sending signals to real external processes."""
import errno
import subprocess
import unittest
from unittest.mock import Mock, patch
from codex_fixture_cleanup import stop_fixture


class CleanupChecks(unittest.TestCase):
    def test_group_vanished_before_signal(self):
        process = Mock(pid=123)
        process.poll.return_value = None
        with patch('codex_fixture_cleanup.os.killpg', side_effect=ProcessLookupError(errno.ESRCH, 'gone')):
            stop_fixture(process)
        process.wait.assert_called_once_with(timeout=5)
        process.kill.assert_not_called()

    def test_group_permission_race_still_reaps_owned_child(self):
        process = Mock(pid=123)
        process.poll.return_value = None
        process.wait.side_effect = [subprocess.TimeoutExpired('fixture', 5), 0]
        with patch('codex_fixture_cleanup.os.killpg', side_effect=PermissionError(errno.EPERM, 'group disappearing')):
            stop_fixture(process)
        process.terminate.assert_called_once_with()
        process.kill.assert_called_once_with()
        self.assertEqual(process.wait.call_count, 2)

    def test_exit_at_timeout_boundary_needs_no_signal(self):
        process = Mock(pid=123)
        process.poll.side_effect = [None, 0]
        process.wait.side_effect = [subprocess.TimeoutExpired('fixture', 5), 0]
        with patch('codex_fixture_cleanup.os.killpg'):
            stop_fixture(process)
        process.kill.assert_not_called()
        self.assertEqual(process.wait.call_count, 2)

    def test_stuck_child_is_failure(self):
        process = Mock(pid=123)
        process.poll.return_value = None
        process.wait.side_effect = subprocess.TimeoutExpired('fixture', 5)
        with patch('codex_fixture_cleanup.os.killpg'), self.assertRaises(subprocess.TimeoutExpired):
            stop_fixture(process)


if __name__ == '__main__':
    unittest.main()
