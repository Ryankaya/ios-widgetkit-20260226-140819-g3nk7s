# ios-widgetkit-20260226-140819-g3nk7s

SwiftUI Pomodoro app + WidgetKit extension.

## Selected Feature
- WidgetKit

## What This App Does
- Manage multiple projects.
- Add task items per project.
- Pick one active task for tracking focus sessions.
- Run a Pomodoro cycle (25-minute focus, 5-minute short break).
- Automatically increment completed Pomodoro count on the active task after each completed focus session.

## Widget
- Includes a WidgetKit extension with a timeline-based "Focus Pulse" widget.
- Widget now shows:
  - current phase (Focus / Short Break)
  - active task name
  - live countdown while timer is running
  - active task completed Pomodoro count
- App + widget share state through an App Group.

## Apple Documentation Used
- https://developer.apple.com/documentation/widgetkit
- https://developer.apple.com/documentation/widgetkit/creating-a-widget-extension
- https://developer.apple.com/documentation/widgetkit/timelineprovider

## Run
1. Open `ios-widgetkit-20260226-140819-g3nk7s.xcodeproj` in Xcode.
2. Run the app target on an iOS simulator.
3. Create a project and add tasks.
4. Start the timer and track Pomodoros on your active task.
