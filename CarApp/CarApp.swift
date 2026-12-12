import SwiftUI

@main
struct CarApp: App {
    @StateObject private var model = CarModel()

    var body: some Scene {
        WindowGroup {
            ZStack(alignment: .top) {
                CarView(model: model).ignoresSafeArea()
                VStack(spacing: 8) {
                    Text(model.status)
                        .font(.footnote.monospacedDigit().bold())
                        .foregroundColor(.white)
                    Button("Reset car") { model.reset() }
                        .buttonStyle(.borderedProminent)
                }
                .padding(.top, 40)
            }
            .statusBarHidden(true)
        }
    }
}
