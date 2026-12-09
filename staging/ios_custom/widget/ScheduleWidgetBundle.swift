import SwiftUI
import WidgetKit

@main
struct ScheduleWidgetBundle: WidgetBundle {
    var body: some Widget {
        NextLessonWidget()
        CurrentLessonWidget()
        TodayWidget()
        UpcomingWidget()
    }
}
