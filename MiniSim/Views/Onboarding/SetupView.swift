//
//  SetupView.swift
//  MiniSim
//
//  Created by Oskar Kwaśniewski on 15/03/2023.
//

import SwiftUI

struct SetupView: View {
    var goToNextPage: () -> Void
    @State private var isXcodeSetupCorrect = true
    @State private var isAndroidSetupCorrect = true

    @AppStorage(UserDefaults.Keys.enableiOSSimulators, store: .standard) var enableiOSSimulators = true
    @AppStorage(UserDefaults.Keys.enableAndroidEmulators, store: .standard) var enableAndroidEmulators = true

    var canContinue: Bool {
        (!enableiOSSimulators || isXcodeSetupCorrect) && (!enableAndroidEmulators || isAndroidSetupCorrect)
    }

    func checkSetup() {
        isXcodeSetupCorrect = FileManager.default.fileExists(atPath: DeviceConstants.xcrun)
        if let androidHome = try? ADB.getAndroidHome(), (try? ADB.checkAndroidHome(path: androidHome)) == true {
            UserDefaults.standard.androidHome = androidHome
            isAndroidSetupCorrect = true
        } else {
            isAndroidSetupCorrect = false
        }
    }

    var body: some View {
        VStack {
            Spacer()
            OnboardingHeader(
                title: "Let's check your setup 🛠️",
                subTitle: "In order to properly launch simulators,\nyou need to have correct setup."
            )
            Spacer()

            if enableiOSSimulators {
                SetupItemView(
                    imageName: "xcode",
                    title: "Xcode",
                    subTitle: isXcodeSetupCorrect ?
                    "Everything is running correctly." :
                        "Something is wrong with your setup. Please check if Xcode is installed correctly."
                ) {
                }
            }

            if enableAndroidEmulators {
                SetupItemView(
                    imageName: "android_studio",
                    title: "Android Studio",
                    subTitle: isAndroidSetupCorrect ?
                    "Everything is running correctly." :
                        "Something is wrong with your Android setup. Please enter correct ANDROID_HOME path here:"
                ) {
                    if !isAndroidSetupCorrect {
                        AndroidPathInput { isAndroidSetupCorrect = $0 }
                    }
                }
            }
            HStack {
                Spacer()
                Button("Re-check") {
                    checkSetup()
                }
                .padding(.trailing, 3)
            }

            Spacer()

            if canContinue {
                OnboardingButton("Continue") {
                    goToNextPage()
                }
                Spacer()
            }
        }
        .onAppear(perform: checkSetup)
    }
}

struct SetupView_Previews: PreviewProvider {
    static var previews: some View {
        SetupView {}
            .padding(25)
            .frame(width: 400, height: 600)
    }
}
