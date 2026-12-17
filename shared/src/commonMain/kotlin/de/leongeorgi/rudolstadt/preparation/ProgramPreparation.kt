package de.leongeorgi.rudolstadt.preparation

import de.leongeorgi.rudolstadt.festival.*
import kotlinx.datetime.LocalDate

/** One common preparation path for remote data, old caches, archives and experiments. */
object ProgramPreparation {
    /**
     * Bind canonical catalog references and display context without rebuilding metadata providers.
     */
    @Throws(Exception::class)
    fun bindContext(
        input: FestivalProgram,
        days: List<OccurrenceDay>,
        zone: String,
        defaultLanguage: String,
    ): FestivalProgram {
        require(valid(input, days.map { it.date })) { "Invalid festival snapshot" }
        val artists =
            input.artists.map {
                if (it.defaultLanguage == defaultLanguage) it
                else it.copy(defaultLanguage = defaultLanguage)
            }
        val places =
            input.places.map {
                if (it.defaultLanguage == defaultLanguage) it
                else it.copy(defaultLanguage = defaultLanguage)
            }
        val artistsByID = artists.associateBy { it.artistID }
        val placesByID = places.associateBy { it.placeKey }
        val daysByID = days.associateBy { it.date.id }
        val events =
            input.events.map { original ->
                val artist = artistsByID.getValue(original.artist.artistID)
                val stage = placesByID[original.stage.placeKey] ?: original.stage
                val day = original.assignedDay?.date?.id?.let { daysByID[it] }
                if (
                    artist === original.artist &&
                        stage === original.stage &&
                        day == original.assignedDay &&
                        zone == original.zoneID
                )
                    original
                else original.copy(artist = artist, stage = stage, assignedDay = day, zoneID = zone)
            }
        return input.copy(
            artists = artists,
            places = places,
            events = events,
            year = days.firstOrNull()?.date?.year ?: input.year,
        )
    }

    @Throws(Exception::class)
    fun prepare(
        input: FestivalProgram,
        rules: ProgramRules,
        artistResources: ArtistResources,
        placeResources: PlaceResources,
        tagPolicy: ProgramTagPolicy,
    ): PreparedProgram {
        val artists = artistResources.prepare(input.artists, rules.defaultLanguage)
        val locations = placeResources.prepare(input, rules)
        val tags = tags(input.events, tagPolicy)
        val assignment =
            FestivalDays.assign(input.events, rules.zone, rules.boundaryHour, rules.earliestDate)
        val enriched = input.copy(artists = artists, areas = locations.areas, places = locations.places)
        val events = enriched.bindEvents(rules, assignment, DurationResolver.resolve(input.events), tags)
        val program = enriched.copy(events = events)
        require(valid(program, assignment.days)) { "Invalid prepared festival program" }
        return PreparedProgram(
            program, assignment.days, artistResources.groupings(), locations, tags,
            placeResources.matrix, artistResources.similarities, rules.automaticPlanning,
        )
    }

    private fun FestivalProgram.bindEvents(
        rules: ProgramRules,
        assignment: DayAssignment,
        durations: Map<Long, EventDuration>,
        tags: List<ProgramTag>,
    ): List<ProgramOccurrence> {
        val days = assignment.days.associateBy { it.id }
        val byTag = tags.associateBy { it.tagID }
        val byArtist = artists.associateBy { it.artistID }
        val byPlace = places.associateBy { it.placeKey }
        return events.map { event ->
            event.copy(
                artist = byArtist[event.artist.artistID] ?: event.artist,
                stage =
                    byPlace[event.stage.placeKey]
                        ?: event.stage.copy(defaultLanguage = rules.defaultLanguage),
                tags = event.tags.mapNotNull { byTag[it.tagID] },
                assignedDay =
                    assignment.eventDays[event.eventID]
                        ?.let { days[it] }
                        ?.let { OccurrenceDay(it) },
                eventDuration = durations[event.eventID],
                zoneID = rules.zone,
            )
        }
    }

    fun tags(events: List<ProgramOccurrence>, policy: ProgramTagPolicy): List<ProgramTag> =
        events
            .flatMap { it.tags }
            .distinctBy { it.tagID }
            .sortedWith { a, b ->
                fun rank(tag: ProgramTag) =
                    policy.discoveryOrder?.indexOf(tag.titles["de"])?.takeIf { it >= 0 }
                        ?: Int.MAX_VALUE
                val order = rank(a).compareTo(rank(b))
                if (order != 0) order else compareTagIDs(a.tagID, b.tagID)
            }
            .map { tag ->
                val name = tag.titles["de"].orEmpty()
                tag.copy(
                    titles = policy.titleOverrides[name] ?: tag.titles,
                    introductionTexts = tag.introductionTexts ?: policy.introductions[name],
                    isDiscoverable = policy.discoveryOrder?.contains(name) ?: true,
                    showsOnTimeline = name !in policy.hiddenTimelineNames,
                )
            }

    private fun compareTagIDs(a: String, b: String): Int {
        val first = a.toLongOrNull()
        val second = b.toLongOrNull()
        return if (first != null && second != null) first.compareTo(second) else a.compareTo(b)
    }

    fun valid(program: FestivalProgram, days: List<ProgramDay>): Boolean {
        val events = program.events.map { it.eventID }.toSet()
        val artists = program.artists.map { it.artistID }.toSet()
        val places = program.places.map { it.placeKey }.toSet()
        val byDay = days.associateBy { it.id }
        if (events.size != program.events.size || artists.size != program.artists.size ||
            places.size != program.places.size || byDay.size != days.size) return false
        if (program.eventDetails?.validFor(events) == false) return false
        if (!days.all { day ->
            day.start.isFinite() && day.end.isFinite() && (day.end - day.start).isFinite() &&
                day.end > day.start && runCatching { LocalDate(day.year, day.month, day.day) }.isSuccess
        }) return false
        return program.events.all { event ->
            val day = event.assignedDay?.let { byDay[it.date.id] ?: return false }
            val start = event.startTimestamp
            event.artist.artistID in artists &&
                (!event.stage.isMetadataAvailable || event.stage.placeKey in places) &&
                (event.eventDuration == null || event.eventDuration.minutes in 1..1440) &&
                (start == null || start.isFinite() && (day == null || start >= day.start && start < day.end))
        }
    }
}

internal fun bilingual(de: String?, en: String?): Map<String, String> = buildMap {
    de?.takeIf { it.isNotEmpty() }?.let { put("de", it) }
    en?.takeIf { it.isNotEmpty() }?.let { put("en", it) }
}
