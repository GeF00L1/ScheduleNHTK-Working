import WidgetKit
import SwiftUI

@main
struct ScheduleWidgetBundle: WidgetBundle {
    var body: some Widget {
        NextLessonWidget()
        CurrentLessonWidget()
        TodayWidget()
        UpcomingWidget()
    }
}
