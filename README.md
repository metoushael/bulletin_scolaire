# BSchool

Saisie des cotes par cours et édition des bulletins scolaires. Une seule base de code Flutter : application Android, application Windows et version web.

## Fonctions

- Classe et élèves : informations de l'école, liste des élèves (ajout un par un ou en collant une liste)
- Cotes : saisie par cours (périodes et examens), totaux calculés automatiquement
- Bulletins : PDF calqué sur le bulletin officiel de l'école, et export vers le classeur Excel de l'école
- Palmarès : classement et fiche de proclamation
- Réglages : cours activables, sauvegarde et restauration

## Publier une version

```
git add .
git commit -m "Nouvelle version"
git push
git tag v0.4.0
git push origin v0.4.0
```

GitHub Actions compile l'APK, le zip Windows et le zip web, puis les publie dans l'onglet Releases.
Pour compiler sans publier : onglet Actions > « Build et publication » > Run workflow.

Les dossiers `android/`, `windows/` et `web/` sont générés par le workflow ; il n'est pas nécessaire de les versionner.

## Structure

- `lib/models.dart` : données et règles de calcul (totaux, pourcentages, places, appréciations)
- `lib/pdf_service.dart` : bulletin et palmarès en PDF
- `lib/excel_export.dart` : remplissage du classeur Excel de l'école (`assets/modele_bulletin.xlsx`)
- `lib/widgets.dart` et `lib/main.dart` : design system (ambre, albâtre, coins arrondis) et navigation
- `lib/screens/` : les cinq écrans
- `assets/brand/` : icônes et symbole ; `assets/fonts/` : Rubik et Plus Jakarta Sans (licence OFL)
- `icons_android.yaml`, `icons_windows.yaml`, `icons_web.yaml` : génération des icônes pendant le build
