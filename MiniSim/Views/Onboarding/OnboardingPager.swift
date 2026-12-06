//
//  OnboardingPager.swift
//  MiniSim
//
//  Created by Oskar Kwaśniewski on 15/03/2023.
//

import SwiftUI

enum OnboardingPages: CaseIterable {
    case welcome
    case setupPreferences
    case setup
    case permissions

    @ViewBuilder
    func view(goToNextPage: @escaping () -> Void) -> some View {
        switch self {
        case .welcome:
            WelcomeView(goToNextPage: goToNextPage)
        case .setupPreferences:
            SetupPreferences(goToNextPage: goToNextPage)
        case .setup:
            SetupView(goToNextPage: goToNextPage)
        case .permissions:
            PermissionsView()
        }
    }

    static let contentWidth: Double = 350
}

struct OnboardingPager: View {
    @State private var pageIndex = 0
    private let pages = OnboardingPages.allCases

    var body: some View {
        ZStack {
            if pageIndex > 0 {
                Button("Go Back") {
                    pageIndex -= 1
                }
                .buttonStyle(.link)
                .position(x: 35, y: 20)
            }
            pages[pageIndex]
                .view { pageIndex = min(pageIndex + 1, pages.count - 1) }
                .frame(maxWidth: OnboardingPages.contentWidth, alignment: .center)
        }
        .frame(
            width: OnboardingWindow.width,
            height: OnboardingWindow.height
        )
        .background(alignment: .trailing) { BlurredView() }
    }
}

struct OnboardingPager_Previews: PreviewProvider {
    static var previews: some View {
        OnboardingPager()
    }
}
