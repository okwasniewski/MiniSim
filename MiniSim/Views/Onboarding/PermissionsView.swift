//
//  PermissionsView.swift
//  MiniSim
//
//  Created by Oskar Kwaśniewski on 15/03/2023.
//

import SwiftUI
import UserNotifications

struct PermissionsView: View {
    @State private var hasA11yAccess = false
    @State private var hasNotificationsAccess = false
    @Environment(\.controlActiveState) var controlActiveState

    func requestNotifications() async -> Bool {
        let center = UNUserNotificationCenter.current()
        return (try? await center.requestAuthorization()) ?? false
    }

    var body: some View {
        VStack {
            Spacer()
            OnboardingHeader(
                title: "Permissions",
                subTitle: "MiniSim needs access to system APIs that require your permission."
            )

            Spacer()
            PermissionRow(
                title: "Accessibility",
                systemImage: "figure.roll",
                description: """
                    App uses accessibility api in order to focus devices instead of
                    trying to open them one more time
                    """,
                isGranted: hasA11yAccess
            ) {
                hasA11yAccess = AccessibilityElement.hasA11yAccess(prompt: true)
            }

            PermissionRow(
                title: "Notifications",
                systemImage: "bell.fill",
                description: "App shows local notifications when action is completed.",
                isGranted: hasNotificationsAccess
            ) {
                Task {
                    hasNotificationsAccess = await requestNotifications()
                }
            }

            Spacer()
            OnboardingButton("Start using MiniSim!") {
                NSApplication.shared.mainWindow?.close()
                UserDefaults.standard.isOnboardingFinished = true
            }
            Spacer()
        }
        .onAppear {
            hasA11yAccess = AccessibilityElement.hasA11yAccess(prompt: false)
        }
        .onChange(of: controlActiveState) { newValue in
            if newValue != .key {
                return
            }

            hasA11yAccess = AccessibilityElement.hasA11yAccess(prompt: false)
            Task {
                hasNotificationsAccess = await requestNotifications()
            }
        }
    }
}

private struct PermissionRow: View {
    let title: String
    let systemImage: String
    let description: String
    let isGranted: Bool
    let request: () -> Void

    var body: some View {
        VStack(alignment: .leading) {
            Label(title, systemImage: systemImage)
                .font(.headline)
                .padding(.bottom, 2)
            HStack {
                Text(description)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                if isGranted {
                    Image(systemName: "checkmark.circle.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                        .foregroundColor(.green)
                } else {
                    Button("Request", action: request)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .onboardingContainer()
    }
}
