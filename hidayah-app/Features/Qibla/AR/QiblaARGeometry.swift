//
//  QiblaARGeometry.swift
//  hidayah-app
//

import Foundation
import simd

/// Maths for placing the Qibla in an AR world aligned with gravity and
/// heading, where `+y` is up, `-z` is true north and `+x` is east.
enum QiblaARGeometry {
    /// Below this, the camera's forward vector is too close to vertical to
    /// give a heading, so the top edge of the phone is used instead.
    private static let minimumHorizontalLength: Float = 0.3

    /// A unit vector along the floor pointing at `bearing` (degrees
    /// clockwise from true north).
    static func direction(bearing: Double) -> SIMD3<Float> {
        let radians = Float(bearing * .pi / 180)
        return SIMD3(sin(radians), 0, -cos(radians))
    }

    /// The rotation that turns an entity's `-z` axis to face `bearing`.
    static func orientation(bearing: Double) -> simd_quatf {
        simd_quatf(angle: -Float(bearing * .pi / 180), axis: SIMD3(0, 1, 0))
    }

    /// The compass heading the user is facing, from an ARKit camera
    /// transform. ARKit's camera axes follow the sensor in landscape, so
    /// in portrait the top edge of the phone is the camera's `-x`. When the
    /// phone points at the floor the lens gives no heading, so the top
    /// edge is used instead, as with a flat compass.
    static func heading(cameraTransform: simd_float4x4) -> Double? {
        let forward = -SIMD3(
            cameraTransform.columns.2.x,
            cameraTransform.columns.2.y,
            cameraTransform.columns.2.z
        )
        let top = -SIMD3(
            cameraTransform.columns.0.x,
            cameraTransform.columns.0.y,
            cameraTransform.columns.0.z
        )
        return heading(of: forward) ?? heading(of: top)
    }

    /// The compass heading of `vector` flattened onto the floor, or `nil`
    /// if it points nearly straight up or down.
    static func heading(of vector: SIMD3<Float>) -> Double? {
        let horizontal = SIMD2(vector.x, -vector.z)
        guard simd_length(horizontal) >= minimumHorizontalLength else { return nil }
        let degrees = Double(atan2(horizontal.x, horizontal.y)) * 180 / .pi
        return QiblaMath.normalized(degrees)
    }

    /// Whether the user faces the Qibla, with the same hysteresis as the
    /// compass so the screen does not flicker at the edge.
    static func isAligned(offset: Double, wasAligned: Bool) -> Bool {
        let tolerance = wasAligned
            ? QiblaViewModel.releaseTolerance
            : QiblaViewModel.alignTolerance
        return abs(offset) <= tolerance
    }
}
