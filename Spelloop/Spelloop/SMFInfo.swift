//  SMFInfo.swift
//  SMF Technologies "about this app" button, shared by every SMF iOS app.
//
//  The glossy blue info button opens a small popup card with the app's name,
//  a one-line description, a link to its page on smftech.co.uk and the version
//  installed on the phone (CFBundleShortVersionString and build number).
//
//  Usage:
//      SMFInfoButton(info: .init(summary: "Dash camera with speed overlay.",
//                                website: URL(string: "https://smftech.co.uk/dashcam/")))
//  or, to open it from your own control:
//      .smfInfoPopup(isPresented: $showInfo, info: ...)
//
//  Source of truth: SMFTech/brand/ios-info/. Copy this file and
//  Assets/SMFInfoIcon.imageset into the app (works on iOS 16+).

import SwiftUI

/// What the popup says about the app.
struct SMFAppInfo {
    var summary: String
    var website: URL?
}

/// The SMF info icon as a button. Tap to show the popup.
struct SMFInfoButton: View {
    let info: SMFAppInfo
    var size: CGFloat = 30
    @State private var showing = false

    var body: some View {
        Button {
            SMFInfoPopup.present($showing)
        } label: {
            Image("SMFInfoIcon")
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("About this app")
        .smfInfoPopup(isPresented: $showing, info: info)
    }
}

extension View {
    /// Shows the SMF info popup over everything while `isPresented` is true.
    func smfInfoPopup(isPresented: Binding<Bool>, info: SMFAppInfo) -> some View {
        fullScreenCover(isPresented: isPresented) {
            SMFInfoPopup(info: info) { SMFInfoPopup.dismiss(isPresented) }
                .smfClearPresentationBackground()
        }
    }
}

struct SMFInfoPopup: View {
    let info: SMFAppInfo
    var close: () -> Void
    @State private var shown = false

    private static let navy = Color(red: 0.010, green: 0.040, blue: 0.100)
    private static let glow = Color(red: 0.12, green: 0.64, blue: 1)

    /// Presents without the full-screen cover's slide-up; the card animates itself in.
    static func present(_ flag: Binding<Bool>) {
        var t = Transaction(); t.disablesAnimations = true
        withTransaction(t) { flag.wrappedValue = true }
    }

    static func dismiss(_ flag: Binding<Bool>) {
        var t = Transaction(); t.disablesAnimations = true
        withTransaction(t) { flag.wrappedValue = false }
    }

    var body: some View {
        ZStack {
            Color.black.opacity(shown ? 0.5 : 0)
                .ignoresSafeArea()
                .onTapGesture { hide() }
                .accessibilityHidden(true)

            if shown {
                card
                    .transition(.scale(scale: 0.88).combined(with: .opacity))
            }
        }
        .onAppear { withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) { shown = true } }
    }

    private var card: some View {
        VStack(spacing: 14) {
            Image("SMFInfoIcon")
                .renderingMode(.original)
                .resizable().scaledToFit()
                .frame(width: 64, height: 64)
                .accessibilityHidden(true)

            Text(Self.appName)
                .font(.title3.weight(.bold))
                .multilineTextAlignment(.center)

            Text(info.summary)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.78))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            if let url = info.website {
                Link(destination: url) {
                    Label(Self.display(url), systemImage: "safari")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 16).padding(.vertical, 9)
                        .background(Self.glow.opacity(0.22), in: Capsule())
                        .overlay(Capsule().stroke(Self.glow.opacity(0.6), lineWidth: 1))
                }
                .foregroundStyle(.white)
            }

            HStack {
                Text("Installed version")
                Spacer()
                Text(Self.version).monospacedDigit()
            }
            .font(.footnote)
            .foregroundStyle(.white.opacity(0.85))
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .accessibilityElement(children: .combine)

            Button("Close") { hide() }
                .font(.body.weight(.semibold))
                .foregroundStyle(Self.glow)
                .padding(.top, 2)

            Text("© SMF Technologies")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.45))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 22).padding(.vertical, 24)
        .frame(maxWidth: 330)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.05, green: 0.13, blue: 0.30), Self.navy],
                                     startPoint: .top, endPoint: .bottom))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(Self.glow.opacity(0.55), lineWidth: 1)
        )
        .shadow(color: Self.glow.opacity(0.45), radius: 24)
        .padding(28)
        .environment(\.colorScheme, .dark)
        .accessibilityAddTraits(.isModal)
    }

    private func hide() {
        withAnimation(.easeIn(duration: 0.18)) { shown = false }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { close() }
    }

    static var appName: String {
        let b = Bundle.main
        return (b.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
            ?? (b.object(forInfoDictionaryKey: "CFBundleName") as? String) ?? ""
    }

    /// "1.0.1 (3)": the marketing version and build number of the copy installed on this phone.
    static var version: String {
        let b = Bundle.main
        let v = b.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let n = b.object(forInfoDictionaryKey: "CFBundleVersion") as? String
        return n.map { "\(v) (\($0))" } ?? v
    }

    /// "smftech.co.uk/dashcam" for display.
    static func display(_ url: URL) -> String {
        var s = (url.host ?? "") + url.path
        if s.hasPrefix("www.") { s.removeFirst(4) }
        while s.hasSuffix("/") { s.removeLast() }
        return s
    }
}

private extension View {
    @ViewBuilder func smfClearPresentationBackground() -> some View {
        if #available(iOS 16.4, *) {
            presentationBackground(.clear)
        } else {
            background(SMFClearBackground())
        }
    }
}

/// iOS 16.0–16.3: clears the full-screen cover's opaque container.
private struct SMFClearBackground: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let v = UIView()
        DispatchQueue.main.async { v.superview?.superview?.backgroundColor = .clear }
        return v
    }
    func updateUIView(_ uiView: UIView, context: Context) {}
}

#if canImport(UIKit)
/// UIKit / Capacitor apps: wraps the popup so it can be presented from a view controller.
///     SMFInfoPopupController.present(from: vc, info: ...)
final class SMFInfoPopupController: UIHostingController<SMFInfoPopup> {
    static func present(from presenter: UIViewController, info: SMFAppInfo) {
        weak var controller: SMFInfoPopupController?
        let popup = SMFInfoPopup(info: info) { controller?.dismiss(animated: false) }
        let c = SMFInfoPopupController(rootView: popup)
        controller = c
        c.modalPresentationStyle = .overFullScreen
        c.view.backgroundColor = .clear
        presenter.present(c, animated: false)
    }
}
#endif
