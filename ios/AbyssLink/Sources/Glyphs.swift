import SwiftUI

/// 全部图标由 Canvas 手绘，不引入任何图标资源。
enum Glyph {
    case compass, wave, crew, face
    case stop, edit, user, device, route, bell, lock, database, info
    case camera, export, trash, check, chevronRight, chevronDown
    case target, gyro, power, refresh, grid, arrowUp, arrowDown, arrowLeft, arrowRight
    case bookmark, shield, plus, close

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height
        let x = rect.minX
        let y = rect.minY

        switch self {
        case .compass:
            path.addEllipse(in: rect.insetBy(dx: w * 0.06, dy: h * 0.06))
            path.move(to: CGPoint(x: x + w * 0.66, y: y + h * 0.34))
            path.addLine(to: CGPoint(x: x + w * 0.42, y: y + h * 0.58))
            path.addLine(to: CGPoint(x: x + w * 0.34, y: y + h * 0.34))
            path.addLine(to: CGPoint(x: x + w * 0.58, y: y + h * 0.42))
            path.closeSubpath()

        case .wave:
            path.move(to: CGPoint(x: x, y: y + h * 0.62))
            path.addCurve(
                to: CGPoint(x: x + w * 0.5, y: y + h * 0.62),
                control1: CGPoint(x: x + w * 0.14, y: y + h * 0.28),
                control2: CGPoint(x: x + w * 0.36, y: y + h * 0.96)
            )
            path.addCurve(
                to: CGPoint(x: x + w, y: y + h * 0.62),
                control1: CGPoint(x: x + w * 0.64, y: y + h * 0.28),
                control2: CGPoint(x: x + w * 0.86, y: y + h * 0.96)
            )
            path.move(to: CGPoint(x: x, y: y + h * 0.34))
            path.addCurve(
                to: CGPoint(x: x + w * 0.5, y: y + h * 0.34),
                control1: CGPoint(x: x + w * 0.14, y: y + h * 0.06),
                control2: CGPoint(x: x + w * 0.36, y: y + h * 0.64)
            )
            path.addCurve(
                to: CGPoint(x: x + w, y: y + h * 0.34),
                control1: CGPoint(x: x + w * 0.64, y: y + h * 0.06),
                control2: CGPoint(x: x + w * 0.86, y: y + h * 0.64)
            )

        case .crew:
            path.addEllipse(in: CGRect(x: x + w * 0.36, y: y + h * 0.06, width: w * 0.28, height: h * 0.28))
            path.move(to: CGPoint(x: x + w * 0.22, y: y + h * 0.62))
            path.addQuadCurve(
                to: CGPoint(x: x + w * 0.78, y: y + h * 0.62),
                control: CGPoint(x: x + w * 0.5, y: y + h * 0.36)
            )
            path.addLine(to: CGPoint(x: x + w * 0.78, y: y + h * 0.94))
            path.addLine(to: CGPoint(x: x + w * 0.22, y: y + h * 0.94))
            path.closeSubpath()

        case .face:
            path.addEllipse(in: rect.insetBy(dx: w * 0.06, dy: h * 0.06))
            path.move(to: CGPoint(x: x + w * 0.32, y: y + h * 0.42))
            path.addLine(to: CGPoint(x: x + w * 0.38, y: y + h * 0.42))
            path.move(to: CGPoint(x: x + w * 0.62, y: y + h * 0.42))
            path.addLine(to: CGPoint(x: x + w * 0.68, y: y + h * 0.42))
            path.move(to: CGPoint(x: x + w * 0.34, y: y + h * 0.66))
            path.addQuadCurve(
                to: CGPoint(x: x + w * 0.66, y: y + h * 0.66),
                control: CGPoint(x: x + w * 0.5, y: y + h * 0.78)
            )

        case .stop:
            path.addRoundedRect(
                in: rect.insetBy(dx: w * 0.12, dy: h * 0.12),
                cornerSize: CGSize(width: w * 0.22, height: h * 0.22)
            )

        case .edit:
            path.move(to: CGPoint(x: x + w * 0.14, y: y + h * 0.86))
            path.addLine(to: CGPoint(x: x + w * 0.18, y: y + h * 0.62))
            path.addLine(to: CGPoint(x: x + w * 0.66, y: y + h * 0.14))
            path.addLine(to: CGPoint(x: x + w * 0.86, y: y + h * 0.34))
            path.addLine(to: CGPoint(x: x + w * 0.38, y: y + h * 0.82))
            path.closeSubpath()

        case .user:
            path.addEllipse(in: CGRect(x: x + w * 0.33, y: y + h * 0.08, width: w * 0.34, height: h * 0.34))
            path.addArc(
                center: CGPoint(x: x + w * 0.5, y: y + h * 0.96),
                radius: w * 0.34,
                startAngle: .degrees(200),
                endAngle: .degrees(340),
                clockwise: false
            )

        case .device:
            path.addRoundedRect(
                in: rect.insetBy(dx: w * 0.16, dy: h * 0.16),
                cornerSize: CGSize(width: w * 0.12, height: h * 0.12)
            )
            path.move(to: CGPoint(x: x + w * 0.34, y: y + h * 0.02))
            path.addLine(to: CGPoint(x: x + w * 0.34, y: y + h * 0.16))
            path.move(to: CGPoint(x: x + w * 0.66, y: y + h * 0.02))
            path.addLine(to: CGPoint(x: x + w * 0.66, y: y + h * 0.16))
            path.move(to: CGPoint(x: x + w * 0.34, y: y + h * 0.84))
            path.addLine(to: CGPoint(x: x + w * 0.34, y: y + h * 0.98))
            path.move(to: CGPoint(x: x + w * 0.66, y: y + h * 0.84))
            path.addLine(to: CGPoint(x: x + w * 0.66, y: y + h * 0.98))

        case .route:
            path.move(to: CGPoint(x: x + w * 0.18, y: y + h * 0.86))
            path.addCurve(
                to: CGPoint(x: x + w * 0.82, y: y + h * 0.20),
                control1: CGPoint(x: x + w * 0.18, y: y + h * 0.34),
                control2: CGPoint(x: x + w * 0.82, y: y + h * 0.70)
            )
            path.move(to: CGPoint(x: x + w * 0.62, y: y + h * 0.20))
            path.addLine(to: CGPoint(x: x + w * 0.82, y: y + h * 0.20))
            path.addLine(to: CGPoint(x: x + w * 0.82, y: y + h * 0.40))

        case .bell:
            path.move(to: CGPoint(x: x + w * 0.22, y: y + h * 0.70))
            path.addLine(to: CGPoint(x: x + w * 0.22, y: y + h * 0.44))
            path.addQuadCurve(
                to: CGPoint(x: x + w * 0.78, y: y + h * 0.44),
                control: CGPoint(x: x + w * 0.5, y: y + h * 0.04)
            )
            path.addLine(to: CGPoint(x: x + w * 0.78, y: y + h * 0.70))
            path.addLine(to: CGPoint(x: x + w * 0.90, y: y + h * 0.82))
            path.addLine(to: CGPoint(x: x + w * 0.10, y: y + h * 0.82))
            path.closeSubpath()
            path.addArc(
                center: CGPoint(x: x + w * 0.5, y: y + h * 0.86),
                radius: w * 0.10,
                startAngle: .degrees(0),
                endAngle: .degrees(180),
                clockwise: false
            )

        case .lock:
            path.addRoundedRect(
                in: CGRect(x: x + w * 0.18, y: y + h * 0.44, width: w * 0.64, height: h * 0.50),
                cornerSize: CGSize(width: w * 0.12, height: w * 0.12)
            )
            path.addArc(
                center: CGPoint(x: x + w * 0.5, y: y + h * 0.44),
                radius: w * 0.24,
                startAngle: .degrees(180),
                endAngle: .degrees(0),
                clockwise: false
            )

        case .database:
            path.addEllipse(in: CGRect(x: x + w * 0.14, y: y + h * 0.06, width: w * 0.72, height: h * 0.26))
            path.move(to: CGPoint(x: x + w * 0.14, y: y + h * 0.19))
            path.addLine(to: CGPoint(x: x + w * 0.14, y: y + h * 0.74))
            path.addQuadCurve(
                to: CGPoint(x: x + w * 0.86, y: y + h * 0.74),
                control: CGPoint(x: x + w * 0.5, y: y + h * 0.96)
            )
            path.addLine(to: CGPoint(x: x + w * 0.86, y: y + h * 0.19))
            path.move(to: CGPoint(x: x + w * 0.14, y: y + h * 0.46))
            path.addQuadCurve(
                to: CGPoint(x: x + w * 0.86, y: y + h * 0.46),
                control: CGPoint(x: x + w * 0.5, y: y + h * 0.68)
            )

        case .info:
            path.addEllipse(in: rect.insetBy(dx: w * 0.08, dy: h * 0.08))
            path.move(to: CGPoint(x: x + w * 0.5, y: y + h * 0.44))
            path.addLine(to: CGPoint(x: x + w * 0.5, y: y + h * 0.70))
            path.move(to: CGPoint(x: x + w * 0.5, y: y + h * 0.32))
            path.addLine(to: CGPoint(x: x + w * 0.5, y: y + h * 0.33))

        case .camera:
            path.addRoundedRect(
                in: CGRect(x: x + w * 0.06, y: y + h * 0.26, width: w * 0.88, height: h * 0.58),
                cornerSize: CGSize(width: w * 0.14, height: h * 0.14)
            )
            path.addEllipse(in: CGRect(x: x + w * 0.34, y: y + h * 0.38, width: w * 0.32, height: h * 0.32))
            path.move(to: CGPoint(x: x + w * 0.30, y: y + h * 0.26))
            path.addLine(to: CGPoint(x: x + w * 0.38, y: y + h * 0.12))
            path.addLine(to: CGPoint(x: x + w * 0.62, y: y + h * 0.12))
            path.addLine(to: CGPoint(x: x + w * 0.70, y: y + h * 0.26))

        case .export:
            path.move(to: CGPoint(x: x + w * 0.5, y: y + h * 0.66))
            path.addLine(to: CGPoint(x: x + w * 0.5, y: y + h * 0.10))
            path.move(to: CGPoint(x: x + w * 0.30, y: y + h * 0.30))
            path.addLine(to: CGPoint(x: x + w * 0.5, y: y + h * 0.10))
            path.addLine(to: CGPoint(x: x + w * 0.70, y: y + h * 0.30))
            path.move(to: CGPoint(x: x + w * 0.16, y: y + h * 0.58))
            path.addLine(to: CGPoint(x: x + w * 0.16, y: y + h * 0.88))
            path.addLine(to: CGPoint(x: x + w * 0.84, y: y + h * 0.88))
            path.addLine(to: CGPoint(x: x + w * 0.84, y: y + h * 0.58))

        case .trash:
            path.move(to: CGPoint(x: x + w * 0.16, y: y + h * 0.24))
            path.addLine(to: CGPoint(x: x + w * 0.84, y: y + h * 0.24))
            path.move(to: CGPoint(x: x + w * 0.26, y: y + h * 0.24))
            path.addLine(to: CGPoint(x: x + w * 0.30, y: y + h * 0.90))
            path.addLine(to: CGPoint(x: x + w * 0.70, y: y + h * 0.90))
            path.addLine(to: CGPoint(x: x + w * 0.74, y: y + h * 0.24))
            path.move(to: CGPoint(x: x + w * 0.38, y: y + h * 0.24))
            path.addLine(to: CGPoint(x: x + w * 0.40, y: y + h * 0.10))
            path.addLine(to: CGPoint(x: x + w * 0.60, y: y + h * 0.10))
            path.addLine(to: CGPoint(x: x + w * 0.62, y: y + h * 0.24))

        case .check:
            path.move(to: CGPoint(x: x + w * 0.18, y: y + h * 0.54))
            path.addLine(to: CGPoint(x: x + w * 0.42, y: y + h * 0.78))
            path.addLine(to: CGPoint(x: x + w * 0.84, y: y + h * 0.24))

        case .chevronRight:
            path.move(to: CGPoint(x: x + w * 0.36, y: y + h * 0.16))
            path.addLine(to: CGPoint(x: x + w * 0.66, y: y + h * 0.5))
            path.addLine(to: CGPoint(x: x + w * 0.36, y: y + h * 0.84))

        case .chevronDown:
            path.move(to: CGPoint(x: x + w * 0.16, y: y + h * 0.36))
            path.addLine(to: CGPoint(x: x + w * 0.5, y: y + h * 0.66))
            path.addLine(to: CGPoint(x: x + w * 0.84, y: y + h * 0.36))

        case .target:
            path.addEllipse(in: rect.insetBy(dx: w * 0.08, dy: h * 0.08))
            path.addEllipse(in: rect.insetBy(dx: w * 0.32, dy: h * 0.32))

        case .gyro:
            path.addEllipse(in: CGRect(x: x + w * 0.06, y: y + h * 0.24, width: w * 0.88, height: h * 0.52))
            path.addEllipse(in: CGRect(x: x + w * 0.30, y: y + h * 0.06, width: w * 0.40, height: h * 0.88))
            path.move(to: CGPoint(x: x + w * 0.06, y: y + h * 0.50))
            path.addLine(to: CGPoint(x: x + w * 0.94, y: y + h * 0.50))

        case .power:
            path.addArc(
                center: CGPoint(x: x + w * 0.5, y: y + h * 0.56),
                radius: w * 0.34,
                startAngle: .degrees(-50),
                endAngle: .degrees(230),
                clockwise: false
            )
            path.move(to: CGPoint(x: x + w * 0.5, y: y + h * 0.10))
            path.addLine(to: CGPoint(x: x + w * 0.5, y: y + h * 0.44))

        case .refresh:
            path.addArc(
                center: CGPoint(x: x + w * 0.5, y: y + h * 0.5),
                radius: w * 0.34,
                startAngle: .degrees(-30),
                endAngle: .degrees(230),
                clockwise: false
            )
            path.move(to: CGPoint(x: x + w * 0.74, y: y + h * 0.14))
            path.addLine(to: CGPoint(x: x + w * 0.84, y: y + h * 0.30))
            path.addLine(to: CGPoint(x: x + w * 0.66, y: y + h * 0.34))

        case .grid:
            path.addRoundedRect(in: CGRect(x: x + w * 0.10, y: y + h * 0.10, width: w * 0.34, height: h * 0.34), cornerSize: CGSize(width: 2, height: 2))
            path.addRoundedRect(in: CGRect(x: x + w * 0.56, y: y + h * 0.10, width: w * 0.34, height: h * 0.34), cornerSize: CGSize(width: 2, height: 2))
            path.addRoundedRect(in: CGRect(x: x + w * 0.10, y: y + h * 0.56, width: w * 0.34, height: h * 0.34), cornerSize: CGSize(width: 2, height: 2))
            path.addRoundedRect(in: CGRect(x: x + w * 0.56, y: y + h * 0.56, width: w * 0.34, height: h * 0.34), cornerSize: CGSize(width: 2, height: 2))

        case .arrowUp:
            path.move(to: CGPoint(x: x + w * 0.5, y: y + h * 0.88))
            path.addLine(to: CGPoint(x: x + w * 0.5, y: y + h * 0.14))
            path.move(to: CGPoint(x: x + w * 0.22, y: y + h * 0.42))
            path.addLine(to: CGPoint(x: x + w * 0.5, y: y + h * 0.14))
            path.addLine(to: CGPoint(x: x + w * 0.78, y: y + h * 0.42))

        case .arrowDown:
            path.move(to: CGPoint(x: x + w * 0.5, y: y + h * 0.12))
            path.addLine(to: CGPoint(x: x + w * 0.5, y: y + h * 0.86))
            path.move(to: CGPoint(x: x + w * 0.22, y: y + h * 0.58))
            path.addLine(to: CGPoint(x: x + w * 0.5, y: y + h * 0.86))
            path.addLine(to: CGPoint(x: x + w * 0.78, y: y + h * 0.58))

        case .arrowLeft:
            path.move(to: CGPoint(x: x + w * 0.88, y: y + h * 0.5))
            path.addLine(to: CGPoint(x: x + w * 0.14, y: y + h * 0.5))
            path.move(to: CGPoint(x: x + w * 0.42, y: y + h * 0.22))
            path.addLine(to: CGPoint(x: x + w * 0.14, y: y + h * 0.5))
            path.addLine(to: CGPoint(x: x + w * 0.42, y: y + h * 0.78))

        case .arrowRight:
            path.move(to: CGPoint(x: x + w * 0.12, y: y + h * 0.5))
            path.addLine(to: CGPoint(x: x + w * 0.86, y: y + h * 0.5))
            path.move(to: CGPoint(x: x + w * 0.58, y: y + h * 0.22))
            path.addLine(to: CGPoint(x: x + w * 0.86, y: y + h * 0.5))
            path.addLine(to: CGPoint(x: x + w * 0.58, y: y + h * 0.78))

        case .bookmark:
            path.move(to: CGPoint(x: x + w * 0.22, y: y + h * 0.10))
            path.addLine(to: CGPoint(x: x + w * 0.78, y: y + h * 0.10))
            path.addLine(to: CGPoint(x: x + w * 0.78, y: y + h * 0.90))
            path.addLine(to: CGPoint(x: x + w * 0.5, y: y + h * 0.70))
            path.addLine(to: CGPoint(x: x + w * 0.22, y: y + h * 0.90))
            path.closeSubpath()

        case .shield:
            path.move(to: CGPoint(x: x + w * 0.5, y: y + h * 0.08))
            path.addLine(to: CGPoint(x: x + w * 0.86, y: y + h * 0.26))
            path.addLine(to: CGPoint(x: x + w * 0.86, y: y + h * 0.52))
            path.addQuadCurve(
                to: CGPoint(x: x + w * 0.5, y: y + h * 0.92),
                control: CGPoint(x: x + w * 0.82, y: y + h * 0.80)
            )
            path.addQuadCurve(
                to: CGPoint(x: x + w * 0.14, y: y + h * 0.52),
                control: CGPoint(x: x + w * 0.18, y: y + h * 0.80)
            )
            path.addLine(to: CGPoint(x: x + w * 0.14, y: y + h * 0.26))
            path.closeSubpath()

        case .plus:
            path.move(to: CGPoint(x: x + w * 0.5, y: y + h * 0.16))
            path.addLine(to: CGPoint(x: x + w * 0.5, y: y + h * 0.84))
            path.move(to: CGPoint(x: x + w * 0.16, y: y + h * 0.5))
            path.addLine(to: CGPoint(x: x + w * 0.84, y: y + h * 0.5))

        case .close:
            path.move(to: CGPoint(x: x + w * 0.22, y: y + h * 0.22))
            path.addLine(to: CGPoint(x: x + w * 0.78, y: y + h * 0.78))
            path.move(to: CGPoint(x: x + w * 0.78, y: y + h * 0.22))
            path.addLine(to: CGPoint(x: x + w * 0.22, y: y + h * 0.78))
        }
        return path
    }
}

struct AbyssGlyph: View {
    let glyph: Glyph
    var tint: Color = Palette.bone
    var size: CGFloat = 18
    var strokeWidth: CGFloat = 1.5

    var body: some View {
        Canvas { context, canvasSize in
            let inset = canvasSize.width * 0.08
            let rect = CGRect(origin: .zero, size: canvasSize).insetBy(dx: inset, dy: inset)
            context.stroke(
                glyph.path(in: rect),
                with: .color(tint),
                style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round, lineJoin: .round)
            )
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
