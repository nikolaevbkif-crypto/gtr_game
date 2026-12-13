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
city lighting changes over time. Roads have varied widths and lane markings,
with sidewalks kept clear of intersections and the driving surface. A live
mini-map shows the city grid, your heading and active mission targets.

The mission button cycles through five activities: precision parking, a city
checkpoint route, a cone slalom, a speed challenge, and a handbrake drift
challenge. Completing parking maneuvers and missions awards credits, saved
locally between sessions.

## Performance

The renderer targets up to 144 FPS and renders at the device's display
resolution. Adaptive 3D render scaling reduces GPU load if frame rate drops.
Actual 4K output and 144 FPS require a display and graphics hardware capable
of those modes; the game automatically runs at the best supported settings.
The landscape interface scales its touch controls for the screen dimensions
reported by the device, with larger hit targets on touchscreens.
For iQOO Z11 Turbo and similar high-refresh phones, the game uses a 20:9
landscape canvas, large left/right steering arrows, and a pedal cluster with
brake, accelerator, nitro and handbrake. Button sizes scale with the live
viewport and rendering is capped at the display refresh rate up to 144 FPS.

## Android build

The GitHub Actions workflow validates the project and exports a debug APK.
Download the `GTR-City-Drive-APK` artifact from a successful workflow run.
