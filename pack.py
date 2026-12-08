#!/usr/bin/env python3
"""Pack src/ into .kpf archives (Full and Lite), build the combined release zip, and optionally install."""

import argparse
import json
import shutil
import zipfile
from pathlib import Path

MOD_NAME = 'commitment_issues'
README_NAME = 'commitment_issues-README.md'
LITE_MOD_NAME = 'commitment_issues_lite'
LITE_README_NAME = 'commitment_issues_lite-README.md'
NON_EXTERNAL_DIRS = {"src", "dist", "build", "scripts", "tests", "docs", "__pycache__"}


def find_external_dirs(repo_root: Path) -> list[Path]:
    dirs: list[Path] = []
    for child in sorted(repo_root.iterdir()):
        if child.name.startswith(".") or not child.is_dir():
            continue
        if child.name in NON_EXTERNAL_DIRS:
            continue
        if any(p.is_file() for p in child.rglob("*")):
            dirs.append(child)
    return dirs


def build_kpf(repo_root: Path, output_path: Path) -> Path:
    src_dir = repo_root / "src"
    if not src_dir.is_dir():
        raise FileNotFoundError(f"Missing src/ directory at {src_dir}")

    output_path.parent.mkdir(parents=True, exist_ok=True)
    files = sorted(p for p in src_dir.rglob("*") if p.is_file())
    with zipfile.ZipFile(output_path, "w", compression=zipfile.ZIP_STORED) as zf:
        for file_path in files:
            arcname = file_path.relative_to(src_dir).as_posix()
            zf.write(file_path, arcname)
    return output_path


def build_lite_kpf(repo_root: Path, output_path: Path) -> Path:
    src_dir = repo_root / "src"
    if not src_dir.is_dir():
        raise FileNotFoundError(f"Missing src/ directory at {src_dir}")

    modinfo_path = src_dir / "modinfo.json"
    modinfo = json.loads(modinfo_path.read_text(encoding="utf-8"))
    lite_modinfo = {
        "title": f"{modinfo['title']} (Lite)",
        "author": modinfo["author"],
        "version": modinfo["version"],
        "description": (
            "Standalone .kpf-only Lite edition (no -local required): restricts quicksaving "
            "and quickloading by HP, enemy alert state, or hotkey-enforced Iron Man mode."
        ),
    }

    output_path.parent.mkdir(parents=True, exist_ok=True)
    files = sorted(p for p in src_dir.rglob("*") if p.is_file())
    with zipfile.ZipFile(output_path, "w", compression=zipfile.ZIP_STORED) as zf:
        for file_path in files:
            arcname = file_path.relative_to(src_dir).as_posix()
            if arcname == "modinfo.json":
                zf.writestr(arcname, json.dumps(lite_modinfo, indent=2) + "\n")
            else:
                zf.write(file_path, arcname)
    return output_path


def read_mod_version(repo_root: Path) -> str:
    modinfo_path = repo_root / "src" / "modinfo.json"
    data = json.loads(modinfo_path.read_text(encoding="utf-8"))
    version = str(data.get("version", "")).strip()
    if not version:
        raise ValueError(f"Missing version in {modinfo_path}")
    return version


def build_release_zip(repo_root: Path, kpf_path: Path, output_dir: Path) -> Path | None:
    ext_dirs = find_external_dirs(repo_root)
    if not ext_dirs:
        return None
    version = read_mod_version(repo_root)
    output_dir.mkdir(parents=True, exist_ok=True)
    zip_path = output_dir / f"{MOD_NAME}-{version}.zip"
    with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        zf.write(kpf_path, f"mods/{MOD_NAME}.kpf")
        for ext_dir in ext_dirs:
            for file_path in sorted(p for p in ext_dir.rglob("*") if p.is_file()):
                arcname = file_path.relative_to(repo_root).as_posix()
                zf.write(file_path, arcname)
    return zip_path


def install_to_game(
    repo_root: Path,
    kpf_path: Path,
    game_dir: Path,
    lite: bool = False,
    lite_kpf_path: Path | None = None,
) -> None:
    mods_dir = game_dir / "mods"
    mods_dir.mkdir(parents=True, exist_ok=True)
    readme_path = repo_root / "README.md"

    if lite:
        src_kpf = lite_kpf_path if lite_kpf_path is not None else kpf_path
        shutil.copy2(src_kpf, mods_dir / f"{LITE_MOD_NAME}.kpf")
        if readme_path.is_file():
            shutil.copy2(readme_path, mods_dir / LITE_README_NAME)
        return

    shutil.copy2(kpf_path, mods_dir / f"{MOD_NAME}.kpf")
    if readme_path.is_file():
        shutil.copy2(readme_path, mods_dir / README_NAME)

    for ext_dir in find_external_dirs(repo_root):
        for src_file in sorted(p for p in ext_dir.rglob("*") if p.is_file()):
            rel = src_file.relative_to(ext_dir)
            dest = game_dir / ext_dir.name / rel
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src_file, dest)


def main() -> None:
    repo_root = Path(__file__).resolve().parent
    parser = argparse.ArgumentParser(description=f"Build {MOD_NAME}.kpf from src/")
    parser.add_argument(
        "--output",
        type=Path,
        default=repo_root / "dist" / f"{MOD_NAME}.kpf",
        help="Output .kpf path (default: dist/<mod>.kpf)",
    )
    parser.add_argument(
        "--install",
        type=Path,
        default=None,
        help="Optional Thief game directory to copy built files into",
    )
    parser.add_argument(
        "--lite",
        action="store_true",
        help=f"With --install, copy only mods/{LITE_MOD_NAME}.kpf and README without local/ menu overrides",
    )
    args = parser.parse_args()

    out = build_kpf(repo_root, args.output.resolve())
    print(f"Built {out}")

    lite_out = build_lite_kpf(repo_root, out.parent / f"{LITE_MOD_NAME}.kpf")
    print(f"Built {lite_out}")

    release_zip = build_release_zip(repo_root, out, out.parent)
    if release_zip is not None:
        print(f"Built {release_zip}")

    if args.install is not None:
        install_to_game(
            repo_root,
            out,
            args.install.resolve(),
            lite=args.lite,
            lite_kpf_path=lite_out,
        )
        mode_tag = f" ({LITE_MOD_NAME}.kpf only)" if args.lite else ""
        print(f"Installed {MOD_NAME}{mode_tag} into {args.install.resolve()}")


if __name__ == "__main__":
    main()
