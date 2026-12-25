import SwiftUI

/// One runner in a race card: a label, a step count and a bar. `ghost` is
/// drawn faintly behind `solid` and shows where that runner will finish.
/// Both are shares of the card's common scale, from 0 to 1.
struct RaceLane: View {
    let title: String
    /// Nil while the steps are loading.
    let steps: Int?
    let solid: Double
    var ghost: Double = 0
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: OSSpace._1) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.subheadline).foregroundStyle(OSColor.mutedForeground)
                Spacer()
                if let steps {
                    StepCountText(steps: steps, font: .subheadline.bold())
                } else {
                    Text("–").font(.subheadline.bold())
                }
            }
            GeometryReader { proxy in
                let height = proxy.size.height
                ZStack(alignment: .leading) {
                    Capsule().fill(OSColor.muted)
                    if ghost > 0 {
                        Capsule().fill(color.opacity(0.3))
                            .frame(width: max(height, proxy.size.width * min(1, ghost)))
                    }
                    if solid > 0 {
                        Capsule().fill(color)
                            .frame(width: max(height, proxy.size.width * min(1, solid)))
                    }
                }
            }
            .frame(height: OSSpace._3)
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}
