//
// Created by Leon on 27.02.20.
// Copyright (c) 2020 Leon Georgi. All rights reserved.
//

import Foundation
import SwiftUI

struct NewsItemCell: View {
    let newsItem: NewsItem

    @EnvironmentObject var settings: UserSettings

    var body: some View {
        NewsListItemLink(id: newsItem.id) {
            NavigationLink(value: AppNavigationRoute.news(id: newsItem.id)) {
                NewsRowContent(
                    title: newsItem.formattedShortDescription,
                    summary: newsItem.formattedLongDescription.isEmpty
                        ? newsItem.formattedContent : newsItem.formattedLongDescription,
                    timestamp: "\(newsItem.dateAsString) \(newsItem.timeAsString)",
                    isRead: settings.readNews.contains(newsItem.id))
            }
        }
    }
}

struct NewsItemCell_Previews: PreviewProvider {
    static var previews: some View {
        NewsItemCell(newsItem: .example)
            .environmentObject(UserSettings())
            .padding()
            .background(Color(.systemGroupedBackground))
    }
}
