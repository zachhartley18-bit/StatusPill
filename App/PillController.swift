import ActivityKit
import CoreLocation
import Foundation

@MainActor
final class PillController: NSObject, ObservableObject {
    static let shared = PillController()

    @Published private(set) var running = false
    @Published private(set) var status = "Stopped"
    @Published private(set) var permission = "Unknown"

    private let location = CLLocationManager()
    private var timer: Timer?
    private var activity: Activity<PillAttributes>?   // the weather circle

    private var temperature: Int?
    private var condition = ""
    private var weatherDate: Date?              // last successful fetch
    private var weatherPlace: CLLocation?       // where it was fetched
    private var lastAttempt = Date.distantPast
    private var fetching = false
    private var hasFix = false                  // got a live location since launch

    private let enabledKey = "pillEnabled"

    override private init() {
        super.init()
        location.delegate = self
        location.desiredAccuracy = kCLLocationAccuracyHundredMeters
        location.distanceFilter = kCLDistanceFilterNone
        location.pausesLocationUpdatesAutomatically = false
        location.allowsBackgroundLocationUpdates = true
        location.showsBackgroundLocationIndicator = false
    }

    /// Called at launch, including when iOS relaunches the app for a location change.
    func resumeIfNeeded() {
        describePermission()
        guard UserDefaults.standard.bool(forKey: enabledKey) else { return }
        activity = Activity<PillAttributes>.activities.first { $0.attributes.kind == .weather && $0.activityState == .active }
        keepAlive()
    }

    /// Starts a fresh Live Activity, which resets the 8-hour limit.
    func restart() async throws {
        UserDefaults.standard.set(true, forKey: enabledKey)
        keepAlive()
        // Give Core Location up to 5 seconds to supply a current position.
        for _ in 0..<10 where currentFix() == nil {
            try? await Task.sleep(nanoseconds: 500_000_000)
        }
        await refreshWeather(force: true)

        let old = Activity<PillAttributes>.activities
        let state = makeState()

        // The empty "anchor" goes first so it holds the wide middle slot, which pushes
        // the weather and search activities out as circles on either side. If iOS puts
        // them in the wrong order, move this block below the other two.
        var anchorResult = "ok"
        do {
            _ = try Activity.request(
                attributes: PillAttributes(kind: .anchor),
                content: ActivityContent(state: state, staleDate: nil),
                pushType: nil
            )
        } catch {
            anchorResult = "failed (\(error.localizedDescription))"
        }
        try? await Task.sleep(nanoseconds: 400_000_000)
        do {
            activity = try Activity.request(
                attributes: PillAttributes(kind: .weather),
                content: content(state),
                pushType: nil
            )
        } catch {
            status = "Could not start: \(error.localizedDescription)"
            throw error
        }
        // The search circle never changes, so it only needs to be started.
        var searchResult = "ok"
        do {
            _ = try Activity.request(
                attributes: PillAttributes(kind: .search),
                content: ActivityContent(state: state, staleDate: nil),
                pushType: nil
            )
        } catch {
            searchResult = "failed (\(error.localizedDescription))"
        }
        for item in old {
            await item.end(nil, dismissalPolicy: .immediate)
        }
        let active = Activity<PillAttributes>.activities.filter { $0.activityState == .active }.count
        status = "Anchor \(anchorResult), weather ok, search \(searchResult), \(active) active"
    }

    func stop() async {
        UserDefaults.standard.set(false, forKey: enabledKey)
        timer?.invalidate()
        timer = nil
        location.stopUpdatingLocation()
        location.stopMonitoringSignificantLocationChanges()
        for item in Activity<PillAttributes>.activities {
            await item.end(nil, dismissalPolicy: .immediate)
        }
        activity = nil
        running = false
        status = "Stopped"
    }

    private func keepAlive() {
        if location.authorizationStatus == .notDetermined {
            location.requestWhenInUseAuthorization()
        } else if location.authorizationStatus == .authorizedWhenInUse {
            location.requestAlwaysAuthorization()
        }
        location.startUpdatingLocation()
        location.startMonitoringSignificantLocationChanges()
        running = true

        timer?.invalidate()
        let newTimer = Timer(timeInterval: 60, repeats: true) { _ in
            Task { @MainActor in await PillController.shared.refreshWeather(force: false) }
        }
        newTimer.tolerance = 10
        RunLoop.main.add(newTimer, forMode: .common)
        timer = newTimer
    }

    private func makeState() -> PillAttributes.ContentState {
        .init(temperature: temperature, condition: condition, updated: weatherDate ?? Date())
    }

    /// The temperature turns into a dash 45 minutes after the last good fetch.
    private func content(_ state: PillAttributes.ContentState) -> ActivityContent<PillAttributes.ContentState> {
        ActivityContent(state: state, staleDate: state.updated.addingTimeInterval(45 * 60))
    }

    private func currentFix() -> CLLocation? {
        guard let fix = location.location,
              hasFix || -fix.timestamp.timeIntervalSinceNow < 600 else { return nil }
        return fix
    }

    /// Fetches every 15 minutes, or after moving 5 km. Failures retry after a minute.
    private func refreshWeather(force: Bool) async {
        guard !fetching, let here = currentFix() else { return }
        if !force {
            guard Date().timeIntervalSince(lastAttempt) >= 60 else { return }
            let old = weatherDate.map { Date().timeIntervalSince($0) >= 900 } ?? true
            let moved = weatherPlace.map { here.distance(from: $0) >= 5_000 } ?? true
            guard old || moved else { return }
        }
        fetching = true
        defer { fetching = false }
        lastAttempt = Date()
        guard let result = try? await Weather.fetch(latitude: here.coordinate.latitude,
                                                    longitude: here.coordinate.longitude) else { return }
        temperature = result.temperature
        condition = result.condition
        weatherDate = Date()
        weatherPlace = here
        publish()
    }

    private func publish() {
        guard let activity, activity.activityState == .active else {
            if running { status = "Pill ended. Tap Start or run the shortcut." }
            return
        }
        let next = content(makeState())
        Task { await activity.update(next) }
        status = "Running, weather from \(Date().formatted(date: .omitted, time: .shortened))"
    }

    func locationArrived() async {
        hasFix = true
        await refreshWeather(force: false)
    }

    private func describePermission() {
        switch location.authorizationStatus {
        case .authorizedAlways: permission = "Always"
        case .authorizedWhenInUse: permission = "While Using (set to Always in Settings)"
        case .denied, .restricted: permission = "Denied (turn on in Settings)"
        default: permission = "Not asked yet"
        }
    }

    private func authorizationChanged() {
        describePermission()
        if location.authorizationStatus == .authorizedWhenInUse, running {
            location.requestAlwaysAuthorization()
        }
        if running { location.startUpdatingLocation() }
    }
}

extension PillController: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in PillController.shared.authorizationChanged() }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        Task { @MainActor in await PillController.shared.locationArrived() }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}
