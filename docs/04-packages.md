# 04 — Listes de paquets

Fichiers dans `iso/config/package-lists/`, un par thème :

| Fichier | Rôle | Poids approx. |
|---|---|---|
| `00-base.list.chroot` | noyau, systemd, réseau, outils de base | ~700 Mo |
| `10-desktop-kde.list.chroot` | Plasma 6, SDDM, thème Breeze, polices, Wayland | ~1,4 Go |
| `20-apps.list.chroot` | applications du quotidien (Firefox, Dolphin…) | ~600 Mo |
| `30-firmware.list.chroot` | firmwares Wi-Fi/GPU (non-free-firmware) | ~500 Mo |
| `90-vbsos.list.chroot` | Plymouth, Calamares, zram, btop | ~250 Mo |

Total approximatif : **3,5 Go installés**, ISO ~2,8–3,2 Go.
(Estimation : à confirmer par le premier build réel.)

## 1. Ajouter un paquet

1. Vérifier qu'il existe dans Debian 13 :
   ```bash
   apt-cache show nom-du-paquet
   ```
   ou, en une fois pour toutes les listes :
   ```bash
   ./scripts/verify-packages.sh           # sur Debian/WSL
   ```
2. Ajouter **une ligne** dans la bonne liste, avec un commentaire si le choix
   n'est pas évident :
   ```
   # Pourquoi ce paquet.
   nom-du-paquet
   ```
3. Vérifier les doublons :
   ```bash
   ./scripts/check-layout.sh
   ```
4. Reconstruire (sinon le paquet n'est pas dans l'ISO).

## 2. Retirer un paquet

Supprimer la ligne **et** vérifier qu'aucun autre paquet de la liste ne dépend
d'elle ; sinon le build échoue à l'installation. Utiliser
`apt-cache rdepends nom-du-paquet` sur Debian pour voir les dépendants.

## 3. Paquets marqués « à confirmer »

Certains noms sont incertains dans trixie. Ils sont **commentés** ou signalés :
- `90-vbsos` : `fastfetch`, `flatpak-kcm`, `starship`
- `30-firmware` : `firmware-intel-sound`, `firmware-qcom-soc`

Avant le premier build : lancer `./scripts/verify-packages.sh --update` et
corriger/décommenter. Un nom absent **fait échouer le build** à l'étape apt.

## 4. Dépôts requis

`iso/auto/config` active `main contrib non-free-firmware`.
- `contrib` : quelques firmwares et pilotes.
- `non-free-firmware` : Wi-Fi, GPU (sans lui : pas de Wi-Fi sur beaucoup de PC).

Ne jamais retirer `non-free-firmware` des `--archive-areas` sous prétexte
d'« open source » : les firmwares sont nécessaires au matériel.

## 5. Iso allégée (optionnel)

| Action | Gain | Risque |
|---|---|---|
| Retirer `firefox-esr` | ~250 Mo | pas de navigateur |
| Retirer `okular` + `mpv` | ~150 Mo | pas de PDF/vidéo |
| `--apt-recommends false` | ~300 Mo | **casse** des dépendances KDE |
| `--compression lz4` | ISO ~15 % **plus lourde** | build plus rapide, bien moins de RAM (utile sur 4 Go) |
| Retirer `fonts-noto-color-emoji` | ~10 Mo | émojis absents |

Tester chaque retrait en VM avant de l'adopter.

## 6. Méta-paquets à éviter

`kde-plasma-desktop` (tâche Debian) tire un ensemble large, y compris des
composants non voulus (Akonadi, etc.). La v0.1 liste donc les paquets Plasma
explicitement. Si tu préfères la simplicité : remplacer la liste
`10-desktop-kde` par `kde-plasma-desktop`, au prix d'une ISO plus lourde.
