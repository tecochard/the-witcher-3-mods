#!/usr/bin/env python3
"""Rebuild Four Potions from the locally installed game."""

import argparse
import subprocess
import sys
import tempfile
import zlib
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parent
MOD = ROOT / "modFourPotions"
VERSION = "0.1.0"
MOVIES = {
    "hud": (
        r"gameplay\gui_new\swf\hud\hud_iteminfo.redswf",
        "red.game.witcher3.hud.modules.HudModuleItemInfo",
    ),
    "inventory": (
        r"gameplay\gui_new\swf\inventory\panel_inventory.redswf",
        "red.game.witcher3.menus.inventory_menu.ModulePaperdoll",
    ),
}

TOOLS = ROOT / "tools/smoothui"
if not (TOOLS / "smoothui").is_dir():
    raise SystemExit("Récupère les outils : git submodule update --init")
sys.path.insert(0, str(TOOLS))

from smoothui.patcher.swf import swf_get_header_offsets
from smoothui.patcher.swf_patcher.swf_tags import TagCode, parse_tags
from smoothui.witcher3.bundle import make_entry, read_entry, read_toc, write_bundle
from smoothui.witcher3.metadata_store import make_metadata_store
from smoothui.witcher3.redswf import RedSwf


def movie_tags(movie):
    body_size = int.from_bytes(movie[4:8], "little") - 8
    body = zlib.decompress(movie[8:])[:body_size]
    _, start = swf_get_header_offsets(body)
    if start is None:
        raise ValueError("En-tête Flash invalide.")
    return body[:start], parse_tags(body, start)


def patch_movie(original, name, class_name, ffdec, work):
    if original.swf[:3] != b"CFX":
        raise ValueError(f"{name} : format Flash inattendu.")
    work.mkdir()
    before = work / "original.gfx"
    after = work / "patched.gfx"
    before.write_bytes(original.swf)
    subprocess.run(
        [*ffdec, "-selectclass", class_name, "-export", "script", str(work), str(before)],
        check=True,
    )

    source = work / "scripts" / (class_name.replace(".", "/") + ".as")
    # Normalize FFDec's line endings and trailing spaces before applying the patch.
    lines = source.read_text(encoding="utf-8").splitlines()
    source.write_text("".join(line.rstrip() + "\n" for line in lines), encoding="utf-8", newline="\n")
    subprocess.run(
        ["git", "apply", "--no-index", str(ROOT / "patches" / f"{name}.patch")],
        cwd=work,
        check=True,
    )
    subprocess.run([*ffdec, "-replace", str(before), str(after), class_name, str(source)], check=True)
    patched = after.read_bytes()

    if patched[:4] != original.swf[:4]:
        raise ValueError(f"{name} : le format Flash a changé.")
    old_header, old_tags = movie_tags(original.swf)
    new_header, new_tags = movie_tags(patched)
    if old_header != new_header or [tag.code for tag in old_tags] != [tag.code for tag in new_tags]:
        raise ValueError(f"{name} : la structure Flash a changé.")
    changes = [old.code for old, new in zip(old_tags, new_tags) if old != new]
    if changes != [TagCode.DO_ABC]:
        raise ValueError(f"{name} : seul le code ActionScript devait changer.")
    return original.with_swf(patched)


def build_bundle(game_dir, ffdec):
    startup = game_dir / "content/content0/bundles/startup.bundle"
    wanted = {asset for asset, _ in MOVIES.values()}
    toc = {entry.path: entry for entry in read_toc(startup, ".redswf") if entry.path in wanted}
    if toc.keys() != wanted:
        raise ValueError("Les fichiers Flash de l'inventaire et du HUD sont introuvables dans startup.bundle.")

    with tempfile.TemporaryDirectory(prefix="witcher-four-potions-") as directory, startup.open("rb") as bundle:
        entries = []
        for name, (asset, class_name) in MOVIES.items():
            original = RedSwf(read_entry(bundle, toc[asset]).content())
            patched = patch_movie(original, name, class_name, ffdec, Path(directory) / name)
            entries.append(make_entry(asset, patched))
        return write_bundle(entries)


def write_zip(output, bundle):
    bundle_name = "blob0.bundle"
    content = f"Mods/{MOD.name}/content"
    files = {
        f"{content}/{bundle_name}": bundle,
        f"{content}/metadata.store": make_metadata_store([(bundle_name, bundle)]),
        "README.md": (ROOT / "README.md").read_bytes(),
        "LICENSE": (ROOT / "LICENSE").read_bytes(),
        "patch_input.py": (ROOT / "patch_input.py").read_bytes(),
    }
    for source in sorted((MOD / "content/scripts").glob("*.ws")):
        files[f"{content}/scripts/{source.name}"] = source.read_bytes()
    for source in sorted((ROOT / "docs/screenshots").glob("*.webp")):
        files[source.relative_to(ROOT).as_posix()] = source.read_bytes()

    output.mkdir(parents=True, exist_ok=True)
    archive = output / f"FourPotions-{VERSION}.zip"
    with ZipFile(archive, "w") as zip_file:
        for name, data in files.items():
            zip_file.writestr(ZipInfo(name), data, compress_type=ZIP_DEFLATED)
    return archive


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--game-dir", required=True, type=Path, help="Dossier contenant bin et content.")
    parser.add_argument("--ffdec", required=True, type=Path, help="Chemin de ffdec.jar.")
    parser.add_argument("--java", default="java", help="Exécutable Java à utiliser.")
    parser.add_argument("--output-dir", default=ROOT / "dist", type=Path)
    arguments = parser.parse_args()

    ffdec = [arguments.java, "-jar", str(arguments.ffdec.resolve(strict=True))]
    bundle = build_bundle(arguments.game_dir.resolve(strict=True), ffdec)
    print(write_zip(arguments.output_dir, bundle))


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        raise SystemExit(str(error))
