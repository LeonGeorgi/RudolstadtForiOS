# 0001: Native Oberflächen und gemeinsamer Kotlin-Kern

Status: umgesetzt. Die Plattformgrenzen für den Profilabgleich wurden am
18. November 2026 mit [ADR 0002](0002-firebase-friends.md) und
[ADR 0003](0003-global-friendships.md) abgeglichen.

CloudKit gehört zum [früheren Apple-Profilabgleich](../apple/cloudkit.md).

## Entscheidung

`shared` ist ein KMP-Bibliotheksmodul mit Android-, JVM- und Apple-Targets,
einschließlich Watch-Geräte und Watch-Simulatoren.
`iosApp` enthält das vollständige native Apple-Projekt. SwiftUI,
WatchConnectivity, Betriebssystemdienste, native Formatierung und die bestehenden
Persistenzadapter bleiben in Swift. `androidApp` enthält die native Android-Oberfläche
mit Jetpack Compose und Material 3. Künstlerindex, Filter, Programmaufbereitung und
Planung stammen aus `shared`; Android ergänzt DataStore, WorkManager, Media3 und
MapLibre als native Adapter. Profilabgleich und Freunde verwenden Firebase auf
iOS und Android. Die Abläufe liegen im Kotlin-Package `profile`, SDK-Anbindung und
Speicherung in den jeweiligen Plattformadaptern.

Das Package `festival` enthält die Programmmodelle und ihre Importregeln.
Es benötigt keine anderen Fach-Packages. `discovery` und `planning` lesen
diese Modelle. `preparation` führt sie mit den optionalen Künstlerähnlichkeiten
und Gehzeiten zusammen. Daneben stehen `profile`, `loading` und `news`.
Das Package `presentation` enthält die ViewModels.
`ProfileState` gehört zu `profile`. Das gemeinsame Package `state` stellt mit
`StateCell` und `StateSubscription` die Beobachtung für beide bereit.
ViewModels und Controller erben die typisierte Zustandsbeobachtung von
`StateCell`. SwiftUI bindet die Instanz direkt an `KotlinStateStore`.
Die Controller für Konten und Profile teilen die Behandlung von Abbrüchen
und Fehlern an der Transportgrenze in `FriendsTransport.kt`.
Apple ruft die typisierten Fach-APIs direkt auf. `interop.CoreBridge` bündelt
den Import der API-Antworten sowie das Lesen und Schreiben des normalisierten Caches.
Der Jahrgang wird direkt am `RudolstadtPayload` geprüft. Fachcode importiert keine Interop-Klassen.
Ein zusätzliches Gradle-Modul wird erst bei einer echten
unabhängigen Build- oder Abhängigkeitsgrenze benötigt.

## Werte und Fehler

Künstler (`ProgramArtist`), Veranstaltungen (`ProgramOccurrence`), Bühnen
(`ProgramPlace`), Bereiche (`ProgramArea`) und Tags (`ProgramTag`) leben als
unveränderliche Objekte in `festival`. SwiftUI verwendet diese Objekte direkt.
Swift-Typaliase ändern nur die Namen; Erweiterungen liefern `Identifiable`, native
Formatierung, URL-Werte und Präsentationsprojektionen. Der native Kontext
`FestivalData` ergänzt Apple-Dienste und Darstellungsfähigkeiten. Der Ladezustand
liegt bei den nativen Plattformen. Die frühere Entscheidung für eine vollständige
Swift-Wertmodellhierarchie wird damit ersetzt.

Die Kotlin-Modelle enthalten keine veränderlichen Felder. Anreicherung ersetzt
Objekte durch Kopien und verknüpft anschließend die Veranstaltungsreferenzen mit
den aktualisierten Katalogen. Daher wird ein bereits sichtbares Programm nicht
über geteilte Referenzen verändert. Die Swift-`Sendable`-Konformanzen verlassen
sich auf diesen Vertrag: gemeinsame Listen und Maps werden nach der Konstruktion
nicht verändert.

Quellenkonvertierung und Fachoperationen liefern typisierte Objekte. Der frühere
JSON-Rückweg mit Swift-Decodable-Zwischenmodellen entfällt. JSON bleibt für externe
Quellen und Cache-Dateien. Die Quellen- und Cache-Decoder haben eine explizite
Kotlin-`@Throws`-Grenze; Aufrufer behandeln Vertragsfehler als Ladefehler. Fehler
erzeugen kein leeres Ersatzprogramm und verwerfen keinen bestätigten
persönlichen Zustand. Rohdaten, lokale Profile in UserDefaults und Watch-Snapshots
behalten ihre lesbaren Formate.

IDs werden in Kotlin als `Long` und an der Apple-Grenze als 64-Bit-Werte behandelt.
Rückgaben mit numerischen Schlüsseln werden als typisierte Einträge exportiert:
`NSDictionary` kopiert numerische Schlüssel als `NSNumber` und verliert dabei den
Kotlin-Wrapper. Die Fachmodelle verwenden intern weiterhin normale Kotlin-Maps.

Interne Planungsverfügbarkeit, Übergangsstatus, Musikvorschauwahl sowie
Nachrichtenquelle und -hinweise sind geschlossene Enums. Swift verwendet die
Nachrichtenwerte direkt. Der zusätzliche String-Aktionsinterpreter der
Empfehlungen und doppelte Status-Prioritätstabellen sind entfernt. Die
serialisierten Status- und Vorschauwerte behalten durch explizite Namen ihr
bisheriges Format; Watch-Transportwerte bleiben an der nativen Codable-Grenze.

## Laden und Nebenläufigkeit

Die nativen Stores führen Cache-Ladung, Aktualisierung und gebündelten Fallback
direkt aus. Der frühere `ProgramLoadSession`-Effekt-Interpreter ist entfernt;
seine Ergebnisse wurden nicht durchgängig ausgeführt. Ein bestätigtes Programm
bleibt bei einem fehlgeschlagenen Ersatz erhalten. Archiv- und Experimentquellen
benötigen keinen Netzwerkabruf. Erfolgreiche Downloads bleiben auch bei einem
Cache-Schreibfehler verwendbar. `CachePolicy` legt gemeinsam die Drei-Stunden-Grenze
und bestehenden Dateinamen fest; `HttpPolicy` klassifiziert HTTP-Status.

Auf Android veröffentlicht `AppState` die Ausgabe und ihren Programmzustand
gemeinsam. Der `ProgramLoader` liefert Inhalt, Quelle und Zeitpunkt zusammen.
Der Ladezustand unterscheidet einen Fehler ohne Daten von einem fehlgeschlagenen
Update mit weiterhin sichtbarem Programm. Ein Wechsel bricht die vorherige
Ladung ab. Nach jedem asynchronen Zugriff wird der Abbruch geprüft.

Das gemeinsame Repository führt HTTP-Abrufe und Parsing aus. Apple-Adapter
übernehmen Systempfade, Ressourcen und synchronen Dateizugriff einschließlich
des bestehenden PropertyList-Formats.
`RefreshGeneration` wird ausschließlich im besitzenden Actor verwendet. Der
Native-Provider prüft Abbruch und Generation vor dem Cache-Schreiben. Der
MainActor serialisiert die Aufrufe der gemeinsamen ViewModels. Deren Generationen
verhindern, dass verspätete Ergebnisse einen neueren App-State ersetzen. Der
Native-Provider behält zusätzlich seinen Schutz vor verspäteten Cache-Schreibvorgängen.

Zusätzlich zum unveränderten Rohdatenformat speichert Apple das bereits konvertierte
gemeinsame Programm als abgeleiteten Cache. Das Format `program-v2.plist` speichert
Veranstaltungsbeziehungen normalisiert per ID; Kotlin stellt daraus denselben
geteilten Objektgraphen wieder her. Der vorherige abgeleitete Cache wird bei der
nächsten normalen Cache-Ladung aus den Rohdaten ersetzt. Prüfsummen binden ihn an Rohdaten und
Zusatzdaten; App-Build und Formatversion verhindern die Wiederverwendung veralteter
Konvertierungen. Ein unlesbarer oder unpassender Cache wird aus den Rohdaten neu
erstellt. Sein Alter richtet sich weiterhin nach dem ursprünglichen Download.
Der App-Zustand stellt diesen Cache vor dem ersten SwiftUI-Bild wieder her, auch
wenn er bereits veraltet ist. Aktualisierungen laufen anschließend bei sichtbarem
Programm. Der erste Start mit einem alten Rohdaten-Cache erzeugt den abgeleiteten
Cache einmalig über den bestehenden Ladepfad.

## SwiftUI-Ansichten und Galerie

Ein Feature in `iosApp/Shared/Screens` besitzt seine Bildschirmstruktur, seinen
lokalen Zustand und die zugehörigen Layouts. Es darf auf App-Daten, Navigation
und Kotlin-Typen zugreifen. Xcode übernimmt die Ordnerstruktur für iOS und
macOS. Nur für iOS verfügbare Dateien stehen in den macOS-Target-Ausnahmen.

`Shared/Components` enthält wiederverwendbare SwiftUI-Bausteine. Die
[Galerie](../../tools/ui-preview/README.md#aufbau) kann ausgewählte
Feature-Dateien zusätzlich mit Beispieldaten kompilieren. Eine eigenständig
kompilierbare Variante jedes Screens ist dafür keine Voraussetzung.

## ViewModels und App-State

`presentation` besitzt den veränderlichen Anwendungszustand als unveränderliche
Snapshots in `StateFlow`:

- `RecommendationViewModel` hält empfohlene Event-IDs und den Berechnungszeitpunkt.
  Neue Eingaben entwerten laufende Berechnungen schon während des Debounce.
  Auch eine manuelle Programmaktualisierung löst eine Neuberechnung aus.
  Bis der nächste Plan vorliegt, behält iOS die Merker des letzten Plans im
  optimalen Zeitplan. Android zeigt Änderungen an den Merkern sofort an.
  Beide Plattformen vergleichen dafür nur Merker und Bewertungen.
- Der native Profilstore hält bei lokaler Nutzung den unveränderlichen `ProfileState`.
  Eine Änderung liefert in Kotlin den nächsten Zustand samt Version und ausstehenden
  Änderungen. Bei gesperrten oder wirkungslosen Änderungen bleibt die Instanz erhalten.
  Der separate `FriendProfilesStore` veröffentlicht die Freundesprofile einer Ausgabe
  nur bei Änderungen und benachrichtigt die Watch.
  Für synchronisierte Profile liefert der `OwnProfileController` die Werte und den
  Status zusammen. Apple zeigt Fehler auch vor erfolgreichem Lesen des Journals an,
  übernimmt Profildaten erst nach der Initialisierung und behält die Warnung vor dem
  Bearbeiten bis zum erfolgreichen Abgleich oder lokalen Betrieb bei.
- `NewsViewModel` und `NewsHistoryViewModel`: Inhalt,
  Lade-/Fallbackzustand, parallele Anfragen, Aktualisierungsgrenzen, gelesene und
  bekannte Nachrichten sowie Benachrichtigungsberechtigung auf Inhaltsebene.
- Die Künstlerübersicht hält Suchtext, Gruppenauswahl und Favoritenmodus nativ.
  Der gemeinsame `ProgramArtistIndex` übernimmt Filterung und Sortierung. Android
  verwirft beim Ausgabenwechsel Suchtext und Gruppen, behält aber den Favoritenmodus.
  Auf Apple löscht der Gruppenfilter nur die Gruppenauswahl. Das frühere
  `DiscoveryViewModel` für Eingabefelder entfällt.

SwiftUI liest die aktuellen Kotlin-Snapshots direkt. `KotlinStateStore` verbindet
synchron beobachtete Änderungen mit `objectWillChange`; sein `state`-Getter liest
`current` des ViewModels. Er speichert keinen weiteren State und konvertiert keine
Kopie für die Darstellung. Die vorherige Anbindung über Swift-`RecommendationState`
und veröffentlichte Kopien von News, Profilwerten, Freundesprofilen und Sync-Daten
ist damit ersetzt. Die Fachzustände und Zustandsübergänge bleiben in Kotlin.

Beide Plattformen übergeben die Freundesprofile und den eigenen Profilzustand
direkt an `FriendDiscovery`. Eine Empfehlung enthält den Künstler und pro Person
den ausschlaggebenden Auftritt oder die Bewertung samt Profil. Die Plattformen
liefern die jeweiligen Anzeigenamen und die Sortierung nach Namen. Der Zeitplanfilter
nimmt `RecommendationState` und `ProfileState` direkt entgegen, einschließlich
geteilter Mengen gespeicherter Events und positiv bewerteter Künstler. SwiftUI-
Layout und View-Hierarchie bleiben erhalten; angepasst werden die Datenzugriffe.

Im Firebase-Betrieb liest der native Profilstore die indizierten Selektionen des
`OwnProfileController` direkt. Der lokale `ProfileState` dient nur dem Betrieb
ohne Firebase und der Darstellung vor abgeschlossener Journal-Ladung. Das Journal
ist danach die einzige beschriebene Profilreplik.

Die nativen Persistenzstrukturen lesen bestehende UserDefaults-Formate. Die alten
CloudKit-Systemfelder dienen dabei als opake Bytes für den Import und das
Originalbackup. JSON-Preview-Seeds verwenden dieselben DTOs am Decoder-Eingang und
erzeugen daraus gemeinsame Modelle. Native Dienste erhalten bei Bedarf Swift-IDs,
Dictionaries oder `Date`; diese Werte werden nicht als zweiter UI-State aufbewahrt.

`ProgramRecommendations` verwendet die Konzertdauern aus dem aufbereiteten
Programm und liefert die empfohlenen Event-IDs direkt an `RecommendationViewModel`.
Für Programme ohne Aufbereitung ermittelt `DurationResolver` die fehlenden Dauern.
Die eingebauten `TransferSource`-Implementierungen rechnen in Kotlin. `ScheduleFilter`
leitet den Zeitplan-Zustand direkt für beide Oberflächen ab. Die bestehenden
numerischen Apple-Werte und Android-Schlüssel bleiben am Filter definiert. `PlanFactsCalculator` berechnet die Fakten,
die Apple in sein bestehendes Watch-Transportformat schreibt. Der alte,
ausschließlich noch getestete Swift-Projektor ist entfernt.

Metadaten, Inhalte, Künstlerdetails, Gruppen und Kategorien sind ebenfalls
Typaliase gemeinsamer Werte. `ProgramArtistIndex` filtert und sortiert Künstler.
`FriendDiscovery` wertet die Auftritte und die aktuellen Profilangaben aus.
`ProgramDetailCatalog.friendProfile` ordnet gespeicherte Konzerte und Bewertungen
den Programmobjekten zu. `FriendProfileContent` liefert die vier Profilabschnitte
und berechnet die empfohlenen Bewertungen erst bei Bedarf. Die Plattformen
bestimmen die Reihenfolge und liefern die Namen für die Sortierung.

Beide Apps verwenden `FestivalDefinition` direkt für Metadaten, Ausgabenart, Links
und Schreibrechte. Die [gemeinsame Registrierung](../festival-data.md#festival-integrations)
legt auch Programmformat und Reihenfolge der gebündelten Dateien fest.
Die `programRules` legen Tagesgrenzen, Sprache, Bereiche,
Eintritt und automatische Planung fest.
`RudolstadtContent` besitzt die Zusatzorte und Informationsdefinitionen.
Die gemeinsame Bibliothek benötigt für diese Aufgaben
keine Swift-Servicehierarchie. Native Adapter ergänzen Lokalisierung, Foundation-
Werte, Symbole und geprüfte PDF-/Kartenressourcen.

Zusätzliche Konzertinhalte gehören ausschließlich zum optionalen
`FestivalProgram.eventDetails`-Feature. Auftritte und ihre Metadaten nehmen keine
redaktionellen Konzertinhalte entgegen. Das Vorhandensein des Feature-Blocks
aktiviert die Konzertdetailnavigation; eine leere Inhaltsliste bleibt ein
aktiviertes Feature. Tags und Programmentdeckung sind davon unabhängig.
Der normalisierte Cache migriert frühere Inhalte am Auftritt explizit in diesen
Feature-Block und prüft eindeutige, bestehende Veranstaltungsreferenzen.


Die Nachrichten verwenden `NewsMessage` und den unveränderlichen `NewsState` aus
Kotlin direkt. `NewsService` koordiniert Abruf, Cache und Auslieferungsplanung und
gibt auch bei parallelen Aufrufen denselben `NewsState` zurück. `NewsStore` hält den zuletzt dargestellten Zustand derselben Instanz als Snapshot.
Cache-Löschung setzt nur den Service zurück, bereits angezeigte Inhalte bleiben
bis zur nächsten Aktualisierung erhalten. Der zusätzliche generische Artikelpfad,
dessen Adapter und die Konvertierungen zwischen Artikeln und Nachrichten sind
entfernt. Nur die aktuelle Rudolstadt-Ausgabe bietet Nachrichten an. Android setzt beim
Ausgabenwechsel das Ergebnis zurück. Eine erfolgreich geladene leere Liste behält
ihre Quelle, auch wenn die nächste Aktualisierung scheitert. Ohne ein erstes
Ergebnis erscheint bei einem Fehler kein Quellenhinweis. Baseline,
Vordergrund und Sprache werden vor der nativen Benachrichtigungsübergabe geprüft.

`profile` liefert Änderungswerte, Versionen und Uploadpläne. An der lokalen
Speichergrenze erhält `CachedProfileChangeVersion` das vorhandene Foundation-
Datumsformat. Neue Fachmodelle hängen nicht vom Package `presentation` ab.
`ColorMath` teilt die komplette bisherige OKHSL/OKLab-Konvertierung. Die Referenzwerte
für beide Richtungen stammen aus der vorherigen Swift-Implementierung.

Die ungenutzte Bildfarbextraktion einschließlich Cache, Palette-Modellen und
zugehörigen Tests ist entfernt. Die Künstlerdetailansicht verwendet native
Systemfarben. Die weiterhin für Timeline und Veranstaltungsvorschauen benötigte
OKHSL/OKLab-Konvertierung bleibt im gemeinsamen Kern.

`ProgramTimeline` berechnet das Zeitraster direkt aus den Veranstaltungsdauern.
Beide Apps übergeben nur die von `ProgramSchedule.sections` für den angezeigten
Festivaltag ausgewählten Termine. Für den Tageswechsel bleiben auch Tage ohne
passende Termine in der Navigation erhalten.
Bei fehlender Dauer gelten 60 Minuten. Die gestapelten Apple-Spalten überspringen
Überschneidungen. Die Position jeder Karte ergibt sich aus dem Abstand zum ersten
Beginn des Tages, auch wenn dieser zwischen zwei Rasterlinien liegt. Die frei positionierten Android-Kacheln
behalten alle Veranstaltungen in ihrer ursprünglichen Zeichenreihenfolge.
Beide Clients übergeben dem `ProgramDetailCatalog` das vollständige Programm.
Die Indizes entstehen beim ersten Zugriff und gehören zum jeweiligen Programmstand.
Der Katalog liefert Konflikte,
Bühnentage, initiale Tagesauswahl und nahe Orte. SwiftUI zeichnet diese Ergebnisse;
native numerische Textsortierung wird als Vergleichsfunktion übergeben. Die
bisherigen Berechnungen in Views und die separate Preview-Implementierung sind
ersetzt. Gemeinsame Veranstaltungen behalten beim Anzeigen ihre Objektidentität.

`MediaLinks` interpretiert YouTube-/Apple-Music-Links und kuratierte Vorschauwahl;
`MusicPreviews` parst die Lookup-Antwort und wählt den ersten exakten Treffer.
URL-Syntax, Escaping und Prüfung nativer URL-Werte bleiben Systemadapter. Diese
liefern typisierte URL-Bestandteile beziehungsweise einen Prüfrückruf an Kotlin.
HTTP-Aufrufe und Lookup-Parsing laufen gemeinsam in Kotlin; WebKit und AVPlayer
bleiben nativ. Das Laden einer Musikvorschau
beginnt weiterhin erst auf Wiedergabeanforderung.

`PersonalPlan` und `PlanFreshnessPolicy` berechnen den nächsten Termin, die
Widget-Timeline, Tagespläne und Datenalter. Die Watch bindet das gemeinsame
Framework selbst ein. Swift adaptiert ihre bestehenden Codable-Transportwerte
und die Ergebnis-IDs; WatchConnectivity, Kompression, Dateiaustausch, native
Fehlerdarstellung und WidgetKit bleiben auf Apple. Sommerzeit, die 5-Uhr-Grenze,
unvollständige Pläne und das Beibehalten bestätigter Snapshots bleiben erhalten.

Die ViewModels verwenden Coroutines `StateFlow`, benötigen aber keine
Compose-Oberfläche oder zusätzliche Swift-Interop-Bibliothek. Android kann
`state` sammeln. Der Apple-Adapter liest `current` und registriert einen synchronen
Observer; die Registrierung liefert keinen zusätzlichen Initialwert. Der Besitzer
beendet das Abonnement in `deinit`. Beobachterabmeldung ist auch außerhalb des
UI-Threads sicher. Alle Mutationen und Rückrufe erfolgen auf dem besitzenden
UI-Thread; die Transport- und Plattformadapter führen I/O und asynchrone Tasks aus und melden deren
Ergebnisse mit einer Generation zurück.

Programmzustand, Start-/Vordergrund-Tasks und lokale Anzeigepräferenzen gehören
den nativen Plattformen. Der frühere nur auf Apple verwendete `FestivalViewModel`
mit Effekt-Interpreter und einer parallelen Kontext-ID-Tabelle ist entfernt.
Cache-Alter und HTTP-Status bleiben gemeinsame Regeln. Die nativen Ladeabläufe
schützen bestätigte Daten durch Generationen und Task-Abbruch vor späten Ergebnissen.
SwiftUI liest das kanonische `FestivalData` direkt. Der synchrone Cache bleibt vor
der ersten Darstellung verfügbar. Gespeicherte Filtercodes und die Priorität
bestehender Festivalauswahl-Schlüssel bleiben kompatibel, ohne zusätzliche
Kotlin-ViewModels für UserDefaults-Werte.

## Quellen und Programmaufbereitung

Die fünf Rudolstadt-Endpunkte werden parallel durch `RemoteAPI` über Ktor geladen.
Ktor verwendet Darwin/NSURLSession auf Apple, die Android-/HttpURLConnection-Engine
auf Android und OkHttp auf JVM. Die Android-Engine erhält das bestehende compileSdk 36;
die aktuelle OkHttp-Android-Abhängigkeit würde SDK 37 und einen Toolchain-Umbau verlangen.
Status- und strikte UTF-8-Prüfung sowie Parsing bleiben in derselben Kotlin-Aufrufkette.
Swift erhält direkt `RudolstadtPayload`, News-Modelle oder die ausgewählte Musikvorschau;
es gibt keinen Rückweg der HTTP-Rohdaten über Swift zum Kotlin-Parser.
Kotlin übernimmt die Prüfung stabiler
IDs und das Zählen verworfener oder mehrdeutiger Datensätze. `RudolstadtPayload`
behält den geparsten JSON-Baum. Der native Adapter decodiert keine zweite
API-Modellhierarchie und codiert keine Swift-Modelle für Kotlin zurück. Wiederholtes
Lesen und Schreiben des Rohdaten-Caches erhöht die Verlustzählung nicht.

`ProgramExtras` und die Genre-Taxonomie werden ebenfalls gemeinsam eingelesen.
Der Rohdaten-Cache behält seine Schlüssel und ursprüngliche Download-Zeit;
Prüfsummen verwenden beim Schreiben exakt dieselben Quellbytes. Der abgeleitete
Cache bleibt normalisiert und wird bei einem neuen Build aus den vorhandenen
Rohdaten neu erzeugt. Seine Wiederherstellung benötigt kein API-Parsing.

`ProgramPreparation` erzeugt Tageszuordnungen, Dauern, Musiklinks, Gruppen,
Tag-Regeln, Eintrittskategorien, zusätzliche Orte und Karten-Zuordnungen. Die aufbereiteten Modelle sind die kanonische Quelle für Künstler- und Ortsmetadaten.
Beide Apps verwenden das Ergebnis `PreparedProgram` direkt. Es ergänzt
das Programm um Zusatzlinks, Ähnlichkeiten und Gehzeiten. Gruppen, Bereiche,
Beschreibungen und Eintrittskategorien lesen die Apps direkt am Künstler oder Ort.
Apple sortiert Bühnen und Veranstaltungen vor der Aufbereitung.
Für die Entdeckung zählt auf Apple die erste Verwendung eines Tags,
auf Android die Reihenfolge der gemeinsamen Tag-Regel. Nur frei gelieferte
Programme ohne passenden Kontext benötigen beim Einsetzen noch `bindContext`.
Infoseiten und der Ähnlichkeitskatalog nutzen die gemeinsamen Modelle und deren
Rangfolge. Apple prüft seine optionalen Karten direkt gegen die verfügbaren
Orte und die Koordinatengrenzen im Kern. Ungültige Karten werden als nicht
verfügbar markiert.
Die native Schicht ergänzt Herkunft und Systemdienste. PDFKit-Prüfung, Dateizugriff,
native URL-Auswertung sowie Lokalisierung von Systemtexten bleiben auf Apple.

## Datumsberechnung auf dem Startpfad

Veranstaltungen verwenden ihre gespeicherte `zoneID`. Die nativen Datums-,
Such- und Planungsadapter nehmen keinen zusätzlichen Kalender entgegen, der
wirkungslos überschrieben oder ignoriert würde. Rudolstadt-Hilfen verwenden
explizit den Festivalkalender mit `Europe/Berlin`.


Tageszuordnung, Dauerberechnung, Zeitplanfilter und Empfehlungen arbeiten mit
`ProgramOccurrence`. Festivaltag, Stunde und Startminute werden bei der ersten
Abfrage berechnet. Die Planung merkt sich pro Durchlauf die benötigten Wege je
Richtung, einschließlich fehlender Verbindungen.

IANA-Zeitzonenregeln werden pro Prozess und Kennung wiederverwendet. Auf
Kotlin/Native lädt `TimeZone.of` die Regeln aus dem Dateisystem; ein erneutes
Auflösen pro Veranstaltung und Datumsfeld blockierte die erste Darstellung.
Der Cache veröffentlicht unveränderte Maps atomar, damit gleichzeitige
Berechnungen sichere Zugriffe erhalten. Gespeichert wird die vollständige
Regelmenge, kein fester UTC-Offset; Sommer-/Winterzeit bleibt korrekt.

## Ressourcen und Prüfung

Festivaldaten haben genau eine Quelldatei unter `shared/src/commonMain/resources`.
Xcode referenziert diese Dateien; Android verpackt sie als Java-Ressourcen in der `classes.jar` des AAR.
Sie sind dort über den ClassLoader zugänglich; eine zweite Kopie für den
AssetManager ist nicht notwendig. Die
AAR-Prüfung vergleicht jede enthaltene Ressource byteweise mit der Quelle.

CI prüft gemeinsame Tests auf JVM und Kotlin/Native, Android-Kompilierung und
Ressourcen sowie die Swift-Anbindung. Vertragstests umfassen fehlerhafte Quellen,
64-Bit-IDs, Abbruch, konkurrierende Aktualisierung, Cache-Grenzen und den Erhalt
bestätigter Daten. Versionskatalog, Gradle-Wrapper, JDK-17-Toolchain, ktfmt und
separate Python-Anforderungsdateien beschreiben die verwendeten Werkzeuge.

Ktor ist im Versionskatalog festgelegt und verbindet HTTP-Abruf und Parsing im
gemeinsamen Repository. Swift erhält typisierte Kotlin-Modelle. Ein Abbruch-Token
pro Aufruf beendet bei Swift-Task-Abbruch die Kotlin-Coroutine und ihre parallelen
Teilanfragen; zusätzliche Request-Klassen und ein dauerhafter Coroutine-Scope
sind nicht erforderlich. Injizierte Testtransporte nutzen dasselbe Repository.

Der synchrone Apple-Cache verwendet weiterhin Foundation für Dateien, atomaren
Ersatz und PropertyLists sowie CryptoKit für Prüfsummen. Dateinamen, Rohdaten und
der abgeleitete `program-v2.plist`-Cache bleiben kompatibel. Prüfsumme und
Fallback-Parsing verwenden dieselben einmal eingelesenen Daten. Der Startpfad
erzeugt weder einen HTTP-Client noch einen Coroutine-Scope. Cache-Gültigkeit,
Fallback-Regeln, Serialisierung der Rohdaten und Aktualisierungsschutz bleiben
im gemeinsamen Kern. Die direkte Okio-Cache-Integration wurde entfernt: Bei
weiterhin nativem PropertyList-Format rechtfertigt sie die zusätzliche Apple-Brücke
nicht. Eine spätere gemeinsame Datenbank sollte diese Grenze erneut bewerten.

## Zeitmessungen

Weitere Startzeitmessungen sind auf Benutzerwunsch ausgesetzt. Der vorhandene
`cachedStartupRestorationBenchmark` läuft nur bei explizit gesetztem
`RUDOLSTADT_RUN_STARTUP_BENCHMARKS=1`; normale funktionale Testläufe lassen ihn aus.
Die synchrone Wiederherstellung des vorbereiteten Caches vor der ersten
Darstellung bleibt erhalten. Aus Funktionstests wird keine Kaltstartzeit abgeleitet.
