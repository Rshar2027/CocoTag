import SwiftUI

struct OnboardingView: View {
    @AppStorage("onboarding.complete") private var completed: Bool = false
    @Environment(AlarmScheduler.self) private var scheduler
    @State private var step = 0
    @State private var showTagProgramming = false

    var body: some View {
        ZStack {
            DesignColor.bg.ignoresSafeArea()
            switch step {
            case 0: introStep
            case 1: permissionStep
            default: firstTagStep
            }
        }
        .sheet(isPresented: $showTagProgramming) {
            TagProgrammingView()
                .onDisappear { completed = true }
        }
    }

    private var introStep: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer().frame(maxHeight: 60)
            PulsingTagRing()
                .frame(width: 160, height: 160)
                .padding(.bottom, 40)

            Group {
                Text("An alarm clock") + Text("\n") +
                Text("that only stops") + Text("\n") +
                Text("when you scan").foregroundColor(DesignColor.accent) + Text("\n") +
                Text("an NFC tag.")
            }
            .font(.system(size: 48, weight: .heavy))
            .tracking(-2)
            .lineSpacing(-4)

            Text("Place a sticker somewhere annoying. Walk there to dismiss the alarm. That's it.")
                .font(.system(size: 14))
                .foregroundStyle(DesignColor.muted)
                .lineSpacing(2)
                .padding(.top, 18)
                .frame(maxWidth: 320, alignment: .leading)

            PrimaryButton(title: "Get started") {
                step = 1
            }
            .padding(.top, 28)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 36)
    }

    private var permissionStep: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer().frame(height: 80)
            EyebrowText(text: "Permission · 1 of 1")
            Text("We need to ring loudly,\neven when your phone\nis on silent.")
                .font(.system(size: 44, weight: .heavy))
                .tracking(-2)
                .lineSpacing(-4)
                .padding(.top, 14)
            Text("Notifications + Critical Alerts. You'll see two iOS prompts.")
                .font(.system(size: 14))
                .foregroundStyle(DesignColor.muted)
                .lineSpacing(2)
                .padding(.top, 18)
            Spacer()
            PrimaryButton(title: "Allow notifications") {
                Task {
                    _ = await scheduler.requestPermission()
                    step = 2
                }
            }
            TextLink(title: "Skip — I know what I'm doing") {
                step = 2
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 36)
    }

    private var firstTagStep: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer().frame(height: 80)
            EyebrowText(text: "One more thing")
            Text("Program your first tag.")
                .font(.system(size: 44, weight: .heavy))
                .tracking(-2)
                .lineSpacing(-4)
                .padding(.top, 14)
            Text("Without a tag, the alarm dismisses with a single tap. Which means it might as well be your phone's clock.")
                .font(.system(size: 14))
                .foregroundStyle(DesignColor.muted)
                .lineSpacing(2)
                .padding(.top, 18)
                .frame(maxWidth: 320, alignment: .leading)
            Spacer()
            PrimaryButton(title: "Program a tag now") {
                showTagProgramming = true
            }
            TextLink(title: "Skip — I'll do this later") {
                completed = true
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 36)
    }
}
