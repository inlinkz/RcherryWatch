import SwiftUI

/**
 * Crisp vector QR renderer using SwiftUI Canvas (zero CoreImage dependency on watchOS).
 * Draws integer-aligned modules inside a pure white quiet zone for reliable phone scanning.
 */
struct QrCodeView: View {
    let matrix: QrCodeMatrix
    let quietModules: Int = 3

    var body: some View {
        Canvas { context, size in
            let totalModules = matrix.size + quietModules * 2
            let side = min(size.width, size.height)
            let scale = side / CGFloat(totalModules)
            let offsetX = (size.width - side) / 2.0
            let offsetY = (size.height - side) / 2.0

            context.fill(
                Path(CGRect(origin: .zero, size: size)),
                with: .color(.white)
            )

            var path = Path()
            for y in 0..<matrix.size {
                for x in 0..<matrix.size where matrix.isDark(x: x, y: y) {
                    let rx = offsetX + CGFloat(x + quietModules) * scale
                    let ry = offsetY + CGFloat(y + quietModules) * scale
                    // Slight 0.15pt overlap avoids anti-alias hairline gaps between adjacent dark modules
                    path.addRect(CGRect(x: rx, y: ry, width: scale + 0.15, height: scale + 0.15))
                }
            }
            context.fill(path, with: .color(.black))
        }
        .background(Color.white)
    }
}
