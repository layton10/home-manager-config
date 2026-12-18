"""Bind a private runtime copy of the system VibePanel profile to one connector."""
import os
from pathlib import Path
import sys
import tomlkit


def render(source, connector):
    config = tomlkit.parse(source)
    if "bar" not in config:
        config["bar"] = tomlkit.table()
    config["bar"]["outputs"] = [connector]
    return tomlkit.dumps(config)


if __name__ == "__main__":
    role, connector = sys.argv[1:]
    source = Path("/etc/xdg/vibepanel") / role / "config.toml"
    directory = Path(os.environ["XDG_RUNTIME_DIR"]) / "pinnacle-panels" / role
    directory.mkdir(mode=0o700, parents=True, exist_ok=True)
    target = directory / "config.toml"
    target.write_text(render(source.read_text(), connector))
    os.chdir(source.parent)
    os.execlp("vibepanel", "vibepanel", "-c", str(target))
