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
                    Picker("Car", selection: Binding(
                        get: { model.selectedLabel },
                        set: { label in
                            if let car = CarModel.cars.first(where: { $0.label == label }) {
                                model.load(resource: car.resource)
                            }
                        })) {
                        ForEach(CarModel.cars, id: \.label) { car in
                            Text(car.label).tag(car.label)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 200)
                    Button("Reset car") { model.reset() }
                        .buttonStyle(.borderedProminent)
                }
                .padding(.top, 40)
            }
            .statusBarHidden(true)
        }
    }
}
