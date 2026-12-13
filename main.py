from kivy.config import Config
Config.set("graphics", "width", "540")
Config.set("graphics", "height", "960")
Config.set("graphics", "fbo", "hardware")
Config.set("graphics", "vsync", "1")

from kivy.app import App
from kivy.clock import Clock
from kivy.core.audio import SoundLoader
from kivy.core.window import Window
from kivy.graphics import Color, Ellipse, Line, Rectangle, RoundedRectangle, Triangle
from kivy.storage.jsonstore import JsonStore
from kivy.uix.button import Button
from kivy.uix.floatlayout import FloatLayout
from kivy.uix.label import Label
from kivy.uix.widget import Widget

import math
import os
import random
import time


class SoundManager:
    def __init__(self):
        self.sounds = {}
        for name in ("engine.wav", "crash.wav", "pickup.wav", "nitro.wav"):
            if os.path.exists(name):
                try:
                    sound = SoundLoader.load(name)
                    if sound:
                        sound.loop = name in ("engine.wav", "nitro.wav")
                        sound.volume = {"engine.wav": 0.20, "crash.wav": 0.8,
                                        "pickup.wav": 0.7, "nitro.wav": 0.35}[name]
                        self.sounds[name] = sound
                except Exception:
                    pass

    def play(self, name):
        sound = self.sounds.get(name)
        if sound:
            try:
                if not sound.loop and sound.state == "play":
                    sound.stop()
                sound.play()
            except Exception:
                pass

    def stop(self, name):
        sound = self.sounds.get(name)
        if sound:
            try:
                sound.stop()
            except Exception:
                pass


class GTA3DWorld(Widget):
    def __init__(self, store, sound, **kwargs):
        super().__init__(**kwargs)
        self.store = store
        self.sound = sound
        self.best_km = self.store.get("drive").get("best", 0) if self.store.exists("drive") else 0
        self.distance = 0.0
        self.speed = 42.0
        self.target_speed = 42.0
        self.steer = 0.0
        self.player_x = 0.0
        self.nitro = 100.0
        self.nitro_active = False
        self.braking = False
        self.paused = False
        self.time_of_day = 0.22
        self.road_offset = 0.0
        self.traffic = []
        self.scenery = []
        self.sparks = []
        self.touch_steer = None
        self.fps = 60
        self._frames = 0
        self._fps_time = 0.0
        self._ui_ready = False

        random.seed(8)
        for i in range(14):
            self.scenery.append({
                "z": i / 14,
                "lane": -1 if i % 2 == 0 else 1,
                "kind": random.choice(("building", "building", "tree", "lamp")),
                "height": random.uniform(0.35, 1.10),
                "color": random.choice(((0.18, 0.22, 0.30), (0.24, 0.20, 0.27),
                                        (0.18, 0.28, 0.28), (0.30, 0.25, 0.20)))
            })
        for i in range(9):
            self.traffic.append({
                "lane": random.choice((-1.0, -0.5, 0.0, 0.5, 1.0),
                                      ) if False else random.choice((-1, 0, 1)),
                "z": 0.15 + i * 0.115,
                "speed": random.uniform(0.10, 0.22),
                "color": random.choice(((0.85, 0.12, 0.12), (0.10, 0.32, 0.82),
                                        (0.92, 0.76, 0.12), (0.20, 0.20, 0.22),
                                        (0.12, 0.55, 0.38)))
            })
        Clock.schedule_interval(self.update, 1.0 / 60.0)

    def road_point(self, z, lane):
        h = self.height
        horizon = h * 0.28
        bottom = h * 0.01
        p = max(0.0, min(1.0, z))
        y = horizon + (bottom - horizon) * (p ** 1.55)
        road_bottom = self.width * 0.92
        road_top = self.width * 0.16
        road_width = road_top + (road_bottom - road_top) * (p ** 1.12)
        x = self.width * 0.50 + lane * road_width * 0.33
        scale = 0.14 + p * 0.86
        return x, y, road_width, scale

    def update(self, dt):
        dt = min(dt, 0.033)
        self._frames += 1
        self._fps_time += dt
        if self._fps_time >= 0.5:
            self.fps = int(self._frames / self._fps_time)
            self._frames = 0
            self._fps_time = 0.0

        if not self.paused:
            if self.touch_steer is not None:
                desired = (self.touch_steer - self.width * 0.5) / (self.width * 0.28)
                desired = max(-1.0, min(1.0, desired))
                self.steer += (desired - self.steer) * min(1.0, dt * 7.0)
            else:
                self.steer *= max(0.0, 1.0 - dt * 5.0)

            self.player_x += self.steer * dt * 0.78
            self.player_x = max(-0.92, min(0.92, self.player_x))

            if self.braking:
                self.target_speed = 18.0
            else:
                self.target_speed = 42.0
            if self.nitro_active and self.nitro > 0:
                self.target_speed = 72.0
                self.nitro -= dt * 14.0
                if self.nitro <= 0:
                    self.nitro_active = False
            elif self.nitro < 100:
                self.nitro += dt * 2.2

            self.speed += (self.target_speed - self.speed) * min(1.0, dt * 2.2)
            world_speed = self.speed / 220.0
            self.distance += self.speed * dt / 3600.0
            self.road_offset = (self.road_offset + world_speed * dt) % 1.0
            self.time_of_day = (self.time_of_day + dt / 180.0) % 1.0

            for item in self.scenery:
                item["z"] += world_speed * dt
                if item["z"] > 1.12:
                    item["z"] -= 1.12
                    item["height"] = random.uniform(0.35, 1.10)
                    item["kind"] = random.choice(("building", "building", "tree", "lamp"))

            collision = False
            for car in self.traffic:
                car["z"] += (world_speed - car["speed"]) * dt
                if car["z"] > 1.08:
                    car["z"] = random.uniform(-0.15, 0.02)
                    car["lane"] = random.choice((-1, 0, 1))
                    car["speed"] = random.uniform(0.10, 0.22)
                if car["z"] > 0.05 and car["z"] < 0.28:
                    dx = abs(car["lane"] * 0.33 - self.player_x)
                    if dx < 0.20:
                        collision = True

            if collision:
                self.target_speed = 12.0
                self.nitro_active = False
                self.sound.play("crash.wav")
                for _ in range(3):
                    self.sparks.append([random.uniform(-1, 1), random.uniform(-1, 1),
                                        random.uniform(0.25, 0.7)])
            for spark in self.sparks:
                spark[1] -= dt * 0.55
                spark[2] -= dt
            self.sparks = [s for s in self.sparks if s[2] > 0]

            if self.distance > self.best_km:
                self.best_km = self.distance
                self.store.put("drive", best=self.best_km)

        self.redraw()
        self.update_ui()

    def color_night(self):
        phase = self.time_of_day
        night = 1.0 - (0.5 + 0.5 * math.cos(phase * math.tau)) if False else \
                max(0.0, min(1.0, (0.32 - math.sin(phase * math.tau)) * 1.6))
        return night

    def redraw(self):
        w, h = self.width, self.height
        self.canvas.before.clear()
        with self.canvas.before:
            day = max(0.0, 1.0 - abs((self.time_of_day % 1.0) - 0.50) * 2.8)
            night = 1.0 - day
            sky_top = (0.08 + 0.25 * day, 0.18 + 0.50 * day, 0.42 + 0.48 * day)
            sky_low = (0.42 + 0.25 * day, 0.52 + 0.25 * day, 0.62 + 0.20 * day)
            band_count = 10
            horizon = h * 0.28
            for i in range(band_count):
                t = i / (band_count - 1)
                Color(sky_top[0] * (1-t) + sky_low[0] * t,
                      sky_top[1] * (1-t) + sky_low[1] * t,
                      sky_top[2] * (1-t) + sky_low[2] * t)
                band_y = horizon + (h - horizon) * t
                Rectangle(pos=(0, band_y),
                          size=(w, (h-horizon) / band_count + 2))

            sun_y = horizon + h * (0.10 + 0.12 * math.sin(self.time_of_day * math.tau))
            sun_x = w * (0.50 + 0.38 * math.cos(self.time_of_day * math.tau))
            Color(1.0, 0.82, 0.35, 0.85)
            Ellipse(pos=(sun_x - 18, sun_y - 18), size=(36, 36))

            # distant skyline
            for i in range(18):
                bw = w / 15
                bx = i * bw - bw * 0.25
                bh = h * (0.055 + ((i * 37) % 9) * 0.008)
                base = 0.18 - night * 0.08
                Color(base, base + 0.03, base + 0.08)
                Rectangle(pos=(bx, horizon - bh * 0.15), size=(bw * 0.82, bh))
                if night > 0.20:
                    for wy in range(3):
                        for wx in range(2):
                            if (i + wy + wx) % 3:
                                Color(1.0, 0.78, 0.32, 0.55)
                                Rectangle(pos=(bx + bw * (0.18 + wx * 0.34),
                                               horizon - bh * 0.15 + 8 + wy * bh / 5),
                                          size=(3, 4))

            # road surface
            top_w = w * 0.16
            bottom_w = w * 0.92
            Color(0.105, 0.115, 0.13)
            Triangle(points=(w/2-top_w/2, horizon, w/2+top_w/2, horizon,
                             w/2+bottom_w/2, 0))
            Triangle(points=(w/2-top_w/2, horizon, w/2+bottom_w/2, 0,
                             w/2-bottom_w/2, 0))

            # perspective road edge lines
            Color(0.86, 0.88, 0.82)
            for side in (-1, 1):
                Line(points=(w/2 + side*top_w/2, horizon,
                             w/2 + side*bottom_w/2, 0), width=2.0)
                for i in range(18):
                    z = ((i / 18.0 + self.road_offset) % 1.0)
                    x, y, rw, scale = self.road_point(z, side)
                    curb_w = 0.018 * rw
                    if i % 2:
                        Color(0.76, 0.14, 0.11)
                    else:
                        Color(0.94, 0.94, 0.84)
                    Rectangle(pos=(x - (curb_w if side < 0 else 0),
                                   y - 8 * scale),
                              size=(curb_w * 2, 16 * scale))

            # lane markings
            for lane in (-0.33, 0.33):
                for i in range(15):
                    z1 = ((i / 15.0 + self.road_offset) % 1.0)
                    z2 = min(1.0, z1 + 0.028)
                    x1, y1, rw1, s1 = self.road_point(z1, lane)
                    x2, y2, rw2, s2 = self.road_point(z2, lane)
                    Color(0.72, 0.76, 0.72, 0.80)
                    Line(points=(x1, y1, x2, y2), width=max(1.0, 5*s1))

            # scenery
            for item in sorted(self.scenery, key=lambda x: x["z"]):
                if item["z"] < 0:
                    continue
                lane = item["lane"]
                x, y, rw, scale = self.road_point(item["z"], lane * 1.30)
                if item["kind"] == "building":
                    bh = h * item["height"] * scale * 0.24
                    bw = rw * 0.22
                    bx = x - bw/2 if lane > 0 else x - bw/2
                    by = y
                    Color(*item["color"])
                    Rectangle(pos=(bx, by), size=(bw, bh))
                    if scale > 0.25:
                        Color(0.76, 0.62, 0.30, 0.75)
                        for row in range(min(4, int(bh / 18))):
                            for col in range(2):
                                if (row + col + int(item["z"]*10)) % 3:
                                    Rectangle(pos=(bx + bw*(0.18+col*0.42),
                                                   by + 12 + row*bh/5),
                                              size=(bw*0.18, max(3, bh*0.025)))
                elif item["kind"] == "tree":
                    Color(0.07, 0.22, 0.10)
                    Ellipse(pos=(x - 12*scale, y), size=(24*scale, 24*scale))
                    Color(0.10, 0.32, 0.15)
                    Ellipse(pos=(x - 9*scale, y + 14*scale),
                            size=(18*scale, 24*scale))
                else:
                    Color(0.12, 0.13, 0.16)
                    Line(points=(x, y, x, y+55*scale), width=2*scale)
                    Color(1.0, 0.82, 0.42)
                    Ellipse(pos=(x-5*scale, y+48*scale),
                            size=(10*scale, 10*scale))

            # traffic cars
            for car in sorted(self.traffic, key=lambda c: c["z"]):
                if car["z"] <= 0:
                    continue
                lane = car["lane"] * 0.33
                x, y, rw, scale = self.road_point(car["z"], lane)
                cw = 58 * scale
                ch = 104 * scale
                if ch < 3:
                    continue
                by = y
                Color(0.02, 0.02, 0.025)
                RoundedRectangle(pos=(x-cw/2+4*scale, by-5*scale),
                                 size=(cw, ch), radius=[10*scale])
                Color(*car["color"])
                RoundedRectangle(pos=(x-cw/2, by), size=(cw, ch),
                                 radius=[9*scale])
                Color(0.08, 0.13, 0.18)
                RoundedRectangle(pos=(x-cw*0.36, by+ch*0.58),
                                 size=(cw*0.72, ch*0.28), radius=[5*scale])
                Color(1.0, 0.18, 0.14)
                Rectangle(pos=(x-cw*0.36, by+4*scale),
                          size=(cw*0.20, 5*scale))
                Rectangle(pos=(x+cw*0.16, by+4*scale),
                          size=(cw*0.20, 5*scale))

            # player GT-R
            px = w/2 + self.player_x * w*0.31
            py = h*0.105
            pw = w*0.16
            ph = pw*1.72
            if self.nitro_active:
                Color(0.20, 0.65, 1.0, 0.28)
                Ellipse(pos=(px-pw*0.75, py-ph*0.16),
                        size=(pw*1.5, ph*0.40))
            Color(0.02, 0.02, 0.03)
            RoundedRectangle(pos=(px-pw/2+ph*0.035, py-ph*0.03),
                             size=(pw, ph), radius=[ph*0.14])
            Color(0.54, 0.04, 0.055)
            RoundedRectangle(pos=(px-pw/2, py), size=(pw, ph),
                             radius=[ph*0.14])
            Color(0.82, 0.10, 0.12)
            RoundedRectangle(pos=(px-pw*0.43, py+ph*0.06),
                             size=(pw*0.86, ph*0.88),
                             radius=[ph*0.12])
            # hood and windshield
            Color(0.12, 0.15, 0.20)
            RoundedRectangle(pos=(px-pw*0.38, py+ph*0.60),
                             size=(pw*0.76, ph*0.24),
                             radius=[ph*0.06])
            Color(0.35, 0.48, 0.60, 0.50)
            RoundedRectangle(pos=(px-pw*0.29, py+ph*0.70),
                             size=(pw*0.58, ph*0.055),
                             radius=[ph*0.02])
            # headlights
            Color(1.0, 0.92, 0.68)
            RoundedRectangle(pos=(px-pw*0.42, py+ph*0.78),
                             size=(pw*0.22, ph*0.045),
                             radius=[ph*0.02])
            RoundedRectangle(pos=(px+pw*0.20, py+ph*0.78),
                             size=(pw*0.22, ph*0.045),
                             radius=[ph*0.02])
            # rear lights / exhaust
            Color(0.95, 0.04, 0.035)
            Rectangle(pos=(px-pw*0.43, py+ph*0.10),
                      size=(pw*0.24, ph*0.035))
            Rectangle(pos=(px+pw*0.19, py+ph*0.10),
                      size=(pw*0.24, ph*0.035))
            Color(0.08, 0.08, 0.09)
            Rectangle(pos=(px-pw*0.33, py+ph*0.035),
                      size=(pw*0.66, ph*0.025))

            # collision sparks
            for sx, sy, life in self.sparks:
                Color(1.0, 0.45, 0.08, max(0.0, life))
                Ellipse(pos=(px+sx*pw/2, py+ph*0.12+sy*ph),
                        size=(5, 5))

    def on_touch_down(self, touch):
        if touch.y > self.height - 150:
            return super().on_touch_down(touch)
        self.touch_steer = touch.x
        return True

    def on_touch_move(self, touch):
        self.touch_steer = touch.x
        return True

    def on_touch_up(self, touch):
        self.touch_steer = None
        return super().on_touch_up(touch)

    def set_nitro(self, active):
        self.nitro_active = active
        if active:
            self.sound.play("nitro.wav")
        else:
            self.sound.stop("nitro.wav")

    def set_brake(self, active):
        self.braking = active

    def toggle_pause(self):
        self.paused = not self.paused

    def on_size(self, *args):
        if self._ui_ready:
            self.layout_ui()

    def layout_ui(self):
        w, h = self.width, self.height
        self.hud.pos = (16, h-82)
        self.hud.size = (min(230, w*0.48), 64)
        self.speed_label.pos = (w-112, h-54)
        self.speed_label.size = (96, 38)
        self.left_hint.pos = (10, h*0.02)
        self.nitro_button.pos = (w-116, h*0.035)
        self.brake_button.pos = (12, h*0.035)
        self.pause_button.pos = (w-58, h-58)

    def build_ui(self):
        if self._ui_ready:
            return
        self._ui_ready = True
        self.hud = Label(text="", font_size=16, bold=True,
                         color=(1, 1, 1, 1), halign="left", valign="top",
                         size_hint=(None, None))
        self.hud.bind(size=lambda label, size: setattr(label, "text_size", size))
        self.add_widget(self.hud)

        self.speed_label = Label(text="", font_size=22, bold=True,
                                 color=(0.55, 0.88, 1.0, 1),
                                 size_hint=(None, None), halign="right")
        self.speed_label.bind(size=lambda label, size: setattr(label, "text_size", size))
        self.add_widget(self.speed_label)

        self.left_hint = Label(text="", font_size=13, bold=True,
                               color=(0.9, 0.95, 1.0, 0.9),
                               size_hint=(None, None), size=(110, 24))
        self.add_widget(self.left_hint)

        self.nitro_button = Button(text="NITRO", font_size=18, bold=True,
                                   background_normal="", background_color=(0.08, 0.48, 0.90, 0.92),
                                   size_hint=(None, None), size=(104, 104))
        self.nitro_button.bind(on_press=lambda *_: self.set_nitro(True))
        self.nitro_button.bind(on_release=lambda *_: self.set_nitro(False))
        self.add_widget(self.nitro_button)

        self.brake_button = Button(text="ТОРМОЗ", font_size=13, bold=True,
                                   background_normal="", background_color=(0.72, 0.10, 0.10, 0.92),
                                   size_hint=(None, None), size=(104, 104))
        self.brake_button.bind(on_press=lambda *_: self.set_brake(True))
        self.brake_button.bind(on_release=lambda *_: self.set_brake(False))
        self.add_widget(self.brake_button)

        self.pause_button = Button(text="II", font_size=18, bold=True,
                                   background_normal="", background_color=(0.05, 0.08, 0.12, 0.85),
                                   size_hint=(None, None), size=(48, 48))
        self.pause_button.bind(on_press=lambda *_: self.toggle_pause())
        self.add_widget(self.pause_button)
        self.layout_ui()

    def update_ui(self):
        if not self._ui_ready:
            self.build_ui()
        self.hud.text = (f"Nissan GT-R\n"
                          f"РЕКОРД  {self.best_km:.2f} км\n"
                          f"НИТРО   {int(self.nitro)}%")
        self.speed_label.text = f"{int(self.speed)}\nКМ/Ч"
        self.left_hint.text = "ПАУЗА" if self.paused else "← СВИП ДЛЯ ПОВОРОТА →"


class GTRRacingApp(App):
    def build(self):
        self.title = "Nissan GT-R City"
        self.store = JsonStore("gtr_stats.json")
        self.sound = SoundManager()
        root = FloatLayout()
        self.world = GTA3DWorld(store=self.store, sound=self.sound)
        root.add_widget(self.world)
        Clock.schedule_once(lambda dt: self.sound.play("engine.wav"), 0.4)
        return root

    def on_stop(self):
        self.sound.stop("engine.wav")
        self.sound.stop("nitro.wav")


if __name__ == "__main__":
    GTRRacingApp().run()
