# Benskin Rush

Jeu mobile 3D de moto-taxi dans les rues de Douala, fait avec Godot 4.7.2 et des modèles générés avec Blender.

## Installer sur Android
Ouvre la page **Releases** du dépôt depuis le téléphone, télécharge `benskin-rush.apk`, ouvre-le et accepte l'installation. Android 7 ou plus récent.

## Installer sur iPhone
Apple refuse toute application non signée. Le fichier `.ipa` fourni doit donc être signé :
- **Gratuit, pour essayer :** [Sideloadly](https://sideloadly.io) sur un PC Windows, avec un identifiant Apple. L'application marche 7 jours, puis il faut la réinstaller. Sur l'iPhone, active le mode développeur (Réglages > Confidentialité et sécurité).
- **Pour TestFlight et l'App Store :** un compte Apple Developer payant. Il faudra alors ajouter ses certificats dans les secrets du dépôt et compléter la fabrication.

## Commandes
| Action | Doigts | Clavier |
|---|---|---|
| Accélérer / freiner | GAZ / Frein | Haut / Bas |
| Diriger | glisser à gauche, ou flèches (Réglages > Direction) | Gauche / Droite |
| Demi-tour | bouton flèche courbée | X |
| Choisir la rue au carrefour | flèches en haut | 1, 2, 3 |
| Klaxon / pause | boutons | Espace / Échap |

Prendre un client : se mettre au bord de la route, de son côté, et lâcher les gaz à sa hauteur. Un client du trottoir d'en face va dans l'autre sens : il faut faire demi-tour.

## Le dépôt
- `jeu/` : projet Godot. `_sim.gd` joue 12 parties sans affichage, `_photo.gd` et `_demi.gd` prennent des captures (ces fichiers `_` ne sont pas dans l'application).
- `art/` : scripts Blender (`bpy`) et son qui fabriquent modèles, textures et moteurs.
- `outils/cle-de-test.keystore` : clé de **test** publique. Pour Google Play, il faut une clé privée, jamais mise dans le dépôt.
- `.github/workflows/fabriquer.yml` : fabrique l'APK et l'IPA à chaque changement du jeu.

Les licences des personnages, sons et surfaces sont dans `CREDITS.txt`.
