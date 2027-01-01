#!/usr/bin/python3
"""Drive the listener with a virtual controller (needs /dev/uinput access)."""

import os
import pathlib
import subprocess
import tempfile
import time
import unittest

from evdev import UInput, ecodes as e

LISTENER = pathlib.Path(__file__).parent.parent / "libexec" / "listener"
START, SELECT, A, B = e.BTN_START, e.BTN_SELECT, e.BTN_SOUTH, e.BTN_EAST


class ListenerTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        tmp = tempfile.TemporaryDirectory()
        cls.addClassCleanup(tmp.cleanup)
        cls.out = pathlib.Path(tmp.name, "calls")
        stub = pathlib.Path(tmp.name, "switch")
        stub.write_text(f'#!/bin/sh\necho "$1" >> {cls.out}\n')
        stub.chmod(0o755)
        log = pathlib.Path(tmp.name, "log")
        with log.open("w") as stderr:
            proc = subprocess.Popen(
                [LISTENER], env={**os.environ, "SWAY_BIGPICTURE": str(stub)},
                stderr=stderr)
        cls.addClassCleanup(proc.wait)
        cls.addClassCleanup(proc.terminate)
        time.sleep(0.5)
        # Created after the listener starts, so this covers hotplug too.
        name = f"bigpicture-test-pad-{os.getpid()}"
        cls.pad = UInput({e.EV_KEY: [START, SELECT, A, B]}, name=name)
        cls.addClassCleanup(cls.pad.close)
        deadline = time.monotonic() + 10
        while name not in log.read_text():
            if time.monotonic() > deadline:
                raise AssertionError("listener never found the virtual pad")
            time.sleep(0.05)

    def setUp(self):
        self.out.write_text("")

    def hold(self, *keys, seconds=0.9):
        for value in (1, 0):
            for key in keys:
                self.pad.write(e.EV_KEY, key, value)
            self.pad.syn()
            time.sleep(seconds if value else 0.2)

    def calls(self):
        return self.out.read_text().split()

    def test_chords(self):
        self.hold(START, SELECT, B, seconds=1.5)
        self.assertEqual(self.calls(), ["gaming"])
        self.hold(START, SELECT, A)
        self.assertEqual(self.calls(), ["gaming", "desktop"])

    def test_non_chords(self):
        self.hold(START, SELECT)
        self.hold(START, B)
        self.hold(START, SELECT, A, B)
        self.hold(START, SELECT, B, seconds=0.2)
        self.assertEqual(self.calls(), [])


if __name__ == "__main__":
    unittest.main()
