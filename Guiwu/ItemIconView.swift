import SwiftUI

/// Auto-generated item icons — one per object, always visible.
/// Hand-drawn flat icons for the common kinds; SF Symbols for the long
/// tail; a coloured first-character tile for anything unmatched.
/// Nothing is ever white-on-white: every icon has a dark shape or a
/// saturated colour, and the tile behind it is a visible tint.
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
            case .headphones: symbol("headphones", color: .purple)
            case .desktop: symbol("desktopcomputer", color: .indigo)
            case .speaker: symbol("speaker.wave.3.fill", color: .orange)
            case .keyboard: symbol("keyboard.fill", color: .gray)
            case .mouse: symbol("computermouse.fill", color: .gray)
            case .monitor: symbol("display", color: .blue)
            case .router: symbol("wifi.router", color: .teal)
            case .tv: symbol("tv.fill", color: .indigo)
            case .appliance: symbol("refrigerator.fill", color: .teal)
            case .bike: symbol("bicycle", color: .green)
            case .shoes: symbol("shoe.fill", color: .brown)
            case .clothing: symbol("tshirt.fill", color: .pink)
            case .bag: symbol("backpack.fill", color: .brown)
            case .glasses: symbol("eyeglasses", color: .indigo)
            case .console: symbol("gamecontroller.fill", color: .purple)
            case .controller: symbol("joystick", color: .purple)
            case .drone: symbol("airplane", color: .blue)
            case .car: symbol("car.fill", color: .red)
            case .book: symbol("book.fill", color: .orange)
            case .furniture: symbol("sofa.fill", color: .brown)
            case .instrument: symbol("guitars.fill", color: .orange)
            case .printer: symbol("printer.fill", color: .gray)
            case .initial(let ch): initialTile(ch)
            }
        }
        .frame(width: size, height: size)
    }

    // MARK: - Long-tail kinds: bold saturated SF Symbol, never white

    private func symbol(_ name: String, color: Color) -> some View {
        Image(systemName: name)
            .font(.system(size: 30, weight: .bold))
            .foregroundStyle(color)
    }

    // MARK: - Fallback: first character on a colour picked from the name

    private func initialTile(_ ch: String) -> some View {
        let palette: [Color] = [.blue, .purple, .orange, .teal, .pink, .green, .indigo, .red]
        let hash = ch.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        let color = palette[abs(hash) % palette.count]
        return ZStack {
            Circle()
                .fill(color)
                .frame(width: 44, height: 44)
            Text(ch.isEmpty ? "?" : ch)
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(.white)
        }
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

    // MARK: - Laptop: dark navy screen + dark grey base (was pale, read as a phone)
    private var laptop: some View {
        VStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(white: 0.18))
                .frame(width: 40, height: 27)
                .overlay(
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color(red: 0.1, green: 0.3, blue: 0.75))
                        .padding(3)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.white)
                        .frame(width: 4, height: 18)
                        .rotationEffect(.degrees(20))
                )
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(white: 0.35))
                .frame(width: 48, height: 6)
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

    // MARK: - Earbuds: DARK slate case + white buds with dark outline.
    // The old all-white case vanished on the pale frosted tile.
    private var earbuds: some View {
        ZStack {
            Circle().fill(Color.white).frame(width: 13, height: 13)
                .overlay(Circle().stroke(Color(white: 0.25), lineWidth: 1.5))
                .offset(x: -10, y: -20)
            Circle().fill(Color.white).frame(width: 13, height: 13)
                .overlay(Circle().stroke(Color(white: 0.25), lineWidth: 1.5))
                .offset(x: 10, y: -20)
            RoundedRectangle(cornerRadius: 4).fill(Color.white)
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color(white: 0.25), lineWidth: 1))
                .frame(width: 5, height: 12).offset(x: -10, y: -12)
            RoundedRectangle(cornerRadius: 4).fill(Color.white)
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color(white: 0.25), lineWidth: 1))
                .frame(width: 5, height: 12).offset(x: 10, y: -12)
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(white: 0.2))
                .frame(width: 38, height: 34)
                .offset(y: 10)
                .shadow(color: .black.opacity(0.2), radius: 2, x: 0, y: 1)
            Rectangle().fill(Color.white.opacity(0.25)).frame(width: 38, height: 2).offset(y: 0)
            Circle().fill(Color(red: 0.2, green: 0.8, blue: 0.4)).frame(width: 7, height: 7).offset(y: 12)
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

    // MARK: - Camera: dark body, big lens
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
