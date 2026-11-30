import Foundation
import UserNotifications

enum PresentationProbe {
    static let offerPrefix = "workkit.lab.offer."
    static let controlPrefix = "workkit.lab.control."

    static func millis(_ date: Date) -> Int64 {
        Int64(date.timeIntervalSince1970 * 1000)
    }

    static func deadline(requestedAt: Date, sessionExpires: Date) -> Date {
        min(requestedAt.addingTimeInterval(12), sessionExpires)
    }

    static func request(id: String, title: String, body: String, values: [String: Any],
                        trigger: UNNotificationTrigger? = nil) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.interruptionLevel = .active
        content.userInfo = values
        return UNNotificationRequest(identifier: id, content: content, trigger: trigger)
    }
}
