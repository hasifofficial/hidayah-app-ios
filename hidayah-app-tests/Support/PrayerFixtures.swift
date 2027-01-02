//
//  PrayerFixtures.swift
//  hidayah-app-tests
//

import Foundation
@testable import hidayah_app

/// Kuala Lumpur's times, in Aladhan's shape.
enum PrayerFixtures {
    static let timeZone = TimeZone(identifier: "Asia/Kuala_Lumpur")!
    static let place = PrayerPlace(
        name: "Kuala Lumpur",
        latitude: 3.139,
        longitude: 101.687,
        timeZoneID: "Asia/Kuala_Lumpur"
    )
    static let london = PrayerPlace(
        name: "London",
        latitude: 51.5074,
        longitude: -0.1278,
        timeZoneID: "Europe/London"
    )
    /// Same clock as Kuala Lumpur, so `date` reads its times too.
    static let singapore = PrayerPlace(
        name: "Singapore",
        latitude: 1.3521,
        longitude: 103.8198,
        timeZoneID: "Asia/Singapore"
    )
    static let jakarta = PrayerPlace(
        name: "Jakarta",
        latitude: -6.2,
        longitude: 106.82,
        timeZoneID: "Asia/Jakarta"
    )

    static func date(_ day: Int, _ hour: Int, _ minute: Int = 0, month: Int = 12) -> Date {
        PrayerSchedule.calendar(in: timeZone).date(
            from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute)
        )!
    }

    static func day(_ day: Int) -> PrayerDay {
        PrayerDay(
            dayKey: String(format: "2026-12-%02d", day),
            fajr: date(day, 5, 41),
            sunrise: date(day, 7, 3),
            dhuhr: date(day, 13, 2),
            asr: date(day, 16, 26),
            maghrib: date(day, 19, 1),
            isha: date(day, 20, 15)
        )
    }

    static func schedule(days: ClosedRange<Int> = 1...20, hiding hidden: [Prayer]? = nil) -> PrayerSchedule {
        PrayerSchedule(
            placeName: "Kuala Lumpur",
            timeZoneID: "Asia/Kuala_Lumpur",
            days: days.map(day),
            hidden: hidden
        )
    }

    static func dayJSON(
        _ day: Int,
        fajr: String = "05:41",
        sunrise: String = "07:03",
        isha: String = "20:15"
    ) -> String {
        let prefix = String(format: "2026-12-%02dT", day)
        return """
        {"timings":{"Fajr":"\(prefix)\(fajr):00+08:00","Sunrise":"\(prefix)\(sunrise):00+08:00",
        "Dhuhr":"\(prefix)13:02:00+08:00","Asr":"\(prefix)16:26:00+08:00",
        "Maghrib":"\(prefix)19:01:00+08:00","Isha":"\(prefix)\(isha):00+08:00"},
        "date":{"gregorian":{"date":"\(String(format: "%02d", day))-12-2026"}},
        "meta":{"method":{"id":17,"name":"JAKIM"}}}
        """
    }

    static func calendarJSON(_ days: [String]) -> String {
        #"{"code":200,"status":"OK","data":["# + days.joined(separator: ",") + "]}"
    }

    static func response(days: ClosedRange<Int> = 1...31) -> PrayerTimesResponse {
        let json = calendarJSON(days.map { dayJSON($0) })
        return try! JSONDecoder().decode(PrayerTimesResponse.self, from: Data(json.utf8))
    }
}

/// Answers with canned times and records what was asked.
final class FakePrayerTimesService: PrayerTimesServiceable, @unchecked Sendable {
    var result: Result<PrayerTimesResponse, Error> = .success(PrayerFixtures.response())
    private(set) var queries: [PrayerTimesQuery] = []

    func getCalendar(_ query: PrayerTimesQuery) async throws -> PrayerTimesResponse {
        queries.append(query)
        return try result.get()
    }
}

/// e-Solat with canned times for December 2026; fails unless online.
final class FakeESolatService: ESolatServiceable, @unchecked Sendable {
    var isOnline = false
    private(set) var requests: [(zone: String, start: String, end: String)] = []

    func getPrayerTimes(zone: String, startDate: String, endDate: String) async throws -> ESolatResponse {
        requests.append((zone, startDate, endDate))
        guard isOnline else { throw RequestError.noResponse }
        let last = min(Int(endDate.suffix(2))!, 31)
        let first = Int(startDate.suffix(2))!
        guard startDate.hasPrefix("2026-12"), first <= last else {
            return ESolatResponse(status: "OK!", zone: zone, prayerTime: [])
        }
        return ESolatResponse(status: "OK!", zone: zone, prayerTime: (first...last).map(Self.day))
    }

    static func day(_ day: Int) -> ESolatResponse.Day {
        ESolatResponse.Day(
            date: String(format: "%02d-Dis-2026", day),
            fajr: "05:53:00",
            syuruk: "07:03:00",
            dhuha: "07:28:00",
            dhuhr: "13:06:00",
            asr: "16:28:00",
            maghrib: "19:03:00",
            isha: "20:17:00"
        )
    }
}

/// The app's server with canned times for the years in `years`; fails
/// unless online, and answers like a 404 for any other year.
final class FakeHostedTimetableService: HostedTimetableServiceable, @unchecked Sendable {
    var isOnline = false
    var years: Set<Int> = [2026]
    /// JAKIM's zones; nil fails.
    var zones: JakimZoneList?
    private(set) var zoneRequests = 0
    private(set) var requests: [(timetable: HostedTimetable, year: Int)] = []

    func getJakimZones() async throws -> JakimZoneList {
        zoneRequests += 1
        guard let zones else { throw RequestError.noResponse }
        return zones
    }

    func getTimetable(_ timetable: HostedTimetable, year: Int) async throws -> HostedTimetableResponse {
        requests.append((timetable, year))
        guard isOnline, years.contains(year) else { throw RequestError.unexpectedStatusCode }
        let timeZone: String
        switch timetable {
        case .singapore: timeZone = "Asia/Singapore"
        case .indonesia: timeZone = "Asia/Jakarta"
        }
        return Self.response(year: year, timeZone: timeZone)
    }

    /// Every day of January and December, the same times each day.
    static func response(year: Int = 2026, timeZone: String = "Asia/Singapore") -> HostedTimetableResponse {
        HostedTimetableResponse(
            format: 1,
            year: year,
            place: .init(timeZone: timeZone),
            days: [1, 12].flatMap { month in (1...31).map { (month, $0) } }.map { month, day in
                .init(
                    date: String(format: "%04d-%02d-%02d", year, month, day),
                    fajr: "05:44",
                    sunrise: "07:08",
                    dhuha: timeZone == "Asia/Jakarta" ? "06:07" : nil,
                    dhuhr: "13:10",
                    asr: "16:34",
                    maghrib: "19:10",
                    isha: "20:25"
                )
            }
        )
    }
}

extension JakimZoneList {
    /// A later list than the bundled one, around Kuala Lumpur.
    static func fixture(
        format: Int = 1,
        updatedAt: String = "2099-01-01T00:00:00Z",
        version: Int = 2,
        replacements: [String: [String: [String]]] = [:],
        zones: [JakimZone] = [
            JakimZone(id: "WLY01", name: "Renamed", points: [.init(latitude: 3.14, longitude: 101.69)]),
            JakimZone(id: "WLY09", name: "New Zone", points: [.init(latitude: 3.5, longitude: 101.9)])
        ]
    ) -> JakimZoneList {
        JakimZoneList(
            format: format, updatedAt: updatedAt, version: version, replacements: replacements, zones: zones
        )
    }
}

@MainActor
final class FakePrayerLocator: PrayerLocating {
    var place: Result<PrayerPlace, Error> = .success(PrayerFixtures.place)
    var searchResult: Result<[PrayerPlace], Error> = .success([])
    private(set) var permissionRequests: [Bool] = []

    func currentPlace(requestsPermission: Bool) async throws -> PrayerPlace {
        permissionRequests.append(requestsPermission)
        return try place.get()
    }

    func places(matching text: String) async throws -> [PrayerPlace] {
        try searchResult.get()
    }
}

/// A manager wired to fakes, at 2 December 2026, 10:00 in Kuala Lumpur.
@MainActor
final class PrayerHarness {
    let service = FakePrayerTimesService()
    let eSolat = FakeESolatService()
    let hosted = FakeHostedTimetableService()
    let locator = FakePrayerLocator()
    let center = FakeNotificationCenter()
    let clock = TestClock(PrayerFixtures.date(2, 10))
    let scheduler: PrayerNotificationScheduler
    private(set) var widgetReloads = 0
    private(set) lazy var manager = makeManager()

    init() {
        scheduler = PrayerNotificationScheduler(center: center)
    }

    func makeManager() -> PrayerTimesManager {
        let manager = PrayerTimesManager(
            service: service,
            eSolat: eSolat,
            hosted: hosted,
            locator: locator,
            scheduler: scheduler,
            store: Storage.userDefaults,
            reloadWidgets: { [weak self] in self?.widgetReloads += 1 },
            now: { [clock] in clock.now }
        )
        manager.setEnabled(true)
        return manager
    }

    /// The manager with Kuala Lumpur's times loaded, and the setup done
    /// unless `completesSetup` is false (as for someone updating from 2.0).
    func makeReadyManager(completesSetup: Bool = true) async -> PrayerTimesManager {
        if completesSetup {
            manager.update { $0.hasCompletedSetup = true }
        }
        await manager.usePlace(PrayerFixtures.place)
        await scheduler.syncTask?.value
        return manager
    }
}
