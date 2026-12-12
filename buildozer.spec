[app]
title = Nissan GT-R Racing
package.name = gtrracing
package.domain = org.gtr
source.dir = .
source.include_exts = py,png,jpg,kv,atlas,wav,json
version = 1.0
requirements = python3,kivy
orientation = portrait
fullscreen = 1

[buildozer]
log_level = 2
warn_on_root = 0

android.api = 31
android.minapi = 21
android.ndk = 25b
android.sdk = 24
android.accept_sdk_license = True
android.archs = arm64-v8a, armeabi-v7a
