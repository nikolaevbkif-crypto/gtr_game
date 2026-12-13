[app]
title = Nissan GT-R Racing
package.name = gtrracing
package.domain = org.gtr
source.dir = .
source.include_exts = py,png,jpg,jpeg,kv,atlas,wav,ogg,mp3,json

# Жестко фиксируем стабильные версии
requirements = python3,kivy
version = 1.2
orientation = portrait
fullscreen = 1
android.minapi = 21
android.api = 33
android.ndk = 25b
android.sdk = 24
android.accept_sdk_license = True
android.archs = arm64-v8a, armeabi-v7a
android.wakelock = True
android.presplash_color = #171717
p4a.branch = v2024.01.21

[buildozer]
log_level = 2
warn_on_root = 0
