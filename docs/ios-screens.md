# iOS and Android screen checklist

This checklist compares reachable features and platform-specific presentation. ✅ means implemented, ◐ means a partial equivalent, and ☐ means no matching UI was found.

- **Source review, November 18, 2026.** Reviewed Friends, account setup, invitations and profile sync. Corrected selected rows for navigation, maps, event rows, My Plan, artist videos and news links. Verification was by source inspection.
- **Historical baseline, October 29, 2026.** Remaining rows preserve the earlier inventory and may have drifted. Recheck those rows in source before using them to plan work.

| Screen / scope | Type | Functional item | iOS | Android | Platform presentation |
| --- | --- | --- | :---: | :---: | --- |
| App | App navigation | Initial destination: Schedule | ✅ | ✅ | iOS: Schedule tab; Android: Programme start destination |
| App | App navigation | Primary navigation destinations | ✅ | ✅ | iOS: Locations, Schedule, Artists, Friends, More. Android: Map, Programme, Artists, News, More. Android opens Friends through More. [Android navigation](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/AppNavigation.kt) |
| App | App navigation | Preserve section navigation state | ✅ | ✅ | iOS: per-tab history; Android: Saved/restored section navigation; transient state may reset |
| App | App navigation | Reselect active destination | ✅ | ✅ | iOS: reset stack; Android: Single-top navigation; no scroll-to-top/reset handler |
| App | App navigation | Return to previous context | ✅ | ✅ | iOS: back navigation; Android: NavHost back stack + app-bar Back; predictive animation untested |
| App | App navigation | Close temporary view → source | ✅ | ✅ | iOS: modal dismissal; Android: Compose dialog/sheet dismissal |
| App | Festival differences | Current: Rudolstadt 2026 | ✅ | ✅ | — |
| App | Festival differences | Archives: 2025, 2024, 2023, 2022, 2019 | ✅ | ✅ | — |
| App | Festival differences | Experimental: Ludwigsburg 2026 | ✅ | ✅ | — |
| App | Festival differences | Archives: bookmarks and ratings editable, notes read-only | ✅ | ✅ | — |
| App | Festival differences | Archives: visible archive notice | ✅ | ✅ | — |
| App | Festival differences | Experimental: local personal data | ✅ | ✅ | — |
| App | Festival differences | Experimental: friend sharing unavailable | ✅ | ✅ | Friends is available for current and archived Rudolstadt editions. |
| App | Festival differences | Experimental: automatic planning unavailable | ✅ | ✅ | — |
| App | Festival differences | Optional features: availability-dependent | ✅ | ◐ | Android: Planning/news gated; summaries/Information not consistently gated |
| 1. Locations — festival map | Shows | Geographic map / illustrated plan | ✅ | ✅ | iOS: map tab; Android: MapLibre/OSM or bundled raster plan; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Maps.kt) |
| 1. Locations — festival map | Shows | Place markers | ✅ | ✅ | — |
| 1. Locations — festival map | Shows | Category legend | ✅ | ◐ | Android: Category filter labels; no coloured map legend |
| 1. Locations — festival map | Shows | User location (permission required) | ✅ | ✅ | Android: opt-in foreground location with freshness checks. [Android](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/ForegroundLocation.kt) |
| 1. Locations — festival map | Shows | Approximate-coordinate warning | ✅ | ◐ | Android: Selected-place details only |
| 1. Locations — festival map | Shows | Coordinate source link | ✅ | ☐ | Android: No coordinate-source link; OSM attribution only |
| 1. Locations — festival map | Actions | Pan and zoom | ✅ | ✅ | — |
| 1. Locations — festival map | Actions | Recenter map | ✅ | ◐ | Android: Site-plan reset; geographic map locates user only |
| 1. Locations — festival map | Actions | Toggle place categories | ✅ | ✅ | Android: Single category / All; not independent multi-toggle |
| 1. Locations — festival map | Actions | Switch available maps | ✅ | ☐ | Android: One map type per edition; no map picker |
| 1. Locations — festival map | Actions | Select place marker | ✅ | ✅ | — |
| 1. Locations — festival map | Actions | Use illustrated-map zoom buttons | ✅ | ☐ | Android: Pinch + reset only; no zoom-in/out buttons |
| 1. Locations — festival map | Navigation | Marker → place details | ✅ | ✅ | iOS: sheet; Android: Standard bottom sheet; side panel on wide windows |
| 1. Locations — festival map | Navigation | Open locations list | ✅ | ✅ | iOS: toolbar list button; Android: Toolbar list toggle; also map-panel list |
| 1. Locations — festival map | Navigation | Source link → website | ✅ | ☐ | Android: No coordinate-source link; OSM attribution only |
| 1. Locations — festival map | Actions | Filter places by area | ☐ | ✅ | iOS: area search/grouping only; Android: area filter; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Maps.kt) |
| 1. Locations — festival map | Actions | Combine area and admission filters | ☐ | ✅ | iOS: admission legend, no area filter; Android: independent filters; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Maps.kt) |
| 1. Locations — festival map | Actions | Clear map filters | ☐ | ✅ | iOS: category toggles only; Android: reset filters/search; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Maps.kt) |
| 1. Locations — festival map | Actions | Download and manage an offline city map | ☐ | ✅ | Android: Rudolstadt map download, pause, resume and delete. [Android](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/OfflineCityMapSheet.kt) |
| 2. Locations — list | Shows | Place names and references | ✅ | ✅ | iOS: list sheet; Android: List toggle / map-panel list; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/PlaceScreen.kt) |
| 2. Locations — list | Shows | Area / category groups | ✅ | ◐ | Android: Area labels + filters; no grouped list headings |
| 2. Locations — list | Shows | Non-performance place notes | ✅ | ☐ | Android: PlaceRow shows area, not description |
| 2. Locations — list | Shows | Original plan link (if available) | ✅ | ☐ | Android: No original PDF viewer or link |
| 2. Locations — list | Actions | Search place names | ✅ | ✅ | — |
| 2. Locations — list | Actions | Search references | ✅ | ✅ | — |
| 2. Locations — list | Actions | Search descriptions | ✅ | ✅ | — |
| 2. Locations — list | Actions | Search areas | ✅ | ✅ | — |
| 2. Locations — list | Actions | Browse groups | ✅ | ✅ | Android: Through area/category filter choices |
| 2. Locations — list | Navigation | Place → place details | ✅ | ✅ | iOS: sheet navigation; Android: List route opens place page |
| 2. Locations — list | Navigation | Plan → document viewer | ✅ | ☐ | Android: No original PDF viewer or link |
| 2. Locations — list | Navigation | Close → festival map | ✅ | ✅ | Android: List/map toggle |
| 3. Place / stage detail | Shows | Place name and reference | ✅ | ✅ | iOS: page / map sheet; Android: Place page / standard bottom sheet / wide side panel; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/PlaceScreen.kt) |
| 3. Place / stage detail | Shows | Area and admission category | ✅ | ✅ | — |
| 3. Place / stage detail | Shows | Place description | ✅ | ✅ | — |
| 3. Place / stage detail | Shows | Related links | ✅ | ✅ | — |
| 3. Place / stage detail | Shows | Selected-day events | ✅ | ✅ | — |
| 3. Place / stage detail | Shows | Saved status | ✅ | ✅ | — |
| 3. Place / stage detail | Shows | Friend attendance badges | ✅ | ☐ | Android's stage event rows do not show friend badges. |
| 3. Place / stage detail | Shows | Place map preview | ✅ | ✅ | iOS: standalone page only |
| 3. Place / stage detail | Shows | Nearby stages | ✅ | ✅ | iOS: standalone page only; Android: Visible on page and inside map panel |
| 3. Place / stage detail | Shows | Distances and walking times | ✅ | ✅ | — |
| 3. Place / stage detail | Shows | Unknown / approximate location warnings | ✅ | ◐ | Android: Approximate warning only; no unknown-location label |
| 3. Place / stage detail | Actions | Switch program day | ✅ | ✅ | — |
| 3. Place / stage detail | Actions | Save / remove events | ✅ | ✅ | — |
| 3. Place / stage detail | Actions | Open event preview | ✅ | ◐ | Android has a long-press action sheet for the event. |
| 3. Place / stage detail | Actions | Expand location information | ✅ | ☐ | iOS: disclosure in map sheet; Android: Information always inline; no disclosure control |
| 3. Place / stage detail | Actions | Expand place details | ✅ | ✅ | iOS: sheet heights; Android: BottomSheetScaffold expansion on compact windows |
| 3. Place / stage detail | Navigation | Event → concert detail or highlighted artist | ✅ | ✅ | The destination follows the edition and concert detail preference. |
| 3. Place / stage detail | Navigation | Nearby stage → stage details | ✅ | ✅ | — |
| 3. Place / stage detail | Navigation | Map preview → interactive map | ✅ | ✅ | — |
| 3. Place / stage detail | Navigation | Open external map app | ✅ | ✅ | iOS: Apple Maps; Android: geo: directions intent |
| 3. Place / stage detail | Navigation | Related links → destinations | ✅ | ✅ | — |
| 3. Place / stage detail | Navigation | Close details → festival map | ✅ | ✅ | iOS: sheet dismissal; Android: Close selection / Back; map remains available |
| 4. Interactive stage map | Shows | Stage name | ✅ | ✅ | iOS: map sheet; Android: stage-map route + selected-place panel; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/PlaceScreen.kt); Android: Selected-place panel; generic map toolbar title |
| 4. Interactive stage map | Shows | Interactive geographic map | ✅ | ✅ | — |
| 4. Interactive stage map | Shows | User location (when available) | ✅ | ✅ | — |
| 4. Interactive stage map | Actions | Pan and zoom | ✅ | ✅ | — |
| 4. Interactive stage map | Actions | Recenter on user location | ✅ | ✅ | — |
| 4. Interactive stage map | Navigation | Open external map app | ✅ | ✅ | iOS: Apple Maps; Android: Directions button inside selected-place panel |
| 4. Interactive stage map | Navigation | Close → stage details | ✅ | ✅ | — |
| 5. Original festival plan — document viewer | Shows | PDF site plan | ✅ | ☐ | Android: No PDF/document viewer; raster map only; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/SitePlanView.kt) |
| 5. Original festival plan — document viewer | Shows | Official source link | ✅ | ☐ | — |
| 5. Original festival plan — document viewer | Shows | Document-unavailable message | ✅ | ☐ | — |
| 5. Original festival plan — document viewer | Actions | Scroll document | ✅ | ☐ | — |
| 5. Original festival plan — document viewer | Actions | Zoom document | ✅ | ☐ | — |
| 5. Original festival plan — document viewer | Navigation | Source → official website | ✅ | ☐ | — |
| 5. Original festival plan — document viewer | Navigation | Back → locations list | ✅ | ☐ | — |
| 6. Schedule — timeline | Shows | Selected-day events | ✅ | ✅ | Android: Timeline + zoom controls + action menus; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Timeline.kt) |
| 6. Schedule — timeline | Shows | Stage columns | ✅ | ✅ | — |
| 6. Schedule — timeline | Shows | Time grid | ✅ | ✅ | — |
| 6. Schedule — timeline | Shows | Event duration blocks | ✅ | ✅ | — |
| 6. Schedule — timeline | Shows | Current-time indicator | ✅ | ✅ | — |
| 6. Schedule — timeline | Shows | Artist images and names | ✅ | ◐ | Android: Names only; no timeline images |
| 6. Schedule — timeline | Shows | Event times and tags | ✅ | ✅ | — |
| 6. Schedule — timeline | Shows | Artist origin and keywords | ✅ | ◐ | Android: Country text only; no keywords |
| 6. Schedule — timeline | Shows | Optional artist summaries | ✅ | ✅ | — |
| 6. Schedule — timeline | Shows | Personal ratings | ✅ | ✅ | — |
| 6. Schedule — timeline | Shows | Saved status | ✅ | ✅ | — |
| 6. Schedule — timeline | Shows | Friend attendance badges | ✅ | ☐ | iOS shows individual colors and initials for friends who saved the concert. The tile fits as many badges as space allows. VoiceOver names all of them. Android’s timeline does not show friend badges. |
| 6. Schedule — timeline | Shows | Estimated-end-time notice | ✅ | ✅ | iOS hides the empty header and its info button on days without visible concerts. The timeline and list offer a filter reset or suggest another available day. |
| 6. Schedule — timeline | Actions | Select day | ✅ | ✅ | — |
| 6. Schedule — timeline | Actions | Scroll times and stages | ✅ | ✅ | — |
| 6. Schedule — timeline | Actions | Change timeline scale | ✅ | ✅ | iOS: pinch + three toolbar zoom presets; Android: Two-axis pinch + stage-width/time-scale sliders |
| 6. Schedule — timeline | Actions | Move to adjacent day | ✅ | ✅ | iOS: boundary-pull gesture; Android: Day tabs; no boundary-pull gesture |
| 6. Schedule — timeline | Actions | Filter: Saved | ✅ | ✅ | — |
| 6. Schedule — timeline | Actions | Filter: Optimal (when supported) | ✅ | ✅ | — |
| 6. Schedule — timeline | Actions | Filter: Favorites | ✅ | ✅ | — |
| 6. Schedule — timeline | Actions | Filter: All | ✅ | ✅ | — |
| 6. Schedule — timeline | Actions | Save / remove events | ✅ | ✅ | — |
| 6. Schedule — timeline | Actions | Open event preview | ✅ | ◐ | Android has a long-press action sheet for the event. |
| 6. Schedule — timeline | Actions | Read end-time explanation | ✅ | ✅ | — |
| 6. Schedule — timeline | Navigation | Event → concert detail or highlighted artist | ✅ | ✅ | The destination follows the edition and concert detail preference. |
| 6. Schedule — timeline | Navigation | Stage header → stage details | ✅ | ✅ | — |
| 6. Schedule — timeline | Navigation | Stage actions → external map | ✅ | ☐ | iOS: context menu, Apple Maps; Android: Stage headers navigate only; directions in place details |
| 6. Schedule — timeline | Navigation | View toggle → schedule list | ✅ | ✅ | — |
| 6. Schedule — timeline | Navigation | Toolbar → My plan | ✅ | ✅ | Both platforms carry the selected day into My Plan. [Android](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Schedule.kt) |
| 6. Schedule — timeline | Navigation | Open unplaced events | ✅ | ✅ | iOS: sheet; Android: Count button → ModalBottomSheet |
| 6. Schedule — timeline | Shows | Unreachable-next-concert warning | ☐ | ✅ | iOS: no transition-warning cell; Android: saved/optimal plans; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Timeline.kt) |
| 6. Schedule — timeline | Actions | Adjust stage width without gestures | ✅ | ✅ | iOS: three presets; both axes together; Android: stage-width slider; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Schedule.kt) |
| 6. Schedule — timeline | Actions | Adjust time scale without gestures | ✅ | ✅ | iOS: three presets; both axes together; Android: time-scale slider; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Schedule.kt) |
| 6. Schedule — timeline | Actions | Reset timeline zoom | ✅ | ✅ | iOS: toolbar-menu reset; Android: zoom-dialog reset; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Schedule.kt) |
| 6. Schedule — timeline | Actions | Rate artist from timeline | ☐ | ✅ | iOS: save-only context menu; Android: rating-sheet action; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Timeline.kt) |
| 7. Schedule — list | Shows | Selected-day events | ✅ | ✅ | Android: List with unknown-time/date sections; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Schedule.kt) |
| 7. Schedule — list | Shows | Event times and tags | ✅ | ✅ | Android shows the time and the first tag designated for schedule display. [Android event row](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/ProgramRows.kt) |
| 7. Schedule — list | Shows | Artist images and names | ✅ | ✅ | — |
| 7. Schedule — list | Shows | Stage names | ✅ | ✅ | — |
| 7. Schedule — list | Shows | Personal ratings | ✅ | ✅ | Android shows rating symbols when a rating is set. |
| 7. Schedule — list | Shows | Saved status | ✅ | ✅ | — |
| 7. Schedule — list | Shows | Friend attendance indicators | ✅ | ☐ | Android's event rows do not show friend badges. |
| 7. Schedule — list | Shows | Empty-results message | ✅ | ✅ | — |
| 7. Schedule — list | Actions | Select day | ✅ | ✅ | — |
| 7. Schedule — list | Actions | Filter: Saved | ✅ | ✅ | — |
| 7. Schedule — list | Actions | Filter: Optimal (when supported) | ✅ | ✅ | — |
| 7. Schedule — list | Actions | Filter: Favorites | ✅ | ✅ | — |
| 7. Schedule — list | Actions | Filter: All | ✅ | ✅ | — |
| 7. Schedule — list | Actions | Save / remove events | ✅ | ✅ | — |
| 7. Schedule — list | Actions | Open event preview | ✅ | ◐ | Android has a long-press action sheet for the event. |
| 7. Schedule — list | Navigation | Event → concert detail or highlighted artist | ✅ | ✅ | The destination follows the edition and concert detail preference. |
| 7. Schedule — list | Navigation | View toggle → timeline | ✅ | ✅ | — |
| 7. Schedule — list | Navigation | Toolbar → My plan | ✅ | ✅ | The schedule toolbar also opens My Plan from the list. |
| 7. Schedule — list | Navigation | Open unplaced events | ✅ | ✅ | iOS: sheet; Android: Unknown-time/date sections inline; no separate list sheet |
| 7. Schedule — list | Shows | Walking time between concerts | ✅ | ✅ | iOS: My plan → saved/optimal list; Android: saved/optimal plans; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Schedule.kt) |
| 7. Schedule — list | Shows | Walking distance between concerts | ✅ | ✅ | iOS: My plan → saved/optimal list; Android: saved/optimal plans; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Schedule.kt) |
| 7. Schedule — list | Shows | Unreachable-next-concert warning | ✅ | ✅ | iOS: My plan → saved/optimal list; Android: saved/optimal plans; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Schedule.kt) |
| 7. Schedule — list | Shows | Unknown walking-time label | ✅ | ✅ | iOS: My plan → saved/optimal list; Android: unavailable transfer label; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Schedule.kt) |
| 8. Unplaced events | Shows | Events without timeline placement | ✅ | ✅ | iOS: sheet; Android: Timeline sheet / inline list sections; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Timeline.kt) |
| 8. Unplaced events | Shows | Unknown-time labels | ✅ | ✅ | — |
| 8. Unplaced events | Shows | Unknown-date labels | ✅ | ◐ | Android: List has date-unknown section; timeline sheet has time heading only |
| 8. Unplaced events | Shows | Event count (entry button) | ✅ | ✅ | — |
| 8. Unplaced events | Actions | Browse events | ✅ | ✅ | — |
| 8. Unplaced events | Actions | Save / remove events | ✅ | ✅ | — |
| 8. Unplaced events | Actions | Open event preview | ✅ | ◐ | iOS: context preview. Android: long press opens the event action sheet. [Android](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/ProgramRows.kt) |
| 8. Unplaced events | Navigation | Event → concert detail or highlighted artist | ✅ | ✅ | The destination follows the edition and concert detail preference. |
| 8. Unplaced events | Navigation | Open related details | ✅ | ✅ | iOS: navigation inside sheet; Android: Artist and stage routes outside sheet |
| 8. Unplaced events | Navigation | Return to Schedule | ✅ | ✅ | iOS: Done closes sheet; Android: Sheet dismiss / Back; inline list sections also available |
| 9. Artists / Favorites — list or grid | Shows | Artist catalog / favorites subset | ✅ | ✅ | Android: Search + grouping filter sheet + adaptive grid/list; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Artists.kt) |
| 9. Artists / Favorites — list or grid | Shows | Artist images and names | ✅ | ✅ | — |
| 9. Artists / Favorites — list or grid | Shows | Personal ratings | ✅ | ✅ | — |
| 9. Artists / Favorites — list or grid | Shows | Alternative rating markers | ✅ | ✅ | — |
| 9. Artists / Favorites — list or grid | Shows | Friend rating indicators | ✅ | ☐ | Android's artist catalog shows personal ratings. |
| 9. Artists / Favorites — list or grid | Shows | Empty / no-match messages | ✅ | ✅ | iOS distinguishes an empty Favorites list, unsuccessful searches and active filters. Clearing filters preserves the search and Favorites selection. |
| 9. Artists / Favorites — list or grid | Actions | Search artists | ✅ | ✅ | — |
| 9. Artists / Favorites — list or grid | Actions | Toggle favorites-only mode | ✅ | ✅ | — |
| 9. Artists / Favorites — list or grid | Actions | Filter artist groupings | ✅ | ✅ | — |
| 9. Artists / Favorites — list or grid | Actions | Clear filters | ✅ | ✅ | — |
| 9. Artists / Favorites — list or grid | Actions | Choose list layout | ✅ | ✅ | — |
| 9. Artists / Favorites — list or grid | Actions | Choose comfortable grid | ✅ | ✅ | Android: Display options → comfortable grid. [Android](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Artists.kt) |
| 9. Artists / Favorites — list or grid | Actions | Choose compact grid | ✅ | ✅ | Android saves the selected grid density. |
| 9. Artists / Favorites — list or grid | Navigation | Artist → artist details | ✅ | ✅ | — |
| 9. Artists / Favorites — list or grid | Navigation | Globe → artist world map | ✅ | ✅ | — |
| 9. Artists / Favorites — list or grid | Navigation | Categories → program discovery | ✅ | ☐ | Android: Category entry points in More, not Artists |
| 9. Artists / Favorites — list or grid | Shows | Filtered artist count | ☐ | ✅ | iOS: no catalog count; Android: browse header; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Artists.kt) |
| 9. Artists / Favorites — list or grid | Actions | Rate directly from artist catalog | ☐ | ✅ | iOS: detail-only rating; Android: button/long press; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Artists.kt) |
| 9. Artists / Favorites — list or grid | Actions | Refresh program from artist catalog | ☐ | ✅ | iOS: Data & Sync refresh; Android: pull to refresh; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Artists.kt) |
| 9. Artists / Favorites — list or grid | Actions | Reset search, favorites, filters together | ☐ | ✅ | iOS: separate controls; Android: empty-results reset; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Artists.kt) |
| 10. Artist world map | Shows | Represented countries | ✅ | ✅ | iOS: map page; Android: Native globe + visible country list; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/WorldScreen.kt) |
| 10. Artist world map | Shows | Artist-count country shading | ✅ | ◐ | Android: Binary represented-country fill; counts in visible list |
| 10. Artist world map | Shows | Selected-country highlight | ✅ | ☐ | Android: Country selection navigates immediately |
| 10. Artist world map | Shows | Map-loading indicator | ✅ | ✅ | — |
| 10. Artist world map | Shows | Map-loading failure | ✅ | ☐ | Android: No explicit globe failure/empty UI |
| 10. Artist world map | Shows | Missing-country-data message | ✅ | ☐ | Android: No explicit globe failure/empty UI |
| 10. Artist world map | Actions | Pan and zoom | ✅ | ✅ | — |
| 10. Artist world map | Actions | Switch globe / flat map | ✅ | ☐ | Android: Globe only |
| 10. Artist world map | Actions | Select represented country | ✅ | ✅ | — |
| 10. Artist world map | Actions | Expand country artist list | ✅ | ☐ | iOS: sheet heights; Android: Country is a separate page, no expanding sheet |
| 10. Artist world map | Navigation | Country → country artist list | ✅ | ✅ | iOS: sheet; Android: Globe tap / visible country list → CountryScreen |
| 10. Artist world map | Navigation | Artist → artist details | ✅ | ◐ | Android: Via country page; no artist sheet over globe |
| 10. Artist world map | Navigation | Back → artist catalog | ✅ | ✅ | — |
| 10. Artist world map | Shows | Visible country-and-count list | ☐ | ✅ | iOS: screen-reader country actions only; Android: visible list; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/WorldScreen.kt) |
| 10. Artist world map | Actions | Reset globe orientation and zoom | ☐ | ✅ | iOS: projection toggle only; Android: reset control; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Globe.kt) |
| 11. Artists from one country | Shows | Country name and flag | ✅ | ◐ | iOS: page / map sheet; Android: Dedicated list page; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Artists.kt); Android: Country title; flags in artist rows, not country title |
| 11. Artists from one country | Shows | Artist count | ✅ | ☐ | Android: Counts on globe list only, not CountryScreen |
| 11. Artists from one country | Shows | Country artist list | ✅ | ✅ | — |
| 11. Artists from one country | Shows | Artist images | ✅ | ✅ | — |
| 11. Artists from one country | Shows | Personal / friend rating indicators | ✅ | ◐ | Android: Personal ratings only |
| 11. Artists from one country | Shows | Country outline preview | ✅ | ☐ | iOS: standalone page only; Android: No outline on country page |
| 11. Artists from one country | Actions | Browse artists | ✅ | ✅ | — |
| 11. Artists from one country | Actions | Switch grid / list | ✅ | ☐ | Android: CountryScreen uses list only |
| 11. Artists from one country | Navigation | Artist → artist details | ✅ | ✅ | — |
| 11. Artists from one country | Navigation | Close country details → map | ✅ | ✅ | On iOS, swipe down or use Close at the root of the sheet. Android: Back → globe when opened from globe |
| 11. Artists from one country | Navigation | Back → preceding detail page | ✅ | ✅ | — |
| 11. Artists from one country | Actions | Rate directly from country list | ☐ | ✅ | iOS: detail-only rating; Android: row rating button; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Artists.kt) |
| 12. Artist detail | Shows | Artist name and photo | ✅ | ✅ | [Android artist detail](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/ArtistDetail.kt) |
| 12. Artist detail | Shows | Country labels | ✅ | ✅ | iOS shows a chevron only for countries that open another list. |
| 12. Artist detail | Shows | Personal rating / marker | ✅ | ✅ | — |
| 12. Artist detail | Shows | Friend rating indicators | ✅ | ☐ | Android's artist detail shows the personal rating. |
| 12. Artist detail | Shows | Optional AI summary | ✅ | ✅ | — |
| 12. Artist detail | Shows | Private note | ✅ | ✅ | Without a summary or an existing note, the editable paper shows “Add note” on iOS. |
| 12. Artist detail | Shows | Artist description | ✅ | ✅ | — |
| 12. Artist detail | Shows | Performances | ✅ | ✅ | — |
| 12. Artist detail | Shows | Performance dates and times | ✅ | ✅ | At accessibility sizes iOS places the scalable day and time above the stage. |
| 12. Artist detail | Shows | Stage names | ✅ | ✅ | — |
| 12. Artist detail | Shows | Saved performance status | ✅ | ✅ | — |
| 12. Artist detail | Shows | Friend attendance | ✅ | ☐ | Android's artist performances do not show friend badges. |
| 12. Artist detail | Shows | Saved-event conflicts | ✅ | ✅ | — |
| 12. Artist detail | Shows | Similar artists | ✅ | ✅ | — |
| 12. Artist detail | Shows | Website / social / music links | ✅ | ✅ | — |
| 12. Artist detail | Shows | Apple Music preview | ✅ | ✅ | — |
| 12. Artist detail | Shows | YouTube video | ✅ | ✅ | Android embeds the player on demand and offers an external link. [Android player](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/YouTubeVideo.kt) |
| 12. Artist detail | Actions | Set / reset rating | ✅ | ✅ | — |
| 12. Artist detail | Actions | Choose alternative marker | ✅ | ✅ | — |
| 12. Artist detail | Actions | Add / edit private note | ✅ | ✅ | — |
| 12. Artist detail | Actions | Save / remove performances | ✅ | ✅ | — |
| 12. Artist detail | Actions | Play / pause music preview | ✅ | ✅ | — |
| 12. Artist detail | Actions | Load / play video | ✅ | ✅ | Both platforms provide playback from artist details. |
| 12. Artist detail | Actions | Share supported artist link | ✅ | ✅ | — |
| 12. Artist detail | Navigation | Photo → image viewer | ✅ | ✅ | iOS: full-screen viewer |
| 12. Artist detail | Navigation | Country → country artist list | ✅ | ✅ | — |
| 12. Artist detail | Navigation | Performance → stage details | ✅ | ✅ | — |
| 12. Artist detail | Navigation | Similar artist → artist details | ✅ | ✅ | — |
| 12. Artist detail | Navigation | Conflict → conflicting artist | ✅ | ☐ | The iOS event menu opens the other artist and highlights the conflicting performance. Android: Conflict names are text, not links |
| 12. Artist detail | Navigation | Website → in-app browser | ✅ | ◐ | Android: ACTION_VIEW external handler; no Custom Tabs/WebView |
| 12. Artist detail | Navigation | Social / music → app / browser | ✅ | ✅ | — |
| 12. Artist detail | Navigation | Open system sharing | ✅ | ✅ | iOS: share sheet; Android: ACTION_SEND chooser |
| 12. Artist detail | Actions | Jump to highlighted performance | ☐ | ✅ | iOS: highlight only; Android: scroll-to-concert action; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Artists.kt) |
| 12. Artist detail | Actions | Select / copy artist description | ☐ | ✅ | iOS: non-selectable description; Android: SelectionContainer; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Page.kt) |
| 12. Artist detail | Navigation | Genre → genre artist list | ☐ | ✅ | iOS: global genre filter only; Android: independent genre page; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Artists.kt) |
| 12. Artist detail | Navigation | Performance category → category details | ☐ | ✅ | iOS: category overview entry; Android: inline event-tag chips; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Schedule.kt) |
| 13. Artist rating selector | Shows | Current rating | ✅ | ✅ | iOS uses a popover at standard text sizes and a scrollable sheet with labeled rows at accessibility sizes. Android: Modal bottom sheet; returns to invoking page/list; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/ArtistActions.kt) |
| 13. Artist rating selector | Shows | Three positive rating levels | ✅ | ✅ | — |
| 13. Artist rating selector | Shows | Thumbs-down marker | ✅ | ✅ | — |
| 13. Artist rating selector | Shows | Question-mark marker | ✅ | ✅ | — |
| 13. Artist rating selector | Shows | Warning marker | ✅ | ✅ | — |
| 13. Artist rating selector | Shows | Revisit marker | ✅ | ✅ | — |
| 13. Artist rating selector | Shows | Sleep markers | ✅ | ✅ | — |
| 13. Artist rating selector | Actions | Choose positive rating | ✅ | ✅ | — |
| 13. Artist rating selector | Actions | Choose alternative marker | ✅ | ✅ | — |
| 13. Artist rating selector | Actions | Reset rating | ✅ | ✅ | — |
| 13. Artist rating selector | Navigation | Selection → artist details | ✅ | ✅ | Android: Dismisses to invoking artist page/list |
| 13. Artist rating selector | Navigation | Dismiss → artist details | ✅ | ✅ | Android: Dismisses to invoking artist page/list |
| 14. Artist note editor | Shows | Private note text | ✅ | ✅ | iOS: sheet; Android: Text-input AlertDialog + discard confirmation; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/ArtistActions.kt) |
| 14. Artist note editor | Shows | Empty-note placeholder | ✅ | ✅ | — |
| 14. Artist note editor | Shows | Sync warning (when relevant) | ✅ | ☐ | Android's note editor shows the note and editing controls. Profile sync feedback is in Friends and Settings. |
| 14. Artist note editor | Actions | Write / edit note | ✅ | ✅ | — |
| 14. Artist note editor | Actions | Clear note | ✅ | ✅ | — |
| 14. Artist note editor | Actions | Save note | ✅ | ✅ | — |
| 14. Artist note editor | Actions | Cancel editing | ✅ | ✅ | — |
| 14. Artist note editor | Actions | Discard / continue after cancellation | ✅ | ✅ | On iOS both Cancel and swiping down prompt before discarding edits. |
| 14. Artist note editor | Navigation | Save → artist details | ✅ | ✅ | — |
| 14. Artist note editor | Navigation | Cancel → artist details | ✅ | ✅ | — |
| 15. Artist image viewer | Shows | Full artist photo | ✅ | ✅ | iOS: full-screen viewer; Android: Full-screen Dialog; pinch/pan + reset/close; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Design.kt) |
| 15. Artist image viewer | Shows | Loading indicator | ✅ | ✅ | — |
| 15. Artist image viewer | Shows | Image-unavailable message | ✅ | ◐ | Android: Generic image placeholder icon; no failure text |
| 15. Artist image viewer | Actions | Zoom and pan | ✅ | ✅ | — |
| 15. Artist image viewer | Actions | Show / hide image controls | ✅ | ☐ | iOS: tap image; Android: Reset/close controls always visible |
| 15. Artist image viewer | Actions | Dismiss image viewer | ✅ | ✅ | iOS: viewer gesture; Android: Dialog Back / explicit close; no swipe dismissal |
| 15. Artist image viewer | Navigation | Close / dismiss → artist details | ✅ | ✅ | — |
| 16. Program discovery — category overview | Shows | Category entries | ✅ | ✅ | iOS: category tiles; Android: Category list integrated into More; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Settings.kt); Android: More contains category rows rather than tiles |
| 16. Program discovery — category overview | Shows | Category titles | ✅ | ✅ | — |
| 16. Program discovery — category overview | Shows | Event counts | ✅ | ☐ | Android: No category counts or dedicated empty message |
| 16. Program discovery — category overview | Shows | Empty-category message | ✅ | ☐ | Android: No category counts or dedicated empty message |
| 16. Program discovery — category overview | Actions | Browse categories | ✅ | ✅ | — |
| 16. Program discovery — category overview | Navigation | Category → category detail | ✅ | ✅ | — |
| 16. Program discovery — category overview | Navigation | Back → Artists | ✅ | ◐ | Android: Overview integrated into More, not an Artists subpage |
| 17. Program discovery — category detail | Shows | Category introduction | ✅ | ✅ | Android: TagScreen with flat event list; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Schedule.kt) |
| 17. Program discovery — category detail | Shows | Optional editorial text | ✅ | ✅ | — |
| 17. Program discovery — category detail | Shows | Labelled information fields | ✅ | ✅ | — |
| 17. Program discovery — category detail | Shows | Related links | ✅ | ✅ | — |
| 17. Program discovery — category detail | Shows | Events grouped by date | ✅ | ☐ | Android: Flat event list with per-row dates |
| 17. Program discovery — category detail | Shows | Event times | ✅ | ✅ | — |
| 17. Program discovery — category detail | Shows | Artists and stages | ✅ | ✅ | — |
| 17. Program discovery — category detail | Shows | Personal / friend indicators | ✅ | ◐ | Android shows personal ratings and bookmarks. |
| 17. Program discovery — category detail | Shows | Unknown-date labels | ✅ | ✅ | — |
| 17. Program discovery — category detail | Shows | Empty-results message | ✅ | ☐ | Android: No empty-event message in TagScreen |
| 17. Program discovery — category detail | Actions | Read category information | ✅ | ✅ | — |
| 17. Program discovery — category detail | Actions | Browse events | ✅ | ✅ | — |
| 17. Program discovery — category detail | Actions | Save / remove events | ✅ | ✅ | — |
| 17. Program discovery — category detail | Actions | Open event preview | ✅ | ◐ | Android has a long-press action sheet for the event. |
| 17. Program discovery — category detail | Navigation | Feature-enabled festival: event → event details | ✅ | ✅ | All events use concert details, including events without extra content |
| 17. Program discovery — category detail | Navigation | Festival without concert details: event → highlighted artist | ✅ | ✅ | Default; personal “Always show concert detail pages” preference overrides this route |
| 17. Program discovery — category detail | Navigation | Editorial links → page / website | ✅ | ✅ | — |
| 17. Program discovery — category detail | Navigation | Back → category overview | ✅ | ✅ | Android: Back → More category rows |
| 18. Editorial event detail | Shows | Event summary | ✅ | ✅ | Centered hero with scalable time badge, stage number and artist avatar; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/ConcertDetail.kt) |
| 18. Editorial event detail | Shows | Date and time | ✅ | ✅ | — |
| 18. Editorial event detail | Settings | Always show concert detail pages | ✅ | ✅ | Defaults off; applies across editions and does not enable festival editorial data |
| 18. Editorial event detail | Shows | Unknown-date state | ✅ | ✅ | — |
| 18. Editorial event detail | Shows | Editorial description | ✅ | ✅ | Optional content owned by the festival eventDetails feature |
| 18. Editorial event detail | Shows | Labelled information fields | ✅ | ✅ | — |
| 18. Editorial event detail | Shows | Related links | ✅ | ✅ | — |
| 18. Editorial event detail | Actions | Save / remove event | ✅ | ✅ | — |
| 18. Editorial event detail | Shows | Artist has stronger typography than stage | ✅ | ✅ | Without duplicated large artist photo |
| 18. Editorial event detail | Actions | Select / copy editorial text | ✅ | ✅ | — |
| 18. Editorial event detail | Shows | Artist avatar and name | ✅ | ✅ | Header link opens highlighted artist details |
| 18. Editorial event detail | Navigation | Stage header → stage details | ✅ | ✅ | Selected concert retained |
| 18. Editorial event detail | Navigation | Open large stage map | ✅ | ✅ | Map preview and explicit map action |
| 18. Editorial event detail | Navigation | Editorial links → page / website | ✅ | ✅ | — |
| 18. Editorial event detail | Navigation | Return to previous context | ✅ | ✅ | iOS: back navigation |
| 19. Friends — account and setup | Navigation | Open Friends | ✅ | ✅ | iOS: Friends tab. Android: More → Friends. [iOS](../iosApp/Shared/Screens/Friends/FirebaseFriendsView.swift) · [Android](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Friends.kt) |
| 19. Friends — account and setup | Shows | Account sign-in, progress and errors | ✅ | ✅ | A configured Firebase project is required. |
| 19. Friends — account and setup | Actions | Sign in with Apple, Google or email link | ✅ | ✅ | Provider availability depends on Firebase configuration. On iOS, email and key sign-in use the navigation stack. Back from a sent link returns to the address form. [iOS](../iosApp/Shared/Screens/Friends/FirebaseLoginView.swift) · [Android](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Account.kt) |
| 19. Friends — account and setup | Actions | Create a key-only account or sign in with an existing key | ✅ | ✅ | Enter the key or scan its QR code. [Account and key documentation](firebase-friends.md) |
| 19. Friends — account and setup | Shows | Profile setup with badge preview | ✅ | ✅ | An account can sync its own profile before activating a Friends badge. |
| 19. Friends — account and setup | Actions | Enter display name, choose hue, and save profile | ✅ | ✅ | Both platforms use a two-step name and hue flow. |
| 19. Friends — account and setup | Navigation | Activate profile → Friends | ✅ | ✅ | The same friend identity is used for current and archived Rudolstadt editions. |
| 20. Friends — connected state | Shows | Own badge, friend profiles and empty states | ✅ | ✅ | iOS and Android offer an overview and a full friends list. |
| 20. Friends — connected state | Shows | First invitation on iOS | ✅ | — | With no connections, three illustrative initial badges appear above a sharing summary and the invite and QR scan buttons. [Sharing policy](adr/0003-global-friendships.md) |
| 20. Friends — connected state | Shows | Friend recommendations | ✅ | ✅ | Recommendations use the selected edition's concerts and ratings. |
| 20. Friends — connected state | Actions | Add friends, open profile menu, or retry sync | ✅ | ✅ | The manual sync action uses the selected edition's sync controller. |
| 20. Friends — connected state | Navigation | Recommendation → artist, with relevant performance highlighted when available | ✅ | ✅ | — |
| 20. Friends — connected state | Navigation | Open full friends list, recommendations, or a friend profile | ✅ | ✅ | — |
| 21. Profile badge editor | Shows | Display name, selected hue and badge preview | ✅ | ✅ | iOS: sheet. Android: Material bottom sheet. [iOS](../iosApp/Shared/Screens/Friends/FirebaseFriendsView.swift) · [Android](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Account.kt) |
| 21. Profile badge editor | Actions | Edit name, choose colour, save, or cancel | ✅ | ✅ | A non-empty name is required to save. |
| 22. Badge colour selector | Shows | Hue wheel and current colour | ✅ | ✅ | The wheel previews a name and hue together. |
| 22. Badge colour selector | Actions | Choose a hue during setup or editing | ✅ | ✅ | — |
| 23. My invitation QR code | Shows | QR code, instructions, expiry, progress and errors | ✅ | ✅ | Both platforms use a single invitation screen for the QR code and link. |
| 23. My invitation QR code | Actions | Show the QR code or generate a new invitation | ✅ | ✅ | One-time invitation, valid for seven days. A new invitation replaces the previous one. |
| 24. Scan friend QR code | Actions | Scan an invitation | ✅ | ✅ | iOS: in-app camera sheet with permission handling. Android: Google Code Scanner with a fallback screen and retry. [iOS](../iosApp/Shared/Screens/Friends/FriendsQRCodeViews.swift) · [Android scanner](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Friends.kt) · [Retry screen](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/FriendInvitations.kt) |
| 24. Scan friend QR code | Navigation | Camera permissions → app settings | ✅ | ☐ | Android delegates the camera UI to Google Code Scanner. |
| 24. Scan friend QR code | Navigation | Scan or open link → invitation preview | ✅ | ✅ | Signed-in users with an active profile can review and accept the invitation. |
| 25. Share invitation link | Actions | Share invitation link through the system | ✅ | ✅ | The link and QR code convey the same invitation. |
| 25. Share invitation link | Actions | Preview inviter, accept or dismiss, and retry on error | ✅ | ✅ | Acceptance requires an explicit confirmation. The preview describes the shared data. |
| 26. Manage friendships and account | Shows | Sharing policy for concert bookmarks, ratings and notes | ✅ | ✅ | Friends automatically share bookmarks and ratings. Private notes belong to the owner. [Current sharing contract](adr/0003-global-friendships.md) |
| 26. Manage friendships and account | Actions | Edit which fields each friend receives | ☐ | ☐ | The current apps use a fixed sharing policy. |
| 26. Manage friendships and account | Actions | Remove a friend with confirmation | ✅ | ✅ | Ending a friendship applies across supported editions. |
| 26. Manage friendships and account | Actions | Manage or replace a key on a key-only account | ✅ | ✅ | [iOS](../iosApp/Shared/Screens/Friends/FirebaseAccountView.swift) · [Android](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Account.kt) |
| 26. Manage friendships and account | Actions | Sign out or confirm account deletion | ✅ | ✅ | Deletion preserves the local profile and removes cloud data. [Account documentation](firebase-friends.md) |
| 27. Friend's shared profile | Shows | Friend badge and name | ✅ | ✅ | [iOS](../iosApp/Shared/Screens/Friends/SharedFestivalProfileDetailView.swift) · [Android](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/FriendsComponents.kt) |
| 27. Friend's shared profile | Shows | Shared concerts, discoveries, saved events and ratings | ✅ | ✅ | The profile presents data for the selected edition and has an empty state. |
| 27. Friend's shared profile | Shows | Ratings and alternative markers | ✅ | ✅ | — |
| 27. Friend's shared profile | Actions | Open a full list and browse events by day or browse rated artists | ✅ | ✅ | — |
| 27. Friend's shared profile | Navigation | Saved event → concert or highlighted artist. Rating → artist | ✅ | ✅ | The event destination follows the edition and concert detail preference. |
| 28. Recommendations from friends — full list | Shows | Recommended artists, artwork and contributing friends | ✅ | ✅ | [iOS](../iosApp/Shared/Screens/Friends/FriendsRecommendationsSection.swift) · [Android](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/FriendsComponents.kt) |
| 28. Recommendations from friends — full list | Shows | Recommendation reason | ✅ | ✅ | Friend rating or a saved performance with day and time when available. |
| 28. Recommendations from friends — full list | Shows | Empty state | ✅ | ✅ | — |
| 28. Recommendations from friends — full list | Navigation | Recommendation → artist, with relevant performance highlighted when available | ✅ | ✅ | — |
| 28. Recommendations from friends — full list | Navigation | Back → Friends overview | ✅ | ✅ | — |
| 29. More | Shows | Available feature links | ✅ | ✅ | Android: Settings, globe, Information, categories, About, Licenses; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Settings.kt) |
| 29. More | Shows | Available festival information pages | ✅ | ✅ | — |
| 29. More | Actions | Choose entry | ✅ | ✅ | — |
| 29. More | Navigation | Friends (Rudolstadt editions) | ☐ | ✅ | iOS opens Friends from its primary tab. [Android More screen](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Settings.kt) |
| 29. More | Navigation | News (when supported) | ✅ | ◐ | Android: News is a primary destination; no More entry |
| 29. More | Navigation | Park & Ride (current Rudolstadt) | ✅ | ✅ | — |
| 29. More | Navigation | Bus (current Rudolstadt) | ✅ | ✅ | — |
| 29. More | Navigation | About | ✅ | ✅ | — |
| 29. More | Navigation | Donations | ✅ | ☐ | Android: No donation screen |
| 29. More | Navigation | Settings | ✅ | ✅ | — |
| 29. More | Navigation | Festival data and profile sync status | ✅ | ◐ | iOS has a combined page in More. Android has a program status dialog and a separate profile sync panel in Settings. |
| 30. News | Shows | Current-language articles | ✅ | ✅ | iOS: list / sheet; Android: Primary News destination with unread badge; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/News.kt) |
| 30. News | Shows | Headlines and excerpts | ✅ | ✅ | — |
| 30. News | Shows | Publication dates and times | ✅ | ✅ | — |
| 30. News | Shows | Unread indicators (Rudolstadt) | ✅ | ✅ | — |
| 30. News | Shows | Loading / empty / failure states | ✅ | ✅ | — |
| 30. News | Shows | Fallback notices | ✅ | ✅ | — |
| 30. News | Shows | Simpler list (other providers) | ✅ | ☐ | Android: Only current Rudolstadt news provider |
| 30. News | Actions | Refresh news (Rudolstadt) | ✅ | ✅ | iOS offers Refresh in the menu and Retry directly below a loading error. |
| 30. News | Actions | Refresh article list | ✅ | ✅ | iOS: pull-to-refresh, page only |
| 30. News | Actions | Toggle read / unread (Rudolstadt) | ✅ | ✅ | iOS: swipe action |
| 30. News | Actions | Mark all read (Rudolstadt) | ✅ | ✅ | — |
| 30. News | Actions | Confirm bulk read change | ✅ | ☐ | iOS: confirmation dialog; Android: Mark-all-read applies immediately |
| 30. News | Navigation | Article → news details | ✅ | ✅ | — |
| 30. News | Navigation | More → news list | ✅ | ◐ | Android: News primary destination, not a More link |
| 30. News | Navigation | Unread indicator → news | ✅ | ✅ | iOS: tab accessory + sheet; Android: Badge on News navigation item |
| 30. News | Navigation | Close news → previous context | ✅ | ◐ | On iOS, Close and swiping down return to the previous tab. Android: primary destination; Back returns to Programme |
| 31. News detail | Shows | Headline and article | ✅ | ✅ | Android: News detail + related artist/place rows; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/News.kt) |
| 31. News detail | Shows | Publication date and time | ✅ | ✅ | — |
| 31. News detail | Shows | Article introduction | ✅ | ✅ | Android displays the introduction when present. |
| 31. News detail | Shows | Detected links | ✅ | ✅ | iOS draws web cards and artist thumbnails as image attachments. Web cards show a fallback before metadata or images arrive. iOS updates loaded attachment images in place to preserve article layout and selection. Android recognises HTML links and detects links in plain text. [iOS links](../iosApp/Shared/Screens/News/NewsInlineLinks.swift) · [iOS attachments](../iosApp/Shared/Screens/News/NewsAttributedText.swift) · [Native text views](../iosApp/Shared/Screens/News/NativeNewsText.swift) · [Android](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/NewsText.kt) |
| 31. News detail | Shows | Optional YouTube previews | ✅ | ☐ | Android: No news-video detection or player |
| 31. News detail | Shows | Related artists and stages | ✅ | ✅ | — |
| 31. News detail | Shows | Provider-specific related links | ✅ | ◐ | Android currently uses Rudolstadt news links and detected links from the article. |
| 31. News detail | Actions | Read article | ✅ | ✅ | — |
| 31. News detail | Actions | Load / play video | ✅ | ☐ | Android: No news-video detection or player |
| 31. News detail | Actions | Follow article links | ✅ | ✅ | — |
| 31. News detail | Actions | Automatic read marking | ✅ | ✅ | — |
| 31. News detail | Navigation | Related artist → artist details | ✅ | ✅ | — |
| 31. News detail | Navigation | Artist mention → artist details | ✅ | ✅ | Android links artist mentions in the text and shows related artist rows. |
| 31. News detail | Navigation | Related stage → stage details | ✅ | ✅ | — |
| 31. News detail | Navigation | Other links → destinations | ✅ | ✅ | — |
| 31. News detail | Navigation | Back → news list | ✅ | ✅ | — |
| 31. News detail | Navigation | Missing notification article → list | ✅ | ☐ | Android: Not-found state + retry; no list fallback |
| 32. Park & Ride — festival information page | Shows | Current Rudolstadt information | ✅ | ✅ | Android: Combined InformationScreen; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Settings.kt); Android: Combined InformationScreen; also reachable in archives |
| 32. Park & Ride — festival information page | Shows | Arrival / navigation guidance | ✅ | ✅ | — |
| 32. Park & Ride — festival information page | Shows | Two parking locations | ✅ | ✅ | — |
| 32. Park & Ride — festival information page | Shows | Official festival source link | ✅ | ✅ | — |
| 32. Park & Ride — festival information page | Actions | Read arrival guidance | ✅ | ✅ | — |
| 32. Park & Ride — festival information page | Actions | Select parking location | ✅ | ✅ | — |
| 32. Park & Ride — festival information page | Actions | Select official source | ✅ | ✅ | — |
| 32. Park & Ride — festival information page | Navigation | Parking → place details | ✅ | ✅ | — |
| 32. Park & Ride — festival information page | Navigation | Source → festival website | ✅ | ✅ | — |
| 32. Park & Ride — festival information page | Navigation | Back → More | ✅ | ✅ | — |
| 33. Bus timetable | Shows | Current Rudolstadt timetable | ✅ | ◐ | iOS: embedded timetable; Android: External timetable link, no embedded page; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Settings.kt); Android: Only link to external timetable |
| 33. Bus timetable | Shows | External KomBus widget | ✅ | ◐ | Android: External browser/app; not embedded |
| 33. Bus timetable | Shows | Service-dependent content | ✅ | ◐ | Android: External service content not rendered in app |
| 33. Bus timetable | Actions | Use widget controls | ✅ | ◐ | Android: External service only |
| 33. Bus timetable | Navigation | Widget links → destinations | ✅ | ◐ | Android: External service only |
| 33. Bus timetable | Navigation | Back → More | ✅ | ◐ | Android: External Back → Information → More |
| 34. About | Shows | Unofficial app information | ✅ | ✅ | Android: About page + contact/repository/festival links; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Settings.kt) |
| 34. About | Shows | Official festival links | ✅ | ✅ | — |
| 34. About | Shows | Developer information | ✅ | ✅ | — |
| 34. About | Shows | Contact options | ✅ | ✅ | — |
| 34. About | Shows | Licensing introduction | ✅ | ☐ | Android: Licenses link only; no introductory license text |
| 34. About | Actions | Read app information | ✅ | ✅ | — |
| 34. About | Actions | Copy official links | ✅ | ☐ | Android: No copy controls/context menus |
| 34. About | Actions | Copy developer GitHub link | ✅ | ☐ | Android: No copy controls/context menus |
| 34. About | Actions | Copy email address | ✅ | ☐ | Android: No copy controls/context menus |
| 34. About | Navigation | Donations | ✅ | ☐ | Android: No donation screen |
| 34. About | Navigation | Licenses | ✅ | ✅ | — |
| 34. About | Navigation | Festival website | ✅ | ✅ | — |
| 34. About | Navigation | Official app listing | ✅ | ☐ | iOS: App Store link; Android: Apple listing filtered out; no Android-store listing |
| 34. About | Navigation | Developer GitHub page | ✅ | ◐ | Android: Opens app repository, not developer profile |
| 34. About | Navigation | Mail app | ✅ | ✅ | — |
| 34. About | Navigation | Back → More | ✅ | ✅ | — |
| 34. About | Navigation | Open app source repository | ☐ | ✅ | iOS: developer-profile link only; Android: repository link; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Settings.kt) |
| 35. Donations | Shows | Support message | ✅ | ☐ | Android: No donation screen or billing flow; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Settings.kt) |
| 35. Donations | Shows | Five donation options | ✅ | ☐ | — |
| 35. Donations | Shows | Localized purchase prices | ✅ | ☐ | iOS: App Store |
| 35. Donations | Shows | Explanatory / disclaimer text | ✅ | ☐ | — |
| 35. Donations | Shows | Product-loading indicator | ✅ | ☐ | — |
| 35. Donations | Actions | Choose donation amount | ✅ | ☐ | — |
| 35. Donations | Actions | Start in-app purchase | ✅ | ☐ | — |
| 35. Donations | Navigation | Open platform purchase flow | ✅ | ☐ | iOS: App Store |
| 35. Donations | Navigation | Back → More / About | ✅ | ☐ | — |
| 36. Licenses — list | Shows | Third-party libraries | ✅ | ✅ | Android: Flat license/source link list; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Settings.kt) |
| 36. Licenses — list | Shows | Data-source acknowledgements | ✅ | ✅ | — |
| 36. Licenses — list | Shows | License names | ✅ | ✅ | — |
| 36. Licenses — list | Shows | Library / data-source groups | ✅ | ☐ | Android: Single flat list |
| 36. Licenses — list | Actions | Browse entries | ✅ | ✅ | — |
| 36. Licenses — list | Navigation | Entry → license detail | ✅ | ◐ | Android: External license/source URL; no native detail page |
| 36. Licenses — list | Navigation | Back → About | ✅ | ✅ | — |
| 37. License detail | Shows | Component / source name | ✅ | ◐ | Android: External license/source URLs, no native details; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Settings.kt); Android: External source/license page only; no in-app detail viewer |
| 37. License detail | Shows | License type | ✅ | ◐ | Android: External source/license page only; no in-app detail viewer |
| 37. License detail | Shows | Copyright | ✅ | ◐ | Android: External source/license page only; no in-app detail viewer |
| 37. License detail | Shows | Explanatory notes | ✅ | ☐ | Android: No app-specific license detail notes |
| 37. License detail | Shows | Full license text (where applicable) | ✅ | ◐ | Android: External source/license page only; no in-app detail viewer |
| 37. License detail | Actions | Read license | ✅ | ◐ | Android: External source/license page only; no in-app detail viewer |
| 37. License detail | Actions | Select / copy license text | ✅ | ◐ | Android: External source/license page only; no in-app detail viewer |
| 37. License detail | Navigation | Repository / source website | ✅ | ◐ | Android: External source/license page only; no in-app detail viewer |
| 37. License detail | Navigation | Back → license list | ✅ | ✅ | Android: System Back from external handler |
| 38. Settings | Shows | Selected festival and festival year | ✅ | ✅ | Separate rows. A single available year is shown as a value. [Selection behavior](festival-data.md#festival-integrations) |
| 38. Settings | Shows | Current / archive / experimental explanation | ✅ | ✅ | — |
| 38. Settings | Shows | Notification status (news supported) | ✅ | ◐ | Android: Stored preference shown; external permission changes not rechecked |
| 38. Settings | Shows | Schedule day-selector preference | ✅ | ☐ | Android: No setting; fixed scrollable day tabs |
| 38. Settings | Shows | AI-summary preference (when supported) | ✅ | ✅ | — |
| 38. Settings | Shows | Rating-symbol preference | ✅ | ✅ | — |
| 38. Settings | Shows | Language-settings link | ✅ | ✅ | — |
| 38. Settings | Actions | Switch festival | ✅ | ✅ | — |
| 38. Settings | Actions | Choose a year for the selected festival | ✅ | ✅ | Available when the festival has multiple editions. |
| 38. Settings | Actions | Choose compact day selector | ✅ | ☐ | iOS: toolbar menu; Android: No compact day-menu mode |
| 38. Settings | Actions | Choose day-tab selector | ✅ | ◐ | iOS: segmented day tabs; Android: Day tabs always used; no selector-style setting |
| 38. Settings | Actions | Toggle AI summaries | ✅ | ◐ | Android: Artist details honour toggle; timeline does not check setting |
| 38. Settings | Actions | Choose hearts / flames | ✅ | ✅ | — |
| 38. Settings | Actions | Activate news notifications | ✅ | ✅ | — |
| 38. Settings | Navigation | Switch edition content | ✅ | ✅ | iOS: root reload |
| 38. Settings | Navigation | Open notification settings | ✅ | ✅ | iOS: app Settings |
| 38. Settings | Navigation | Open app-language settings | ✅ | ✅ | iOS: app Settings |
| 38. Settings | Navigation | Back → More | ✅ | ✅ | — |
| 38. Settings | Navigation | Return to loading failure | ✅ | ☐ | iOS: close Settings sheet; Android: Settings unavailable while content gate fails |
| 38. Settings | Actions | Choose system-following app theme | ☐ | ✅ | iOS: follows system automatically; Android: explicit theme option; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Settings.kt) |
| 38. Settings | Actions | Choose light app theme | ☐ | ✅ | iOS: no app override; Android: Light selection; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Settings.kt) |
| 38. Settings | Actions | Choose dark app theme | ☐ | ✅ | iOS: no app override; Android: Dark selection; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Settings.kt) |
| 38. Settings | Actions | Toggle wallpaper-based app colours | ☐ | ✅ | iOS: no wallpaper palette; Android: dynamic colours, API 31+; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/MainActivity.kt) |
| 39. Data & Sync | Shows | Festival program source and refresh status | ✅ | ✅ | iOS: More → Data & Sync. Android: tap the festival title or source notice. [iOS](../iosApp/Shared/Screens/More/SyncStatusView.swift) · [Android](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Page.kt) |
| 39. Data & Sync | Shows | Artist / event / stage counts | ✅ | ☐ | Android's source dialog shows edition, source and time zone. |
| 39. Data & Sync | Shows | Last program download | ✅ | ◐ | Android shows a timestamp for the remote source. |
| 39. Data & Sync | Actions | Check festival data for updates | ✅ | ✅ | — |
| 39. Data & Sync | Shows | Firebase account and personal profile sync status | ✅ | ◐ | iOS shows account and sync status together. Android shows sign-in in Friends and sync status in Settings when signed in. [Android sync panel](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/OwnProfileSync.kt) |
| 39. Data & Sync | Shows | Last successful profile sync | ✅ | ☐ | Android's sync panel shows the current phase and errors. |
| 39. Data & Sync | Actions | Retry personal profile sync | ✅ | ✅ | Available through the sync UI and Friends on both platforms. |
| 40. In-app web content | Shows | Artist website | ✅ | ◐ | iOS: Safari / embedded page; Android: External ACTION_VIEW handlers only; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/PlatformActions.kt); Android: ACTION_VIEW external app/browser; no in-app web surface |
| 40. In-app web content | Shows | Festival information page | ✅ | ◐ | Android: ACTION_VIEW external app/browser; no in-app web surface |
| 40. In-app web content | Shows | Editorial link destination | ✅ | ◐ | Android: ACTION_VIEW external app/browser; no in-app web surface |
| 40. In-app web content | Shows | Web-content presentation | ✅ | ◐ | iOS: Safari / embedded page; Android: ACTION_VIEW external app/browser; no in-app web surface |
| 40. In-app web content | Actions | Read website | ✅ | ◐ | Android: ACTION_VIEW external app/browser; no in-app web surface |
| 40. In-app web content | Actions | Use website controls | ✅ | ◐ | Android: ACTION_VIEW external app/browser; no in-app web surface |
| 40. In-app web content | Actions | Use browser controls | ✅ | ◐ | iOS: Safari controls; Android: ACTION_VIEW external app/browser; no in-app web surface |
| 40. In-app web content | Navigation | Website links → destinations | ✅ | ◐ | Android: ACTION_VIEW external app/browser; no in-app web surface |
| 40. In-app web content | Navigation | Close browser → source screen | ✅ | ◐ | iOS: dismiss Safari; Android: ACTION_VIEW external app/browser; no in-app web surface |
| 40. In-app web content | Navigation | Back → source screen | ✅ | ◐ | Android: ACTION_VIEW external app/browser; no in-app web surface |
| 40. In-app web content | Navigation | Social / music → installed app | ✅ | ✅ | Android: ACTION_VIEW resolves installed handler |
| 41. News notification prompt | Shows | Notification explanation | ✅ | ✅ | iOS: pre-permission sheet; Android: Settings entry only; no separate pre-prompt; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Settings.kt); Android: Settings shows background-notification explanation |
| 41. News notification prompt | Shows | Activate / decide-later options | ✅ | ◐ | Android: Settings toggle only; no pre-prompt |
| 41. News notification prompt | Actions | Activate notifications | ✅ | ✅ | Android: Settings toggle requests permission when needed |
| 41. News notification prompt | Actions | Defer decision | ✅ | ☐ | Android: No separate notification pre-prompt |
| 41. News notification prompt | Actions | Dismiss prompt | ✅ | ☐ | Android: No separate notification pre-prompt |
| 41. News notification prompt | Navigation | Request notification permission | ✅ | ✅ | iOS: system prompt; Android: POST_NOTIFICATIONS request from Settings |
| 41. News notification prompt | Navigation | Defer / dismiss → current section | ✅ | ☐ | iOS: close prompt sheet; Android: No separate notification pre-prompt |
| 41. News notification prompt | Navigation | Later access through Settings | ✅ | ✅ | Android: Notification toggle + system-settings link |
| 42. Festival-data loading / unavailable state | Shows | Loading indicator | ✅ | ✅ | Android: Spinner / generic failure + retry; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Page.kt) |
| 42. Festival-data loading / unavailable state | Shows | Loading explanation | ✅ | ☐ | Android: Spinner only before content; no loading description |
| 42. Festival-data loading / unavailable state | Shows | Connection failure | ✅ | ☐ | Android: Generic load failure; no cause-specific user message |
| 42. Festival-data loading / unavailable state | Shows | Server failure | ✅ | ☐ | Android: Generic load failure; no cause-specific user message |
| 42. Festival-data loading / unavailable state | Shows | API failure | ✅ | ☐ | Android: Generic load failure; no cause-specific user message |
| 42. Festival-data loading / unavailable state | Shows | Local-file failure | ✅ | ☐ | Android: Generic load failure; no cause-specific user message |
| 42. Festival-data loading / unavailable state | Actions | Retry loading | ✅ | ✅ | — |
| 42. Festival-data loading / unavailable state | Actions | Open website (server failures) | ✅ | ☐ | Android: No website action in startup-failure UI |
| 42. Festival-data loading / unavailable state | Actions | Choose another edition through Settings | ✅ | ☐ | Android: No Settings route before content loads |
| 42. Festival-data loading / unavailable state | Navigation | Successful loading → main navigation | ✅ | ✅ | iOS: tab interface |
| 42. Festival-data loading / unavailable state | Navigation | Open Settings | ✅ | ☐ | iOS: sheet; Android: No Settings route before content loads |
| 42. Festival-data loading / unavailable state | Navigation | Website → external destination | ✅ | ☐ | Android: No website action in startup-failure UI |
| App | Shared behaviour | Open contextual event information | ✅ | ◐ | iOS: context preview. Android: action sheet with concert context and actions. |
| App | Shared behaviour | Concert preview or action sheet: artist image, time, stage and rating | ✅ | ✅ | Android shows this information in its long-press action sheet. [Android concert actions](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/ArtistActions.kt) |
| App | Shared behaviour | Concert preview or action sheet: optional summary | ✅ | ✅ | Android shows the selected-language summary when summaries are enabled. |
| App | Shared behaviour | Concert preview or action sheet: private note | ✅ | ☐ | Android's concert action sheet omits private notes. |
| App | Shared behaviour | Concert preview or action sheet: friend attendance | ✅ | ☐ | Android's concert action sheet omits friend badges. |
| App | Shared behaviour | Saving: edition-dependent | ✅ | ✅ | — |
| App | Shared behaviour | Protect against accidental removal | ✅ | ☐ | iOS toggles bookmarks directly. My Plan and filters that may hide a removed event offer Undo for the latest removal, including the last concert of the day. The eight-second timeout is suspended for VoiceOver. Android toggles bookmarks immediately. |
| App | Shared behaviour | Artist editing: metadata-dependent | ✅ | ✅ | — |
| App | Shared behaviour | Notes: private, own-device sync | ✅ | ✅ | The signed-in user's own notes sync through Firebase where supported and remain private. [Profile sync](firebase-friends.md) |
| App | Shared behaviour | Friend sharing: events and ratings | ✅ | ✅ | Concert bookmarks and ratings are shared with connected friends for supported editions. [Current sharing contract](adr/0003-global-friendships.md) |
| App | Shared behaviour | Accessible schedule presentation | ✅ | ✅ | iOS uses a list with scalable text for accessibility sizes. Android: List forced at fontScale ≥ 1.3 |
| App | Shared behaviour | Timeline details: zoom-dependent | ✅ | ✅ | Android: Cell size gates time, country, summary, indicators |
| App | Shared behaviour | Avoid duplicate map content | ✅ | ✅ | iOS: hidden map-sheet preview; Android: Map preview hidden inside place panel |
| App | Shared behaviour | Nearby-stage visibility | ✅ | ✅ | iOS: hidden in map sheet; Android: Nearby places remain visible in map panel |
| App | Shared behaviour | Editorial details: festival event routes | ✅ | ✅ | Concert details open when the edition has the feature or the user enables the preference. |
| App | Shared behaviour | Schedule / stage rows → concert detail or highlighted artist | ✅ | ✅ | Both platforms use the festival feature and the display preference to select the route. |
| App | Shared behaviour | Unread news entry point | ✅ | ✅ | iOS: tab accessory, iOS 26+; Android: Unread-count badge on News navigation item |
| App | Shared behaviour | Read controls: Rudolstadt news only | ✅ | ✅ | — |
| App | Shared behaviour | Cache-management availability | ✅ | ☐ | iOS: hidden controls; Android: No cache-management controls |
| App | Shared behaviour | Sharing / purchases / permissions: system UI | ✅ | ◐ | Android: System sharing/permissions; no purchases |
| App | Shared behaviour | Incoming artist links → matching edition | ✅ | ✅ | Android: Manifest VIEW link → edition switch → artist route |
| App | Shared behaviour | Incoming artist links → artist details | ✅ | ✅ | Android: ArtistPublicLink parsing and availability check |
| App | Shared behaviour | News notifications → news destination | ✅ | ✅ | Android: WorkManager notification PendingIntent → news/{id} |
| 43. Genre artist list | Shows | Genre title | ☐ | ✅ | iOS: no dedicated genre page; Android: GenreScreen; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Artists.kt) |
| 43. Genre artist list | Shows | Matching genre artists | ☐ | ✅ | iOS: global filter only; Android: independent list; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Artists.kt) |
| 43. Genre artist list | Actions | Browse genre without changing catalog filters | ☐ | ✅ | iOS: no dedicated route; Android: local matching query; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Artists.kt) |
| 43. Genre artist list | Actions | Rate directly from genre list | ☐ | ✅ | iOS: no genre page; Android: ArtistRow rating action; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Artists.kt) |
| 43. Genre artist list | Navigation | Artist → artist details | ☐ | ✅ | iOS: no genre page; Android: artist route; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Artists.kt) |
| 43. Genre artist list | Navigation | Back → artist details | ☐ | ✅ | iOS: no genre page; Android: normal back stack; [Android source](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Artists.kt) |
| 44. My Plan | Shows | Selected day's concerts, walking gaps and empty state | ✅ | ✅ | [iOS](../iosApp/Shared/Screens/Schedule/PersonalPlanTimelineView.swift) · [Android](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/PersonalPlan.kt) |
| 44. My Plan | Actions | Change the day or include recommendations when available | ✅ | ✅ | Both platforms retain a separate view of saved concerts. |
| 44. My Plan | Navigation | Tap a concert → concert detail or highlighted artist | ✅ | ✅ | The destination follows the edition and concert detail preference. |

## Source references

- [Tab navigation](../iosApp/Shared/App/RootTabView.swift)
- [Detail routes](../iosApp/Shared/App/Navigation/AppNavigationRoute.swift)
- [Screen implementations](../iosApp/Shared/Screens)
- [Festival registration](../iosApp/Shared/Data/FestivalRegistry.swift)
- [Loading / failure states](../iosApp/Shared/App/FestivalDataGate.swift)
- [Friends, profile setup and invitations](../iosApp/Shared/Screens/Friends/FirebaseFriendsView.swift)
- [Firebase login](../iosApp/Shared/Screens/Friends/FirebaseLoginView.swift)
- [Friend profile details](../iosApp/Shared/Screens/Friends/SharedFestivalProfileDetailView.swift)

## Design references

- [Material navigation bars](https://m3.material.io/components/navigation-bar/guidelines)
- [Material bottom sheets](https://m3.material.io/components/bottom-sheets/guidelines)
- [Material menus](https://m3.material.io/components/menus/guidelines)
- [Material dialogs](https://m3.material.io/components/dialogs/guidelines)
- [Material toolbars](https://m3.material.io/components/toolbars/guidelines)
- [Android snackbars and Undo](https://developer.android.com/develop/ui/compose/components/snackbar)
- [Android navigation principles](https://developer.android.com/guide/navigation/principles)
- [Android adaptive navigation](https://developer.android.com/design/ui/mobile/guides/layout-and-content/layout-and-nav-patterns)
- [Android web-content options](https://developer.android.com/develop/ui/views/layout/webapps)

## Android source references

- [Composition and routes](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/AppUI.kt) · [Page layout and load status](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Page.kt) · [Program rows](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/ProgramRows.kt) · [Intents](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/PlatformActions.kt)
- [Activity, theme, foreground refresh](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/MainActivity.kt)
- [Artist catalog, country/genre/detail pages](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Artists.kt)
- [Ratings and note editor](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/ArtistActions.kt)
- [Programme, filters, category/editorial content](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Schedule.kt)
- [Timeline, zoom gestures, quick actions](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Timeline.kt)
- [Map controls](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Maps.kt) · [Festival map](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/FestivalMap.kt) · [Places](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/PlaceScreen.kt) · [Site plan](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/SitePlanView.kt) · [World map](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/WorldScreen.kt)
- [Globe rendering and reset](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Globe.kt)
- [Image states and full-screen viewer](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Design.kt)
- [News list and article details](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/News.kt)
- [Background news delivery](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/NewsWorker.kt)
- [Music preview playback](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/MusicPreview.kt)
- [Settings, travel information, About, licenses](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Settings.kt)
- [Friends navigation](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Friends.kt) · [Home](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/FriendsHome.kt) · [Lists](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/FriendsLists.kt) · [Invitations](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/FriendInvitations.kt) · [Account actions](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/FriendsAccount.kt)
- [Firebase account screens](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/Account.kt)
- [Friends UI Automator coverage](../androidScreenshotTests/src/main/kotlin/de/leongeorgi/rudolstadt/screenshots/FriendsLayoutTests.kt)
- [My Plan UI Automator coverage](../androidScreenshotTests/src/main/kotlin/de/leongeorgi/rudolstadt/screenshots/PersonalPlanTests.kt)
- [State, local changes, loading, recommendations](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/AppModel.kt)
- [Edition catalogs and capabilities](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/data/FestivalContent.kt)
- [Program/news fetching and caches](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/data/FestivalRepository.kt)
- [Local preferences and profiles](../androidApp/src/main/kotlin/de/leongeorgi/rudolstadt/android/data/LocalSettings.kt)
- [Permissions and incoming links](../androidApp/src/main/AndroidManifest.xml)

## iOS comparison references

- [Settings and appearance](../iosApp/Shared/Screens/More/SettingsView.swift)
- [Map controls and categories](../iosApp/Shared/Screens/Map/MapOverview.swift)
- [Artist catalog navigation](../iosApp/Shared/Screens/Artist/Overview/ArtistBrowseView.swift)
- [Artist catalog rating display](../iosApp/Shared/Screens/Artist/Overview/ArtistCell.swift)
- [Country-list controls](../iosApp/Shared/Screens/Artist/Overview/ArtistCountryListRouteView.swift)
- [Globe controls and accessibility](../iosApp/Shared/Screens/Artist/Overview/ArtistWorldMapView.swift)
- [Artist details and event highlighting](../iosApp/Shared/Screens/Artist/Detail/ArtistDetailView.swift)
- [Timeline controls](../iosApp/Shared/Screens/Schedule/ScheduleTimelineContentView.swift)
- [Schedule list rows](../iosApp/Shared/Screens/Schedule/ScheduleListView.swift)
- [Event context-menu actions](../iosApp/Shared/SharedUI/EventActions/EventContextMenu.swift)
- [About links](../iosApp/Shared/Screens/More/AboutView.swift)
