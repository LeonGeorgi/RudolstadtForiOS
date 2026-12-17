import Foundation
import RudolstadtCore

typealias NewsItem = NewsMessage
extension NewsMessage: @retroactive Identifiable, @unchecked @retroactive Sendable {
    public typealias ID = Int
    public var id: Int { Int(newsID) }
    convenience init(
        id: Int, languageCode: String, dateAsString: String, timeAsString: String,
        shortDescription: String, longDescription: String, content: String
    ) {
        self.init(
            newsID: Int64(id), languageCode: languageCode, dateAsString: dateAsString,
            timeAsString: timeAsString, shortDescription: shortDescription, longDescription: longDescription,
            content: content)
    }

    var isInCurrentLanguage: Bool {
        isInLanguage(.current)
    }

    func isInLanguage(_ locale: Locale) -> Bool {
        languageCode == (locale.appLanguageCodeIdentifier == "de" ? "de" : "en")
    }

    var formattedShortDescription: String {
        formatString(shortDescription)
    }

    var formattedLongDescription: String {
        formatString(longDescription)
    }

    var formattedContent: String {
        formatString(content)
    }

    func matches(searchTerm: String) -> Bool {
        matches(searchTerm: searchTerm, locale: .current)
    }

    func matches(searchTerm: String, locale: Locale) -> Bool {
        let fields = [
            dateAsString, timeAsString, shortDescription, formattedLongDescription,
            formattedContent,
        ].map { normalize(string: $0, locale: locale) }
        return TextSearch.shared.all(fields: fields, search: searchTerm)
    }

    static let example = NewsItem(
        id: 532,
        languageCode: "de",
        dateAsString: "05.10.2018",
        timeAsString: "12:24",
        shortDescription: "HINWEIS!",
        longDescription: "GefÃ¤lschte Mails im Namen des Festivals im Umlauf",
        content:
            "Man kennt es ja schon: StÃ¤ndig befinden sich eigenartige Zahlungsaufforderungen im Mailpostfach. Jetzt werden solche Mails auch mit Absendern verschickt, die vorgaukeln zum Rudolstadt-Festival zu gehÃ¶ren.<br>Eine ÃœberprÃ¼fung hat ergeben, dass aus unseren Systemen keine Daten abgefischt wurden. Falls Sie eine solche Mail erhalten haben, ist Ihre Adresse eher zufÃ¤llig in demselben Topf gelandet, aus dem wohl tausende Mails in unserem Namen verschickt wurden.<br>Darum die dringende WARNUNG vor Mails, die im Betreff Stichworte wie Rechnung, Zahlungsaufforderung, Merchandise, Bestellungseingang, Korrektur, Invoice u.Ã¤. enthalten! Auf KEINEN Fall mitgeschickte AnhÃ¤nge Ã¶ffnen! Ist das schon passiert, dann UNBEDINGT das eigene System mit einer entsprechenden Software auf SchÃ¤den scannen!<br>Sollten wider Erwarten doch weitere Spam-Mails kursieren, bitten wir um einen Hinweis. Danke dafÃ¼r und viele GrÃ¼ÃŸe vom Festival-Team!<br>"
    )
}
