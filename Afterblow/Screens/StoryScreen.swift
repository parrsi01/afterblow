import AfterblowArt
import AfterblowData
import AfterblowEngine
import SwiftUI

struct StoryScreen: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ZStack {
            Backdrop(stage: .garden, dim: 0.62)
            VStack(alignment: .leading, spacing: 8) {
                MenuBar(title: "Story", back: { model.go(.title, .back) }) {
                    CycleRow(
                        label: "Difficulty", choices: StoryDifficulty.allCases.map { ($0, $0.title) },
                        selection: model.profile.settings.storyDifficulty, labelWidth: 84, isOnStage: true
                    ) { value in
                        model.click()
                        model.update { $0.settings.storyDifficulty = value }
                    }
                }
                .padding(.horizontal, margin)
                Spacer(minLength: 0)
                chapters
                Spacer(minLength: 0)
                PixelText(summary, scale: 1.5, outline: Theme.night)
                    .padding(.horizontal, margin)
            }
            .padding(.vertical, 10)
        }
        .onPad(.confirm) {
            if let next = Story.chapter(Unlocks.nextChapter(in: model.profile)) { model.open(chapter: next) }
        }
    }

    private let margin: CGFloat = 16

    private var summary: String {
        Unlocks.isStoryFinished(model.profile)
            ? "Story finished. You can play any chapter again."
            : "Sixteen chapters. Winning one opens the next."
    }

    private var chapters: some View {
        ScrollViewReader { reader in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    extraCard("Prologue", "How the clock stopped") { model.click(.confirm); model.playPrologue() }
                    ForEach(Story.chapters) { chapter in
                        ChapterCard(
                            chapter: chapter,
                            isOpen: Unlocks.isOpen(chapter: chapter.id, in: model.profile),
                            isDone: model.profile.completedChapters.contains(chapter.id),
                            isNext: chapter.id == Unlocks.nextChapter(in: model.profile)
                        ) {
                            model.open(chapter: chapter)
                        }
                        .id(chapter.id)
                    }
                    if Unlocks.isStoryFinished(model.profile) {
                        extraCard("Midnight", "How it ended") {
                            model.click(.confirm)
                            model.show(.conversation(Conversation(
                                lines: Story.epilogue, stage: .clock, left: .juno, right: .warden,
                                next: .story, title: "Midnight")))
                        }
                    }
                }
                .padding(.vertical, 6)
                // Here rather than around it, so that the cards pass under the edge of the screen.
                .padding(.horizontal, margin)
            }
            .onAppear {
                reader.scrollTo(Unlocks.nextChapter(in: model.profile), anchor: .center)
            }
        }
    }

    private func extraCard(_ title: String, _ note: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                PixelText(title, scale: 2, color: Theme.cyan)
                PixelText(note, scale: 1.5, color: Theme.muted, width: 100, alignment: .center)
            }
            .frame(width: 122, height: 168)
        }
        .buttonStyle(PixelButtonStyle(fill: Theme.panel))
        .accessibilityLabel("\(title). \(note)")
    }
}

private struct ChapterCard: View {
    let chapter: Chapter
    let isOpen: Bool
    let isDone: Bool
    let isNext: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                PixelText("Chapter \(chapter.id)", scale: 1.5, color: isDone ? Theme.leaf : Theme.muted)
                HStack(spacing: 4) {
                    PortraitFrame(fighter: chapter.player, locked: !isOpen)
                    PortraitFrame(fighter: chapter.opponent, locked: !isOpen)
                }
                PixelText(isOpen ? chapter.title : "Locked", scale: 1.5, width: 130, alignment: .center)
                    .frame(height: 38, alignment: .center)
                PixelText(footer, scale: 1.5, color: isDone ? Theme.leaf : Theme.gold)
            }
            .frame(width: 148, height: 168)
        }
        .buttonStyle(PixelButtonStyle(fill: isOpen ? Theme.raised : Theme.panel, border: isNext ? Theme.gold : Theme.edge))
        .opacity(isOpen ? 1 : 0.65)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Chapter \(chapter.id), \(isOpen ? chapter.title : "locked"). \(isDone ? "Won." : "")")
        .accessibilityAddTraits(.isButton)
    }

    private var footer: String {
        if isDone { return "★ Won" }
        return isOpen ? "Fight ▶" : "Win \(chapter.id - 1) first"
    }
}
