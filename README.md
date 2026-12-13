# Four Potions — The Witcher 3

Quatre potions sur la croix directionnelle, avec un raccourci par case dans l’inventaire et les quatre potions visibles dans le HUD de combat. Les commandes passent par des entrées manette natives.

Version de référence : **The Witcher 3 Remastered 5.02**, testée sur **Steam sous Linux/Proton**.

## Commandes

| Case dans l’inventaire | Gauche | Droite |
|---|:---:|:---:|
| En haut | ↑ | → |
| En bas | ← | ↓ |

- À pied, un appui court boit la potion de la case correspondante.
- Un appui long sur **←** ou **→** (~0,3 s) dégaine ou rengaine l’épée **acier** ou **argent**.
- En combat, le HUD manette présente les raccourcis **↑ → ↓ ←** de haut en bas.
- Les icônes de l’inventaire apparaissent en mode manette. Les potions restent dans leurs cases existantes.
- Le clavier, le menu radial et les commandes à cheval et en nage conservent leurs raccourcis.

## Installer le ZIP

1. Quitter complètement le jeu.
2. Extraire `Mods/modFourPotions` du ZIP dans le dossier du jeu. Le chemin doit être `The Witcher 3/Mods/modFourPotions/content/`.
3. Depuis le dossier où se trouve `patch_input.py`, appliquer les raccourcis avec Python 3.11 ou plus récent :

   ```sh
   python3 patch_input.py "/chemin/vers/input.settings"
   ```

   - Windows : `Documents\The Witcher 3\input.settings` (utiliser `py -3` à la place de `python3` si nécessaire).
   - Steam sous Linux/Proton : dans la bibliothèque Steam, `steamapps/compatdata/292030/pfx/drive_c/users/steamuser/Documents/The Witcher 3/input.settings`.

   Le script ne modifie que les affectations du mod dans `[Exploration]` et `[Combat]`. Il crée `input.settings.before-FourPotions` à côté du fichier original. Si Steam Input est actif, les directions doivent sortir comme boutons de **manette**, sans émulation de touches clavier.
4. Relancer le jeu.

## Désinstaller

Jeu fermé, exécuter `python3 patch_input.py --undo "/chemin/vers/input.settings"`, puis retirer `Mods/modFourPotions`. Le script restaure les affectations de la croix directionnelle depuis la copie d’origine tout en conservant les autres réglages.

Four Potions remplace les ressources Flash `hud_iteminfo.redswf` et `panel_inventory.redswf`. Un autre mod qui remplace l’une d’elles nécessitera un patch de compatibilité.

## Reconstruire le mod

Outils : Git, Python 3.11 ou plus récent, une installation locale du jeu et [JPEXS FFDec 26.6.0](https://github.com/jindrapetrik/jpexs-decompiler/releases/tag/version26.6.0) avec Java. Les utilitaires de lecture et de fabrication des archives proviennent de [Smooth UI Remastered](https://github.com/exscape/SmoothUIRemastered), fixé à une révision dans le sous-module `tools/smoothui`.

```sh
git submodule update --init
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python build.py \
  --game-dir "/chemin/vers/The Witcher 3" \
  --ffdec "/chemin/vers/ffdec.jar"
```

Sous Windows, utiliser `.venv\Scripts\python.exe`. Si Java n’est pas dans le `PATH`, passer son chemin avec `--java`. Le ZIP est créé dans `dist/FourPotions-0.1.0.zip`.

- `modFourPotions/content/scripts/` : raccourcis, logique des potions et du HUD.
- `patches/` : deltas ActionScript du HUD et de l’inventaire.
- `build.py` : extrait les deux ressources depuis le jeu local, applique les patchs et construit le ZIP. Il ne modifie pas le jeu.
- `patch_input.py` : installe et retire les affectations.

Les fichiers Flash d’origine et les archives générées ne sont pas suivis dans Git. Si une mise à jour du jeu empêche un patch de s’appliquer, comparer le nouveau code ActionScript au patch correspondant, puis vérifier en jeu l’inventaire, les quatre raccourcis et les deux épées.
