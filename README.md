# Fleet Manager

Application Android de gestion d'une flotte de véhicules et des bons de carburant. Le conducteur photographie son ticket, l'application en lit les informations sur le téléphone, le conducteur les vérifie, puis le gestionnaire valide ou rejette le plein.

Projet réalisé pour l'examen de Développement mobile (Flutter), Licence 3, Université Iba Der Thiam de Thiès, 2026-2027.

| Écran | Aperçu |
|---|---|
| Tableau de bord | ![Tableau de bord](docs/captures/telephone/tableau_de_bord.png) |
| Vérification du ticket | ![Vérification](docs/captures/17_verification.png) |
| Fiche d'un bon | ![Bon](docs/captures/08_bon_detail.png) |

## Fonctionnalités

- Inscription, connexion, mot de passe oublié, session conservée après fermeture.
- Trois rôles : conducteur, gestionnaire et administrateur, contrôlés dans l'application et sur le serveur.
- Véhicules, conducteurs, stations et affectations avec historique daté.
- Scan des tickets par la caméra ou la galerie, lecture hors ligne avec ML Kit, saisie manuelle toujours possible.
- Contrôles automatiques : montant, réservoir, kilométrage, doublons, carburant compatible.
- Validation ou rejet motivé, avec l'historique complet de chaque bon.
- Tableau de bord : dépenses, litres, bons par statut, consommation en L/100 km, graphiques.
- Fonctionnement hors connexion et synchronisation automatique avec Firebase.

## Lancer le projet

Il faut Flutter 3.44 ou plus récent (développé avec 3.50.4), un JDK 17 et le SDK Android 36.

```bash
flutter pub get
flutter run --dart-define-from-file=config/firebase.json
```

Sans `config/firebase.json`, l'application s'ouvre sur un écran « Firebase n'est pas configuré ».

## Configurer Firebase

Le plan gratuit Spark suffit. Les photos sont compressées sous 700 Ko et rangées dans Firestore, car Firebase Storage exige désormais un compte de facturation.

1. Sur <https://console.firebase.google.com>, créez un projet.
2. **Authentication > Sign-in method** : activez **Adresse e-mail/Mot de passe**.
3. **Firestore Database** : créez une base en mode production.
4. **Paramètres du projet > Vos applications** : ajoutez une application Android avec le nom de paquet `sn.fleetmanager.app`, puis téléchargez `google-services.json`.
5. Créez la configuration locale :

   ```bash
   dart run tool/configurer_firebase.dart chemin/vers/google-services.json
   ```

6. Déployez les règles de sécurité et les index, indispensables à la synchronisation :

   ```bash
   npm install -g firebase-tools
   firebase login
   cd firebase
   firebase deploy --only firestore --project VOTRE_PROJET
   ```

7. Créez le premier administrateur : inscrivez-vous dans l'application, puis, dans la console Firestore, ouvrez `users/<votre identifiant>` et remplacez `role` par `administrateur`. Les rôles suivants s'attribuent dans l'application, menu **Profil > Utilisateurs et rôles**.

`config/firebase.json` et `google-services.json` sont exclus de Git.

## Construire l'APK signé

Créez une clé une seule fois et conservez-la : sans elle, aucune mise à jour n'est possible.

```bash
keytool -genkey -v -keystore android/fleet-manager.jks -keyalg RSA -keysize 2048 -validity 10000 -alias fleet
```

Créez ensuite `android/key.properties`, lui aussi exclu de Git :

```properties
storeFile=fleet-manager.jks
storePassword=VOTRE_MOT_DE_PASSE
keyAlias=fleet
keyPassword=VOTRE_MOT_DE_PASSE
```

Puis lancez la construction :

```bash
flutter build apk --release --split-per-abi --dart-define-from-file=config/firebase.json
```

Les fichiers se trouvent dans `build/app/outputs/flutter-apk/`. La plupart des téléphones utilisent `app-arm64-v8a-release.apk`.

### Avec GitHub, sans rien installer

Le fichier `.github/workflows/construire.yml` analyse le code, lance les tests, essaie les trois tickets avec ML Kit dans un émulateur et construit l'APK à chaque envoi. L'APK se télécharge dans l'onglet **Actions**, section **Artifacts**.

Ajoutez ces secrets dans **Settings > Secrets and variables > Actions** :

| Secret | Contenu |
|---|---|
| `FIREBASE_JSON` | Le contenu de `config/firebase.json` |
| `CLE_BASE64` | Le fichier `fleet-manager.jks` encodé en base64 |
| `CLE_MOT_DE_PASSE` | Le mot de passe de la clé |

## Permissions Android

| Permission | Raison |
|---|---|
| `CAMERA` | Photographier un ticket. Demandée à la première utilisation ; en cas de refus, la galerie et la saisie manuelle restent disponibles. |
| `INTERNET`, `ACCESS_NETWORK_STATE` | Synchroniser et détecter le retour du réseau. |
| Galerie | Aucune permission : le sélecteur d'Android ne transmet que l'image choisie. |

## Tests

```bash
flutter test                                              # règles métier, SQLite, synchronisation, analyse des tickets, écrans
flutter test integration_test/ocr_tickets_test.dart       # trois tickets avec ML Kit, sur téléphone ou émulateur
cd firebase/tests && npm install && npm test              # règles Firestore (Java 25 requis)
```

Les valeurs attendues des tickets figurent uniquement dans `test/donnees/`, jamais dans `lib/`.

## Essayer les trois tickets du sujet

Les images sont dans `integration_test/tickets/`. Copiez-les sur le téléphone.

1. Connectez-vous en gestionnaire, puis **Profil > Charger la démonstration** : elle crée les véhicules et les conducteurs cités sur les tickets.
2. Touchez le bouton orange, puis **Choisir dans la galerie**.
3. Vérifiez les champs et soumettez. Un autre gestionnaire ou un administrateur valide le bon : personne ne valide sa propre saisie.

Ces véhicules étant fictifs, leurs bons s'affichent dans l'onglet **Démonstration** du tableau de bord.

## Organisation du code

```
lib/
  core/          thème, constantes, formats, validation
  models/        entités et énumérations
  database/      schéma SQLite, migrations, stations préchargées, démonstration
  repositories/  droits, règles métier, requêtes, transactions
  services/      session, authentification, synchronisation, images
    ocr/         lecture ML Kit et analyse du ticket
    distant/     échanges avec Firestore
  navigation/    accès selon la session et le rôle
  screens/       un dossier par module
  widgets/       composants réutilisables
test/            tests automatiques
integration_test/ trois tickets avec ML Kit
firebase/        règles, index et tests des règles
docs/            documentation technique et captures
```

La documentation complète se trouve dans [docs/documentation_technique.pdf](docs/documentation_technique.pdf).

## Auteurs

Projet réalisé en binôme, Licence 3 Informatique, Université Iba Der Thiam de Thiès (UFR SET), 2026-2027.

- **Mouhamadou Moustapha Diallo** : connexion et rôles, scan des tickets, Firebase et synchronisation, APK
- **Mohamadou Bassirou Samb** : base SQLite, véhicules, conducteurs et stations, bons de carburant, tableau de bord

Le code, les tests et la documentation ont été produits avec l'assistance de Claude (Anthropic).

## Licences

Police Manrope (SIL Open Font License 1.1) et icônes Lucide (licence ISC), jointes dans `assets/fonts/`.
