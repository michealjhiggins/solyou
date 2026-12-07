import Foundation

public struct RGB: Sendable, Equatable {
    public var r: Double
    public var g: Double
    public var b: Double

    public init(_ r: Double, _ g: Double, _ b: Double) {
        self.r = r
        self.g = g
        self.b = b
    }
}

public enum Palette {
    public static let gold = RGB(0.965, 0.757, 0.420)
    public static let goldLight = RGB(1.0, 0.910, 0.745)
    public static let amber = RGB(0.910, 0.545, 0.220)
    public static let ink = RGB(0.960, 0.945, 0.910)
    public static let muted = RGB(0.620, 0.580, 0.520)
    public static let slip = RGB(0.620, 0.380, 0.300)
    public static let black = RGB(0, 0, 0)
}

#if canImport(SwiftUI)
import SwiftUI

extension RGB {
    public var color: Color {
        Color(red: r, green: g, blue: b)
    }
}
#endif
