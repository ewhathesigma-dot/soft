# G16 car (iOS test app)

Separate from the plane game. Loads the converted BeamNG G16 body, engine, suspension,
brakes, drivetrain and doors as a node-and-beam model and runs it with the plane game's beam model.

## Files
- `car_data.json`: 291 nodes and 1,851 beams, generated from the default parts of the G16 mod.
- `CarSolver.swift`: beam solver (spring, damping, yield, break, floor).
- `CarView.swift`: SceneKit view and per-frame physics step.
- `CarApp.swift`: SwiftUI entry point with status text and a reset button.

## Xcode setup
1. New project: iOS App, SwiftUI, name `CarApp`.
2. Drag all four files in this folder into the project. Tick "Copy items if needed".
3. Make sure `car_data.json` is in the app target (File Inspector, Target Membership).
4. Run on an iPhone. Drag to orbit the camera.

## Known limits (not yet tested on device)
- Built and checked on Linux only. Not compiled in Xcode. Expect small compile fixes.
- No tire pressure model. Wheels are hub nodes only, so grip and rolling are rough.
- Stiffness is not scaled. The solver uses 4 substeps per frame to stay stable.
  If the car explodes, raise `substeps` in `car_data.json` (try 8).
- The engine, ESC, ABS and drive-mode logic are not simulated yet. They're in the data, but nothing drives them.
- Units: meters, kilograms, seconds. Y is up. BeamNG forward is -Z here.
