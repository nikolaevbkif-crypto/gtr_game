[app]
title = Nissan GT-R Racing
package.name = gtrracing
package.domain = org.gtr
source.dir = .
source.include_exts = py,png,jpg,kv,atlas,wav,json
version = 1.0

# Жестко фиксируем стабильные версии
requirements = python3,kivy
orientation = portrait
fullscreen = 1
android.api = 33
android.minapi = 21
android.ndk = 25b
android.sdk = 24
android.accept_sdk_license = True
android.archs = arm64-v8a, armeabi-v7a
p4a.branch = 2024.01.21

[buildozer]
log_level = 2
warn_on_root = 0
