import Foundation
import UIKit
import CoreBluetooth
import CoreLocation
import UserNotifications

enum AliveStore {
    static let disconnectWait: TimeInterval = 120

    static let phone = "flutter.phone"
    static let fid = "flutter.push_registration_id"
    static let url = "flutter.URL_CHECK_ALIVE"
    static let lastSentAt = "flutter.alive_last_sent_at"
    static let disabled = "flutter.alive_disabled"

    static let paired = "flutter.ble_paired"
    static let mac = "flutter.ble_mac"
    static let bluetoothEnabled = "flutter.ble_bluetooth_enabled"
    static let connected = "flutter.ble_connected"
    static let connectedRecordedAt = "flutter.ble_connected_recorded_at"
    static let lastConnectedAt = "flutter.ble_last_connected_at"
    static let battery = "flutter.ble_battery"
    static let batteryRecordedAt = "flutter.ble_battery_recorded_at"
    static let lastClickAt = "flutter.ble_last_click_at"
    static let disconnectedSince = "flutter.ble_disconnected_since"
    static let disconnectPending = "flutter.ble_disconnect_pending"

    private static let bleState = [
        paired, mac, connected, connectedRecordedAt, lastConnectedAt, battery,
        batteryRecordedAt, lastClickAt, disconnectedSince, disconnectPending
    ]

    private static let lock = NSLock()

    static var defaults: UserDefaults { UserDefaults.standard }

    static func nowMillis() -> Int64 { Int64(Date().timeIntervalSince1970 * 1000) }

    static func onConnected(mac: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard adopt(mac) else { return false }
        let now = nowMillis()
        let since = int64(disconnectedSince)
        defaults.set(true, forKey: connected)
        defaults.set(now, forKey: connectedRecordedAt)
        defaults.set(now, forKey: lastConnectedAt)
        defaults.removeObject(forKey: disconnectedSince)
        defaults.removeObject(forKey: disconnectPending)
        guard let since = since else { return false }
        return Double(now - since) / 1000 >= disconnectWait
    }

    static func onDisconnected(mac: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard adopt(mac), defaults.object(forKey: disconnectedSince) == nil else { return false }
        let now = nowMillis()
        defaults.set(false, forKey: connected)
        defaults.set(now, forKey: connectedRecordedAt)
        defaults.set(now, forKey: disconnectedSince)
        defaults.set(true, forKey: disconnectPending)
        return true
    }

    static func onBattery(mac: String, percent: Int) {
        guard adopt(mac) else { return }
        defaults.set(percent, forKey: battery)
        defaults.set(nowMillis(), forKey: batteryRecordedAt)
    }

    static func onClick(mac: String) {
        guard adopt(mac) else { return }
        defaults.set(nowMillis(), forKey: lastClickAt)
    }

    static func onBluetooth(enabled: Bool) {
        defaults.set(enabled, forKey: bluetoothEnabled)
    }

    static func clear(mac: String) {
        lock.lock()
        defer { lock.unlock() }
        if let stored = defaults.string(forKey: self.mac), stored != mac { return }
        bleState.forEach { defaults.removeObject(forKey: $0) }
        defaults.set(false, forKey: paired)
    }

    static func int64(_ key: String) -> Int64? {
        (defaults.object(forKey: key) as? NSNumber)?.int64Value
    }

    static func bool(_ key: String) -> Bool? {
        (defaults.object(forKey: key) as? NSNumber)?.boolValue
    }

    private static func adopt(_ value: String) -> Bool {
        let stored = defaults.string(forKey: mac)
        if stored == nil && defaults.object(forKey: paired) == nil {
            defaults.set(true, forKey: paired)
            defaults.set(value, forKey: mac)
            return true
        }
        return stored == value && (bool(paired) ?? false)
    }
}

enum AliveSender {
    static let bleDisconnected = "ble_disconnected"
    static let bleConnected = "ble_connected"

    private static let queue = DispatchQueue(label: "cl.mistatas.amaia.alive")
    private static var disconnectCheck: DispatchWorkItem?
    private static var backgroundTask: UIBackgroundTaskIdentifier = .invalid

    static func send(_ trigger: String, bluetoothEnabled: Bool?) {
        withBackgroundTime { done in
            queue.async {
                post(trigger, bluetoothEnabled: bluetoothEnabled) { _ in done() }
            }
        }
    }

    static func scheduleDisconnectCheck(bluetoothEnabled: @escaping () -> Bool?) {
        DispatchQueue.main.async {
            disconnectCheck?.cancel()
            let work = DispatchWorkItem {
                sendPendingDisconnect(bluetoothEnabled: bluetoothEnabled())
                endBackgroundTask()
            }
            disconnectCheck = work
            endBackgroundTask()
            backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "alive-disconnect") {
                endBackgroundTask()
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + AliveStore.disconnectWait, execute: work)
        }
    }

    static func cancelDisconnectCheck() {
        DispatchQueue.main.async {
            disconnectCheck?.cancel()
            disconnectCheck = nil
            endBackgroundTask()
        }
    }

    static func sendPendingDisconnect(bluetoothEnabled: Bool?) {
        let d = AliveStore.defaults
        guard AliveStore.bool(AliveStore.paired) == true,
              AliveStore.bool(AliveStore.disconnectPending) == true,
              let since = AliveStore.int64(AliveStore.disconnectedSince)
        else { return }
        guard AliveStore.bool(AliveStore.connected) == false else {
            d.removeObject(forKey: AliveStore.disconnectPending)
            return
        }
        guard Double(AliveStore.nowMillis() - since) / 1000 >= AliveStore.disconnectWait else { return }
        withBackgroundTime { done in
            queue.async {
                post(bleDisconnected, bluetoothEnabled: bluetoothEnabled) { sent in
                    if sent { d.removeObject(forKey: AliveStore.disconnectPending) }
                    done()
                }
            }
        }
    }

    static func payload(
        phone: String,
        fid: String?,
        trigger: String,
        app: [String: Any],
        permissions: [String: String],
        bluetoothEnabled: Bool?,
        sentAt: Int64,
        timeZone: TimeZone = .current
    ) -> [String: Any] {
        let d = AliveStore.defaults
        let isPaired = AliveStore.bool(AliveStore.paired) ?? false
        let sent = format(sentAt, timeZone)
        let enabledValue = bluetoothEnabled ?? AliveStore.bool(AliveStore.bluetoothEnabled)
        let enabled: Any = enabledValue.map { $0 as Any } ?? NSNull()
        func value(_ v: Any?) -> Any { isPaired ? (v ?? NSNull()) : NSNull() }
        func time(_ key: String) -> Any {
            guard isPaired, let millis = AliveStore.int64(key) else { return NSNull() }
            return format(millis, timeZone)
        }
        let battery = AliveStore.int64(AliveStore.battery).map { Int($0) }
        var permissionsBody: [String: Any] = permissions
        permissionsBody["recorded_at"] = sent
        return [
            "schema_version": 1,
            "phone": phone,
            "fid": (fid?.isEmpty == false ? fid! : NSNull()) as Any,
            "battery_device": isPaired ? (battery ?? 0) : 0,
            "sent_at": sent,
            "trigger": trigger,
            "app": app,
            "permissions": permissionsBody,
            "ble": [
                "paired": isPaired,
                "mac": value(d.string(forKey: AliveStore.mac)),
                "bluetooth_enabled": enabled,
                "connected": value(AliveStore.bool(AliveStore.connected)),
                "connected_recorded_at": time(AliveStore.connectedRecordedAt),
                "last_connected_at": time(AliveStore.lastConnectedAt),
                "battery": value(battery),
                "battery_recorded_at": time(AliveStore.batteryRecordedAt),
                "last_click_at": time(AliveStore.lastClickAt)
            ] as [String: Any]
        ]
    }

    static func amaiaPhone(_ phone: String) -> String {
        let trimmed = phone.trimmingCharacters(in: .whitespaces)
        let digits = trimmed.filter(\.isNumber)
        if trimmed.hasPrefix("+") { return "+" + digits }
        if digits.count == 11 && digits.hasPrefix("56") { return "+" + digits }
        return "+56" + digits
    }

    static func format(_ millis: Int64, _ timeZone: TimeZone) -> String {
        let date = Date(timeIntervalSince1970: Double(millis) / 1000)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        let offset = timeZone.secondsFromGMT(for: date) / 60
        let sign = offset < 0 ? "-" : "+"
        let absolute = abs(offset)
        return formatter.string(from: date) + sign + String(format: "%02d:%02d", absolute / 60, absolute % 60)
    }

    private static func post(_ trigger: String, bluetoothEnabled: Bool?, completion: @escaping (Bool) -> Void) {
        let d = AliveStore.defaults
        guard let phone = d.string(forKey: AliveStore.phone), !phone.isEmpty,
              let urlString = d.string(forKey: AliveStore.url), let url = URL(string: urlString.trimmingCharacters(in: .whitespaces))
        else { return completion(false) }
        let now = AliveStore.nowMillis()
        let body = payload(
            phone: amaiaPhone(phone),
            fid: d.string(forKey: AliveStore.fid),
            trigger: trigger,
            app: appInfo(),
            permissions: permissions(),
            bluetoothEnabled: bluetoothEnabled,
            sentAt: now
        )
        guard let data = try? JSONSerialization.data(withJSONObject: body) else { return completion(false) }
        var request = URLRequest(url: url, timeoutInterval: 10)
        request.httpMethod = "POST"
        request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.httpBody = data
        URLSession.shared.dataTask(with: request) { responseData, response, error in
            guard error == nil, (response as? HTTPURLResponse)?.statusCode == 200 else {
                NSLog("[Alive] \(trigger) failed: \(error?.localizedDescription ?? "status")")
                return completion(false)
            }
            d.set(now, forKey: AliveStore.lastSentAt)
            if let responseData = responseData,
               let json = try? JSONSerialization.jsonObject(with: responseData) as? [String: Any],
               let status = json["status"], "\(status)" == "0" {
                d.set(true, forKey: AliveStore.disabled)
            }
            NSLog("[Alive] \(trigger) sent")
            completion(true)
        }.resume()
    }

    private static func appInfo() -> [String: Any] {
        let info = Bundle.main.infoDictionary ?? [:]
        return [
            "platform": "ios",
            "os_version": UIDevice.current.systemVersion,
            "app_version": info["CFBundleShortVersionString"] as? String ?? "",
            "build_number": info["CFBundleVersion"] as? String ?? ""
        ]
    }

    private static func permissions() -> [String: String] {
        let location: (String, String)
        switch CLLocationManager().authorizationStatus {
        case .authorizedAlways: location = ("granted", "granted")
        case .authorizedWhenInUse: location = ("granted", "denied")
        case .denied: location = ("permanently_denied", "permanently_denied")
        case .restricted: location = ("restricted", "restricted")
        default: location = ("denied", "denied")
        }
        let bluetooth: String
        switch CBManager.authorization {
        case .allowedAlways: bluetooth = "granted"
        case .denied: bluetooth = "permanently_denied"
        case .restricted: bluetooth = "restricted"
        default: bluetooth = "denied"
        }
        return [
            "sms": "not_applicable",
            "phone": "not_applicable",
            "location": location.0,
            "location_background": location.1,
            "notifications": notifications(),
            "bluetooth": bluetooth
        ]
    }

    private static func notifications() -> String {
        let semaphore = DispatchSemaphore(value: 0)
        var status = UNAuthorizationStatus.notDetermined
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            status = settings.authorizationStatus
            semaphore.signal()
        }
        _ = semaphore.wait(timeout: .now() + 2)
        switch status {
        case .authorized, .ephemeral: return "granted"
        case .provisional: return "provisional"
        case .denied: return "permanently_denied"
        default: return "denied"
        }
    }

    private static func withBackgroundTime(_ work: @escaping (@escaping () -> Void) -> Void) {
        DispatchQueue.main.async {
            var task: UIBackgroundTaskIdentifier = .invalid
            let finish = {
                DispatchQueue.main.async {
                    guard task != .invalid else { return }
                    UIApplication.shared.endBackgroundTask(task)
                    task = .invalid
                }
            }
            task = UIApplication.shared.beginBackgroundTask(withName: "alive-send") { finish() }
            work(finish)
        }
    }

    private static func endBackgroundTask() {
        guard backgroundTask != .invalid else { return }
        UIApplication.shared.endBackgroundTask(backgroundTask)
        backgroundTask = .invalid
    }
}
