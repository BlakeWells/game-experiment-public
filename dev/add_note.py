#!/usr/bin/env python3
"""Names a new version and writes its patch notes, which the main menu shows.

    python3 dev/add_note.py "26 Dec, 15:33" "Redrawn masks" "The N95 and the respirator follow the face."

First the version, then a short title, then one text for each note. Plain words, for somebody who plays.
Writes version.txt and texts/patch_notes.json. The same version again replaces its notes.

--rough in front marks a version that went out before all checks were done. The menus say so beside its name.
Once it has passed them, this takes the mark off the newest version and leaves the rest as it is:

    python3 dev/add_note.py --checked
"""
import json
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent.parent
NOTES = HERE / "texts" / "patch_notes.json"


def write(entries: list) -> None:
    NOTES.write_text(json.dumps(entries, indent="\t", ensure_ascii=False) + "\n", encoding="utf-8")


def main() -> None:
    given = [part.strip() for part in sys.argv[1:]]
    entries = json.loads(NOTES.read_text(encoding="utf-8"))
    if given == ["--checked"]:
        if not entries or not entries[0].pop("rough", False):
            sys.exit("The newest version is not marked as rough.")
        write(entries)
        print(f"{entries[0]['version']} is no longer rough.")
        return
    rough = given[:1] == ["--rough"]
    if rough:
        given.pop(0)
    if len(given) < 3 or not all(given) or given[0].startswith("--"):
        sys.exit(__doc__)
    version, title, *notes = given
    if entries and entries[0]["version"] == version:
        entries.pop(0)
    if any(one["version"] == version for one in entries):
        sys.exit(f"There is an older version called {version} already.")
    entry = {"version": version, "title": title, "notes": notes}
    if rough:
        entry["rough"] = True
    entries.insert(0, entry)
    write(entries)
    (HERE / "version.txt").write_text(version + "\n", encoding="utf-8")
    print(f"{version}{' (rough)' if rough else ''}: {title}, {len(notes)} notes. Check with dev/notes.tscn.")


if __name__ == "__main__":
    main()
