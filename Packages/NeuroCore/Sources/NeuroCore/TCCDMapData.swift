import Foundation

// Generated from the BodyParts3D model (The Database Center for Life Science, CC BY 4.0): see docs/TCCD_MODEL.md.
// Do not edit by hand: the drawings in Assets.xcassets come from the same script and must match these lines.

extension TCCD {
    /// One artery on the 2D map, in mm on the screen, origin at the top left. Points run along the normal flow.
    public struct MapSegment: Sendable {
        /// Temporal: `near` is the side of the probe. One-sided windows only have `near`. Suboccipital: `right`, `left`, `middle`.
        public enum Place: Sendable { case near, far, right, left, middle }
        public let label: String
        /// nil: drawn for orientation only.
        public let vessel: Vessel?
        public let place: Place
        public let width: Double
        public let labelAt: [Double]
        public let points: [[Double]]
    }

    public struct MapFrame: Sendable {
        public let width: Double
        public let height: Double
        /// Centre of the probe surface.
        public let probe: [Double]
        /// Half angle of the sector, radians.
        public let halfAngle: Double
        public let segments: [MapSegment]
    }

    public static func mapFrame(_ window: Window) -> MapFrame {
        switch window {
        case .temporal: return temporalMap
        case .orbital: return orbitalMap
        case .suboccipital: return suboccipitalMap
        case .submandibular: return submandibularMap
        }
    }

    private static let temporalMap = MapFrame(width: 160, height: 137, probe: [66, 5.5], halfAngle: 0.76, segments: [
        MapSegment(label: "A3", vessel: nil, place: .far, width: 1.8, labelAt: [34.0, 85.5],
                   points: [[44.5, 79.2], [39.0, 79.0], [34.0, 80.0]]),
        MapSegment(label: "M3", vessel: nil, place: .far, width: 2, labelAt: [108.0, 126.0],
                   points: [[95.8, 115.9], [101.3, 114.1], [102.0, 114.3], [102.8, 115.3], [103.0, 116.4], [102.4, 118.4], [100.9, 120.6], [99.1, 122.4], [98.6, 123.6], [98.9, 125.2], [101.0, 127.3]]),
        MapSegment(label: "P3", vessel: nil, place: .far, width: 2, labelAt: [125.0, 90.0],
                   points: [[111.8, 86.7], [121.4, 85.3], [124.8, 84.4], [128.4, 82.2], [132.1, 78.6]]),
        MapSegment(label: "PCom", vessel: nil, place: .far, width: 1.9, labelAt: [74.8, 90.2],
                   points: [[66.5, 88.0], [68.5, 86.2], [73.7, 83.4], [74.9, 83.2], [77.9, 83.8]]),
        MapSegment(label: "P2", vessel: .pcaP2, place: .far, width: 3.3, labelAt: [97.0, 97.0],
                   points: [[77.9, 83.8], [79.8, 87.2], [82.5, 89.7], [85.9, 91.4], [89.9, 92.2], [93.0, 92.2], [96.1, 91.6], [104.8, 88.7], [111.8, 86.7]]),
        MapSegment(label: "P1", vessel: .pcaP1, place: .far, width: 3.5, labelAt: [83.6, 85.5],
                   points: [[79.6, 76.5], [78.5, 76.8], [78.1, 77.5], [77.5, 82.8]]),
        MapSegment(label: "A2", vessel: .acaA2, place: .far, width: 3, labelAt: [49.0, 84.8],
                   points: [[61.0, 79.4], [44.5, 79.2]]),
        MapSegment(label: "A1", vessel: .aca, place: .far, width: 3.5, labelAt: [56.8, 86.5],
                   points: [[63.5, 90.0], [64.1, 87.1], [64.0, 84.3], [63.3, 82.1], [61.6, 79.8]]),
        MapSegment(label: "M2", vessel: .mcaM2, place: .far, width: 3.5, labelAt: [84.0, 127.5],
                   points: [[67.4, 113.7], [70.6, 118.5], [71.5, 119.4], [75.9, 121.0], [78.0, 121.3], [80.6, 121.3], [82.9, 120.8], [91.1, 118.1], [95.8, 115.9]]),
        MapSegment(label: "ICA", vessel: .icaTerminal, place: .far, width: 5, labelAt: [69.8, 96.3],
                   points: [[67.5, 87.0], [63.5, 90.0]]),
        MapSegment(label: "M1", vessel: .mca, place: .far, width: 4.4, labelAt: [69.2, 107.0],
                   points: [[63.5, 90.0], [62.5, 91.5], [61.7, 93.9], [61.3, 96.8], [61.6, 99.4], [63.2, 104.6], [66.2, 111.6], [67.4, 113.7]]),
        MapSegment(label: "A3", vessel: nil, place: .near, width: 1.8, labelAt: [34.0, 66.5],
                   points: [[44.5, 72.8], [39.0, 73.0], [34.0, 72.0]]),
        MapSegment(label: "M3", vessel: nil, place: .near, width: 2, labelAt: [108.0, 26.0],
                   points: [[95.8, 36.1], [101.3, 37.9], [102.0, 37.7], [102.8, 36.7], [103.0, 35.6], [102.4, 33.6], [100.9, 31.4], [99.1, 29.6], [98.6, 28.4], [98.9, 26.8], [101.0, 24.7]]),
        MapSegment(label: "P3", vessel: nil, place: .near, width: 2, labelAt: [125.0, 62.0],
                   points: [[111.8, 65.3], [121.4, 66.7], [124.8, 67.6], [128.4, 69.8], [132.1, 73.4]]),
        MapSegment(label: "PCom", vessel: nil, place: .near, width: 1.9, labelAt: [74.8, 61.8],
                   points: [[66.5, 64.0], [68.5, 65.8], [73.7, 68.6], [74.9, 68.8], [77.9, 68.2]]),
        MapSegment(label: "P2", vessel: .pcaP2, place: .near, width: 3.3, labelAt: [97.0, 55.0],
                   points: [[77.9, 68.2], [79.8, 64.8], [82.5, 62.3], [85.9, 60.6], [89.9, 59.8], [93.0, 59.8], [96.1, 60.4], [104.8, 63.3], [111.8, 65.3]]),
        MapSegment(label: "P1", vessel: .pcaP1, place: .near, width: 3.5, labelAt: [83.6, 66.5],
                   points: [[79.6, 75.5], [78.5, 75.2], [78.1, 74.5], [77.5, 69.2]]),
        MapSegment(label: "A2", vessel: .acaA2, place: .near, width: 3, labelAt: [49.0, 67.2],
                   points: [[61.0, 72.6], [44.5, 72.8]]),
        MapSegment(label: "A1", vessel: .aca, place: .near, width: 3.5, labelAt: [56.8, 65.5],
                   points: [[63.5, 62.0], [64.1, 64.9], [64.0, 67.7], [63.3, 69.9], [61.6, 72.2]]),
        MapSegment(label: "M2", vessel: .mcaM2, place: .near, width: 3.5, labelAt: [84.0, 24.5],
                   points: [[67.4, 38.3], [70.6, 33.5], [71.5, 32.6], [75.9, 31.0], [78.0, 30.7], [80.6, 30.7], [82.9, 31.2], [91.1, 33.9], [95.8, 36.1]]),
        MapSegment(label: "ICA", vessel: .icaTerminal, place: .near, width: 5, labelAt: [69.8, 55.7],
                   points: [[67.5, 65.0], [63.5, 62.0]]),
        MapSegment(label: "M1", vessel: .mca, place: .near, width: 4.4, labelAt: [69.2, 45.0],
                   points: [[63.5, 62.0], [62.5, 60.5], [61.7, 58.1], [61.3, 55.2], [61.6, 52.6], [63.2, 47.4], [66.2, 40.4], [67.4, 38.3]])
    ])

    private static let orbitalMap = MapFrame(width: 104, height: 89.05, probe: [52.0, 5.5], halfAngle: 0.56, segments: [
        MapSegment(label: "ICA siphon", vessel: .icaSiphon, place: .near, width: 5, labelAt: [32.1, 73.4],
                   points: [[47.6, 83.4], [47.5, 75.9], [48.3, 69.5], [49.8, 66.8], [51.4, 65.4], [53.3, 64.6], [55.0, 64.5], [56.9, 65.3], [58.5, 66.6], [59.6, 68.3], [60.2, 70.4], [60.5, 73.9], [59.7, 81.4]]),
        MapSegment(label: "OA", vessel: .ophthalmic, place: .near, width: 2.4, labelAt: [42.3, 48.4],
                   points: [[53.6, 63.9], [54.0, 59.8], [53.6, 57.9], [51.4, 53.1], [48.7, 49.2], [48.5, 47.5], [49.0, 46.7], [50.3, 45.5], [53.3, 44.1], [56.4, 41.9], [58.5, 39.8], [59.4, 38.3], [61.3, 33.2], [63.0, 26.5], [63.5, 22.6], [63.6, 17.7]])
    ])

    private static let suboccipitalMap = MapFrame(width: 150, height: 128.44, probe: [75.0, 5.5], halfAngle: 0.74, segments: [
        MapSegment(label: "V3", vessel: .vaV3, place: .right, width: 4.2, labelAt: [40.0, 56.7],
                   points: [[51.1, 51.8], [44.3, 60.9], [46.3, 58.2], [48.0, 56.7], [50.0, 55.4], [52.1, 54.9], [53.8, 55.3], [55.2, 56.3], [56.8, 58.3], [58.3, 60.9]]),
        MapSegment(label: "V4", vessel: .vaV4, place: .right, width: 4.2, labelAt: [53.6, 77.7],
                   points: [[58.3, 60.9], [59.7, 63.8], [60.5, 66.4], [61.2, 75.1], [61.9, 77.5], [62.9, 79.7], [64.6, 82.0], [69.6, 85.4], [75.0, 91.0]]),
        MapSegment(label: "V3", vessel: .vaV3, place: .left, width: 4.2, labelAt: [110.0, 56.7],
                   points: [[98.9, 51.8], [105.7, 60.9], [103.7, 58.2], [102.0, 56.7], [100.0, 55.4], [97.9, 54.9], [96.2, 55.3], [94.8, 56.3], [93.2, 58.3], [91.7, 60.9]]),
        MapSegment(label: "V4", vessel: .vaV4, place: .left, width: 4.2, labelAt: [96.4, 77.7],
                   points: [[91.7, 60.9], [90.3, 63.8], [89.5, 66.4], [88.8, 75.1], [88.1, 77.5], [87.1, 79.7], [85.4, 82.0], [80.4, 85.4], [75.0, 91.0]]),
        MapSegment(label: "BA", vessel: .basilar, place: .middle, width: 4.8, labelAt: [82.5, 106.2],
                   points: [[75.0, 91.0], [75.0, 115.4]])
    ])

    private static let submandibularMap = MapFrame(width: 104, height: 89.05, probe: [52.0, 5.5], halfAngle: 0.56, segments: [
        MapSegment(label: "ICA neck", vessel: .icaNeck, place: .near, width: 5, labelAt: [69.5, 57.2],
                   points: [[64.1, 27.6], [62.1, 29.9], [60.2, 33.9], [56.1, 48.7], [52.1, 68.0], [51.4, 79.4]])
    ])
}
