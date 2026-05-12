import SwiftUI
import SwiftData

struct TagManagerView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \NFCTag.dateAdded, order: .reverse) private var tags: [NFCTag]
    @State private var showProgramming = false

    var body: some View {
        VStack(spacing: 0) {
            Topbar {
                CircleButton(style: .dark, icon: AnyView(AppIcon.plus(size: 20))) {
                    showProgramming = true
                }
            }
            HStack {
                Text("Tags")
                    .font(.system(size: 38, weight: .heavy))
                    .tracking(-1)
                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 18)

            ScrollView {
                VStack(spacing: 10) {
                    if tags.isEmpty {
                        emptyState
                    } else {
                        ForEach(tags) { tag in
                            TagRow(tag: tag)
                        }
                        Button {
                            // TODO(v1.1): inline "how does this work" explainer sheet
                        } label: {
                            Text("How does this work?")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(DesignColor.muted)
                                .padding(.vertical, 12)
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 130)
            }
            .scrollIndicators(.hidden)
        }
        .background(DesignColor.bg.ignoresSafeArea())
        .sheet(isPresented: $showProgramming) {
            TagProgrammingView()
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("You haven't programmed any tags yet. An NFC tag is a small sticker you place somewhere you'd have to walk to — bathroom mirror, fridge, hallway light switch.")
                .font(.system(size: 14))
                .foregroundStyle(DesignColor.muted)
                .lineSpacing(2)
            PrimaryButton(title: "Program a new tag") {
                showProgramming = true
            }
            Button {} label: {
                Text("How does this work?")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(DesignColor.muted)
                    .frame(maxWidth: .infinity)
            }
            .padding(.top, 6)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 30)
    }
}

struct TagRow: View {
    @Bindable var tag: NFCTag

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text(tag.nickname)
                    .font(.system(size: 17, weight: .semibold))
                HStack(spacing: 8) {
                    Text("\(tag.useCount) dismissals")
                    Circle().fill(DesignColor.muted2).frame(width: 3, height: 3)
                    Text("Last used \(tag.lastUsedDisplay)")
                }
                .font(.system(size: 12))
                .foregroundStyle(DesignColor.muted)
            }
            Spacer()
            AppIcon.chevRight(size: 14)
                .foregroundStyle(DesignColor.muted2)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .cardStyle()
    }
}
