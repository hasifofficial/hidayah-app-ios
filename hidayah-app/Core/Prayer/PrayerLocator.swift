//
//  PrayerLocator.swift
//  hidayah-app
//

import CoreLocation
import MapKit

enum PrayerLocationError: Error, Equatable {
    /// Location is off for the app.
    case denied
    /// No fix could be had right now.
    case unavailable
}

/// Finds the place to show prayer times for, so the manager can be driven
/// by a fake in tests.
@MainActor
protocol PrayerLocating: AnyObject {
    /// Where the device is. Asks for permission only when
    /// `requestsPermission` is true; otherwise an undecided permission
    /// counts as unavailable.
    func currentPlace(requestsPermission: Bool) async throws -> PrayerPlace
    /// Cities and towns matching `text`.
    func places(matching text: String) async throws -> [PrayerPlace]
}

/// `PrayerLocating` backed by Core Location and Apple Maps.
@MainActor
final class CoreLocationPrayerLocator: NSObject, PrayerLocating {
    private let manager: CLLocationManager
    private var authorizationWaiters: [CheckedContinuation<Void, Never>] = []
    private var locationWaiters: [CheckedContinuation<CLLocation, Error>] = []

    init(manager: CLLocationManager = CLLocationManager()) {
        self.manager = manager
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func currentPlace(requestsPermission: Bool) async throws -> PrayerPlace {
        if manager.authorizationStatus == .notDetermined {
            guard requestsPermission else { throw PrayerLocationError.unavailable }
            await withCheckedContinuation { continuation in
                authorizationWaiters.append(continuation)
                manager.requestWhenInUseAuthorization()
            }
        }

        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            break
        default:
            throw PrayerLocationError.denied
        }

        let location = try await withCheckedThrowingContinuation { continuation in
            locationWaiters.append(continuation)
            manager.requestLocation()
        }
        return await place(at: location)
    }

    func places(matching text: String) async throws -> [PrayerPlace] {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = text
        request.resultTypes = .address

        let response: MKLocalSearch.Response
        do {
            response = try await MKLocalSearch(request: request).start()
        } catch let error as MKError where error.code == .placemarkNotFound {
            return []
        }

        var seen: Set<String> = []
        return response.mapItems.compactMap { item -> PrayerPlace? in
            guard let timeZone = item.timeZone ?? item.placemark.timeZone else { return nil }
            let coordinate = item.placemark.coordinate
            guard let (name, region) = Self.searchName(item),
                  seen.insert("\(name)|\(region ?? "")").inserted else {
                return nil
            }
            return PrayerPlace(
                name: name,
                region: region,
                latitude: coordinate.latitude,
                longitude: coordinate.longitude,
                timeZoneID: timeZone.identifier
            )
        }
    }

    private func place(at location: CLLocation) async -> PrayerPlace {
        let placemark = try? await CLGeocoder().reverseGeocodeLocation(location).first
        let name = placemark?.locality
            ?? placemark?.subAdministrativeArea
            ?? placemark?.administrativeArea
            ?? placemark?.country
        return PrayerPlace(
            name: name ?? NSLocalizedString("prayer_place_current", comment: ""),
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            timeZoneID: (placemark?.timeZone ?? .current).identifier
        )
    }

    /// "Shah Alam" and "Selangor, Malaysia", without repeated parts.
    private static func searchName(_ item: MKMapItem) -> (name: String, region: String?)? {
        let placemark = item.placemark
        guard let name = item.name ?? placemark.locality, !name.isEmpty else { return nil }

        var region: [String] = []
        for part in [placemark.administrativeArea, placemark.country] {
            guard let part, !part.isEmpty, part != name, !region.contains(part) else { continue }
            region.append(part)
        }
        return (name, region.isEmpty ? nil : region.joined(separator: ", "))
    }

    private func authorizationDidChange() {
        guard manager.authorizationStatus != .notDetermined else { return }
        let waiters = authorizationWaiters
        authorizationWaiters = []
        waiters.forEach { $0.resume() }
    }

    private func finish(_ result: Result<CLLocation, Error>) {
        let waiters = locationWaiters
        locationWaiters = []
        waiters.forEach { $0.resume(with: result) }
    }
}

extension CoreLocationPrayerLocator: CLLocationManagerDelegate {
    // Core Location calls back on the thread that created the manager,
    // which is the main thread here.

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        MainActor.assumeIsolated {
            authorizationDidChange()
        }
    }

    nonisolated func locationManager(
        _ manager: CLLocationManager,
        didUpdateLocations locations: [CLLocation]
    ) {
        guard let location = locations.last else { return }
        MainActor.assumeIsolated {
            finish(.success(location))
        }
    }

    nonisolated func locationManager(
        _ manager: CLLocationManager,
        didFailWithError error: Error
    ) {
        let isDenied = (error as? CLError)?.code == .denied
        MainActor.assumeIsolated {
            finish(.failure(isDenied ? PrayerLocationError.denied : PrayerLocationError.unavailable))
        }
    }
}
