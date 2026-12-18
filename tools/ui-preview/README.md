# Komponenten-Galerie

Für schnelle Vergleiche mit iOS gibt es jetzt den festen
[iOS-Vorschauhost](../ui-preview-ios/README.md). Er verwendet denselben Katalog
als echte iOS-App auf dem Mac, mit interaktiver Bereichsauswahl oder PNG-Export:

```sh
./tools/ui-preview-ios/render.py --live
./tools/ui-preview-ios/render.py --only stage-detail
```

Die Galerie rendert die echten SwiftUI-Komponenten direkt auf dem Mac. App und
Renderer verwenden dieselben SwiftUI-Dateien aus `Components` und den Features in
`iosApp/Shared/Screens/`.
Beispieldaten und die Anordnung der Ansichten liegen ausschließlich hier im
Entwicklungswerkzeug. Der Renderer benötigt macOS 13+, Python 3 und Xcode mit
installierten Command Line Tools.

## Benutzung

Im Repository ausführen:

```sh
./tools/ui-preview/render.py
```

Die PNGs, Messwerte (`manifest.json`) und die Übersicht (`index.html`) erscheinen
unter `artifacts/ui-preview/`. Die HTML-Datei öffnen und nach einem weiteren
Renderlauf neu laden. Die Navigation springt zu den Komponentenbereichen; ein
Klick auf ein Bild öffnet die volle Auflösung. Aktuell gibt es 172 Übersichten
mit festen Beispielzuständen, jeweils in heller und dunkler Darstellung.

Für einen kleineren Ausschnitt oder ein anderes Ausgabeverzeichnis:

```sh
./tools/ui-preview/render.py --only schedule
./tools/ui-preview/render.py --only schedule-standard
./tools/ui-preview/render.py --only profiles
./tools/ui-preview/render.py --only recommendations
./tools/ui-preview/render.py --only friends-recommendations
./tools/ui-preview/render.py --only artist-detail
./tools/ui-preview/render.py --only stage-detail
./tools/ui-preview/render.py --only plan
./tools/ui-preview/render.py --only media-audio
./tools/ui-preview/render.py --only details-notes
./tools/ui-preview/render.py --only ratings --scale 3 --output /tmp/rudolstadt-ratings
```

Der erste Lauf bereitet Compiler-Module und Grafikressourcen vor. Danach werden
Swift-Dateien inkrementell bei Änderungen neu kompiliert; unveränderte
Objektdateien bleiben erhalten. Die ausgewählten PNGs werden bei jedem Aufruf neu gerendert. Für kurze Zyklen
einen Bereich mit `--only` auswählen; die vollständige Galerie enthält deutlich
mehr Renderarbeit. `manifest.json` enthält auch die Renderzeit jeder Seite.
Builddateien liegen separat unter
`/tmp/RudolstadtUIComponents-<Benutzer-ID>/`, niemals in Xcodes normalem
DerivedData-Verzeichnis. Gleichzeitige Aufrufe verwenden eine gemeinsame
Buildsperre. Die Ausgabe unter `artifacts/` ist in Git ignoriert.

## Aufbau

- `iosApp/Shared/Components/`: reine Darstellung, ohne App-Zustand, Navigation,
  Datenzugriff oder Kotlin-Abhängigkeit. Die Screens verwenden diese Bausteine
  direkt oder über kleine Adapter für Modelle, Formatierung, Berechtigungen,
  Einstellungen und Aktionen. Beispielsweise ergänzt `ScheduleTimelineEventCell`
  Navigation, Kontextmenü und die vollständige VoiceOver-Beschreibung.
- `ScheduleFixtures.swift`: feste Beispieldaten für die Galerie. Die Beispiel-
  Farbwerte sind festgehaltene Palettenwerte; die Daten- und Farbaufbereitung der
  App wird hier nicht ausgeführt.
- `ComponentGallery.swift`, `AppComponentGallery.swift`,
  `ExtendedComponentGallery.swift`, `FriendRecommendationsGallery.swift` und
  `ArtistDetailGallery.swift` und `StageDetailGallery.swift`: registrieren benannte
  Seiten mit festen Größen und Zustandsmatrizen. Die zusätzlichen Beispieldaten
  bleiben im Werkzeug und werden nicht in die App eingebaut.
- `RenderComponents.swift`: erzeugt PNGs mit SwiftUIs `ImageRenderer`. Der komplette
  Empfehlungsbereich wird in einer außerhalb des sichtbaren Bildschirms liegenden
  `NSHostingView` gerendert, damit das echte Lazy-Karussell seinen Inhalt aufbaut.
  Fenster und Host existieren nur während der Aufnahme und werden danach geschlossen.
- `render.py`: baut nur Komponenten und Galerie, bereitet deren echte
  Grafikressourcen vor und erzeugt den HTML-Index. Es extrahiert oder verändert
  keinen App-Quellcode.

## Quellcode-Ordner

Die Galerie übernimmt `iosApp/Shared/Components/` rekursiv. Für die Darstellung
eines Features bindet `app_sources()` in `render.py` zusätzlich die ausgewählten
Originaldateien unter `Screens/` ein. Beide Hosts nutzen dieselbe Auswahl.
Beispieldaten und die Umgebung für die Galerie gehören ins Werkzeug.

| Ordner | Inhalt |
| --- | --- |
| `Appearance/` | Gemeinsame App-Farben, Hex-Farbkonvertierung und Akzentfarben-Umgebung |
| `Artists/` | Geteilte Bildzustände und Platzhalter |
| `Screens/Artist/Detail/Layout/` | Künstlerdetailseite einschließlich Notizen und Medienlinks |
| `Screens/Artist/Overview/` | Künstlerliste und Raster mit Filtern und Leerzuständen |
| `Details/` | Detail-Header, Überblendung und Tags |
| `Friends/` | Profil-Badges, Aktivitäten, Gruppen, Profilzeile, Abschnittslabel und Raster der Freundesempfehlungen |
| `Lists/` | Gemeinsames Zeilenlayout und Sync-Statuszeile |
| `Media/` | Audio- und Video-Darstellung |
| `Screens/News/` | Meldungsliste, Newszeile und Artikellayout |
| `Places/` | Bühnen-Badge für Zeitplan, Ortsliste und Detailseite |
| `Screens/Location/` | Gruppierte Ortsliste mit Suche und Lageplan |
| `Screens/Stage/` | Bühnendetailseite mit Kartenrahmen, Köpfen, Tagesauswahl und Listen |
| `Program/` | Konzertvorschau für Kontextmenüs |
| `Ratings/` | Bewertungs-Grafiken, Palette und Bewertungsanzeige |
| `Recommendations/` | Empfehlungskarten, Artwork und kompletter Empfehlungsbereich |
| `Schedule/` | Zeit-Badge und Merken-Symbol |
| `Screens/Schedule/` | Tagesauswahl, Konzertliste, Zeitraster, Konzertkacheln und persönlicher Plan |

Der App-Adapter steht separat in
`iosApp/Shared/Screens/Friends/FriendsRecommendationsSection.swift`.
`FriendsInsightRows.swift` enthält die übrigen Freunde-Zeilen und Kartenadapter.

## Enthaltene Bereiche

| Filter | Produktionskomponenten und Beispiele |
| --- | --- |
| `schedule` | Konzertkacheln: normale, schmale, flache und kombinierte Größen; Detailstufen |
| `program-schedule` | Programmliste mit Tages-Tabs oder Titelmenü, leerem Tag und großer Schrift |
| `program-timeline` | Zeitraster mit Bühnenköpfen, fester Uhrzeit, drei Zoomstufen und leerem Tag |
| `personal-plan` | Tagesplan mit Konzerten, Wegen, Konflikten, unbekannten Zeiten, leerem Tag und großer Schrift |
| `event-context` | Konzertvorschau mit und ohne Notiz und Freundesaktivität sowie mit großer Schrift |
| `tabs` | Native Tagesauswahl in heller/dunkler Darstellung, schmal und mit großer Schrift |
| `ratings` | Bewertungs-Grafiken, Palette mit 0–3 Herzen und alternativen Markierungen, kompakte und Accessibility-Layouts, schreibgeschützte Anzeige |
| `badges` | Zeit-Badges mit unbekanntem Tag/Zeit; Bühnenzahlen und Ortssymbole |
| `profiles` | Avatare, vollständige Merken-/Bewertungsgruppen, adaptive gemischte Aktivitäten, Überlappung und Überlaufzähler |
| `lists` | Gemeinsame Künstler-/Veranstaltungszeilen, lange Texte, schmale Breiten, Accessibility-Layout, Profil- und Ortszeilen |
| `artists` | Bildbereich und Beschriftung im Raster; Bewertungen und Freunde |
| `images` | Echte Platzhalter und ruhiger Ladezustand |
| `details` | Tags, Notizzettel, Beschreibung, Header und statische Scroll-Zustände |
| `news-rows`, `news-list`, `news-article` | Newszeilen, Meldungsliste und Artikeldetail |
| `states` | Leerzustände der Künstlerübersicht |
| `sections` | Abschnittslinks und Synchronisationsstatus |
| `controls` | Merken-Symbol in beiden Zuständen und verschiedenen Ausrichtungen |
| `recommendations` | Empfehlungskarten und Kacheln in drei Breiten, lange Namen, viele Freunde, Artwork und Farb-Fallback |
| `friends-recommendations` | Kompletter Bereich mit Überschrift, Karussell und Leerzustand: leer, eine/viele Empfehlungen, lange Namen, Accessibility |
| `friends-together` | „Was deinen Freunden gefällt“ mit Empfehlungen, Leerzustand und großer Schrift |
| `artist-detail` | Komplette Künstlerdetailseite: randloses Bild, schmal/breit, zwei Spalten, wenig Höhe, Accessibility, schreibgeschützt und wenige Angaben |
| `stage-detail` | Komplette Bühnendetailseite: Kartenkopf, Größen, fehlender Standort, Kartenfehler, Konzerte, Tagesauswahl, nahe Bühnen sowie Karten-Sheet mit offenen/geschlossenen Ortsinfos |
| `locations` | Ortsliste mit Gruppen, Lageplan, Suchtreffern, leerer Suche und großer Schrift |
| `plan` | Timeline-Sequenz mit Konzert, Fußweg, Pause, Konflikt und Empfehlung; enge Breiten und lange Texte |
| `media` | Audio-Steuerung mit Wiedergabestatus und Fortschritt; Video-Vorschaubild, Platzhalter und Fehleransicht |

Die Galerie übernimmt Bilder und die Handschrift aus den App-Ressourcen. Für
Imagesets mit ausschließlich einer 3×-Datei trägt das Werkzeug diese Datei im
generierten Mac-Katalog als 2×-Variante ein. Nur Metadaten im Buildcache ändern
sich; Originaldateien und App-Katalog bleiben unverändert.
Der Renderer übernimmt alle Colorsets aus `Shared/Colors.xcassets` automatisch
und unverändert, einschließlich ihrer Hell-/Dunkelvarianten. `FestivalAppearance`
stellt App und Galerie dieselben benannten Farben und `festivalAccentColor`
bereit. Allgemeine Akzentfarben in den Beispielen verwenden `.rudolstadt`.
Die normale Hochformatansicht
enthält vier Link-Buttons; die vollständige Ansicht ergänzt Spotify und zeigt
damit auch den Umbruch. Weitere Festivals können eine eigene Akzentfarbe liefern;
die Galerie verwendet ausdrücklich die Standardfarbe und lädt keine Metadaten.

`ArtistDetailTheme`, `ArtistDetailLinkButton` und `AudioPreviewButton` werden
ebenfalls von App und Galerie aus denselben Quelldateien kompiliert. Die Galerie
übergibt nur Inhalte, Zustände und inerte Aktionen. Sie definiert keine eigenen
Link-Button-Stile oder Kopien der Theme-Deckkräfte. Der gemeinsame Link-Button
unterdrückt auf macOS zusätzliches AppKit-Chrome; iOS behält seinen bisherigen
Button-Stil. Akzentfarbe und Theme können über dieselben SwiftUI-Umgebungen wie
in der App überschrieben werden.

Die Empfehlungskarten verwenden den App-Platzhalter und ein ausdrücklich
synthetisches Farbmotiv mit fest vorbereiteten Paletten. Bildanalyse, Medienabruf
und Wiedergabe bleiben in den App-Adaptern. Die schreibgeschützte Bewertung zeigt
dieselbe Anzeige wie die App; eine Bewertungspalette wird dort nicht geöffnet.


## Pilot für einen vollständigen Bereich

`FriendRecommendationsContent` setzt Header, Leerzustand und Karussell zusammen.
Es erhält eine vorbereitete Liste identifizierbarer Einträge, einen Leertext und
View-Builder für den Header sowie die Karten. Diese Builder erlauben dem
App-Adapter, echte `NavigationLink`s, Bildladen und Bildübergänge beizubehalten;
die Bibliothek kennt weder Festivalmodelle noch Navigationsrouten.

`FriendsRecommendationsSection` in `Screens/Friends/FriendsRecommendationsSection.swift` bereitet die
Empfehlungen aus dem bestehenden `FriendRecommendationContext` vor. Der
Firebase-Screen bindet nur noch diesen Adapter ein. Die Breitenmessung liegt als
lokaler Darstellungszustand im Karussell; sie schreibt nicht mehr in den Zustand
der gesamten Freunde-Seite. Die Berechnung selbst bleibt unverändert, ohne
zusätzlichen Cache oder parallele Kopie des Nutzerzustands.

Die Galerie baut denselben Bereich mit einfachen lokalen Einträgen und inerten
Buttons auf. Die gezielten `FriendRecommendationsContentTests` prüfen den Aufbau
ohne Festival-Stores, den Leerzustand, die begrenzte Viewportbreite und das
Wachstum bei großer Schrift. Das ersetzt kein Laufzeitprofiling mit Instruments.

## Künstlerübersicht

`Screens/Artist/Overview/ArtistCollection.swift` enthält den vollständigen Seitenaufbau mit
Suche, Liste, Raster, Leerzuständen und den gemeinsamen Zeilen-/Kachelinhalten.
`Screens/Artist/Overview/ArtistOverviewToolbar.swift` enthält die native Toolbar, Layoutauswahl, Favoriten und
Gruppierungsfilter. App und Galerie verwenden dieselben Views. Das kompakte Raster
verwendet bei Accessibility-Schrift weiterhin zwei Spalten. Die bestehenden
Rohwerte der gespeicherten Layout- und Dichte-Einstellungen sind unverändert.

`ArtistListView` hält Suchtext und Filter als lokalen SwiftUI-Zustand und verknüpft
die Einträge mit den bestehenden Bildtransitionen. `ArtistOverviewCell` bindet Profil-
und Freundesstatus pro sichtbarer Zeile an. `ArtistOverviewIndex` verwendet den
gemeinsamen Kotlin-Index für Filterung und Sortierung. Die Liste behält den
Index, solange Programm und Sprache unverändert sind. Die Weltkarte und
Programmentdeckung bleiben native Routen.

Die Galerie bietet unter **Screens → Artist overview** 14 Varianten in Hell und
Dunkel: Liste, zwei/drei Rasterspalten, Suche mit/ohne Treffer, Favoriten mit/ohne
Bewertungen, aktive/leere Filter, lange Namen, fehlende bzw. ladende Bilder,
Accessibility in Liste und Raster sowie eine breite Ansicht. Layoutmenü, Suche,
Favoriten und Gruppenauswahl reagieren auf lokale Beispieldaten. Die einfache
Beispielauswahl ist kein Ersatz für die echten Festivalregeln. Künstlerlinks
öffnen nur ein markiertes lokales Navigationsbeispiel; Weltkarte und Entdeckung
starten keine Dienste. Die Galerie enthält keine Festivaldaten oder Profil-Stores.

Die Vorschauhosts übernehmen auch die originalen englischen und deutschen
`Localizable.strings` der App. Dadurch zeigen native Titel, Menüs und
Accessibility-Texte keine Übersetzungsschlüssel. Für statische iOS-Exporte werden
Animationen unterdrückt und native Navigationsleisten dürfen ihren ersten
Layoutdurchlauf abschließen. Der interaktive Host behält normale Animationen.
Der iOS-on-Mac-Host vereinigt verschachtelte native Toolbars in seiner Fensterleiste.
Deshalb zeigt **Compare** für die Übersicht die gemeinsamen Listen-/Rasterinhalte;
**Single** und eigenständige PNG-Exporte enthalten die komplette Seite mit Suche,
Titel und Toolbar. Im Vergleich sind die Künstlerlinks inaktiv, die Inhalte
bleiben scrollbar. Diese Einschränkung betrifft nur die Galerie.

`ArtistOverviewContentTests` prüfen den Aufbau ohne Stores, leere Listen/Raster,
schmale Zeilen und große Schrift sowie die Weiterverwendung gespeicherter
Layoutpräferenzen. `ArtistOverviewOrderingTests` prüfen die bestehenden Such-,
Sortier- und Favoritenregeln. Navigations- und Bildtransitionen auf dem iPhone
bleiben eine separate Interaktionsprüfung.

## Künstlerdetailseite

`Screens/Artist/Detail/Layout/ArtistDetailLayout.swift` ist die vollständige gemeinsame
Darstellung für App und Galerie. Sie erhält vorbereitete Anzeigewerte direkt.
Eine optionale Bearbeitungsaktion bestimmt, ob die Notiz bearbeitet werden kann.
Der Screen setzt Hero, Profil, Länder-Tags, Inline-Kopf, Zusammenfassung und
Notiz zusammen. Programm und Empfehlungen liefern ihre Abschnitte bei Bedarf
im Abstand für die aktuelle Schriftgröße. App und Galerie verwenden
dieselben Konzertzeilen (`ArtistDetailConcertRow`), Empfehlungen
(`ArtistDetailSimilarSection` und `ArtistDetailSimilarLabel`), Videoabschnitte
und Link-Buttons (`ArtistDetailLinksPanel`).

`Screens/Artist/Detail/ArtistDetailView.swift` bereitet lokalisierte Daten und
Zugriffsrechte vor und verbindet Bildladen, Rating-Popover, Notiz-Tipps und
Mediencontroller mit den gemeinsamen Views. Jeder Link-Button erhält seine eigene
Aktion für die Ziel-App oder den Browser. Die Empfehlungen und
`ArtistEventsBlock` bauen die `NavigationLink`s direkt aus den jeweiligen
Künstlern und Auftritten. Die Galerie
verwendet stattdessen lokale Beispiele und inaktive Aktionen. Notizeditor,
Speichern, Bildvergrößerung, Browser, Freigaben und Medien-Lebensdauer bleiben in
der App. Der Konfliktkontext kommt weiterhin aus den bestehenden Diensten.

Die Seite hält den Audioplayer über einen stabilen Lebensdauer-Owner, der dessen
Fortschrittsänderungen nicht weiterveröffentlicht. Nur der Vorschau-Button
beobachtet den Player. Pause beim App-Wechsel und Stop beim Verlassen der Seite
bleiben am Screen; Scrollen aus dem sichtbaren Link-Bereich beendet die Wiedergabe
nicht zusätzlich.

`ArtistDetailGallery.swift` erstellt 18 native Mac-Aufnahmen mit lokalen
Beispielwerten. Dazu gehören Hochformat mit randlosem Hero, schmale und breite
Ansichten, Querformat mit Spalten bzw. wenig Höhe, Accessibility, schreibgeschützte
Notizen und fehlende optionale Inhalte. Die lange Ansicht zeigt alle Abschnitte.
Bildquelle und Medienzustand sind feste Fixtures; echte Player, Browser,
Systemnavigation und Notiz-Sheets werden hier nicht gestartet. Native Materialien
und Systemfarben können auf macOS von iOS abweichen. Beispielsweise löst das
gemeinsame Theme den Seitenhintergrund auf iOS als `systemBackground`, auf macOS
als `windowBackgroundColor` auf. Die dunkle Mac-Ansicht hat deshalb einen grauen
Systemhintergrund; iOS verwendet hier Schwarz. Eigene Theme-Werte und die
Gestaltung der Link-/Audiobuttons stammen trotzdem aus einer gemeinsamen Quelle.

Die gezielten `ArtistDetailContentTests` bauen die Darstellung ohne Festival-Stores
auf und prüfen große Schrift, fehlende Links sowie
Konzertzeilen mit unbekannten Zeiten und Konflikten. Die
bestehenden Notiz- und Musikservice-Tests ergänzen diese Layoutprüfungen. Visuelle
Interaktionen auf iOS und Instruments-Profiling bleiben separate Prüfungen.

## Bühnendetailseite

`Screens/Stage/StageDetailLayout.swift` setzt die vollständige Seite aus Kartenbereich,
normalem Kopf oder Sheet-Kopf, Ortsinfos, Tagesauswahl, Konzertzeilen und nahen
Bühnen zusammen. Die Daten stehen in `StageDetailScreenData` und vorbereiteten
Zeilenwerten. `StageDetailHeaders`, `StageDetailMap` und
`StageDetailSections` enthalten die Layoutbausteine. App und Galerie verwenden
denselben Seitenaufbau einschließlich Zeilenschleifen, Abständen und Controls.

`Screens/Stage/StageDetailView.swift` verwendet die Tagesgruppen und benachbarten
Bühnen aus dem Programmkatalog direkt. Die View verbindet Tagesauswahl, Routen,
Karten-Sheets, Freundesstatus und Konzertaktionen mit den Komponenten und
formatiert Abstände und Gehzeiten. Die Galerie liefert lokale Beispieldaten
und eine schematische Karte.

Der Aufklappzustand der Ortsinfos liegt lokal im gemeinsamen Sheet-Kopf.
Scrollgeometrie wird im Kartenbaustein gelesen; sie schreibt nicht fortlaufend
in den Screen-Zustand. `StageMapPreview` behält seine Requests, Snapshotter,
Abbruchbehandlung und Cache. Nur die Anzeige seiner Zustände wird über
`StageMapPreviewSurface` geteilt. Das ist keine neue Quelle für Festivaldaten.

Die 30 Galerieansichten zeigen 15 Zustände in Hell und Dunkel: Hoch-/Querformat,
schmale und breite Ansichten, fehlenden Standort, ausgeblendete oder fehlgeschlagene
Karte, keine oder viele Konzerte, einen/mehrere Tage, ungefähren Standort,
kompaktes Karten-Sheet, offene/geschlossene Ortsinfos und große Schrift. Die Karte
ist ausdrücklich schematisch und als Galeriebeispiel markiert; MapKit, echte
Koordinaten und Netzwerkabrufe werden nicht gestartet. Karten-Sheet-Beispiele
zeigen den gemeinsamen kompakten Titel über dem Inhalt, keine native Navigation.
Der animierte Karten-Ladeindikator bleibt ein iOS-Prüffall.

`StageDetailContentTests` prüfen den Aufbau ohne App-Stores, aufklappbare Ortsinfos,
den Informationsort ohne Konzerte sowie schmale Zeilen und große Schrift.
`StageMapPreviewRequestTests` und `StageLocationTests` prüfen weiterhin die
bestehenden Karten- und Koordinatenverträge. Echte Karteninteraktion und
Laufzeitprofiling müssen auf iOS geprüft werden.

## Eine Komponente ergänzen

1. Die reine SwiftUI-Darstellung im passenden Unterordner von `Shared/Components/` ablegen. Texte,
   Farben, Status und benötigte Aktionen als Eingaben übergeben. App-Daten,
   Formatierung und Navigation im aufrufenden Screen vorbereiten.
   Bei gestalteten Controls den vollständigen gemeinsamen Button verwenden,
   einschließlich Stil und Farb-Umgebung. In der Galerie keine zweite Hülle
   mit eigenen Farben, Deckkräften oder Button-Stilen nachbauen.
2. In der Galerie eindeutige `ComponentGalleryPage`-Einträge mit Beispielzuständen
   und einer passenden Größe hinzufügen. Der Namenspräfix dient als Filter für
   `--only`. Für umfangreichere Beispieldaten eine eigene Swift-Datei verwenden.
3. Falls Bildressourcen aus dem Asset-Katalog nötig sind, ihre Imagesets in
   `IMAGE_SETS` in `render.py` ergänzen. Die Dateien werden aus dem App-Katalog
   übernommen und bei Änderungen neu kompiliert.
   Benötigte Schriftdateien entsprechend in `FONTS` registrieren.
4. Galerie rendern und relevante Größen, Zustände und Darstellungen ansehen.
   Verhaltenslogik weiterhin mit gezielten Tests prüfen.

## Aussagekraft

Der feste [iOS-Vorschauhost](../ui-preview-ios/README.md) kann alle 172 gemeinsamen
Galerie-Seiten ohne Simulator als iOS-App auf dem Mac zeigen oder exportieren.
Sein Buildverzeichnis liegt separat im Projektordner, da macOS die Hülle unter
`/tmp` auf dem getesteten System ablehnte. Der Mac-Renderer bleibt als eigener,
unsignierter Vergleichsweg verfügbar.

Die Galerie verwendet native macOS-Darstellung. Schrift, Systemfarben, Symbole,
Emoji und Plattform-Steuerelemente können von iOS abweichen. Sie ist für schnelle
Komponenten- und Layoutvergleiche gedacht. Das Zusammenspiel vollständiger
Screens, Interaktionen und die endgültige iOS-Darstellung ergänzend auf iOS
prüfen. UIKit- oder AppKit-basierte Inhalte lassen sich mit `ImageRenderer`
nicht allgemein abbilden.

Der animierte System-Ladeindikator ist deshalb ausdrücklich von der Bildgalerie
ausgenommen und dort als iOS-Prüffall gekennzeichnet. Statische Bilder prüfen
keine Animationen, Scroll-Ereignisse oder Aktionen. Der Accessibility-Fall setzt
die SwiftUI-Dynamic-Type-Umgebung und prüft deren Layoutzweige; die tatsächliche
iOS-Schriftvergrößerung lässt sich daraus auf dem Mac nicht zuverlässig ableiten.

Das Mindestziel der App bleibt iOS 18 bzw. macOS 12.2. Nur das separate
Renderprogramm benötigt macOS 13 für `ImageRenderer` und die Galerie-Layouts.
