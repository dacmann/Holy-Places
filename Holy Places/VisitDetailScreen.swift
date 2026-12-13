//
//  VisitDetailScreen.swift
//  Holy Places
//
//  Copyright © 2026 Derek Cordon. All rights reserved.
//

import AppIntents
import CoreData
import SwiftUI
import UIKit

struct VisitDetailScreen: View {
    var visit: Visit
    var onEdit: () -> Void
    var onPhoto: (UIImage) -> Void
    var onSwipe: (Int) -> Void

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private var isRegularWidth: Bool { horizontalSizeClass == .regular }
    private var nameSize: CGFloat { isRegularWidth ? 30 : 26 }
    private var dateSize: CGFloat { isRegularWidth ? 28 : 24 }
    private var ordinanceSize: CGFloat { isRegularWidth ? 22 : 18 }

    var body: some View {
        GeometryReader { geo in
            let commentText = (visit.comments ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let image = displayImage
            let contentWidth = max(geo.size.width - 32, 1)
            // The note scrolls on its own. Changing visits stays on the title,
            // photo, and empty space, so reading a long note does not swipe away.
            VisitDetailLayout(
                spacing: 10,
                hasNotes: !commentText.isEmpty,
                hasPhoto: image != nil,
                isRegularWidth: isRegularWidth,
                notesIdeal: notesHeight(commentText, width: contentWidth),
                photoIdeal: image.map { fittedPhotoHeight($0, width: contentWidth) } ?? 0
            ) {
                detailHeader(width: contentWidth)
                    .contentShape(Rectangle())
                    .gesture(swipeGesture)

                if !commentText.isEmpty {
                    ScrollView {
                        Text(commentText)
                            .font(.custom("Baskerville", size: 18))
                            .foregroundStyle(Color(uiColor: .label))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                }

                if let image {
                    visitPhoto(image)
                }

                Color.clear
                    .contentShape(Rectangle())
                    .gesture(swipeGesture)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
        }
        .background(Color(uiColor: .systemBackground))
        .ignoresSafeArea(.keyboard)
        .navigationTitle("Visit Details")
        .navigationBarTitleDisplayMode(.inline)
        .hideNavigationBarSeparator()
        .hideTabBarWhenCompact()
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Visit Details")
                    .font(.custom("Baskerville", size: 20))
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: onEdit) {
                    Text("Edit")
                        .font(.custom("Baskerville", size: 17))
                }
                .accessibilityLabel("Edit")
            }
        }
        .modifier(SiriVisitAnnotation(visit: visit))
    }

    private func detailHeader(width: CGFloat) -> some View {
        let dateWidth = visit.isFavorite ? max(width - 44, 1) : width
        return VStack(spacing: 10) {
            Text(visit.holyPlace ?? "")
                .font(.custom("Baskerville", size: singleLineFontSize(visit.holyPlace ?? "", base: nameSize, width: width, minimumScale: 0.5)))
                .foregroundStyle(Color(uiColor: nameColor))
                .multilineTextAlignment(.center)
                .lineLimit(1)
                .frame(maxWidth: .infinity)

            Text(dateText)
                .font(.custom("Baskerville", size: singleLineFontSize(dateText, base: dateSize, width: dateWidth, minimumScale: 0.7)))
                .foregroundStyle(Color(uiColor: .label))
                .multilineTextAlignment(.center)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, visit.isFavorite ? 44 : 0)
                .overlay(alignment: .trailing) {
                    if visit.isFavorite {
                        Image(systemName: "star.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(Color(uiColor: .darkTangerine()))
                            .frame(width: 40, height: 40)
                            .accessibilityLabel("Favorite")
                    }
                }

            if !ordinanceItems.isEmpty {
                ordinanceGrid
            }
        }
    }

    private var ordinanceGrid: some View {
        let columns = ordinanceRows
        return VStack(spacing: 6) {
            ForEach(columns, id: \.offset) { row in
                HStack(spacing: 0) {
                    ordinanceLine(row.items[0])
                    if row.items.count > 1 {
                        ordinanceLine(row.items[1])
                    } else {
                        Color.clear.frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    private var ordinanceRows: [(offset: Int, items: [VisitOrdinanceLine])] {
        stride(from: 0, to: ordinanceItems.count, by: 2).map { index in
            let end = min(index + 2, ordinanceItems.count)
            return (index, Array(ordinanceItems[index..<end]))
        }
    }

    private func ordinanceLine(_ item: VisitOrdinanceLine) -> some View {
        Text(item.text)
            .font(.custom("Baskerville", size: ordinanceSize))
            .foregroundStyle(Color(uiColor: item.color))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
    }

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 30)
            .onEnded { value in
                guard abs(value.translation.height) > abs(value.translation.width),
                      abs(value.translation.height) > 40 else { return }
                onSwipe(value.translation.height < 0 ? 1 : -1)
            }
    }

    /// Full size when the line fits. SwiftUI's minimumScaleFactor was shrinking
    /// shorter names inside the custom layout even though they had room.
    private func singleLineFontSize(_ text: String, base: CGFloat, width: CGFloat, minimumScale: CGFloat) -> CGFloat {
        guard width > 1, !text.isEmpty else { return base }
        let font = UIFont(name: "Baskerville", size: base) ?? .systemFont(ofSize: base)
        let textWidth = ceil((text as NSString).size(withAttributes: [.font: font]).width)
        guard textWidth > width else { return base }
        return max(base * minimumScale, floor(base * width / textWidth))
    }

    private func notesHeight(_ text: String, width: CGFloat) -> CGFloat {
        guard !text.isEmpty else { return 0 }
        let font = UIFont(name: "Baskerville", size: 18) ?? .systemFont(ofSize: 18)
        let rect = (text as NSString).boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: font],
            context: nil
        )
        return ceil(rect.height) + 2
    }

    private func fittedPhotoHeight(_ image: UIImage, width: CGFloat) -> CGFloat {
        guard image.size.width > 0, image.size.height > 0 else { return 0 }
        return width * (image.size.height / image.size.width)
    }

    private var dateText: String {
        guard let date = visit.dateVisited else { return "(no date)" }
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMMM dd yyyy"
        return formatter.string(from: date)
    }

    private var nameColor: UIColor {
        switch visit.type {
        case "T": return templeColor
        case "H": return historicalColor
        case "C": return constructionColor
        case "V": return visitorCenterColor
        default: return defaultColor
        }
    }

    private var ordinanceItems: [VisitOrdinanceLine] {
        guard visit.type == "T" else { return [] }
        var items: [VisitOrdinanceLine] = []
        if visit.sealings > 0 {
            items.append(VisitOrdinanceLine(text: "Sealings: \(visit.sealings.description)", color: sealingsColor))
        }
        if visit.endowments > 0 {
            items.append(VisitOrdinanceLine(text: "Endowments: \(visit.endowments.description)", color: endowmentsColor))
        }
        if visit.initiatories > 0 {
            items.append(VisitOrdinanceLine(text: "Initiatories: \(visit.initiatories.description)", color: initiatoriesColor))
        }
        if visit.confirmations > 0 {
            items.append(VisitOrdinanceLine(text: "Confirmations: \(visit.confirmations.description)", color: confirmationsColor))
        }
        if visit.baptisms > 0 {
            items.append(VisitOrdinanceLine(text: "Baptisms: \(visit.baptisms.description)", color: baptismsColor))
        }
        if visit.shiftHrs > 0 {
            items.append(VisitOrdinanceLine(text: "Hours Worked: \(visit.shiftHrs.description)", color: hoursWorkedColor))
        }
        return items
    }

    private var displayImage: UIImage? {
        if let imageData = visit.picture, let image = UIImage(data: imageData) {
            return image
        }
        if showStockPlaceImageOnVisits, let fallback = placeFallbackImage(for: visit) {
            return fallback
        }
        return nil
    }

    private func visitPhoto(_ image: UIImage) -> some View {
        Image(uiImage: image)
            .resizable()
            .scaledToFit()
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .onTapGesture { onPhoto(image) }
            .simultaneousGesture(swipeGesture)
            .accessibilityLabel("Visit photo")
    }

    private func placeFallbackImage(for visit: Visit) -> UIImage? {
        guard let holyPlace = visit.holyPlace else { return nil }
        let context = ad.persistentContainer.viewContext
        let fetchRequest: NSFetchRequest<Place> = Place.fetchRequest()
        fetchRequest.predicate = NSPredicate(format: "name == %@", holyPlace)
        if let results = try? context.fetch(fetchRequest), let place = results.first {
            if let data = place.pictureData { return UIImage(data: data as Data) }
            return nil
        }
        let allFetch: NSFetchRequest<Place> = Place.fetchRequest()
        guard let places = try? context.fetch(allFetch) else { return nil }
        for place in places {
            guard let changes = place.value(forKey: "nameChanges") as? [NameChange] else { continue }
            if let change = changes.first(where: { $0.oldName == holyPlace }) {
                if let cutoff = change.changeDate,
                   let visitDate = visit.dateVisited, visitDate < cutoff,
                   let oldData = change.oldImageData {
                    return UIImage(data: oldData)
                }
                if let data = place.pictureData { return UIImage(data: data as Data) }
            }
        }
        return nil
    }
}

private struct VisitDetailLayout: Layout {
    var spacing: CGFloat
    var hasNotes: Bool
    var hasPhoto: Bool
    var isRegularWidth: Bool
    var notesIdeal: CGFloat
    var photoIdeal: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 0
        let height = proposal.height ?? subviews.first?.sizeThatFits(
            ProposedViewSize(width: width, height: nil)
        ).height ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let expected = 1 + (hasNotes ? 1 : 0) + (hasPhoto ? 1 : 0) + 1
        guard subviews.count == expected, bounds.width > 0 else { return }

        let width = bounds.width
        let header = subviews[0]
        let headerHeight = header.sizeThatFits(ProposedViewSize(width: width, height: nil)).height
        var index = 1
        let notesView: LayoutSubview? = hasNotes ? subviews[index] : nil
        if hasNotes { index += 1 }
        let photoView: LayoutSubview? = hasPhoto ? subviews[index] : nil
        if hasPhoto { index += 1 }
        let remainder = subviews[index]

        let gapCount = (hasNotes ? 1 : 0) + (hasPhoto ? 1 : 0)
        let gaps = CGFloat(gapCount) * spacing
        let available = max(0, bounds.height - headerHeight - gaps)
        let photoFloor = bounds.height * (isRegularWidth ? 0.34 : 0.28)
        let notesMinimum: CGFloat = isRegularWidth ? 210 : 168
        let split = Self.allocate(
            available: available,
            notesIdeal: notesIdeal,
            photoIdeal: photoIdeal,
            photoFloor: photoFloor,
            notesMinimum: notesMinimum,
            hasNotes: hasNotes,
            hasPhoto: hasPhoto
        )

        var y = bounds.minY
        header.place(
            at: CGPoint(x: bounds.minX, y: y),
            proposal: ProposedViewSize(width: width, height: nil)
        )
        y += headerHeight

        if let notesView {
            y += spacing
            notesView.place(
                at: CGPoint(x: bounds.minX, y: y),
                proposal: ProposedViewSize(width: width, height: split.notes)
            )
            y += split.notes
        }
        if let photoView {
            y += spacing
            photoView.place(
                at: CGPoint(x: bounds.minX, y: y),
                proposal: ProposedViewSize(width: width, height: split.photo)
            )
            y += split.photo
        }

        let leftover = max(0, bounds.maxY - y)
        remainder.place(
            at: CGPoint(x: bounds.minX, y: y),
            proposal: ProposedViewSize(width: width, height: leftover)
        )
    }

    static func allocate(
        available: CGFloat,
        notesIdeal: CGFloat,
        photoIdeal: CGFloat,
        photoFloor: CGFloat,
        notesMinimum: CGFloat,
        hasNotes: Bool,
        hasPhoto: Bool
    ) -> (notes: CGFloat, photo: CGFloat) {
        let room = max(0, available)
        guard hasNotes || hasPhoto else { return (0, 0) }

        // Never taller than the photo's own aspect height, so the picture is not cropped.
        let natural = min(max(0, photoIdeal), room)
        if hasPhoto, !hasNotes {
            return (0, natural)
        }

        let notesCap = min(max(0, notesIdeal), room)
        if hasNotes, !hasPhoto {
            return (notesCap, 0)
        }

        let floor = min(natural, max(0, photoFloor))
        if notesIdeal + floor <= room + 1 {
            let notesHeight = max(0, notesIdeal)
            let photoHeight = min(max(0, photoIdeal), max(0, room - notesHeight))
            return (notesHeight, photoHeight)
        }

        var notesHeight = min(notesCap, max(min(notesMinimum, notesCap), room - floor))
        notesHeight = min(notesHeight, room)
        let photoHeight = min(natural, max(0, room - notesHeight))
        return (notesHeight, photoHeight)
    }
}

struct VisitOrdinanceLine: Identifiable {
    var id: String { text }
    var text: String
    var color: UIColor
}

struct SiriVisitAnnotation: ViewModifier {
    var visit: Visit

    func body(content: Content) -> some View {
        if #available(iOS 27.0, *) {
            SiriAnnotatedVisit(visit: visit, content: content)
        } else {
            content
        }
    }
}

@available(iOS 27.0, *)
private struct SiriAnnotatedVisit<Content: View>: View {
    var visit: Visit
    var content: Content

    var body: some View {
        content.appEntityIdentifier(VisitEntity.identifier(for: visit))
    }
}
