# VB'S OS — Beta

Distribution Linux **live** basée sur **Debian 13 « trixie »** avec **KDE Plasma 6**.
Identité visuelle : noir / violet / bleu électrique, style gaming futuriste, animations légères.
Créée par **vraibledard**.

> **Statut : squelette de distribution (v0.1.0-beta).**
> Les fichiers de configuration sont écrits et vérifiés statiquement.
> **Aucune ISO n'a été construite ni testée à ce jour.** Voir `docs/02-build-iso.md`.

---

## 1. Ce que ce dépôt contient

| Élément | État |
|---|---|
| Architecture du projet | ✅ écrite (`docs/01-architecture.md`) |
| Configuration Debian Live Build | ✅ écrite (`iso/auto/config`) |
| Listes de paquets (légères) | ✅ écrites (`iso/config/package-lists/`) |
| Hooks de personnalisation | ✅ écrits (`iso/config/hooks/normal/`) |
| Identité visuelle (couleurs, logo, fond d'écran) | ✅ définie + assets générés localement |
| Thème Plymouth (démarrage) | ✅ écrit — **à tester en VM** |
| Écran de connexion SDDM | ✅ configuré (thème Breeze + fond VB'S OS) — **à tester en VM** |
| Installateur Calamares | ✅ configuré (branding `vbsos`) — **à tester en VM** |
| Build de l'ISO | ❌ **pas encore fait** (machine de dev trop limitée) |
| Test en machine virtuelle | ❌ **pas encore fait** |

---

## 2. Arborescence

```
VB'S OS/
├── README.md                     ← ce fichier
├── .gitignore                    ← ignore les artefacts de build
├── docs/
│   ├── 01-architecture.md        ← décisions techniques et couches
│   ├── 02-build-iso.md           ← comment construire l'ISO (3 méthodes)
│   ├── 03-branding.md            ← palette, typographie, thème, animations
│   ├── 04-packages.md            ← listes de paquets, ajout/retrait, taille
│   ├── 05-troubleshooting.md     ← erreurs fréquentes et correctifs
│   └── 06-roadmap.md             ← prochaines étapes (Beta → stable)
├── iso/                          ← projet Debian Live Build (on y lance `lb build`)
│   ├── auto/
│   │   ├── config                ← options de `lb config`
│   │   ├── build                 ← raccourci de build (CI / local)
│   │   └── clean                 ← nettoyage
│   └── config/
│       ├── package-lists/        ← 5 listes de paquets .list.chroot
│       ├── hooks/normal/         ← 5 hooks exécutés dans le chroot
│       ├── includes.chroot/      ← fichiers embarqués dans le système
│       └── includes.binary/      ← fichiers à la racine de l'ISO
├── branding/
│   ├── logo/vbsos-logo.svg       ← logo vectoriel (KDE, docs)
│   └── wallpapers/               ← fonds d'écran générés
├── scripts/
│   ├── check-layout.sh           ← vérifications statiques (Windows/Git Bash OK)
│   └── verify-packages.sh        ← vérifie l'existence des paquets (Debian)
├── tools/
│   └── make-assets.ps1           ← génère logo PNG + fonds d'écran (Windows)
└── .github/workflows/build-iso.yml ← build ISO gratuit sur GitHub Actions
```

---

## 3. Démarrage rapide (3 méthodes)

### A. GitHub Actions — **recommandé** (0 €, 16 Go de RAM côté serveur)
Voir `docs/02-build-iso.md` §2. Pousse le dépôt sur GitHub, onglet **Actions** →
**Build ISO** → **Run workflow**. L'ISO ressort en morceaux < 1,9 Go (limite d'artefact).

### B. WSL2 + Debian trixie, sur ce PC
```bash
wsl --install -d Debian        # une seule fois, redémarrage possible
# dans Debian :
sudo apt update && sudo apt install -y live-build
```
Copie le projet **hors** de `/mnt/c` (les espaces et l'apostrophe du chemin cassent `lb`) :
```bash
cp -r "/mnt/c/Users/jilan/Documents/VB'S OS" ~/vb-os
cd ~/vb-os/iso && ./auto/config && ./auto/build
```
Compter **15 Go libres**, ~2 Go de RAM et **2 à 4 h** sur cette machine. Voir `docs/02-build-iso.md` §3.

### C. Machine virtuelle Debian (si WSL indisponible)
Voir `docs/02-build-iso.md` §4.

---

## 4. Identité visuelle (résumé)

| Rôle | Hex | RGB |
|---|---|---|
| Noir profond (fond) | `#050308` | 5, 3, 8 |
| Noir-violet (fenêtres) | `#130B20` | 19, 11, 32 |
| Violet profond | `#1B0B2E` | 27, 11, 46 |
| Violet (accent) | `#6D28D9` | 109, 40, 217 |
| Violet clair (survol) | `#A855F7` | 168, 85, 247 |
| Bleu électrique (focus) | `#00D4FF` | 0, 212, 255 |
| Bleu (liens) | `#2563EB` | 37, 99, 235 |
| Texte principal | `#E8E6F0` | 232, 230, 240 |
| Texte inactif | `#8A86A0` | 138, 134, 160 |

Typographie : **Inter** (interface), **JetBrains Mono** (terminal/code).
Animations : `AnimationDurationFactor=0.85`, flou désactivé, 60 FPS plafonné.
Détail complet : `docs/03-branding.md`.

---

## 5. Limites assumées (honnêteté)

- **Aucune ISO n'existe encore.** Aucun test de démarrage, d'installation ou de matériel n'a été fait.
- Certains **noms de paquets Debian 13** sont marqués `# À CONFIRMER` : ils doivent être validés par
  `scripts/verify-packages.sh` sur Debian avant le premier vrai build.
- Le **thème Plymouth** et l'**écran SDDM** peuvent retomber sur leur rendu par défaut en cas d'erreur :
  c'est sans danger (pas d'écran noir), mais à vérifier en VM.
- La **session Wayland** est par défaut ; une session X11 de secours est installée.
- Développé sur Windows 11 / 4 Go de RAM / GPU intégré : le build local est possible mais lent.
  Le build CI (GitHub Actions) est la voie recommandée.

---

## 6. Licence

Code et configuration : **GPL-3.0-or-later** (compatible avec les composants Debian/KDE intégrés).
Les fichiers d'identité visuelle (logo, fond d'écran) : **CC BY-SA 4.0**, attribution à *vraibledard*.
