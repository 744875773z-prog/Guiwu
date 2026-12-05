import SwiftUI

/// Large, colourful, flat hand-drawn style icons — one per object,
/// drawn with shapes so they stay crisp and never fall back to a
/// single grey emoji. Drawn mostly in white/dark with an accent,
/// so they read on the green item cards.
struct ItemIconView: View {
    let kind: ItemIconKind
    var size: CGFloat = 56

    var body: some View {
        ZStack {
            switch kind {
            case .phone: phone
            case .tablet: tablet
            case .laptop: laptop
            case .watch: watch
            case .band: band
            case .earbuds: earbuds
            case .powerbank: powerbank
            case .camera: camera
            case .box: box
            }
        }
        .frame(width: size, height: size)
    }

    // MARK: - Phone: white body, blue screen with a white diagonal stripe
    private var phone: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 7)
                .fill(Color.white)
                .frame(width: 28, height: 48)
                .shadow(color: .black.opacity(0.15), radius: 2, x: 0, y: 1)
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(red: 0.15, green: 0.55, blue: 0.95))
                .frame(width: 22, height: 38)
            Rectangle()
                .fill(Color.white)
                .frame(width: 4, height: 40)
                .rotationEffect(.degrees(24))
                .clipShape(RoundedRectangle(cornerRadius: 2))
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.black.opacity(0.75))
                .frame(width: 8, height: 3)
                .offset(y: -20)
        }
    }

    // MARK: - Tablet: wider white slab, teal screen
    private var tablet: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 7)
                .fill(Color.white)
                .frame(width: 42, height: 50)
                .shadow(color: .black.opacity(0.15), radius: 2, x: 0, y: 1)
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(red: 0.1, green: 0.65, blue: 0.7))
                .frame(width: 34, height: 42)
            Circle()
                .fill(Color.white.opacity(0.85))
                .frame(width: 10, height: 10)
                .offset(x: 10, y: -14)
        }
    }

    // MARK: - Laptop: dark base + open screen
    private var laptop: some View {
        VStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.white)
                .frame(width: 38, height: 26)
                .overlay(
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color(red: 0.2, green: 0.4, blue: 0.9))
                        .padding(3)
                )
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(white: 0.85))
                .frame(width: 46, height: 5)
        }
    }

    // MARK: - Watch: brown strap, dark face, white hands
    private var watch: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6)
                .fill(Color(red: 0.62, green: 0.32, blue: 0.22))
                .frame(width: 20, height: 54)
            Circle()
                .fill(Color(white: 0.16))
                .frame(width: 34, height: 34)
                .overlay(Circle().stroke(Color.white, lineWidth: 3))
            Rectangle().fill(Color.white).frame(width: 2, height: 9).offset(y: -5)
            Rectangle().fill(Color.white).frame(width: 2, height: 7).rotationEffect(.degrees(115)).offset(x: 3, y: 2)
            Circle().fill(Color(red: 0.95, green: 0.3, blue: 0.25)).frame(width: 4, height: 4)
        }
    }

    // MARK: - Band: dark strap, screen with colourful dots
    private var band: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(white: 0.16))
                .frame(width: 24, height: 52)
            RoundedRectangle(cornerRadius: 5)
                .fill(Color(white: 0.08))
                .frame(width: 20, height: 30)
            HStack(spacing: 3) {
                Circle().fill(Color(red: 0.95, green: 0.35, blue: 0.3)).frame(width: 4, height: 4)
                Circle().fill(Color(red: 0.95, green: 0.75, blue: 0.2)).frame(width: 4, height: 4)
                Circle().fill(Color(red: 0.2, green: 0.7, blue: 0.4)).frame(width: 4, height: 4)
            }
            .offset(y: -6)
            HStack(spacing: 3) {
                Circle().fill(Color(red: 0.2, green: 0.55, blue: 0.95)).frame(width: 4, height: 4)
                Circle().fill(Color(red: 0.6, green: 0.4, blue: 0.9)).frame(width: 4, height: 4)
                Circle().fill(Color(red: 0.95, green: 0.55, blue: 0.75)).frame(width: 4, height: 4)
            }
            .offset(y: 4)
        }
    }

    // MARK: - Earbuds case: white case, two buds peeking out
    private var earbuds: some View {
        ZStack {
            Circle().fill(Color.white).frame(width: 13, height: 13).offset(x: -10, y: -20)
            Circle().fill(Color.white).frame(width: 13, height: 13).offset(x: 10, y: -20)
            RoundedRectangle(cornerRadius: 4).fill(Color.white).frame(width: 5, height: 12).offset(x: -10, y: -12)
            RoundedRectangle(cornerRadius: 4).fill(Color.white).frame(width: 5, height: 12).offset(x: 10, y: -12)
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.white)
                .frame(width: 38, height: 34)
                .offset(y: 10)
                .shadow(color: .black.opacity(0.15), radius: 2, x: 0, y: 1)
            Rectangle().fill(Color.black.opacity(0.12)).frame(width: 38, height: 2).offset(y: 0)
            Circle().fill(Color(red: 0.2, green: 0.65, blue: 0.35)).frame(width: 6, height: 6).offset(y: 12)
        }
    }

    // MARK: - Power bank: dark slab, yellow charge bars
    private var powerbank: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 7)
                .fill(Color(white: 0.2))
                .frame(width: 30, height: 50)
                .shadow(color: .black.opacity(0.15), radius: 2, x: 0, y: 1)
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(red: 0.98, green: 0.8, blue: 0.2))
                .frame(width: 18, height: 14)
                .offset(y: -12)
            VStack(spacing: 3) {
                RoundedRectangle(cornerRadius: 2).fill(Color(red: 0.98, green: 0.8, blue: 0.2)).frame(width: 16, height: 4)
                RoundedRectangle(cornerRadius: 2).fill(Color(red: 0.98, green: 0.8, blue: 0.2)).frame(width: 16, height: 4)
                RoundedRectangle(cornerRadius: 2).fill(Color.white.opacity(0.4)).frame(width: 16, height: 4)
            }
            .offset(y: 10)
        }
    }

    // MARK: - Action camera: dark body, big lens
    private var camera: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(white: 0.16))
                .frame(width: 46, height: 36)
                .shadow(color: .black.opacity(0.15), radius: 2, x: 0, y: 1)
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(white: 0.16))
                .frame(width: 16, height: 7)
                .offset(x: -10, y: -20)
            Circle()
                .fill(Color(red: 0.15, green: 0.35, blue: 0.6))
                .frame(width: 22, height: 22)
                .overlay(Circle().stroke(Color.white.opacity(0.85), lineWidth: 2.5))
                .offset(x: 4)
            Circle().fill(Color.white).frame(width: 5, height: 5).offset(x: 0, y: -3)
            Circle().fill(Color(red: 0.95, green: 0.3, blue: 0.25)).frame(width: 4, height: 4).offset(x: -16, y: -10)
        }
    }

    // MARK: - Box: white open box with a ¥ tag, like the app icon
    private var box: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.white)
                .frame(width: 40, height: 30)
                .offset(y: 8)
                .shadow(color: .black.opacity(0.15), radius: 2, x: 0, y: 1)
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(red: 0.2, green: 0.55, blue: 0.85))
                .frame(width: 30, height: 16)
                .offset(y: -6)
            Text("¥")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Color(red: 0.1, green: 0.5, blue: 0.35))
                .offset(x: 14, y: -2)
        }
    }
}
