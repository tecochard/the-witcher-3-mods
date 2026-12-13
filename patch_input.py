#!/usr/bin/env python3
"""Installer ou retirer les commandes de Four Potions dans input.settings."""

import argparse
import os
import re
import shutil
import tempfile
from collections import Counter
from pathlib import Path

GAMEPLAY = {b"[Combat]", b"[Exploration]"}
REPLACED = {
    b"IK_Pad_DigitUp": {b"DrinkPotion1", b"DrinkPotionUpperHold"},
    b"IK_Pad_DigitDown": {b"DrinkPotion2", b"DrinkPotionLowerHold"},
    b"IK_Pad_DigitLeft": {b"SteelSword", b"SwordSheathe", b"OilSteel"},
    b"IK_Pad_DigitRight": {b"SilverSword", b"SwordSheathe", b"OilSilver"},
}
BINDINGS = (
    b"IK_Pad_DigitUp=(Action=FourPotionsUp)",
    b"IK_Pad_DigitDown=(Action=FourPotionsDown)",
    b"IK_Pad_DigitLeft=(Action=FourPotionsLeft)",
    b"IK_Pad_DigitRight=(Action=FourPotionsRight)",
    b"IK_Pad_DigitLeft=(Action=FourPotionsSteel,State=Duration,IdleTime=0.3)",
    b"IK_Pad_DigitRight=(Action=FourPotionsSilver,State=Duration,IdleTime=0.3)",
)
ACTION = re.compile(rb"([^=]+)=\(Action=(\w+)[,)]")
MOD_ACTIONS = {ACTION.match(line)[2] for line in BINDINGS}


def gameplay_ranges(lines):
    headers = []
    for index, line in enumerate(lines):
        body = line.strip().removeprefix(b"\xef\xbb\xbf")
        if body.startswith(b"[") and body.endswith(b"]"):
            headers.append((index, body))

    ranges = {}
    for (index, name), (end, _) in zip(headers, headers[1:] + [(len(lines), None)]):
        if name in GAMEPLAY:
            if name in ranges:
                raise ValueError(f"Section en double : {name.decode()}")
            ranges[name] = index + 1, end
    if ranges.keys() != GAMEPLAY:
        raise ValueError("Les sections [Combat] et [Exploration] sont requises.")
    return ranges


def is_mod_binding(line):
    match = ACTION.match(line.strip())
    return bool(match and match[2] in MOD_ACTIONS)


def is_replaced_binding(line):
    match = ACTION.match(line.strip())
    return bool(match and match[2] in REPLACED.get(match[1], ()))


def update_bindings(data, original=None):
    newline = b"\r\n" if b"\r\n" in data else b"\n"
    lines = data.splitlines(keepends=True)
    ranges = gameplay_ranges(lines)
    if original is not None:
        backup_lines = original.splitlines(keepends=True)
        backup_ranges = gameplay_ranges(backup_lines)

    for name in sorted(ranges, key=ranges.get, reverse=True):
        start, end = ranges[name]
        section = lines[start:end]
        mod_bindings = Counter(line.strip() for line in section if is_mod_binding(line))
        if original is None:
            if mod_bindings == Counter(BINDINGS) and not any(map(is_replaced_binding, section)):
                continue
            kept = [line for line in section if not (is_mod_binding(line) or is_replaced_binding(line))]
            lines[start:end] = [line + newline for line in BINDINGS] + kept
        elif mod_bindings:
            kept = [line for line in section if not is_mod_binding(line)]
            current = Counter(line.strip() for line in kept if is_replaced_binding(line))
            first, last = backup_ranges[name]
            restored = []
            for line in backup_lines[first:last]:
                if not is_replaced_binding(line):
                    continue
                binding = line.strip()
                if current[binding]:
                    current[binding] -= 1
                else:
                    restored.append(binding + newline)
            lines[start:end] = restored + kept

    return b"".join(lines)


def write_settings(path, original, changed):
    with tempfile.TemporaryDirectory(dir=path.parent) as directory:
        target = Path(directory) / path.name
        target.write_bytes(changed)
        shutil.copymode(path, target)
        if path.read_bytes() != original:
            raise RuntimeError("Les paramètres ont changé. Ferme le jeu avant de relancer le script.")
        os.replace(target, path)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("settings", type=Path, help="Chemin de input.settings. Fermer le jeu avant utilisation.")
    parser.add_argument("--undo", action="store_true", help="Rétablir les commandes d'origine depuis la copie.")
    arguments = parser.parse_args()

    path = arguments.settings.resolve(strict=True)
    backup = path.with_name(path.name + ".before-FourPotions")
    data = path.read_bytes()
    changed = update_bindings(data, backup.read_bytes() if arguments.undo else None)
    if changed == data:
        print("Aucun changement nécessaire.")
        return
    if not arguments.undo and not backup.exists():
        if any(map(is_mod_binding, data.splitlines())):
            raise ValueError("Des raccourcis Four Potions existent déjà, mais la copie d'origine est introuvable.")
        with backup.open("xb") as file:
            file.write(data)
        print(f"Copie d'origine : {backup}")

    write_settings(path, data, changed)
    print(f"Commandes {'rétablies' if arguments.undo else 'installées'} : {path}")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, RuntimeError) as error:
        raise SystemExit(str(error))
