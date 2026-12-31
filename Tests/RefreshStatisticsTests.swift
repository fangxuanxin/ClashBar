import Foundation

func testRefreshStatistics() {
    let now = Date()
    var day = RefreshStatistics(day: now)
    day.record(.sleep)
    day.record(.networkChange)
    expect(day.successRate == nil, "系统事件不能构成刷新尝试")
    day.record(.refresh(nil)) { 200 }
    let failures: [ClashError] = [.timeout, .unreachable("private-endpoint"), .unauthorized, .notConfigured,
                                  .invalidURL, .badResponse, .http(503)]
    for failure in failures { day.record(.refresh(failure)) { 100 } }
    expectEqual(day.attempts, 8)
    expectEqual(day.successRate, 0.125)
    expectEqual(day.timeouts, 1)
    expectEqual(day.unreachable, 1)
    expectEqual(day.authentication, 1)
    expectEqual(day.configuration, 2)
    expectEqual(day.responses, 2)
    expectEqual(day.peakBytes, 200)
    expectEqual(day.networkChanges, 1)
    expectEqual(day.sleeps, 1)
    let suite = "ClashBarRefreshTests.\(UUID())"
    guard let defaults = UserDefaults(suiteName: suite) else { return expect(false, "无法创建测试偏好") }
    defer { defaults.removePersistentDomain(forName: suite) }
    var log = RefreshLog(defaults: defaults)
    for offset in -30...0 {
        guard let date = Calendar.current.date(byAdding: .day, value: offset, to: now) else { continue }
        log.record(.refresh(nil), at: date)
    }
    log.record(.refresh(.unreachable("private-endpoint")), at: now)
    let restored = RefreshLog(defaults: defaults, now: now)
    expectEqual(restored.days.count, 30)
    expectEqual(restored.days.first?.attempts, 2)
    expectEqual(restored.days.first?.successRate, 0.5)
    expect((restored.days.first?.peakBytes ?? 0) > 0, "能够读取自身常驻内存")
    let encoded = defaults.data(forKey: "dailyRefreshStatistics")
    expect(encoded != nil && encoded?.range(of: Data("private-endpoint".utf8)) == nil, "不存错误原文")
    log.clear()
    expect(RefreshLog(defaults: defaults).days.isEmpty, "清空后重启仍为空")
}
