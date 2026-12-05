import SwiftUI

@main
struct GForceApp: App {
    @State private var model = MotionModel()

    var body: some Scene {
        WindowGroup {
            ContentView(model: model)
                .preferredColorScheme(.dark)
        }
    }
}
