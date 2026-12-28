import UserNotifications

final class NotificationService: UNNotificationServiceExtension {

    private static let appGroup = "group.cl.mistatas.amaia"
    private static let requestTimeout: TimeInterval = 20

    private var contentHandler: ((UNNotificationContent) -> Void)?
    private var content: UNNotificationContent?
    private var task: URLSessionDataTask?

    override func didReceive(
        _ request: UNNotificationRequest,
        withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void
    ) {
        self.contentHandler = contentHandler
        self.content = request.content

        guard let delivery = NotificationService.deliveryRequest(for: request.content.userInfo) else {
            finish()
            return
        }

        task = URLSession.shared.dataTask(with: delivery) { [weak self] _, _, _ in
            self?.finish()
        }
        task?.resume()
    }

    override func serviceExtensionTimeWillExpire() {
        task?.cancel()
        finish()
    }

    static func amaiaPhone(_ phone: String) -> String {
        let trimmed = phone.trimmingCharacters(in: .whitespaces)
        let digits = trimmed.filter(\.isNumber)
        if trimmed.hasPrefix("+") { return "+" + digits }
        if digits.count == 11 && digits.hasPrefix("56") { return "+" + digits }
        return "+56" + digits
    }

    static func deliveryRequest(for userInfo: [AnyHashable: Any]) -> URLRequest? {
        guard
            let shared = UserDefaults(suiteName: appGroup),
            let phone = shared.string(forKey: "flutter.phone"), !phone.isEmpty,
            let urlString = shared.string(forKey: "flutter.URL_PUSH_STATUS"),
            let url = URL(string: urlString),
            let id = userInfo["id"] as? String, !id.isEmpty,
            let body = try? JSONSerialization.data(withJSONObject: [
                "phone": amaiaPhone(phone),
                "id": id,
                "status": "delivered",
            ])
        else {
            return nil
        }

        var request = URLRequest(url: url, timeoutInterval: requestTimeout)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        return request
    }

    private func finish() {
        guard let handler = contentHandler, let content = content else { return }
        contentHandler = nil
        handler(content)
    }
}
