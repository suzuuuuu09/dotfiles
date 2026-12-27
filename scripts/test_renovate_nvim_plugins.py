import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path


class NvimPluginUpdateTests(unittest.TestCase):
    def test_records_missing_revisions_and_keeps_selected_ones(self):
        script = Path(__file__).resolve().with_name("renovate-nvim-plugins.sh")
        unpinned = {"version": None, "tag": None, "commit": None}
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            lock = root / ".config/nvim/nvimx-lock"
            lock.mkdir(parents=True)
            plugins = {
                "added": {**unpinned, "inputName": "added", "resolvedRef": None},
                "selected": {
                    **unpinned,
                    "inputName": "selected",
                    "resolvedRef": "selected-by-renovate",
                },
                "ranged": {
                    **unpinned,
                    "inputName": "ranged",
                    "resolvedRef": None,
                    "version": "1.*",
                },
            }
            nodes = {name: {"locked": {"rev": f"locked-{name}"}} for name in plugins}
            (lock / "plugins.json").write_text(json.dumps({"plugins": plugins}))
            (lock / "flake.lock").write_text(json.dumps({"nodes": nodes}))

            bin_dir = root / "bin"
            bin_dir.mkdir()
            nix = bin_dir / "nix"
            nix.write_text("#!/bin/sh\nexit 0\n")
            nix.chmod(0o755)
            subprocess.run(
                ["bash", str(script)],
                cwd=root,
                env={**os.environ, "PATH": f"{bin_dir}:{os.environ['PATH']}"},
                check=True,
            )

            updated = json.loads((lock / "plugins.json").read_text())["plugins"]
            self.assertEqual(
                {name: plugin["resolvedRef"] for name, plugin in updated.items()},
                {
                    "added": "locked-added",
                    "selected": "selected-by-renovate",
                    "ranged": None,
                },
            )


if __name__ == "__main__":
    unittest.main()
