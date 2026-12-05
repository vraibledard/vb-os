# 01 — Architecture de VB'S OS Beta

## 1. Vue d'ensemble

VB'S OS est une **image live** (démarrage depuis clé USB ou DVD, système en RAM via
squashfs + overlay) construite avec **Debian Live Build**, et **installable** sur disque
avec **Calamares**.

```
┌──────────────────────────────────────────────────────────────────────┐
│  ISO hybride (BIOS + UEFI)                                          │
│  ├── /live/vmlinuz + initrd.img      ← linux-image-amd64 (Debian 13) │
│  ├── /live/filesystem.squashfs       ← système compressé (xz)        │
│  ├── /boot/grub (EFI) + isolinux     ← amorçage BIOS/UEFI            │
│  └── /README-VBSOS.txt               ← note à la racine de l'ISO     │
└──────────────────────────────────────────────────────────────────────┘
              │ au démarrage
              ▼
┌──────────────────────────────────────────────────────────────────────┐
│  initramfs → Plymouth (thème vbsos) → live-boot → systemd            │
│  → SDDM (thème Breeze + fond VB'S OS) → KDE Plasma 6 (session Wayland)│
│  → premier démarrage : vbsos-firstrun applique couleurs + fond       │
└──────────────────────────────────────────────────────────────────────┘
              │ si l'utilisateur installe
              ▼
┌──────────────────────────────────────────────────────────────────────┐
│  Calamares (branding « vbsos ») → partitions → copie du système      │
│  → GRUB (EFI/BIOS) → premier démarrage sur disque                   │
└──────────────────────────────────────────────────────────────────────┘
```

## 2. Décisions techniques

| Sujet | Décision | Raison |
|---|---|---|
| Base | **Debian 13 trixie** | version stable, Plasma 6 dans les dépôts officiels |
| Bureau | **KDE Plasma 6** (~6.3.x dans trixie) | moderne, personnalisable, familier |
| Session | **Wayland par défaut**, X11 de secours installée | Wayland = plus fluide sur GPU intégré ; X11 = filet de sécurité |
| Outil de build | **Debian Live Build** (`lb`) | standard Debian, gratuit, reproductible |
| Image | **iso-hybrid** | une seule image pour USB *et* DVD, BIOS *et* UEFI |
| Compression squashfs | **xz** | valeur des ISO Debian officielles ; `zstd` est refusé par live-build 1:20250505, `lz4` reste l'option « peu de RAM » |
| Installateur | **Calamares** | graphique, accessible aux débutants |
| Branding système | fichiers dans `includes.chroot` + hooks | pas de fork de paquets, tout reste maintenable |
| Thème de couleurs | fichier `.colors` KDE standard (`VBSOSBeta`) | format officiel, réversible |
| Fond d'écran | paquet KDE `/usr/share/wallpapers/VBSOS` | format officiel Plasma 6 |
| Application du thème | script `vbsos-firstrun` (une fois par utilisateur) | évite d'écrire des configs Plasma fragiles et versionnées |
| Langue / clavier | `fr_FR.UTF-8` + clavier `fr` | public francophone |
| Dépôts | `main contrib non-free-firmware` | firmwares Wi-Fi/GPU nécessaires |

### Pourquoi pas de look-and-feel KDE complet dès la v0.1 ?
Un paquet `Plasma/LookAndFeel` mal formé peut provoquer un écran noir ou un thème
inutilisable sous Plasma 6. La v0.1 préfère **des mécanismes sûrs** :
- `/etc/xdg/kdeglobals` + `/etc/xdg/kwinrc` (lus par Plasma pour tous les utilisateurs),
- un `.colors` officiel,
- un paquet wallpaper officiel,
- `plasma-apply-colorscheme` / `plasma-apply-wallpaperimage` au premier démarrage.

Le look-and-feel complet (splash KSplashQML) est prévu en v0.2 dans `docs/06-roadmap.md`.

## 3. Couches du système

1. **Couche Debian** : `systemd`, `apt`, `network-manager`, firmwares.
2. **Couche graphique** : Mesa + Wayland + KWin.
3. **Couche bureau** : Plasma 6 (plasma-desktop, kwin, plasmashell, dolphin, konsole…).
4. **Couche identité VB'S OS** : hooks + `includes.chroot` (couleurs, wallpaper, Plymouth,
   SDDM, Calamares, `os-release`, `motd`).
5. **Couche « premier démarrage »** : `vbsos-firstrun` (idempotent, sans effet si déjà fait).

## 4. Ordre d'exécution du build

```
./auto/config                → écrit les options + config/ (une fois, ou après modif)
lb build
 ├─ bootstrap               → debootstrap (trixie, amd64)
 ├─ chroot                  → installe les 5 listes de paquets
 │    hooks/normal/0100-…    → identité (os-release, motd, /etc/vbsos-release)
 │    hooks/normal/0200-…    → vérifs thème KDE / permissions
 │    hooks/normal/0300-…    → services systemd, Plymouth par défaut, initramfs
 │    hooks/normal/0400-…    → branding Calamares (settings.conf → vbsos)
 │    hooks/normal/0500-…    → nettoyage (apt, machine-id)
 ├─ binary                  → squashfs (xz) + ISO hybride + checksums
 └─ sortie                  → iso/*.iso
```

Les fichiers de `includes.chroot/` sont copiés dans le chroot **avant** les hooks :
les hooks peuvent donc les modifier ou vérifier leur présence.

## 5. Conventions du dépôt

- Fins de ligne **LF** obligatoires pour tous les scripts et hooks (erreur classique :
  `bad interpreter: /bin/sh^M`). Vérifié par `scripts/check-layout.sh`.
- Hooks nommés `NNNN-description.hook.chroot`, exécutés par ordre alphabétique.
- Un hook doit **toujours** continuer en cas d'élément absent (`|| true` + message clair),
  jamais faire échouer le build pour une personnalisation facultative.
- Listes de paquets : un paquet par ligne, commentaires `#`, noms `# À CONFIRMER` quand
  la disponibilité dans trixie n'est pas certaine.
- Le dossier `iso/` est le répertoire de travail de `lb` (on n'y committe jamais `binary/`,
  `chroot/`, `.build/`, ni les `.iso` — voir `.gitignore`).
