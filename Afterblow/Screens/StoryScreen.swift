import AfterblowArt
import AfterblowData
import AfterblowEngine
import SwiftUI

struct StoryScreen: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ZStack {
            Backdrop(stage: .bridge, dim: 0.62)
            VStack(alignment: .leading, spacing: 8) {
                MenuBar(title: "Story", back: { model.go(.title, .back) }) {
                    ChoiceRow(
                        label: "Difficulty", choices: StoryDifficulty.allCases.map { ($0, $0.title) },
                        selection: model.profile.settings.storyDifficulty, labelWidth: 68
                    ) { value in
                        model.click()
                        model.update { $0.settings.storyDifficulty = value }
                    }
                }
                Spacer(minLength: 0)
                chapters
                Spacer(minLength: 0)
                PixelText(summary, scale: 1.5, color: Theme.muted)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
    }

    private var summary: String {
        Unlocks.isStoryFinished(model.profile)
            ? "Midnight has rung. Play any chapter again."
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
                            isDone: model.profile.completedChapters.contains(chapter.id)
                        ) {
                            model.open(chapter: chapter)
                        }
                        .id(chapter.id)
                    }
                    if Unlocks.isStoryFinished(model.profile) {
                        extraCard("Midnight", "How it ended") {
                            model.click(.confirm)
                            model.show(.conversation(Conversation(
                                lines: Story.epilogue, stage: .clockworks, left: .juno, right: .warden,
                                next: .story, title: "Midnight")))
                        }
                    }
                }
                .padding(.vertical, 6)
                .padding(.horizontal, 2)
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
        .buttonStyle(PixelButtonStyle(fill: isOpen ? Theme.raised : Theme.panel))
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
