# Dépenses cozy

**Une petite app Android pour noter ses dépenses au fil de la journée.**
Un montant, une raison, et c'est noté. Chaque dépense reçoit un smiley qui
fait la tête quand ça coûte cher, et un calendrier montre d'un coup d'œil les
journées tranquilles et les autres.

Tons crème, quelques touches de vert sauge, pas de compte, pas de pub, pas
d'internet : tout reste sur le téléphone.

<p align="center">
  <img src="test/screenshots/jour.png" width="220" alt="L'écran du jour : le total, un smiley et la liste des dépenses">
  <img src="test/screenshots/ajout.png" width="220" alt="Le panneau d'ajout : montant, raison et catégorie devinée">
  <img src="test/screenshots/calendrier_mois.png" width="220" alt="Le calendrier du mois, un smiley par jour">
</p>
<p align="center">
  <img src="test/screenshots/repartition.png" width="220" alt="La répartition des dépenses par catégorie">
  <img src="test/screenshots/abonnements.png" width="220" alt="Les abonnements du mois, à cocher une fois prélevés">
  <img src="test/screenshots/popup_widget.png" width="220" alt="La popup d'ajout ouverte depuis le widget">
</p>

## Ce que fait l'app

- **Ajout en deux secondes** : un pavé numérique, une raison (ou une des
  suggestions), et la catégorie est devinée toute seule (« café » → Café &
  boulangerie, « métro » → Transport…).
- **Un smiley par dépense**, de *Ravi* à *Paniqué* selon le montant. Les
  seuils se règlent : un café et un loyer n'ont pas la même échelle pour tout
  le monde.
- **Le résumé du jour** : le total, le smiley de la journée, une jauge par
  catégorie et la liste des dépenses. Les flèches remontent aux jours
  précédents.
- **Un calendrier** en vue semaine, mois ou année, avec un smiley par jour (ou
  par mois). Toucher un jour affiche ses dépenses.
- **La répartition par catégorie** sur un jour, une semaine ou un mois, avec
  la comparaison à la période d'avant (« 12 % de moins que la semaine
  d'avant »).
- **Un widget d'écran d'accueil** très discret : une pastille avec le smiley
  du jour. Un tap ouvre juste le panneau d'ajout, sans lancer toute l'app.
- **Quatre styles de smileys** au choix : ronds, feuilles, chats ou étoiles.
- **Des catégories qui apprennent** : corriger la catégorie d'une dépense la
  retient pour les prochaines avec la même raison.
- **Des catégories à soi** : en ajouter (« Animaux », « Santé »…), les
  renommer, changer leur couleur ou les supprimer, depuis les Réglages ou
  directement en corrigeant la catégorie d'une dépense.
- **Le suivi des abonnements** : chaque mois, la liste des abonnements en
  cours avec leur prix et une case à cocher une fois prélevés. Cocher ajoute
  la dépense au calendrier, au jour du prélèvement. Quand un prix change,
  l'ancien reste affiché, barré.
- **Un rappel le lendemain d'un prélèvement** : une notification invite à
  vérifier son compte, tant que l'abonnement n'est pas coché.
- **Sauvegarde dans un fichier** : toutes les dépenses, les abonnements et les
  réglages, à
  ranger où l'on veut et à restaurer plus tard, par exemple sur un nouveau
  téléphone.

En euros uniquement, et en français.

## Installer

L'app n'est pas sur le Play Store : elle s'installe à partir d'un fichier APK.

1. Sur le téléphone, ouvrir la page
   **[Dernière version (APK)](https://github.com/X-ynea/daily-expenses-tracker/releases/tag/apk-main)**
   et toucher `depenses-main.apk`.
2. Android demande d'autoriser l'installation depuis le navigateur : accepter
   (c'est le fonctionnement normal pour une app hors Play Store).
3. Ouvrir **Dépenses**.

Il faut Android 7.0 ou plus récent. Les nouvelles versions s'installent
par-dessus l'ancienne, de la même façon, et gardent les dépenses.

### Ajouter le widget

Appui long sur l'écran d'accueil › **Widgets** › **Dépenses** › **Ajout
rapide**, puis poser la pastille où l'on veut.

## Mode d'emploi

- **Ajouter une dépense** : le bouton **+** vert en bas de l'app, ou la
  pastille de l'écran d'accueil. Pour une dépense d'un autre jour, toucher
  « Aujourd'hui » sous le montant.
- **Modifier** : toucher la dépense. **Supprimer** : toucher la dépense,
  puis **Supprimer** à côté d'« Enregistrer » (« Annuler » reste proposé
  quelques secondes).
- **Corriger une catégorie** : toucher son étiquette sur la dépense. En bas
  de la liste, **Nouvelle catégorie** en crée une et y range la dépense.
- **Jour** : le + ajoute au jour affiché, pratique pour rattraper un oubli
  de la veille.
- **Calendrier** : toucher un jour montre ses dépenses en dessous, et le +
  ajoute alors la dépense à ce jour ; en vue année, toucher un mois l'ouvre.
- **Abonnements** : **Ajouter un abonnement** demande son nom, son prix, le
  jour du prélèvement (sur une petite grille de 1 à 31) et sa catégorie.
  La liste montre d'abord ceux qui restent à cocher, puis ceux déjà
  prélevés, chaque groupe par date de prélèvement. La case ronde le marque comme
  prélevé et ajoute la dépense au calendrier ; la décocher la retire.
  Toucher le prix le change : pour le mois en cours, le nouveau prix vaut
  aussi pour les mois suivants, et le mois d'avant garde l'ancien. Toucher
  l'abonnement le modifie ; **Archiver** y marque la fin de l'abonnement (le
  mois affiché est le dernier, les mois cochés restent). Les abonnements
  archivés sont dans **Terminés**, repliable en bas de la page, d'où on peut
  les réactiver ou les supprimer pour de bon. Les flèches passent d'un mois
  à l'autre.
- **Rappels** : le lendemain d'un prélèvement prévu, vers 10 h, une
  notification « Abonnement Netflix — Prélevé hier ? » invite à vérifier son
  compte. Elle ne vient pas si l'abonnement est déjà coché. Toucher la
  notification ouvre le mois concerné. Android demande l'autorisation
  d'afficher des notifications au premier abonnement ajouté.
- **Répartition** : toucher une catégorie déplie ses dépenses.
- **Réglages** (la roue en haut à droite de chaque page) : le style des smileys, et les seuils de chaque humeur pour
  une dépense, le total d'un jour et le total d'un mois. Les catégories :
  toucher une catégorie pour la renommer, changer sa couleur ou la
  supprimer (ses dépenses passent dans « Autre »), et **Ajouter une
  catégorie**. Le nom d'une catégorie sert aussi de mot-clé : une dépense
  « Croquettes animaux » ira d'office dans « Animaux ».
- **Sauvegarder** (dans Réglages) : crée un fichier
  `depenses-sauvegarde-AAAA-MM-JJ.json`, qu'Android propose de ranger dans
  Drive, un mail, les Téléchargements… **Restaurer** choisit un de ces
  fichiers, affiche sa date et son nombre de dépenses, puis remplace toutes
  les données actuelles après confirmation.

## Vos données

- Tout est enregistré **sur le téléphone**, dans une base SQLite privée à
  l'app. Il n'y a ni compte, ni serveur, ni synchronisation, ni statistiques
  d'usage.
- L'app **n'a pas accès à internet** : la version installée ne demande pas
  cette permission. Les rappels d'abonnements sont programmés sur le
  téléphone lui-même ; c'est pour eux que l'app demande d'afficher des
  notifications, et de les reprogrammer après un redémarrage.
- **Désinstaller l'app efface les dépenses.** Pour les garder (changement de
  téléphone, réinstallation), faire une sauvegarde dans Réglages et ranger le
  fichier ailleurs que sur le téléphone. La sauvegarde se fait à la main :
  l'app ne la fait pas toute seule.
- Le fichier de sauvegarde n'est pas chiffré : il contient les dépenses en
  clair, à ranger dans un endroit privé.

## Pour les développeurs

L'app est écrite en [Flutter](https://flutter.dev) (Android uniquement pour
l'instant), avec [Riverpod](https://riverpod.dev) pour l'état et
[Drift](https://drift.simonbinder.eu) pour la base SQLite. Le widget d'écran
d'accueil est un petit bout de Kotlin, relié à l'app par
[home_widget](https://pub.dev/packages/home_widget).

### Lancer et tester

```bash
flutter pub get
flutter test
flutter run
```

Les tests d'interface savent aussi prendre les captures d'écran de ce README
(dans `test/screenshots/`) :

```bash
SCREENSHOTS=1 flutter test --update-goldens
```

Le code Drift généré (`database.g.dart`) est versionné. Après une
modification des tables :

```bash
dart run build_runner build
```

### Organisation du code

```
lib/
├── main.dart                 # points d'entrée : l'app, et la popup du widget
├── app/                      # thème, barre du bas, providers Riverpod
├── core/
│   ├── db/                   # base SQLite (Drift) et données de départ
│   ├── money.dart            # centimes ↔ « 12,50 € », pavé numérique
│   ├── smiley_scale.dart     # montant → humeur, styles, échelles de seuils
│   └── widgets/              # smileys dessinés, jauge, sélecteurs…
└── features/
    ├── expenses/             # dépenses, catégorisation automatique
    ├── today/                # écran du jour
    ├── calendar/             # calendrier semaine / mois / année
    ├── breakdown/            # répartition par catégorie
    ├── subscriptions/        # abonnements du mois, rappels du lendemain
    ├── settings/             # réglages : style des smileys, seuils
    ├── categories/           # ajouter, modifier, supprimer des catégories
    ├── backup/               # sauvegarde et restauration dans un fichier
    ├── home_widget/          # mise à jour de la pastille d'écran d'accueil
    └── quick_add/            # panneau d'ajout, et popup ouverte par le widget
android/app/src/main/kotlin/…
├── QuickAddWidgetProvider.kt # la pastille d'écran d'accueil
└── QuickAddActivity.kt       # fenêtre transparente qui lance la popup
```

Quelques choix :

- Les montants sont stockés **en centimes** (entiers), jamais en décimaux.
- La catégorie est devinée par mots-clés ; les corrections de l'utilisateur
  passent avant (`category_keywords.learned`).
- Les smileys sont **dessinés** (`CustomPainter`), pas des emojis : ils ont
  le même rendu partout et peuvent changer de style.
- La popup du widget est un second point d'entrée Dart (`quickAddMain`) lancé
  dans une activité transparente. Les deux moteurs Flutter partagent la même
  connexion à la base, pour que l'app voie tout de suite les ajouts.
- La base a un numéro de version (`schemaVersion`). La v2 a ajouté les
  tables des abonnements sans toucher aux autres ; `test/migration_test.dart`
  vérifie qu'une base v1 (schéma dans `test/fixtures/schema_v1.sql`) garde
  ses données.
- Les rappels sont des notifications programmées en local
  (`flutter_local_notifications`), reprogrammées à chaque changement des
  abonnements.

### Construire l'APK avec GitHub Actions

À chaque push, [`.github/workflows/apk.yml`](.github/workflows/apk.yml) lance
l'analyse et les tests, construit l'APK et le publie dans une pré-release
**`apk-<branche>`**, toujours à jour avec le dernier commit de la branche.
Quand une branche est supprimée,
[`.github/workflows/cleanup.yml`](.github/workflows/cleanup.yml) supprime sa
pré-release.

Pour que les mises à jour s'installent par-dessus les anciennes, tous les APK
doivent être signés avec la même clé. Dans un fork, ajoutez la vôtre dans
*Settings › Secrets and variables › Actions* :

| Secret | Contenu |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | le fichier keystore, encodé en base64 |
| `ANDROID_KEYSTORE_PASSWORD` | son mot de passe (le même pour la clé) |
| `ANDROID_KEY_ALIAS` | l'alias de la clé |

Sans ces secrets, l'APK est signé avec une clé de debug différente à chaque
construction, et il faut désinstaller l'app (et perdre ses données) avant
chaque mise à jour. Ne mettez jamais la clé dans le dépôt.

## Crédits

- Polices [Nunito](https://fonts.google.com/specimen/Nunito) et
  [Fraunces](https://fonts.google.com/specimen/Fraunces), sous licence SIL
  Open Font License (fichiers et licences dans `assets/fonts/`).
- Logo généré par `tool/make_icon.py` (icône adaptative Android, avec une
  version monochrome).
