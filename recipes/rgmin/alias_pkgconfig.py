"""Copy rgmin.pc to the xtsci-optimize name current eOn looks up."""

import pathlib
import sys


def main() -> None:
    source = pathlib.Path(sys.argv[1])
    destination = pathlib.Path(sys.argv[2])
    version = sys.argv[3]
    named = False
    versioned = False
    lines: list[str] = []
    for line in source.read_text(encoding="utf-8").splitlines():
        if not named and line.startswith("Name:"):
            lines.append("Name: xtsci-optimize")
            named = True
            continue
        if line.startswith("Version:"):
            found = line.split(":", 1)[1].strip()
            if found != version:
                raise SystemExit(f"{source} version {found!r} != {version!r}")
            versioned = True
        lines.append(line)
    if not named or not versioned:
        raise SystemExit(f"{source} is missing Name or Version")
    destination.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
