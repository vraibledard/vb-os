#!/usr/bin/env bash
# =============================================================================
#  VB'S OS Beta — vérification des paquets Debian 13 (trixie)
# -----------------------------------------------------------------------------
#  À LANCER SUR DEBIAN / UBUNTU (nécessite apt). Inutile/inopérant sur Windows.
#
#  Usage :
#      ./scripts/verify-packages.sh              # liste les manquants
#      ./scripts/verify-packages.sh --update     # apt-get update d'abord
#      ./scripts/verify-packages.sh --network    # mêmes options que --update
#
#  Ne modifie pas le système : lecture seule (apt-cache). Aucune installation.
# =============================================================================

set -uo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT" || exit 2

UPDATE=0
for arg in "$@"; do
  case "$arg" in
    --update|--network) UPDATE=1 ;;
    -h|--help)
      sed -n '2,14p' "${BASH_SOURCE[0]}"
      exit 0
      ;;
  esac
done

if ! command -v apt-cache >/dev/null 2>&1; then
  printf '  [ECHEC] apt-cache introuvable : lancer ce script sur Debian.\n'
  printf '          (depuis Windows, utiliser WSL2 : wsl -d Debian)\n'
  exit 2
fi

if [ "$UPDATE" -eq 1 ]; then
  printf '== apt-get update ==\n'
  if ! apt-get update; then
    printf '  [ECHEC] apt-get update a échoué (réseau ? privilèges ?)\n'
    exit 2
  fi
fi

printf '\n== Vérification des paquets des listes ==\n'

# Catalogue des VRAIS noms de paquets. Indispensable : `apt-cache show`
# réussit aussi sur un nom virtuel (fourni par un autre paquet), alors que
# `apt-get install` le refuse. C'est ce qui a laissé passer
# « plasma-workspace-wayland » et « libkf6screen-bin » le 2026-12-05.
PKGNAMES="$(mktemp)"
trap 'rm -f "$PKGNAMES"' EXIT
apt-cache pkgnames | sort -u > "$PKGNAMES"

declare -A seen=()
MISSING=0
CHECKED=0

for f in iso/config/package-lists/*.list.chroot; do
  [ -f "$f" ] || continue
  printf '\n-- %s --\n' "$f"
  while IFS= read -r line || [ -n "$line" ]; do
    line="$(printf '%s' "$line" | sed 's/[[:space:]]*$//')"
    case "$line" in
      ''|'#'*) continue ;;
    esac
    # On ignore tout ce qui n'est pas une simple nom de paquet
    case "$line" in
      *[!a-z0-9+.-]*) continue ;;
    esac
    [ -n "${seen[$line]:-}" ] && continue
    seen[$line]=1
    CHECKED=$((CHECKED + 1))
    if grep -Fxq -- "$line" "$PKGNAMES"; then
      printf '  [OK]      %s\n' "$line"
    else
      # Nom virtuel ou totalement absent : dans les deux cas apt-get install
      # échouera sur ce nom, donc on compte un problème.
      provider="$(apt-cache show --no-all-versions "$line" 2>/dev/null \
        | sed -n 's/^Package: //p' | head -n 1)"
      if [ -n "$provider" ]; then
        printf '  [VIRTUEL] %s — nom virtuel, fourni par « %s » (non installable sous ce nom)\n' "$line" "$provider"
      else
        printf '  [ABSENT]  %s — introuvable dans les dépôts configurés\n' "$line"
      fi
      MISSING=$((MISSING + 1))
    fi
  done < "$f"
done

printf '\n===========================================================\n'
printf '  %d paquets vérifiés — %d invalides (absent ou nom virtuel)\n' "$CHECKED" "$MISSING"
printf '===========================================================\n'
printf '  Sources Debian configurées sur cette machine :\n'
grep -RhsE '^(deb|URIs:|Suites:|Components:)' /etc/apt/sources.list /etc/apt/sources.list.d/ 2>/dev/null | sed 's/^/    /' | head -n 20
printf '\n  Un paquet signalé peut :\n'
printf '    - ne pas exister dans trixie (renommé/supprimé) -> corriger la liste\n'
printf '    - être un nom VIRTUEL : installer le paquet fournisseur à la place\n'
printf '    - exiger main / contrib / non-free-firmware -> vérifier les dépôts\n'
if [ "$MISSING" -gt 0 ]; then
  printf '\n  -> corriger les listes AVANT de lancer le build.\n'
  exit 1
fi
exit 0
