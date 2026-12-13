import SwiftUI

@main
struct MoscowCityApp: App {
    @StateObject private var controller = MoscowGameController()

    var body: some Scene {
        WindowGroup {
            MoscowGameView(controller: controller)
                .preferredColorScheme(.dark)
                .statusBarHidden(true)
        }
    }
}
