# Firebase einrichten und prüfen

Der Profilabgleich verbindet iOS und Android über dasselbe Firebase-Konto. Ohne
Anmeldung bleiben Merker, Bewertungen und Notizen auf dem Gerät. Mit Anmeldung
werden auch private Notizen zwischen den Geräten des Kontos synchronisiert.
Freundschaften sind festivalübergreifend und teilen Merker sowie Bewertungen
mit Symbolen. Die Apps lassen persönliche Notizen privat und bieten keine
Freigabeeinstellungen je Freund an. Einzelheiten stehen in der
[Entscheidung zum Profilabgleich](adr/0002-firebase-friends.md) und der
[Entscheidung zu Freundschaften](adr/0003-global-friendships.md).

CloudKit wurde entfernt. Die Migration übernimmt ausschließlich vorhandene
lokale Profile. Der [historische CloudKit-Hinweis](apple/cloudkit.md) erklärt,
was mit den früheren Daten und Freigaben passiert.

## Firebase-Projekt

Für Entwicklung ist `festival-friends-dev` eingerichtet. In
[.firebaserc](../firebase/.firebaserc) verweist der Alias `dev` auf dieses Projekt
und `auth` auf dessen Hosting-Ziel. Produktion separat konfigurieren.

1. Firestore im Standard-/Native-Modus mit der Datenbank `(default)` in
   Frankfurt (`europe-west3`) einrichten. Die
   [Firestore-Regeln](../firebase/firestore.rules) und
   [Indizes](../firebase/firestore.indexes.json) aus dem Repo verwenden.
   Für Cloud Functions im Entwicklungsprojekt ist der Blaze-Tarif vorgesehen.
   Kostenwarnungen melden Ausgaben, begrenzen sie aber nicht.
2. iOS-App mit Bundle-ID `de.leongeorgi.RudolstadtForiOS` registrieren.
   Für die App-Verknüpfung die Team-ID `RJYK9W2A39` und bei Bedarf die
   App-Store-ID `1629927812` eintragen. Die von Git ausgeschlossene
   `GoogleService-Info.plist` unter `iosApp/iOS/` ablegen. Die Buildphase
   kopiert sie ins Bundle.
3. Android-App mit Paketname `de.leongeorgi.rudolstadt.android` registrieren.
   `google-services.json` unter `androidApp/` ablegen. Das
   Google-Services-Plugin wird mit dieser Datei angewendet. Die SHA-1- und
   SHA-256-Fingerabdrücke der verwendeten Debug-, Release- und gegebenenfalls
   Play-Signatur in Firebase registrieren.
4. Für die passwortlose Anmeldung **E-Mail/Passwort** und darin **E-Mail-Link**
   aktivieren. Die Apps zeigen ein E-Mail-Feld für den Linkversand.
   `festival.leongeorgi.de` und `auth.festival.leongeorgi.de` als Domains
   autorisieren und die Auth-Subdomain über DNS mit Firebase Hosting verbinden.

Weitere Details zur SDK-Einrichtung stehen in den Anleitungen für
[E-Mail-Links auf iOS](https://firebase.google.com/docs/auth/ios/email-link-auth)
und [E-Mail-Links auf Android](https://firebase.google.com/docs/auth/android/email-link-auth).

### Google-Anmeldung

In Firebase Authentication den Google-Anbieter aktivieren, eine Support-Adresse
auswählen und anschließend beide SDK-Konfigurationen aktualisieren. iOS benötigt
`CLIENT_ID` und `REVERSED_CLIENT_ID`. Android benötigt den Web-OAuth-Client
(Typ 3) und den zum Signaturzertifikat passenden Android-Client (Typ 1).
Der Gradle-Schritt erzeugt daraus `default_web_client_id`.
[prepare-firebase.sh](../scripts/ios/prepare-firebase.sh) registriert das
iOS-Rücksprungschema aus der Konfigurationsdatei im Buildverzeichnis.
Bei fehlendem Google-OAuth-Client bleiben die anderen eingerichteten
Anmeldewege nutzbar.

[Firebase-Anleitung für iOS](https://firebase.google.com/docs/auth/ios/google-signin)
und [Android](https://firebase.google.com/docs/auth/android/google-signin).

### Apple Developer

1. Für die App-ID `de.leongeorgi.RudolstadtForiOS` **Sign in with Apple** und
   **Associated Domains** aktivieren und die Signierungsprofile aktualisieren.
2. Die Services ID mit der primären App-ID verbinden. Für Entwicklung wird
   `de.leongeorgi.festivalfriends.firebase.dev` verwendet. Als Domain
   `festival-friends-dev.firebaseapp.com` und als Return URL
   `https://festival-friends-dev.firebaseapp.com/__/auth/handler` eintragen.
   Bei einer anderen Auth-Domain die genaue Redirect-URL des Firebase-Projekts
   verwenden.
3. Einen Sign-in-with-Apple-Schlüssel für die App-ID erstellen. In Firebase
   Authentication unter **Apple** Services ID, Team-ID, Key-ID und den privaten
   Schlüssel eintragen. Die `.p8` gehört in Firebase und die sichere
   Schlüsselverwaltung.
4. Falls Firebase Mail an versteckte Apple-Adressen sendet, Apples Private Email
   Relay für den Absender konfigurieren.

[Firebase-Anleitung für iOS](https://firebase.google.com/docs/auth/ios/apple)
und [Android](https://firebase.google.com/docs/auth/android/apple).

## Interne iOS-TestFlight-Builds

Der Workflow [iOS TestFlight](../.github/workflows/ios-testflight.yml) archiviert
die native iOS-App mit Watch-App und Widget auf einem macOS-Runner mit JDK 17
und lädt das signierte Archiv ausschließlich für interne TestFlight-Tests hoch.
Er läuft bei relevanten Änderungen auf `master` oder manuell über
[Actions → iOS TestFlight](https://github.com/LeonGeorgi/RudolstadtForiOS/actions/workflows/ios-testflight.yml).
Er veröffentlicht keine App-Store-Version.

In GitHub unter Settings → Environments die Umgebung `testflight` anlegen,
Deployments auf `master` beschränken und folgende Environment Secrets setzen:

- `ASC_KEY_ID`: Key ID eines App Store Connect Team API Keys.
- `ASC_ISSUER_ID`: Issuer ID.
- `ASC_PRIVATE_KEY`: vollständiger Inhalt der zugehörigen `.p8`-Datei.
  Cloud-verwaltete Signierung benötigt die entsprechende Berechtigung
  (bei Team Keys standardmäßig Admin). Der Schlüssel hat teamweiten Zugriff.
- `FIREBASE_GOOGLE_SERVICE_INFO_PLIST`: vollständiger XML-Inhalt der oben
  beschriebenen iOS-Konfiguration des gewünschten Firebase-Projekts.
  Ohne diese Datei bricht der Workflow vor dem Archivieren ab, damit keine
  TestFlight-Version ohne Anmeldung und Profilabgleich ausgeliefert wird.

Schlüssel und Firebase-Datei niemals einchecken. In App Store Connect die
interne Testgruppe mit automatischer Build-Verteilung konfigurieren.
Nach dem Upload muss Apple den Build verarbeiten; offene Export-Compliance-
Angaben sind in App Store Connect zu erledigen. Interne TestFlight-Builds
können nicht zur öffentlichen Veröffentlichung eingereicht werden.

### Dienstkonto für Schlüsselanmeldung

Die Functions signieren Firebase Custom Tokens mit ihrer Laufzeitidentität.
Dafür die IAM Credentials API aktivieren und dieser Identität die Berechtigung zum
Signieren geben. Im Entwicklungsprojekt wird `roles/iam.serviceAccountTokenCreator`
auf dem betreffenden Dienstkonto selbst verwendet.
[Firebase-Anleitung zu Custom Tokens](https://firebase.google.com/docs/auth/admin/create-custom-tokens).

## Backend lokal testen und gezielt bereitstellen

Die gemeinsamen Controller-Tests im Repo-Stamm starten.

```sh
./gradlew :shared:jvmTest \
  --tests de.leongeorgi.rudolstadt.FriendsControllerTests \
  --tests de.leongeorgi.rudolstadt.FriendSharingTests \
  --tests de.leongeorgi.rudolstadt.OwnProfileControllerTests \
  --tests de.leongeorgi.rudolstadt.AccountKeyControllerTests \
  --tests de.leongeorgi.rudolstadt.AccountDeletionControllerTests
```

Die Backend-Tests in `firebase/functions` mit Node 22 und Java 21 starten.

```sh
npm ci
npm test
npm run test:emulator
```

Die Integrationstests verwenden das lokale Projekt `demo-rudolstadt` und prüfen
Firebase Auth, Functions und Firestore-Regeln mit Testkonten. Änderungen an den
Zugriffsregeln im Emulator prüfen. Die Befehle stehen im
[Firebase-Paket](../firebase/functions/package.json).

Für eine Bereitstellung im Entwicklungsprojekt die angemeldete CLI im
Verzeichnis `firebase` aufrufen.

```sh
./functions/node_modules/.bin/firebase deploy --project dev --only firestore:rules,firestore:indexes,functions:friends
```

Regeln, Gruppenindex und Functions gemeinsam aktualisieren, wenn sich
Datenmodell oder Kontolöschung ändern. Die Löschsperre betrifft sämtliche
Schreibwege. Für Löschtrigger und Wiederholung benötigt das Projekt Eventarc
und Cloud Scheduler. Die Laufzeit, Region und Limits stehen in
[firebase.json](../firebase/firebase.json) und
[index.js](../firebase/functions/src/index.js). Die optionale lokale
`functions/.env.festival-friends-dev` benötigt keine Ausgabe-Whitelist.

Bei Neueinrichtung kann die vorhandene Aufräumregel für Function-Build-Images
in `europe-west3` mit einem Tag Aufbewahrung so gesetzt werden:

```sh
./functions/node_modules/.bin/firebase functions:artifacts:setpolicy --project dev --location europe-west3 --days 1 --force
```

Vor einem Produktionsstart App Check sowie die Missbrauchs- und Kostengrenzen
vervollständigen und im Zielprojekt testen.

## Anmelde- und Einladungslinks

Die Auth-Subdomain ist für E-Mail-Links zuständig. Aus `firebase` lassen sich
deren [Hosting-Dateien](../firebase/auth-hosting/) separat bereitstellen.

```sh
./functions/node_modules/.bin/firebase deploy --project dev --only hosting:auth
```

`appAssociation: AUTO` erzeugt die App-Zuordnungen aus der Firebase-Registrierung.
Für Gerätetests die Apple-Team-ID und Android-Zertifikate anhand der ausgelieferten
AASA- und Digital-Asset-Links-Dateien prüfen. iOS registriert die Auth-Subdomain
als Associated Domain. Android registriert einen Intent-Filter für
`/__/auth/links`. Firebase bedient die reservierten `/__/auth/`-Pfade.

Freundeseinladungen laufen über die Festival-Website:

```text
https://festival.leongeorgi.de/rudolstadt/friends?v=2&token=<TOKEN>
```

Die [Website-Anleitung](../website/README.md) beschreibt die Veröffentlichung.
Für diesen Pfad müssen die [Apple-App-Zuordnung](../website/.well-known/apple-app-site-association)
und die [Android-App-Zuordnung](../website/.well-known/assetlinks.json) zur
verwendeten Signatur passen. Die Website vermittelt den Sprung zur App. Die
Vorschau und Annahme laufen nach Anmeldung und Profileinrichtung in der App.

Unter **Freunde** kann man im Plus-Menü einen QR-Code und teilbaren Link erstellen
oder einen QR-Code scannen. Ein Link gilt sieben Tage, ist einmal verwendbar und
wird durch eine neue Einladung ersetzt. Die Vorschau zeigt den Einladenden und
die geteilten Kategorien. Erst nach Bestätigung entsteht die Freundschaft.
Einladungen bleiben während der Anmeldung im Arbeitsspeicher. Nach einem
Prozessneustart den ursprünglichen Link erneut öffnen.

## Eigenes Profil und lokale Übernahme

Die privaten Datensätze liegen unter
`users/{uid}/profileEditions/{edition}/records`. `profile` enthält Name und
OKHSL-Farbton. `event:{id}`, `rating:{id}` und `note:{id}` enthalten Merker,
Bewertung mit Symbol beziehungsweise Notiztext oder eine Löschmarkierung.
`syncOwnProfile` prüft Kontobindung, Ausgabenkennung und Felder und wählt die
Version je Datensatz. Fehlende Dokumente sind keine Löschungen.
`noteVersions` enthält private Notizversionen und bleibt dem Eigentümer
vorbehalten. Die Regeln erlauben keine direkten Client-Schreibzugriffe.

Für Freundschaftsdaten gelten die [Zugriffsgrenzen aus ADR 0003](adr/0003-global-friendships.md#server-und-zugriffsgrenzen).
Neue Einladungen verwenden ausschließlich `{ savedEvents: true, ratings: true,
notes: false }`. Die Bearbeitung einzelner Freigaben und der Endpunkt
`updateFriendSharing` sind entfernt. Private Notizen samt Verlauf bleiben im
Backend für Freunde gesperrt, auch bei historischen Notizfreigaben. Bestehende
Einschränkungen für Konzertmarkierungen und Bewertungen bleiben wirksam.
Ein Widerruf sperrt weitere Serverzugriffe und entfernt die Inhalte in der App,
sobald das Gerät den Widerruf empfängt.

Vor dem ersten Netzwerkschreiben sichert die App Originaldaten und ausstehende
Änderungen. iOS speichert das Journal pro Jahr unter
`firebase-own-profile-<Jahr>-v1` und sichert den ursprünglichen Cache mit dem
Suffix `-legacy-backup`. Android persistiert das Journal pro Ausgabe in
`ownProfileSync`. Die früheren Profilcaches dienen nur noch dem Import; aktuelle
Werte werden ausschließlich im Journal gespeichert. Diese Sicherungen
bei der Fehlersuche erhalten. Die erste Anmeldung bindet die lokalen Altdaten an
das Konto. Andere Konten verwenden getrennte Repliken. Der Abgleich wiederholt
ausstehende Änderungen nach Neustart oder Wiederverbindung. Die Übernahme ist
nach Serverbestätigung der ausstehenden Importdaten abgeschlossen.

## Zugangsschlüssel und Kontolöschung

Ein **anonymes Konto** wird als eigenständiges Firebase-Konto mit Zugangsschlüssel
eingerichtet. Apple-, Google- und E-Mail-Konten bleiben an ihre Anmeldeart
gebunden. Anbieter lassen sich in der App nicht verknüpfen. Der Schlüssel besteht
aus 160 Zufallsbits, erscheint einmalig als Text und QR-Code und gehört in einen
Passwortmanager. Ein angemeldetes Schlüsselkonto kann ihn ersetzen. Die UID und
das Profil bleiben dabei erhalten. Ein ersetzter Schlüssel erlaubt keine neue
Anmeldung. Bestehende Sitzungen bleiben angemeldet.

[account-keys.js](../firebase/functions/src/account-keys.js) implementiert
`createKeyAccount`, `signInWithAccountKey`, `accountKeyStatus` und
`replaceAccountKey`. Der Server speichert Hashes und Versionsmetadaten ohne
Klartextschlüssel. Die Regeln sperren direkten Clientzugriff auf die
Credential-Dokumente.

**Konto löschen** bewahrt das eigene Profil und ausstehende Änderungen lokal.
Die App speichert zuerst einen wiederaufnehmbaren Löschauftrag und stoppt den
Abgleich. Apple-Konten bestätigen vor dem Löschen dieselbe Identität erneut,
damit der native Adapter die Apple-Autorisierung widerrufen kann.
Der Server sperrt weitere Lese- und Schreibzugriffe und entfernt Firebase Auth,
Profil- und Notizdaten, Freundschaften, Einladungen und Schlüsselzuordnungen.
[account-deletion.js](../firebase/functions/src/account-deletion.js) definiert
den Löschaufruf, den Statusaufruf, den Firestore-Trigger und die automatische
Wiederholung. Der technische Sperrdatensatz bleibt mindestens zwei Stunden
bestehen, damit zuvor ausgestellte Tokens keine Daten wiederherstellen.

## Gespeicherte Testnutzer

Für Gerätetests im Dev-Projekt stellt das
[Seed-Skript](../firebase/functions/scripts/seed-test-users.mjs) neun markierte
Testkonten bereit. Das Demokonto Alex hat acht bestehende Freundschaften.
Voraussetzungen sind die installierten `firebase/functions`-Abhängigkeiten und
die lokale Android-SDK-Konfiguration des Entwicklungsprojekts. Die Befehle
laufen im Repo-Stamm.

```sh
node firebase/functions/scripts/seed-test-users.mjs
node firebase/functions/scripts/seed-test-users.mjs --refresh-invites
```

Der erste Aufruf setzt bei Bedarf die Vorbereitung fort. Die zweite Variante
erneuert Einladungen und lässt die vorbereiteten Profile bestehen.
Die Dateien mit Zugangsdaten, Einladungen und dem wiederaufnehmbaren Zustand
liegen unter `firebase/.local/` und sind von Git ausgeschlossen. Für Alex ist
`festival-demo.txt` der Einstieg, für einzelne Konten `test-users.txt`.
Diese Dateien lokal halten.

## Manuelle Abnahme auf zwei Geräten

- **Eigenes Profil:** Mit demselben Testkonto auf iOS und Android anmelden. Einen
  vorhandenen Merker und eine Notiz aus dem lokalen Profil übernehmen und den
  Abgleich auf dem zweiten Gerät prüfen. Zwei verschiedene Änderungen offline
  vornehmen, die Apps neu starten und wieder verbinden. Eine gelöschte Notiz
  darf durch ein noch offline gewesenes Gerät nicht wieder auftauchen. Nach
  Kontowechsel prüfen, dass das zweite Konto keine privaten Werte übernimmt.
- **Freunde:** Verschiedene Testkonten verwenden. Link und QR-Code öffnen,
  Vorschau und ausdrückliche Annahme prüfen. Merker und Bewertungen für mehrere
  Rudolstadt-Ausgaben vergleichen, dann die Freundschaft beenden. Die App soll
  den Widerruf bei der nächsten Verbindung umsetzen. Abgelaufene und bereits
  verwendete Einladungen gehören ebenfalls in die Prüfung.
- **Zugangsschlüssel und Löschung:** Mit einem eigenen Testkonto Schlüsselerstellung
  und Wechsel prüfen. Konto löschen, nach einem Neustart das lokale Profil
  kontrollieren und gegebenenfalls die Löschung fortsetzen.

## Historische Abnahmen vom 4. und 5. November 2026

Die damaligen Prüfungen umfassten gemeinsame Controller-Tests, Firebase-
Emulatortests und gezielte Entwicklungsprojektläufe für Sync, Schlüssel,
Freundschaften und Kontolöschung. Die
[Aufnahmen der Freundesoberflächen](../design/implementation-friends-native-2026-11-05/index.html)
und der [iOS-Kontoabgleich](../design/implementation-account-ios-2026-11-05/)
zeigen den damaligen UI-Stand. Für eine aktuelle Abnahme gelten die Testabläufe
oben.
