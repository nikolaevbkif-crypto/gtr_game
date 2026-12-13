# Nissan GT-R City Drive

An original 3D city-driving and parking game built with Godot 4.8. The city,
traffic, car and interface are generated from project-owned meshes and scripts.

## Controls

- **W / Up:** accelerate
- **S / Down:** brake or reverse
- **A / Left, D / Right:** steer
- **Shift:** nitro
- **Space:** handbrake
- **R:** reset the car
- **C:** switch chase / driver camera
- **On-screen:** change camera and paint color
- Touch controls are available on Android.

Drive around the city, follow the parking indicator and stop neatly in each
marked bay to earn parking points. The chase camera follows the car and the
city lighting changes over time.

## Performance

The renderer targets up to 144 FPS and renders at the device's display
resolution. Adaptive 3D render scaling reduces GPU load if frame rate drops.
Actual 4K output and 144 FPS require a display and graphics hardware capable
of those modes; the game automatically runs at the best supported settings.

## Android build

The GitHub Actions workflow validates the project and exports a debug APK.
Download the `GTR-City-Drive-APK` artifact from a successful workflow run.
