import SwiftUI

struct CityJoystick: View {
    var onChange: (CGVector) -> Void
    @State private var offset: CGSize = .zero
    private let maxR: CGFloat = 46

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.black.opacity(0.45))
                .frame(width: 118, height: 118)
                .overlay(Circle().stroke(Color.white.opacity(0.38), lineWidth: 1.5))

            Circle()
                .fill(Color.white.opacity(0.88))
                .frame(width: 46, height: 46)
                .offset(offset)
        }
        .frame(width: 124, height: 124)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .local)
                .onChanged { v in
                    let dx = v.translation.width
                    let dy = v.translation.height
                    let d = hypot(dx, dy)
                    if d > maxR && d > 0 {
                        offset = CGSize(width: dx * maxR / d, height: dy * maxR / d)
                    } else {
                        offset = v.translation
                    }
                    onChange(CGVector(dx: offset.width / maxR, dy: -offset.height / maxR))
                }
                .onEnded { _ in
                    withAnimation(.spring(response: 0.18)) { offset = .zero }
                    onChange(.zero)
                }
        )
    }
}

struct HoldButton: View {
    let icon: String
    let label: String
    let color: Color
    let width: CGFloat
    let height: CGFloat
    var onStateChange: (Bool) -> Void

    @State private var pressed = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(color.opacity(pressed ? 0.88 : 0.48))
                .frame(width: width, height: height)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.6), lineWidth: 1.5))

            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 21, weight: .bold))
                    .foregroundColor(.white)
                Text(label)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white)
            }
        }
        .frame(width: width, height: height)
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .scaleEffect(pressed ? 0.94 : 1.0)
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .local)
                .onChanged { _ in
                    if !pressed {
                        pressed = true
                        onStateChange(true)
                    }
                }
                .onEnded { _ in
                    pressed = false
                    onStateChange(false)
                }
        )
    }
}
