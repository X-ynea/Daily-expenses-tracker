# Dépenses cozy

Petite app Android pour noter ses dépenses au fil de la journée : un montant,
une raison, et un smiley qui fait la tête quand ça coûte cher.
Tons crème, quelques touches de vert sauge.

## Mode d'emploi

- **Ajouter une dépense** : le bouton **+** vert en bas, ou la pastille sur
  l'écran d'accueil. Montant au pavé, raison (ou une suggestion), et c'est
  tout : la catégorie est devinée. Le jour se change en touchant
  « Aujourd'hui » sous le montant.
- **Modifier** : toucher la dépense. **Supprimer** : la glisser vers la
  gauche (« Annuler » pendant quelques secondes).
- **Corriger une catégorie** : toucher son étiquette. Le choix est retenu
  pour les prochaines dépenses avec la même raison.
- **Jour** : le total, le smiley du jour et la jauge par catégorie ; les
  flèches pour les jours d'avant. Le + ajoute au jour affiché.
- **Calendrier** : semaine, mois ou année, un smiley par case ; toucher un
  jour montre ses dépenses, toucher un mois l'ouvre.
- **Répartition** : par catégorie, sur un jour, une semaine ou un mois, avec
  la comparaison à la période d'avant.
- **Réglages** : le style des smileys (ronds, feuilles, chats, étoiles) et
  les seuils de chaque humeur, pour une dépense, un jour et un mois.

## Où en est-on

| Étape | Contenu | État |
|---|---|---|
| 1 | Projet, thème, base de données, ajout rapide, écran du jour avec smileys | ✅ |
| 2 | Toucher pour modifier, glisser pour supprimer (avec Annuler), correction de catégorie (apprise), logo | ✅ |
| 3 | Calendrier semaine / mois / année avec un smiley par case ; toucher un jour affiche ses dépenses en dessous | ✅ |
| 4 | Répartition jour / semaine / mois : jauge par catégorie, comparaison avec la période d'avant, catégories dépliables | ✅ |
| 5 | Réglages : style des smileys (ronds, feuilles, chats, étoiles) et seuils des humeurs pour une dépense, un jour et un mois | ✅ |
| 6 | Widget écran d'accueil : pastille avec le smiley du jour, un tap ouvre la popup d'ajout | ✅ |
| 7 | Finitions : choix du jour d'une dépense, vibrations, messages et calendrier aux couleurs de l'app, version 1.0.0 | ✅ |

## Installer l'APK sur le téléphone

À chaque push, GitHub Actions lance les tests puis construit l'APK.
Il est publié dans la pré-release **`apk-<nom-de-la-branche>`** (onglet
*Releases* du dépôt), toujours à jour avec le dernier commit de la branche.

1. Depuis le téléphone, ouvrir la release de la branche et toucher le `.apk`.
2. Autoriser l'installation depuis le navigateur si Android le demande.
3. Pour que les mises à jour s'installent par-dessus (et gardent les données),
   les APK doivent tous être signés avec la même clé. Elle se configure une
   fois dans *Settings › Secrets and variables › Actions* du dépôt :
   - `ANDROID_KEYSTORE_BASE64` : le fichier `.keystore` encodé en base64 ;
   - `ANDROID_KEYSTORE_PASSWORD` : son mot de passe ;
   - `ANDROID_KEY_ALIAS` : l'alias de la clé.

   Sans ces secrets, l'APK est signé avec une clé de debug différente à chaque
   construction : il faut alors désinstaller l'app avant chaque mise à jour.


### Ajouter le widget

Appui long sur l'écran d'accueil › **Widgets** › **Dépenses** › **Ajout
rapide**, puis le poser où tu veux. La pastille montre le smiley du jour ; un
tap ouvre la popup d'ajout, sans ouvrir l'app.

Côté code : `QuickAddWidgetProvider.kt` (la pastille) ouvre
`QuickAddActivity.kt`, une fenêtre transparente qui lance le point d'entrée
Dart `quickAddMain` (`lib/main.dart`). L'image du smiley est dessinée par
l'app (`lib/features/home_widget/widget_sync.dart`).

## Organisation du code

```
lib/
├── main.dart                 # point d'entrée de l'app
├── app/                      # thème, barre du bas, providers Riverpod
├── core/
│   ├── db/                   # base SQLite (Drift) + données de départ
│   ├── money.dart            # centimes ↔ « 12,50 € », pavé numérique
│   ├── smiley_scale.dart     # montant → humeur
│   └── widgets/              # smiley dessiné, jauge, sélecteur Jour/Semaine/Mois…
└── features/
    ├── expenses/             # dépôt de données, catégorisation, choix de catégorie
    ├── today/                # écran du jour
    ├── calendar/             # calendrier semaine / mois / année
    ├── breakdown/            # répartition par catégorie
    ├── settings/             # réglages : style des smileys, seuils
    ├── home_widget/          # mise à jour de la pastille d'écran d'accueil
    └── quick_add/            # panneau d'ajout, et popup ouverte par le widget
```

- Les montants sont stockés **en centimes** (entiers).
- La catégorie est devinée à partir de mots-clés ; les corrections seront
  apprises (`category_keywords.learned`).
- Le code Drift généré (`database.g.dart`) est versionné. Après une
  modification des tables : `dart run build_runner build`.

## Développer

```bash
flutter pub get
flutter test
flutter run
```

Captures de référence (générées par le test d'interface) :

```bash
SCREENSHOTS=1 flutter test --update-goldens test/app_flow_test.dart
```

Logo : généré par `tool/make_icon.py` (icône adaptative Android, avec version monochrome).

Polices : [Nunito](https://fonts.google.com/specimen/Nunito) et
[Fraunces](https://fonts.google.com/specimen/Fraunces), licence SIL OFL
(fichiers dans `assets/fonts/`).
