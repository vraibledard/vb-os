=============================================================
  VB'S OS  Beta   -   Debian 13 "trixie"   -   KDE Plasma 6
  Cree par vraibledard
=============================================================

Demarrage
---------
  Depuis une cle USB ou un DVD, choisir "VB'S OS Beta" dans le menu.

  Session live
    - Utilisateur : live
    - Mot de passe : live  (necessaire pour l'installation et sudo : "live")

  Le systeme tourne entierement en memoire. Rien n'est ecrit sur le disque
  tant que tu ne lances pas l'installateur.

Installer sur le disque
-----------------------
  Menu applications -> "Installer" (Calamares).
  ATTENTION : l'installation efface le disque choisi. Sauvegarde tes donnees.

  Faire un essai avant :
    - demarrer en live et verifier le Wi-Fi, le son, l'ecran ;
    - installer sur une machine virtuelle ou un disque secondaire.

Sans Wi-Fi au demarrage
-----------------------
  Certaines cartes recentes demandent un firmware absent de l'ISO.
  Brancher un cable Ethernet, puis :
     sudo apt update && sudo apt install firmware-<modele>

Probleme d'affichage
--------------------
  Si la session Wayland ne demarre pas, choisir la session "Plasma (X11)"
  sur l'ecran de connexion (menu en haut a gauche).

Aide
----
  Dans un terminal : vbsos-info
  Documentation du projet : dossier docs/ du depot.

Cette image est une version Beta : elle n'a pas encore ete validee sur
un grand nombre de machines. Signaler les problemes rencontres.
