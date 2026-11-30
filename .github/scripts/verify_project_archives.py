"""Check each project ZIP against the files in its matching source directory."""

from pathlib import Path
from stat import S_IFDIR, S_IFREG, S_IFMT
from unicodedata import normalize
from zipfile import ZipFile


PROJECT = Path("VILGIL_godot_4.7.2")
CHUNK = 1024 * 1024


def check_unique_versions(archives):
    names = {}
    for archive in archives:
        key = normalize("NFC", archive.stem.casefold())
        if key in names:
            raise ValueError(f"Duplicate version name: {names[key]!r} and {archive.name!r}")
        names[key] = archive.name


def verify_archive(archive, source):
    files = {}
    for path in source.rglob("*"):
        if path.is_symlink() or not (path.is_dir() or path.is_file()):
            raise ValueError(f"Unsupported source entry: {path!r}")
        if path.is_file():
            files[path.relative_to(source).as_posix()] = path

    with ZipFile(archive) as zipped:
        members = []
        for info in zipped.infolist():
            name = info.filename.removesuffix("/")
            kind = S_IFMT(info.external_attr >> 16)
            if (info.orig_filename != info.filename or "\\" in name or ":" in name
                    or any(part in ("", ".", "..") for part in name.split("/"))
                    or kind not in (0, S_IFDIR if info.is_dir() else S_IFREG)):
                raise ValueError(f"Unsupported ZIP entry: {info.filename!r}")
            if not info.is_dir():
                members.append(info)

        if not members:
            raise ValueError(f"Empty project archive: {archive}")
        folder = members[0].filename.partition("/")[0]
        prefix = folder + "/"
        wrapped = all(info.filename.startswith(prefix) for info in members)
        if folder != archive.stem:
            # A packaged project can keep its original wrapper after the ZIP is renamed.
            wrapped = wrapped and any(
                info.filename == prefix + "project.godot" for info in members
            )
        for info in members:
            name = info.filename.removeprefix(prefix) if wrapped else info.filename
            path = files.pop(name, None)
            if path is None:
                raise ValueError(f"{archive.name}: extra or duplicate ZIP file {name!r}")
            if info.file_size != path.stat().st_size:
                raise ValueError(f"{archive.name}: size differs for {name!r}")
            with zipped.open(info) as packed, path.open("rb") as unpacked:
                while chunk := packed.read(CHUNK):
                    if chunk != unpacked.read(len(chunk)):
                        raise ValueError(f"{archive.name}: contents differ for {name!r}")

    if files:
        raise ValueError(f"{archive.name}: missing ZIP file {min(files)!r}")
    print(f"Verified {archive.name} against {source} ({len(members)} files)")


def main():
    sources = PROJECT / "source"
    if PROJECT.is_symlink() or sources.is_symlink():
        raise ValueError("Project and source directories must be regular directories")
    archives = [p for p in PROJECT.iterdir() if p.suffix.lower() == ".zip"]
    directories = list(sources.iterdir())
    if not archives or any(p.is_symlink() or not p.is_file() for p in archives):
        raise ValueError(f"Expected regular ZIP files in {PROJECT}")
    check_unique_versions(archives)
    if any(p.is_symlink() or not p.is_dir() for p in directories):
        raise ValueError(f"Expected version directories in {sources}")
    if sorted(p.stem for p in archives) != sorted(p.name for p in directories):
        raise ValueError("Each ZIP must have exactly one source directory named after its stem")
    for archive in sorted(archives):
        verify_archive(archive, sources / archive.stem)


if __name__ == "__main__":
    main()
