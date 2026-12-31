//  SMFSplash.swift
//  SMF Technologies house splash, shared by every SMF iOS app.
//
//  The iOS launch screen (Info.plist UILaunchScreen: UIColorName = LaunchBackground,
//  UIImageName = SMFLogo) shows the logo while the app loads. This overlay carries
//  the same logo on for 1.4s once the app is up, then fades it out over 0.5s,
//  matching DashCam, HydroBrim and PixelCrush.
//
//  Usage:  WindowGroup { ContentView().smfSplash() }
//  Debug builds skip it when launched with the SMF_NO_SPLASH environment variable
//  (e.g. SIMCTL_CHILD_SMF_NO_SPLASH=1 for screenshot runs).
//
//  Source of truth: SMFTech/brand/ios-splash/. Copy this file and the two assets
//  (SMFLogo.imageset, LaunchBackground.colorset) into the app's Assets.xcassets.

import SwiftUI

extension View {
    /// Overlays the SMF Technologies splash for a moment after launch.
    func smfSplash(hold: Double = 1.4) -> some View {
        modifier(SMFSplashModifier(hold: hold))
    }
}

struct SMFSplashModifier: ViewModifier {
    let hold: Double
    @State private var showing = SMFSplashModifier.splashOnLaunch

    func body(content: Content) -> some View {
        ZStack {
            content
            if showing {
                SMFSplashView()
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .task {
            guard showing else { return }
            try? await Task.sleep(for: .seconds(hold))
            withAnimation(.easeOut(duration: 0.5)) { showing = false }
        }
    }

    private static var splashOnLaunch: Bool {
        #if DEBUG
        ProcessInfo.processInfo.environment["SMF_NO_SPLASH"] == nil
        #else
        true
        #endif
    }
}

struct SMFSplashView: View {
    var body: some View {
        ZStack {
            Color("LaunchBackground").ignoresSafeArea()
            Image("SMFLogo")
                .resizable().scaledToFit()
                .frame(height: 186)
                .clipShape(RoundedRectangle(cornerRadius: 38))
                .shadow(color: Color(red: 0.12, green: 0.64, blue: 1).opacity(0.7), radius: 30)
                .accessibilityLabel("SMF Technologies")
        }
        .allowsHitTesting(false)
    }
}
