# G16 car (iOS test app)

Separate from the plane game. Loads the converted BeamNG G16 body, engine, suspension,
brakes, drivetrain and doors as a node-and-beam model and runs it with the plane game's beam model.

## Files
- `car_data.json`: 291 nodes and 1,851 beams, generated from the default parts of the G16 mod.
- `car_data_m4.json`: 297 nodes and 938 beams, shape-matched from the BMW M4 mesh (CC-BY-4.0, Aeroux Games 3D). No wheels or drivetrain yet.
- `CarSolver.swift`: beam solver (spring, damping, yield, break, floor).
- `CarView.swift`: SceneKit view and per-frame physics step.
- `CarApp.swift`: SwiftUI entry point with status text and a reset button.
- `GridMapLoader.swift`: places GridMap props (or a fallback ramp and cubes) in the scene. Each prop becomes an oriented box that car nodes collide with. Dynamic cubes are treated as fixed boxes, so they don't move when hit.

## Xcode setup
1. New project: iOS App, SwiftUI, name `G16Car` (not `CarApp`, which clashes with the Swift struct).
2. Drag all four files in this folder into the project. Tick "Copy items if needed".
3. Make sure `car_data.json` and `car_data_m4.json` are in the app target (File Inspector, Target Membership).
4. Run on an iPhone. Use the G16/M4 picker at the top to switch cars. Drag to orbit the camera.

## Known limits (not yet tested on device)
- Built and checked on Linux only. Not compiled in Xcode. Expect small compile fixes.
- No tire pressure model. Wheels are hub nodes only, so grip and rolling are rough.
- Stiffness is not scaled. The solver uses 4 substeps per frame to stay stable.
  If the car explodes, raise `substeps` in `car_data.json` (try 8).
- The engine, ESC, ABS and drive-mode logic are not simulated yet. They're in the data, but nothing drives them.
- Units: meters, kilograms, seconds. Y is up. BeamNG forward is -Z here.

## Credits
- M4 mesh: Aeroux Games 3D, CC-BY-4.0, https://sketchfab.com/3d-models/bmw-m4-competition-2021-f197ac821b214cc6a12761b1ba02f5d2
- BMW name and badge are trademarks of BMW AG.
