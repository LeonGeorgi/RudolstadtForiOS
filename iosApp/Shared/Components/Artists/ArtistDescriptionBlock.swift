import SwiftUI

struct ArtistDescriptionBlock: View {
    let description: String?

    var body: some View {
        if let description, !description.isEmpty {
            Text(description)
                .font(.body)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
