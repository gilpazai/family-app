import Foundation
import UserNotifications

final class NotificationService {
    static let shared = NotificationService()
    private init() {}

    func requestPermission() async {
        _ = try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge])
    }

    func rescheduleAll(_ tasks: [Task]) {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        for task in tasks where task.status != .completed {
            schedule(for: task)
        }
    }

    func cancel(taskId: UUID) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [taskId.uuidString])
    }

    func schedule(for task: Task) {
        guard let dueDateStr = task.dueDate else { return }
        let minutesBefore = task.notificationMinutesBefore ?? 30

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        guard let baseDate = dateFormatter.date(from: dueDateStr) else { return }

        var fireDate: Date
        if let dueTimeStr = task.dueTime {
            let timeFormatter = DateFormatter()
            timeFormatter.dateFormat = "HH:mm:ss"
            let dueTime = timeFormatter.date(from: dueTimeStr) ?? {
                let tf2 = DateFormatter()
                tf2.dateFormat = "HH:mm"
                return tf2.date(from: dueTimeStr) ?? Date()
            }()
            let cal = Calendar.current
            let timeComponents = cal.dateComponents([.hour, .minute], from: dueTime)
            fireDate = cal.date(bySettingHour: timeComponents.hour ?? 8,
                                minute: timeComponents.minute ?? 0,
                                second: 0, of: baseDate) ?? baseDate
        } else {
            let cal = Calendar.current
            fireDate = cal.date(bySettingHour: 8, minute: 0, second: 0, of: baseDate) ?? baseDate
        }

        fireDate = fireDate.addingTimeInterval(-Double(minutesBefore) * 60)

        guard fireDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = "Task Due"
        content.body = task.title
        content.sound = .default

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: fireDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(
            identifier: task.id.uuidString,
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request)
    }
}
