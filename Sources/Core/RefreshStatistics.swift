import Darwin
import Foundation

struct RefreshStatistics: Codable, Identifiable {
    enum Event {
        case refresh(ClashError?)
        case sleep
        case networkChange
    }

    let day: Date
    var id: Date { day }
    private(set) var successes = 0
    private(set) var timeouts = 0
    private(set) var unreachable = 0
    private(set) var authentication = 0
    private(set) var configuration = 0
    private(set) var responses = 0
    private(set) var sleeps = 0
    private(set) var networkChanges = 0
    private(set) var peakBytes: UInt64 = 0

    var attempts: Int { successes + timeouts + unreachable + authentication + configuration + responses }
    var successRate: Double? { attempts == 0 ? nil : Double(successes) / Double(attempts) }

    mutating func record(_ event: Event, residentBytes: () -> UInt64 = RefreshStatistics.residentBytes) {
        switch event {
        case .sleep: sleeps += 1
        case .networkChange: networkChanges += 1
        case .refresh(let failure):
            peakBytes = max(peakBytes, residentBytes())
            switch failure {
            case nil: successes += 1
            case .timeout: timeouts += 1
            case .unreachable: unreachable += 1
            case .unauthorized: authentication += 1
            case .notConfigured, .invalidURL: configuration += 1
            case .badResponse, .http: responses += 1
            }
        }
    }

    private static func residentBytes() -> UInt64 {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout.size(ofValue: info) / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { buffer in
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), buffer, &count)
            }
        }
        return result == KERN_SUCCESS ? info.resident_size : 0
    }
}

struct RefreshLog {
    private let defaults: UserDefaults
    private static let key = "dailyRefreshStatistics"
    private(set) var days: [RefreshStatistics]

    init(defaults: UserDefaults, now: Date = Date()) {
        self.defaults = defaults
        days = defaults.data(forKey: Self.key).flatMap {
            try? JSONDecoder().decode([RefreshStatistics].self, from: $0)
        } ?? []
        let count = days.count
        prune(at: now)
        if days.count != count { save() }
    }

    mutating func record(_ event: RefreshStatistics.Event, at time: Date = Date()) {
        let today = Calendar.current.startOfDay(for: time)
        if days.first?.day != today {
            prune(at: time)
            days.insert(RefreshStatistics(day: today), at: 0)
        }
        days[0].record(event)
        save()
    }

    mutating func clear() {
        days.removeAll()
        defaults.removeObject(forKey: Self.key)
    }

    private mutating func prune(at time: Date) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: time)
        guard let cutoff = calendar.date(byAdding: .day, value: -29, to: today) else { return }
        days.removeAll { $0.day < cutoff || $0.day > today }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(days) { defaults.set(data, forKey: Self.key) }
    }
}
