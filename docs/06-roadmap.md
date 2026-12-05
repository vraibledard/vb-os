# 06 — Feuille de route VB'S OS

## v0.1 « Beta » — squelette (état actuel)

- [x] Architecture et conventions (`01-architecture.md`)
- [x] Configuration live-build (`iso/auto/config`)
- [x] Listes de paquets (5 fichiers)
- [x] Hooks 0100 → 0500
- [x] Palette KDE (`VBSOSBeta.colors`), `kdeglobals`, `kwinrc`
- [x] Paquet de fond d'écran Plasma `VBSOS`
- [x] Thème Plymouth `vbsos` (script)
- [x] SDDM (Breeze + fond), `vbsos-firstrun`
- [x] Branding Calamares `vbsos`
- [x] Scripts de vérification + workflow GitHub Actions
- [x] Logo SVG + script de génération d'assets

**Prochaine action (avant la v0.1 finale)** :
- [ ] Premier build réel sur GitHub Actions et journal du résultat
- [ ] Test de l'ISO en VM : plymouth, SDDM, Plasma, couleurs, fond
- [ ] Test Calamares dans une VM avec disque virtuel
- [ ] Corriger les paquets `[ABSENT]` détectés par `verify-packages.sh`
- [ ] Noter la taille réelle de l'ISO et le temps de build

## v0.2 « Identité complète »

- [ ] Look-and-feel `Plasma/LookAndFeel` `com.vbsos.beta` : splash KSplashQML
      « VB'S OS » (testé en VM, repli sur Breeze si erreur)
- [ ] Branding du menu GRUB/syslinux (fond + entrée « VB'S OS Beta »),
      fourni en `config/bootloaders/` **après** test en VM
- [ ] Écran de connexion SDDM personnalisé (thème QML `vbsos`, pas seulement
      le fond Breeze) après test
- [ ] Logo animé au démarrage (Plymouth, transition d'opacité uniquement)
- [ ] Page « À propos de VB'S OS » (System Settings / `kinfo`)
- [ ] Captures d'écran et README illustré

## v0.3 « Confort d'installation »

- [ ] Icône « Installer VB'S OS » dans le menu applications
- [ ] Partitionnement EFI guidé + avertissement avant effacement
- [ ] Premier démarrage après installation : mêmes couleurs/fond
- [ ] Vérification automatique du firmware Wi-Fi/GPU
- [ ] Rapport de plantage simple (dmesg + journalctl → fichier texte)

## v0.4 « Applications »

- [ ] Sélection d'applications par profil (Débutant / Jeu / Création)
- [ ] Warewa ? non — **Discover + Flatpak** configurés pour installer sans risque
- [ ] Thème GTK cohérent (Breeze-GTK déjà installé, à tester)
- [ ] Polices/pictogrammes manquants repérés par un test VM

## v0.5 « Gaming »

- [ ] Steam + Proton (via Flatpak, non inclus par défaut)
- [ ] Vulkan / Mesa / GameMode
- [ ] Pilotes NVIDIA (optionnel, ISO séparée si besoin)
- [ ] MangoHud / DXVK (optionnel)

## v0.9 « Release candidate »

- [ ] 10 machines testées (Intel/AMD, NVIDIA, Wi-Fi réels)
- [ ] Accessibilité revue (contraste, focus, clavier seul)
- [ ] Documentation utilisateur complète
- [ ] Dépôt de mises à jour (apt) en place

## v1.0 « Stable »

- [ ] ISO signée, sommes de contrôle publiées
- [ ] Mises à jour automatiques
- [ ] Site web + forum
- [ ] Politique de support (au moins 2 ans de mises à jour)

---

## Règles de qualité avant de passer à la version suivante

1. Un build réel **sans erreur** (journal archivé).
2. Test VM du démarrage, du Wi-Fi, du son, de la session Wayland **et** X11.
3. Installation Calamares testée sur disque virtuel, jusqu'au redémarrage.
4. Aucun réglage « cosmétique » qui casse le démarrage.
5. Documentation mise à jour ; les limitations restantes sont écrites noir
   sur blanc (pas de promesse non vérifiée).
