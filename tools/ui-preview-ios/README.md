# iOS-Komponentenbibliothek auf dem Mac

Der feste Vorschauhost ist eine kleine, signierte iOS-App für **My Mac (Designed
for iPad)**. Er verwendet dieselben Produktionskomponenten und dieselben
172 Galerie-Seiten wie der Mac-Renderer, einschließlich heller und dunkler
Zustände, schmaler Ansichten, Accessibility-Beispiele und kompletter Detailseiten.
Festivaldaten, Kotlin, Firebase und die Festival-App werden nicht gestartet.
Benötigt werden ein Apple-Silicon-Mac, Xcode und eingerichtete lokale
Entwicklungssignierung. Das Projekt ist auf iOS 18 und iPad konfiguriert.

## Navigation

Die Bibliotheksoberfläche und die gemeinsamen Beispielnamen sind Englisch.
Links trennen **Screens** und **Components** vollständige Bereiche von einzelnen
Bausteinen. Jede Kategorie zeigt die Anzahl ihrer Beispiele. Die bisherigen
172 Zustandsseiten sind zu **87 Beispielen** zusammengefasst; helle und dunkle
Darstellungen desselben Beispiels stehen nicht doppelt in der Navigation.

Die Bibliothek startet in **Compare**: Bis zu drei Varianten stehen in ihren
Originalgrößen nebeneinander. **Variants** wählt die Beispiele für den Vergleich;
**Select all** zeigt alle Treffer, **Reset selection** stellt die Standardauswahl
wieder her. Die Spalten sind oben ausgerichtet und mit Name, Größe und tatsächlicher
Darstellung beschriftet. Breite und hohe Vergleiche lassen sich in beiden Achsen
scrollen; die Vorschauen werden nicht verkleinert.

**Single** zeigt wieder ein einzelnes Beispiel, ausgewählt über **Example**.
**Light / Dark** wechselt im Vergleich die Darstellung gemeinsam. Falls ein
Beispiel die gewünschte Darstellung nicht besitzt, bleibt seine vorhandene
Variante sichtbar und die Spaltenbeschriftung nennt ihre tatsächliche Darstellung.
Beispiele mit nur einer Darstellung sind in der Einzelansicht als **Light only**
beziehungsweise **Dark only** gekennzeichnet. Die Suche
**Search library** durchsucht Kategorien, Beispielnamen und Seitenkennungen.
`--only` wählt in der Live-Bibliothek den anfänglichen Bereich und das Beispiel;
anschließend lassen sich auch andere Kategorien öffnen.

## Schnell ansehen

Vom Repository-Hauptverzeichnis aus:

```sh
# Interaktive Bibliothek mit Bereichsliste, Suche und scrollbarer Vorschau
./tools/ui-preview-ios/render.py --live

# Optional direkt in der Einzelansicht starten
./tools/ui-preview-ios/render.py --live --view single

# Direkt mit einem Bereich starten
./tools/ui-preview-ios/render.py --only stage-detail --live
./tools/ui-preview-ios/render.py --only artist-detail --live
./tools/ui-preview-ios/render.py --only schedule --live
```

Ein erneuter Live-Aufruf startet den Vorschauhost für die gewählte
Gerätekonfiguration neu. Die Fensterauswahl und lokale Beispielzustände werden
dabei zurückgesetzt. Der Host verwendet native iOS-Systemcontrols auf dem Mac.

## iPhone-Einzelvorschau

```sh
./tools/ui-preview-ios/render.py --device iphone --only artist-overview-list-light --live
./tools/ui-preview-ios/render.py --device iphone --only artist-overview-list-light
```

Der iPhone-Host öffnet das gewählte Beispiel direkt in einem festen Fenster.
Ohne Filter öffnet er die Künstlerliste. Für die Einzelvorschau eignen sich
Beispiele in iPhone-Breite. `--view` steuert die Bibliothek des iPad-Hosts.
Beide Builds verwenden dieselben SwiftUI-Komponenten und Beispieldaten.

Der iPhone-Build hat eine eigene Bundle-ID und liegt unter `build/iPhone/`
im Artefaktverzeichnis des Vorschauhosts. Seine PNG-Exporte liegen standardmäßig
in `artifacts/ui-preview-ios/gallery-iphone/`. Beim Export wird der UIKit-Gerätetyp
`.phone` geprüft. Die Künstlerübersicht wird auf dem iPhone-Host in einer nativen
Tab-Leiste mit den fünf App-Tabs angezeigt. Die anderen Tabs enthalten Platzhalter.
Im Vergleichstest zeigte der iPad-Host einen Suchbutton oben. Der iPhone-Host
zeigte zunächst ohne Tab-Leiste ein Suchfeld unten. Mit Tab-Leiste ist im
Ausgangszustand weder oben ein Suchbutton noch unten ein separates Feld sichtbar.

## Bilder für den Vergleich

```sh
# Gesamte Galerie
./tools/ui-preview-ios/render.py

# Bereich oder konkrete Seite; PNGs und HTML statt Live-Fenster
./tools/ui-preview-ios/render.py --only tabs
./tools/ui-preview-ios/render.py --only friends-recommendations
./tools/ui-preview-ios/render.py --only stage-detail-portrait
./tools/ui-preview-ios/render.py --only media-audio
./tools/ui-preview-ios/render.py --only tabs-standard-light --scale 3

# Eigenes Ausgabeziel, um mehrere Vergleiche nebeneinander aufzubewahren
./tools/ui-preview-ios/render.py --only ratings --output artifacts/ratings-ios

# Die Oberfläche des Vorschauhosts selbst prüfen
./tools/ui-preview-ios/render.py --only host --output artifacts/ui-preview-ios/host
```

Das Standardziel ist `artifacts/ui-preview-ios/gallery/index.html`.
`manifest.json` hält Auswahl, Größen, Renderzeiten, Systemversion und die
verifizierten Laufzeitmerkmale fest. Ein gefilterter Aufruf zeigt im HTML nur
den gewählten Ausschnitt. `--only` akzeptiert `all`, einen Bereichspräfix oder
einen vollständigen Seitennamen. Mehrere `--only`-Optionen werden in der
angegebenen Reihenfolge innerhalb eines einzigen App-Starts exportiert.
Überlappende Treffer werden einmal gerendert. Ein unbekannter Filter bricht
den Export ab, bevor neue Bilder veröffentlicht werden.

## SwiftUI-Vorschau auf Zuruf

Codex verwendet die Vorschau gemäß [AGENTS.md](../../AGENTS.md) nur auf
ausdrücklichen Wunsch, etwa „Zeig mir die Preview der Freundesbadge“.
Dafür die passende Szene aus dem aktuellen Worktree exportieren und das PNG
im Chat als Vorschau mit Beispieldaten kennzeichnen. Für jeden Lauf ein
eigenes Ausgabeverzeichnis unter `artifacts/ui-preview-ios/` verwenden.

```sh
mkdir -p artifacts/ui-preview-ios
out="$(mktemp -d artifacts/ui-preview-ios/freundesbadge.XXXXXX)"
python3 tools/ui-preview-ios/render.py --device iphone --only profiles-activity-light --output "$out"
```

„Freundesbadge“ meint standardmäßig `profiles-activity-light`, die Vorschau der
`ProfileActivityBadge` mit Beispieldaten. Für Dark Mode `profiles-activity-dark`
wählen, für Badge-Gruppen bei gemerkten Konzerten `profiles-saved-groups-light`.
Weitere Szenennamen stehen in den Gallery-Dateien unter `tools/ui-preview/`.
Die [Filterübersicht der Galerie](../ui-preview/README.md#enthaltene-bereiche)
listet auch die Vorschauen für Programm, Orte, News und Freundesempfehlungen.
„Programm-Timeline“ verwendet `program-timeline-standard-light`, „Mein Plan“
`personal-plan-day-light` und „Konzertvorschau“ `event-context-standard-light`.
Die Timeline verwendet dieselbe Rasteransicht wie die App. Die Vorschau zeigt
eine feste Uhrzeit und bietet Szenen für alle drei Zoomstufen.

## Automatischer Export für Sketch und Videoschnitt

Der Export braucht einen Apple-Silicon-Mac mit Xcode, lokaler
Entwicklungssignierung und angemeldeter macOS-Sitzung. Der separate Exporthost
startet per Skript, legt PNGs, HTML und Manifest ab und beendet sich wieder.
Bei unveränderten Quellen, Ressourcen und Xcode verwendet das Skript die bereits
signierte Hülle. `reusedBuild` im Manifest zeigt, ob der Build übersprungen
wurde. `--rebuild` ruft bei Bedarf den inkrementellen Build auf, etwa nach einem
Wechsel der Signierung.

```sh
python3 tools/ui-preview-ios/render.py --device iphone --scale 3 \
  --only artist-overview-list-light --only artist-overview-grid-light \
  --only artist-overview-search-light \
  --output artifacts/ui-preview-ios/pitch-frames
```

Für Sketch die passende Ansicht in derselben Punktgröße und bei gleicher
Skalierung exportieren. Dieses Beispiel verwendet 390 × 844 pt bei 3×. Sprache,
Darstellung und Beispieldaten müssen für den Abgleich zusammenpassen.

Mit `ffmpeg` und `ffprobe` auf `PATH` lässt sich aus derselben Auswahl ein
stummer Schnittentwurf mit 1080 × 1920 px und 30 fps erstellen:

```sh
python3 tools/ui-preview-ios/assemble_pitch.py artifacts/ui-preview-ios/pitch-frames \
  --shot artist-overview-list-light=2 --shot artist-overview-grid-light=2 \
  --shot artist-overview-search-light=2 \
  --output artifacts/ui-preview-ios/pitch-draft.mp4
```

`--shot` gibt Szenenname und Dauer in Sekunden an. Die Reihenfolge bestimmt den
Schnitt. Die PNGs behalten ihr Seitenverhältnis. Ein solcher Entwurf besteht
aus Standbildern. Aufnahmen von Scrollen, App-Übergängen und Ton brauchen live
ausgeführte Szenen.

Die ursprünglichen **144 iOS-Seiten** wurden auf diesem Mac exportiert und die PNG-Abmessungen
geprüft; die 28 neuen Übersichtsseiten wurden zusätzlich separat exportiert.
Unter anderem Schedule, Empfehlungen, Medien sowie Bühnen- und
Künstlerdetails wurden visuell kontrolliert. Die Host-Oberfläche wurde ebenfalls
als native iOS-Ansicht gerendert. Der erste Build benötigte rund 39 s, der
vollständige Export einschließlich inkrementellem Build 36–43 s. Der letzte
Live-Start dauerte 5,22 s, ein einzelner Seitenexport inklusive Build 5,57 s.
Kleinere Ausschnitte und der Live-Start sind der vorgesehene schnelle Arbeitszyklus;
konkrete Zeiten stehen nach jedem Export im Manifest und Terminal. Das sind
Einzelmessungen, keine allgemeine Geschwindigkeitszusage.

## Aufbau und neue Komponenten

- `ComponentPreviewHost/ComponentPreviewHost.xcodeproj`: dauerhaftes, mit Xcode
  erstelltes Projekt. Es hat ein einziges App-Target und keine Abhängigkeit von
  den Produktions-App-Targets oder Test-Runnern.
- `ComponentPreviewHost/ComponentPreviewHost/ComponentBrowser.swift`: Bereichsliste,
  globale Suche, Beispielauswahl und die Vorschau in der vorgegebenen Größe.
- `ComponentComparison.swift`: stellt die ausgewählten Varianten in einer gemeinsam
  scrollbaren Vergleichsfläche mit festen Beispielgrößen dar.
- `BrowserCatalog.swift`: ordnet die gemeinsamen Seiten in Kategorien und fasst
  helle/dunkle Seiten als ein Beispiel zusammen. Neue Präfixe erscheinen zunächst
  unter **Other components**, damit keine hinzugefügte Seite verborgen bleibt.
- `PreviewCapture.swift`: montiert jede Seite in einem `UIHostingController`,
  wartet auf UIKit-/Lazy-Layout und exportiert PNGs über die Prozessausgabe.
  So bleiben native Controls im Bild. Vollständige Seiten können höher sein als
  das Mac-Fenster. Statische Aufnahmen prüfen keine Animationen oder Aktionen.
- `render.py`: verknüpft die aktuellen Originalquellen, bereitet Ressourcen vor,
  baut inkrementell mit normaler Signierung, erstellt die übliche
  `Wrapper`-/`WrappedBundle`-Hülle und öffnet sie über LaunchServices.
- `capture_host.py`: empfängt die Bilder einzeln über stdout und validiert den
  abgeschlossenen Export. Der geschützte App-Container wird nicht ausgelesen.
- `../ui-preview/`: gemeinsamer Beispielkatalog. Die Galerie-Dateien und
  `ScheduleFixtures.swift` gehören zum Werkzeug, nicht zur Festival-App.
- `app_sources()` in `../ui-preview/render.py` liefert die gemeinsamen Komponenten
  und ausgewählte SwiftUI-Dateien aus den Features für beide Galerie-Hosts.

Neue Ansichten entstehen beim jeweiligen Feature in `iosApp/Shared/Screens/`.
Wiederverwendbare Elemente in `iosApp/Shared/Components/` werden automatisch
eingebunden. Für ein neues Beispiel die benötigten Feature-Dateien in
`FEATURE_SOURCES` aufnehmen und die Beispieldaten als `ComponentGalleryPage`
registrieren. Screens mit App-Abhängigkeiten können direkt in der App bleiben.

Die Ressourcenliste `IMAGE_SETS` und `FONTS` in `../ui-preview/render.py` gilt
für beide Renderer. Benötigte Bilder/Schriften dort ergänzen. Farbsets werden
automatisch aus dem originalen Farb-Katalog übernommen. iOS-Assets werden
unverändert vorkompiliert, damit Xcodes automatisch erzeugte Color-Symbole nicht
mit den vorhandenen gemeinsamen Color-Erweiterungen kollidieren. Ressourcen
werden bei Änderungen neu gebaut, sonst aus dem Cache übernommen.

## In Xcode öffnen

Einmal die Quellen und Ressourcen vorbereiten:

```sh
./tools/ui-preview-ios/render.py --prepare
open tools/ui-preview-ios/ComponentPreviewHost/ComponentPreviewHost.xcodeproj
```

Dann **ComponentPreviewHost → My Mac (Designed for iPad)** wählen und starten.
Nach dem Hinzufügen neuer Quelldateien oder Ressourcen `--prepare` erneut
aufrufen. Falls das Projekt vor der ersten Vorbereitung bereits geöffnet war,
es einmal schließen und erneut öffnen, damit Xcode den eigenen Buildort lädt.
Für eine andere Entwicklungsgruppe die Signierung dieses separaten Targets
in Xcode einstellen. Die Signatur bleibt eine normale Entwicklungssignatur.

Generierte Quellverweise und Ressourcen liegen in den ignorierten Ordnern
`LinkedSources/` und `Resources/` des Hosts. Sie sind relative Symlinks auf die
Originale beziehungsweise die vorbereiteten Buildressourcen. Sie werden durch
`--prepare` nach einem frischen Checkout wiederhergestellt.

## Buildort und Laufzeitprüfung

Alle Buildprodukte, Asset-Caches und die startbare Hülle liegen separat unter
`artifacts/ui-preview-ios/build/`. Live- und Exporthost verwenden separate
Hüllen und `DerivedData`-Verzeichnisse. Der Export liegt in `Capture/` oder
`iPhone/Capture/`. Das vorbereitete Xcode-Fenster verwendet `XcodeDerivedData/`.
Eine gemeinsame Sperre serialisiert die Skriptaufrufe.

Der Buildort außerhalb von `/tmp` ist auf diesem System entscheidend: Die
von Xcode installierte Hülle wurde dort mit „bad app wrapper“ abgelehnt. Mit
Buildprodukten im Projektordner funktionierten derselbe Diagnosetest und der
anschließende eigenständige Start. Der genaue interne Grund dieser
Pfadabhängigkeit bleibt unbekannt. Der feste Host braucht weder das temporäre
Diagnoseprojekt noch dessen Unit-Test. Sicherheitsregeln und Profile werden
nicht verändert; Mach-O-Plattformmerkmale werden nicht manipuliert.

Jeder Bildexport prüft `isiOSAppOnMac == true` und dass nicht für Catalyst
kompiliert wurde. `isMacCatalystApp` kann auch bei echten iOS-Apps auf dem Mac
`true` sein; es wird daher nur protokolliert und nicht zur Unterscheidung benutzt.
Die früheren Tab-Messungen und Catalyst-Kontrollen sind historische Artefakte
unter `artifacts/ui-preview-ios/`; die feste Galerie liegt separat in `gallery/`.

## Artist overview

`Screens → Artist overview` compares list and grid layouts, ratings and friends,
search results, empty states, favorites, grouping filters, long names, image states
and accessibility layouts. The 14 variants are available in light and dark mode.
Layout, search, favorite and grouping controls use local example state; selecting
an artist opens a clearly marked local destination. Production data and services
are not loaded.

```sh
./tools/ui-preview-ios/render.py --only artist-overview --live
./tools/ui-preview-ios/render.py --only artist-overview --output artifacts/artist-overview
```

Both preview hosts copy the app's original English and German localization
resources as well as its shared components, assets and fonts. Static iOS exports
disable SwiftUI animations and wait for native navigation chrome to lay out;
interactive previews keep their normal animations.

iOS on Mac merges nested native navigation toolbars into the library window.
For artist overviews, **Compare** therefore shows the shared collection content;
**Single** and standalone exports show the complete native screen. Artist links
are inactive in Compare; the collections still scroll. Search, layout, favorite
and grouping controls remain interactive in Single.
