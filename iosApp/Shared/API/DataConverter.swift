import Foundation
import OSLog
import RudolstadtCore

func sourceJSONString(_ data: Data) throws -> String {
    guard let json = String(data: data, encoding: .utf8) else {
        throw CocoaError(.fileReadInapplicableStringEncoding)
    }
    return json
}

func convertFestivalSourceToEntities(
    apiData: RudolstadtPayload,
    extraData: ExtraDataCollection
) throws -> FestivalData {
    try convertFestivalSourceToProgram(apiData: apiData, extraData: extraData).native()
}

func convertFestivalSourceToProgram(
    apiData: RudolstadtPayload, extraData: ExtraDataCollection
) throws -> FestivalProgram {
    try KotlinCore.bridge.programFromRudolstadtPayload(
        payload: apiData, extraData: extraData,
        year: Int32(FestivalConfiguration.year), fold: KotlinCore.foldProgramText)
}

func convertAPINewsItemToNewsItem(apiNewsItem: APINewsItem) -> NewsItem {
    apiNewsItem.message()
}
