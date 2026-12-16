import PDFKit
import SwiftUI

/// PDFKit keeps the original vector plan zoomable and available offline.
struct FestivalPlanDocumentView {
    let document: PDFDocument

    private func makePDFView() -> PDFView {
        let view = PDFView()
        view.document = document
        view.autoScales = true
        view.displayMode = .singlePage
        return view
    }
}

#if os(iOS)
extension FestivalPlanDocumentView: UIViewRepresentable {
    func makeUIView(context: Context) -> PDFView { makePDFView() }
    func updateUIView(_ view: PDFView, context: Context) {}
}
#else
extension FestivalPlanDocumentView: NSViewRepresentable {
    func makeNSView(context: Context) -> PDFView { makePDFView() }
    func updateNSView(_ view: PDFView, context: Context) {}
}
#endif
