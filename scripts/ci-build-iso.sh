#!/usr/bin/env bash
# =============================================================================
#  VB'S OS Beta — construction de l'ISO (conteneur CI ou Debian 13 / WSL2)
# -----------------------------------------------------------------------------
#  Usage :
#      # dans un conteneur Debian 13 (ce que fait GitHub Actions)
#      docker run --rm --privileged -v "$PWD:/build" -w /build \
#        debian:trixie bash /build/scripts/ci-build-iso.sh
#
#      # sur un Debian 13 (WSL2), en root :
#      sudo ./scripts/ci-build-iso.sh
#
#  Le journal complet est écrit dans ./build.log (artefact CI en cas d'échec).
# =============================================================================

set -euo pipefail

cd "$(dirname "$0")/.."
REPO_ROOT="$(pwd)"
LOG="$REPO_ROOT/build.log"

echo "== VB'S OS Beta — build depuis $REPO_ROOT"

# --- Outils de build --------------------------------------------------------
# live-build ne les « Recommends » que si les recommandations sont activées :
# on les installe explicitement (xorriso, syslinux/isolinux, grub, mtools).
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
	live-build debootstrap ca-certificates \
	squashfs-tools xorriso isolinux syslinux syslinux-common \
	grub-pc-bin grub-efi-amd64-bin mtools dosfstools \
	zstd xz-utils bzip2 file

# --- Dépôts : ajouter contrib + non-free-firmware --------------------------
# L'image debian:trixie ne configure que « main » : sans ces composants, les
# firmwares Wi-Fi/GPU paraissent absents et la vérification est trompeuse.
if [ -f /etc/apt/sources.list.d/debian.sources ]; then
	sed -i -E "s/^Components: .*/Components: main contrib non-free-firmware/" \
		/etc/apt/sources.list.d/debian.sources
	apt-get update
fi

# --- Vérification des paquets (bloquante) ----------------------------------
# Un nom invalide ne se voit qu'à l'étape chroot_install-packages, après
# ~25 min de debootstrap : le build du 2026-12-05 y a perdu un cycle entier
# sur deux noms virtuels. On arrête donc tout de suite.
if ! ./scripts/verify-packages.sh; then
	echo
	echo "================ ECHEC : PAQUETS INVALIDES ================"
	echo "Corriger iso/config/package-lists/ puis relancer le build."
	echo "==========================================================="
	exit 1
fi

echo "== $(lb --version 2>/dev/null | head -n 1 || true)"
df -h . || true

# --- Configuration puis build ----------------------------------------------
cd iso
./auto/config

# `lb build` exécute auto/build (qui lance le vrai build via `lb build noauto`)
# puis s'arrête : on peut donc l'appeler directement, le journal étant capturé
# ici par tee.
: > "$LOG"
echo "== lb build — journal : $LOG"
if ! lb build 2>&1 | tee -a "$LOG"; then
	echo
	echo "================ ECHEC DU BUILD ================"
	tail -n 40 "$LOG"
	echo "================================================"
	exit 1
fi

echo "== Terminé. ISO attendue dans iso/ :"
ls -la ./*.iso 2>/dev/null || { echo "  ATTENTION : aucune ISO produite."; exit 1; }
