import Foundation

struct DisplayProfile: Codable, Equatable {
    var kelvin: Double
    var brightness: Double
    var dimOpacity: Double

    /// Approximates an untouched display; used as the visual endpoint when pausing.
    static let neutral = DisplayProfile(kelvin: 6500, brightness: 100, dimOpacity: 0)
    static let dayDefault = DisplayProfile(kelvin: 5200, brightness: 100, dimOpacity: 0)
    static let nightDefault = DisplayProfile(kelvin: 3900, brightness: 97, dimOpacity: 2)
    static let sleepDefault = DisplayProfile(kelvin: 3000, brightness: 90, dimOpacity: 10)

    /// User-adjustable bounds for each component, shared by every profile slider.
    static let kelvinRange: ClosedRange<Double> = 1000...10000
    static let brightnessRange: ClosedRange<Double> = 5...150
    static let dimOpacityRange: ClosedRange<Double> = 0...85

    var normalizedBrightness: Double {
        min(max(brightness / 100, 0.05), 1.5)
    }

    var normalizedDimOpacity: Double {
        min(max(dimOpacity / 100, 0), 0.85)
    }

    static func interpolated(from start: DisplayProfile, to target: DisplayProfile, progress: Double) -> DisplayProfile {
        let progress = min(max(progress, 0), 1)
        if progress == 0 { return start }
        if progress == 1 { return target }

        let startMired = 1_000_000 / max(start.kelvin, 1)
        let targetMired = 1_000_000 / max(target.kelvin, 1)
        let interpolatedMired = startMired + (targetMired - startMired) * progress

        return DisplayProfile(
            kelvin: 1_000_000 / interpolatedMired,
            brightness: start.brightness + (target.brightness - start.brightness) * progress,
            dimOpacity: start.dimOpacity + (target.dimOpacity - start.dimOpacity) * progress
        )
    }
}

extension DisplayProfile {
    var kelvinText: String { "\(Int(kelvin))K" }
    var brightnessText: String { "\(Int(brightness))%" }
}
