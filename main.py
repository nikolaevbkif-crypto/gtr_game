from kivy.config import Config
Config.set("graphics", "fbo", "hardware")
Config.set("graphics", "vsync", "1")

from kivy.app import App
from kivy.uix.widget import Widget
from kivy.uix.label import Label
from kivy.uix.button import Button
from kivy.uix.textinput import TextInput
from kivy.uix.floatlayout import FloatLayout
from kivy.core.window import Window
from kivy.core.audio import SoundLoader
from kivy.clock import Clock
from kivy.graphics import (Color, Rectangle, RoundedRectangle, Ellipse,
                           Line, Triangle, Mesh)
from kivy.properties import (NumericProperty, BooleanProperty,
                             StringProperty, ListProperty)
from kivy.storage.jsonstore import JsonStore
import random
import math
import os
import time

TARGET_FPS = 144
FRAME_TIME = 1.0 / TARGET_FPS

Window.size = (400, 700)


# ═══════════════════════════════════════════════════════════════
#  ЗВУК
# ═══════════════════════════════════════════════════════════════
class SoundManager:
    def __init__(self):
        self.engine = None
        self.crash = None
        self.pickup = None
        self.nitro = None
        self.enabled = True
        self._load()

    def _load(self):
        for name, attr, loop, vol in [
            ("engine.wav", "engine", True, 0.25),
            ("crash.wav",  "crash",  False, 0.8),
            ("pickup.wav", "pickup", False, 0.7),
            ("nitro.wav",  "nitro",  True, 0.4),
        ]:
            try:
                if os.path.exists(name):
                    s = SoundLoader.load(name)
                    if s:
                        s.loop = loop
                        s.volume = vol
                        setattr(self, attr, s)
            except Exception:
                pass

    def play(self, attr):
        s = getattr(self, attr, None)
        if s and self.enabled:
            try:
                if not s.loop and s.state == "play":
                    s.stop()
                s.play()
            except Exception:
                pass

    def stop(self, attr):
        s = getattr(self, attr, None)
        if s:
            try:
                s.stop()
            except Exception:
                pass


# ═══════════════════════════════════════════════════════════════
#  МАШИНЫ
# ═══════════════════════════════════════════════════════════════
class PlayerCar(Widget):
    """Красиво отрисованный GT-R с бликами и фарами"""
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.size = (60, 110)
        self._build()

    def _build(self):
        with self.canvas:
            # Свечение фар (за машиной)
            Color(1, 1, 0.7, 0.15)
            self.glow = Ellipse(pos=(self.x - 10, self.y + self.height - 30),
                                size=(self.width + 20, 60))
            # Тень
            Color(0, 0, 0, 0.5)
            self.shadow = RoundedRectangle(
                pos=(self.x + 4, self.y - 4), size=self.size, radius=[14])
            # Основной кузов — два оттенка для объёма
            Color(0.75, 0.08, 0.08)
            self.body = RoundedRectangle(pos=self.pos, size=self.size, radius=[14])
            Color(0.95, 0.15, 0.15)
            self.body_hi = RoundedRectangle(
                pos=(self.x + 3, self.y + 3),
                size=(self.width - 6, self.height - 6),
                radius=[12])
            # Капот — более тёмный
            Color(0.55, 0.05, 0.05)
            self.hood = RoundedRectangle(
                pos=(self.x + 6, self.y + self.height - 35),
                size=(self.width - 12, 30), radius=[8])
            # Лобовое стекло
            Color(0.15, 0.2, 0.3)
            self.windshield = RoundedRectangle(
                pos=(self.x + 8, self.y + 65),
                size=(self.width - 16, 28), radius=[6])
            # Блик на стекле
            Color(0.4, 0.55, 0.75, 0.5)
            self.wind_glare = Rectangle(
                pos=(self.x + 10, self.y + 75),
                size=(self.width - 30, 6))
            # Заднее стекло
            Color(0.15, 0.2, 0.3)
            self.rear = RoundedRectangle(
                pos=(self.x + 8, self.y + 15),
                size=(self.width - 16, 20), radius=[5])
            # Фары
            Color(1, 1, 0.85)
            self.light_l = Ellipse(
                pos=(self.x + 6, self.y + self.height - 12), size=(14, 9))
            self.light_r = Ellipse(
                pos=(self.x + self.width - 20, self.y + self.height - 12),
                size=(14, 9))
            # Стоп-сигналы
            Color(1, 0.2, 0.2)
            self.tail_l = Rectangle(pos=(self.x + 6, self.y + 4), size=(12, 6))
            self.tail_r = Rectangle(
                pos=(self.x + self.width - 18, self.y + 4), size=(12, 6))
            # Решётка радиатора
            Color(0.1, 0.1, 0.1)
            Rectangle(pos=(self.x + 18, self.y + self.height - 14), size=(24, 6))

        self.bind(pos=self._update, size=self._update)

    def _update(self, *args):
        x, y, w, h = self.x, self.y, self.width, self.height
        self.glow.pos = (x - 10, y + h - 30)
        self.glow.size = (w + 20, 60)
        self.shadow.pos = (x + 4, y - 4)
        self.shadow.size = (w, h)
        self.body.pos = (x, y)
        self.body.size = (w, h)
        self.body_hi.pos = (x + 3, y + 3)
        self.body_hi.size = (w - 6, h - 6)
        self.hood.pos = (x + 6, y + h - 35)
        self.hood.size = (w - 12, 30)
        self.windshield.pos = (x + 8, y + 65)
        self.windshield.size = (w - 16, 28)
        self.wind_glare.pos = (x + 10, y + 75)
        self.wind_glare.size = (w - 30, 6)
        self.rear.pos = (x + 8, y + 15)
        self.rear.size = (w - 16, 20)
        self.light_l.pos = (x + 6, y + h - 12)
        self.light_r.pos = (x + w - 20, y + h - 12)
        self.tail_l.pos = (x + 6, y + 4)
        self.tail_r.pos = (x + w - 18, y + 4)


class EnemyCar(Widget):
    """Враги с полосой скорости (влияет на относительную скорость)"""
    def __init__(self, color=(0.9, 0.8, 0.1), lane_speed=1.0, **kwargs):
        super().__init__(**kwargs)
        self.size = (60, 110)
        self.lane_speed = lane_speed  # множитель скорости врага
        self._build(color)

    def _build(self, color):
        with self.canvas:
            # Тень
            Color(0, 0, 0, 0.4)
            self.shadow = RoundedRectangle(
                pos=(self.x + 4, self.y - 4), size=self.size, radius=[12])
            # Кузов
            Color(*color)
            self.body = RoundedRectangle(pos=self.pos, size=self.size, radius=[12])
            Color(color[0] * 1.3 if color[0] < 0.7 else color[0],
                  color[1] * 1.3 if color[1] < 0.7 else color[1],
                  color[2] * 1.3 if color[2] < 0.7 else color[2])
            self.body_hi = RoundedRectangle(
                pos=(self.x + 3, self.y + 3),
                size=(self.width - 6, self.height - 6), radius=[10])
            # Стёкла
            Color(0.12, 0.17, 0.28)
            self.win_front = RoundedRectangle(
                pos=(self.x + 8, self.y + 20),
                size=(self.width - 16, 26), radius=[5])
            self.win_back = RoundedRectangle(
                pos=(self.x + 8, self.y + self.height - 42),
                size=(self.width - 16, 18), radius=[4])
            # Фары
            Color(1, 0.95, 0.7)
            Rectangle(pos=(self.x + 6, self.y + 4), size=(12, 5))
            Rectangle(pos=(self.x + self.width - 18, self.y + 4), size=(12, 5))
        self.bind(pos=self._update, size=self._update)

    def _update(self, *args):
        x, y, w, h = self.x, self.y, self.width, self.height
        self.shadow.pos = (x + 4, y - 4)
        self.shadow.size = (w, h)
        self.body.pos = (x, y)
        self.body.size = (w, h)
        self.body_hi.pos = (x + 3, y + 3)
        self.body_hi.size = (w - 6, h - 6)
        self.win_front.pos = (x + 8, y + 20)
        self.win_front.size = (w - 16, 26)
        self.win_back.pos = (x + 8, y + h - 42)
        self.win_back.size = (w - 16, 18)


# ═══════════════════════════════════════════════════════════════
#  БОНУСЫ
# ═══════════════════════════════════════════════════════════════
class PowerUp(Widget):
    TYPES = {
        "nitro": {"color": (0.2, 0.8, 1.0), "symbol": "N"},
        "shield": {"color": (1.0, 0.9, 0.2), "symbol": "S"},
        "repair": {"color": (0.3, 1.0, 0.4), "symbol": "+"},
    }

    def __init__(self, kind, **kwargs):
        super().__init__(**kwargs)
        self.kind = kind
        self.size = (44, 44)
        self.pulse = 0.0
        self._build()

    def _build(self):
        cfg = self.TYPES[self.kind]
        with self.canvas:
            # Свечение
            Color(cfg["color"][0], cfg["color"][1], cfg["color"][2], 0.3)
            self.glow = Ellipse(pos=self.pos, size=(self.width + 20, self.height + 20))
            # Иконка
            Color(*cfg["color"])
            self.circle = Ellipse(pos=self.pos, size=self.size)
            Color(1, 1, 1)
            self.inner = Ellipse(
                pos=(self.x + 8, self.y + 8),
                size=(self.width - 16, self.height - 16))
            # Буква
            Color(*cfg["color"])
            self.letter = Rectangle(
                pos=(self.x + 18, self.y + 14), size=(8, 16))
        self.bind(pos=self._update, size=self._update)

    def _update(self, *args):
        x, y, w, h = self.x, self.y, self.width, self.height
        self.glow.pos = (x - 10, y - 10)
        self.glow.size = (w + 20, h + 20)
        self.circle.pos = (x, y)
        self.circle.size = (w, h)
        self.inner.pos = (x + 8, y + 8)
        self.inner.size = (w - 16, h - 16)
        self.letter.pos = (x + 18, y + 14)


# ═══════════════════════════════════════════════════════════════
#  ЧАСТИЦЫ (следы шин, нитро, искры)
# ═══════════════════════════════════════════════════════════════
class Particle:
    __slots__ = ("x", "y", "vx", "vy", "life", "max_life", "color", "size")

    def __init__(self, x, y, vx, vy, life, color, size):
        self.x, self.y = x, y
        self.vx, self.vy = vx, vy
        self.life = life
        self.max_life = life
        self.color = color
        self.size = size


# ═══════════════════════════════════════════════════════════════
#  ГОРОД
# ═══════════════════════════════════════════════════════════════
class CityBackground:
    def __init__(self, width, height):
        self.width = width
        self.height = height
        self.left = self._make()
        self.right = self._make()
        self.stars = [
            [random.uniform(0, width), random.uniform(0, height),
             random.uniform(0.5, 1.5)] for _ in range(60)
        ]

    def _make(self):
        b = []
        y = 0
        while y < self.height + 200:
            h = random.randint(70, 160)
            w = random.randint(45, 80)
            base = random.uniform(0.10, 0.22)
            b.append([y, w, h, (base, base * 0.9, base * 1.2)])
            y += h + random.randint(12, 35)
        return b

    def scroll(self, speed):
        for side in (self.left, self.right):
            for bl in side:
                bl[0] += speed
                if bl[0] > self.height + 100:
                    bl[0] = -bl[2] - random.randint(0, 60)
                    bl[1] = random.randint(45, 80)
                    bl[2] = random.randint(70, 160)
                    base = random.uniform(0.10, 0.22)
                    bl[3] = (base, base * 0.9, base * 1.2)


# ═══════════════════════════════════════════════════════════════
#  ИГРА
# ═══════════════════════════════════════════════════════════════
class GameWidget(Widget):
    score = NumericProperty(0)
    best_score = NumericProperty(0)
    game_over = BooleanProperty(False)
    difficulty = StringProperty("NORMAL")
    fps_display = NumericProperty(0)
    day_phase = NumericProperty(0.0)   # 0..1 цикл дня/ночи
    shield_active = BooleanProperty(False)
    nitro_active = BooleanProperty(False)

    DIFFICULTY = {
        "EASY":   {"enemy_speed": 4.0, "spawn": 65, "speed_mult": 0.010},
        "NORMAL": {"enemy_speed": 6.0, "spawn": 50, "speed_mult": 0.016},
        "HARD":   {"enemy_speed": 9.0, "spawn": 35, "speed_mult": 0.026},
    }

    def __init__(self, sound, store, **kwargs):
        super().__init__(**kwargs)
        self.sound = sound
        self.store = store

        if self.store.exists("stats"):
            self.best_score = self.store.get("stats").get("best", 0)

        # Трасса
        self.road_x = 70
        self.lines = list(range(0, 900, 100))
        self.city = CityBackground(Window.width, Window.height)

        # Игрок
        self.player = PlayerCar()
        self.player.pos = (Window.width // 2 - 30, 90)
        self.add_widget(self.player)

        # Динамика
        self.enemies = []
        self.powerups = []
        self.particles = []
        self.spawn_timer = 0
        self.powerup_timer = 0
        self.base_speed = 6.0
        self.speed_mult = 0.016
        self.nitro_time = 0.0
        self.shield_time = 0.0
        self.trail_timer = 0.0
        self.touch_x = None
        self.time_acc = 0.0

        # FPS
        self._fps_c = 0
        self._fps_t = 0.0

        self._ui_built = False
        self._build_ui()

        Clock.schedule_interval(self.update, FRAME_TIME)

    # ─────── UI ───────
    def _build_ui(self):
        self.restart_btn = Button(
            text="RESTART", size_hint=(0.42, 0.09),
            pos_hint={"center_x": 0.5, "center_y": 0.32},
            background_color=(0.2, 0.7, 0.35, 1),
            font_size=22, bold=True)
        self.restart_btn.bind(on_press=self.restart)
        self.restart_btn.opacity = 0
        self.restart_btn.disabled = True
        self.add_widget(self.restart_btn)

        self.diff_btns = {}
        for i, d in enumerate(["EASY", "NORMAL", "HARD"]):
            b = Button(
                text=d, size_hint=(0.29, 0.055),
                pos_hint={"center_x": 0.17 + i * 0.33, "y": 0.015},
                background_color=(0.25, 0.25, 0.45, 1), font_size=13)
            b.bind(on_press=lambda inst, d=d: self.set_difficulty(d))
            self.diff_btns[d] = b
            self.add_widget(b)
        self._refresh_diff_btns()

    def set_difficulty(self, d):
        if self.game_over:
            return
        self.difficulty = d
        s = self.DIFFICULTY[d]
        self.base_speed = s["enemy_speed"]
        self.speed_mult = s["speed_mult"]
        self._refresh_diff_btns()

    def _refresh_diff_btns(self):
        for d, b in self.diff_btns.items():
            b.background_color = ((0.15, 0.8, 0.3, 1) if d == self.difficulty
                                  else (0.25, 0.25, 0.45, 1))

    # ─────── Управление ───────
    def on_touch_down(self, touch):
        if self.game_over or touch.y < 70:
            return super().on_touch_down(touch)
        self.touch_x = touch.x
        return True

    def on_touch_move(self, touch):
        if self.game_over or touch.y < 70:
            return super().on_touch_move(touch)
        self.touch_x = touch.x
        return True

    def on_touch_up(self, touch):
        self.touch_x = None
        return super().on_touch_up(touch)

    # ─────── Логика ───────
    def update(self, dt):
        # FPS
        self._fps_c += 1
        self._fps_t += dt
        if self._fps_t >= 0.5:
            self.fps_display = int(self._fps_c / self._fps_t)
            self._fps_c = 0
            self._fps_t = 0.0

        # Цикл дня/ночи: 60 сек полный цикл
        self.time_acc += dt
        self.day_phase = (self.time_acc / 60.0) % 1.0

        if not self.game_over:
            self._logic(dt)
        self._redraw()

    def _logic(self, dt):
        # Таймеры бонусов
        if self.nitro_time > 0:
            self.nitro_time -= dt
            if self.nitro_time <= 0:
                self.nitro_active = False
                self.sound.stop("nitro")
        if self.shield_time > 0:
            self.shield_time -= dt
            if self.shield_time <= 0:
                self.shield_active = False

        # Движение игрока
        if self.touch_x is not None:
            target = self.touch_x - self.player.width / 2
            self.player.x += (target - self.player.x) * 0.28
            self.player.x = max(self.road_x + 5,
                                min(self.width - self.road_x - self.player.width - 5,
                                    self.player.x))

        # Скорость
        speed = self.base_speed + self.score * self.speed_mult
        if self.nitro_active:
            speed *= 2.0

        # Следы шин (частицы)
        self.trail_timer += dt
        if self.trail_timer > 0.03:
            self.trail_timer = 0
            for dx in (8, self.player.width - 12):
                self.particles.append(Particle(
                    self.player.x + dx, self.player.y,
                    random.uniform(-0.5, 0.5), -speed * 0.8,
                    0.8, (0.3, 0.3, 0.35, 0.7), 6))
            if self.nitro_active:
                for _ in range(4):
                    self.particles.append(Particle(
                        self.player.x + self.player.width / 2,
                        self.player.y,
                        random.uniform(-2, 2), -speed * 1.6,
                        0.5, (0.3, 0.8, 1.0, 0.9), 8))

        # Фон и разметка
        self.city.scroll(speed * 0.7)
        for i in range(len(self.lines)):
            self.lines[i] += speed * 1.2
            if self.lines[i] > self.height:
                self.lines[i] = -60

        # Спавн врагов
        settings = self.DIFFICULTY[self.difficulty]
        self.spawn_timer += 1
        if self.spawn_timer > settings["spawn"]:
            self.spawn_enemy()
            self.spawn_timer = 0

        # Спавн бонусов (реже)
        self.powerup_timer += 1
        if self.powerup_timer > 180 and random.random() < 0.6:
            self.spawn_powerup()
            self.powerup_timer = 0

        # Движение врагов (с учётом полосы)
        for e in self.enemies[:]:
            e.y -= speed * e.lane_speed
            if e.y + e.height < 0:
                self.enemies.remove(e)
                self.remove_widget(e)
                self.score += 1
            elif not self.shield_active and self._hit(self.player, e):
                self.end_game()
                return

        # Бонусы
        for p in self.powerups[:]:
            p.y -= speed * 1.2
            p.pulse += 0.2
            if p.y + p.height < 0:
                self.powerups.remove(p)
                self.remove_widget(p)
            elif self._hit(self.player, p, margin=6):
                self._apply_powerup(p.kind)
                self.sound.play("pickup")
                self.powerups.remove(p)
                self.remove_widget(p)

        # Частицы
        for pt in self.particles[:]:
            pt.x += pt.vx
            pt.y += pt.vy
            pt.life -= dt
            if pt.life <= 0:
                self.particles.remove(pt)

    def spawn_enemy(self):
        lane_w = (self.width - 2 * self.road_x) / 3
        lane = random.randint(0, 2)
        x = self.road_x + lane * lane_w + lane_w / 2 - 30
        # Полосы разной скорости
        lane_speed = [0.7, 1.0, 1.4][lane] * random.uniform(0.85, 1.15)
        color = random.choice([
            (0.9, 0.8, 0.1), (0.1, 0.4, 0.9), (0.9, 0.9, 0.9),
            (0.2, 0.6, 0.2), (0.6, 0.2, 0.6), (1.0, 0.5, 0.1)])
        e = EnemyCar(color=color, lane_speed=lane_speed)
        e.pos = (x, self.height)
        self.enemies.append(e)
        self.add_widget(e)

    def spawn_powerup(self):
        kind = random.choice(["nitro", "shield", "repair"])
        lane_w = (self.width - 2 * self.road_x) / 3
        lane = random.randint(0, 2)
        x = self.road_x + lane * lane_w + lane_w / 2 - 22
        p = PowerUp(kind)
        p.pos = (x, self.height)
        self.powerups.append(p)
        self.add_widget(p)

    def _apply_powerup(self, kind):
        if kind == "nitro":
            self.nitro_active = True
            self.nitro_time = 3.0
            self.sound.play("nitro")
        elif kind == "shield":
            self.shield_active = True
            self.shield_time = 4.0
        elif kind == "repair":
            self.score = max(0, self.score - 5)

    def _hit(self, a, b, margin=0):
        ax, ay = a.pos
        aw, ah = a.size
        bx, by = b.pos
        bw, bh = b.size
        return (ax + margin < bx + bw - margin and
                ax + aw - margin > bx + margin and
                ay + margin < by + bh - margin and
                ay + ah - margin > by + margin)

    def end_game(self):
        self.game_over = True
        self.sound.stop("engine")
        self.sound.stop("nitro")
        self.sound.play("crash")

        if self.score > self.best_score:
            self.best_score = self.score
            self.store.put("stats", best=self.best_score)

        # Сохраняем в топ-10
        records = self.store.get("records").get("list", []) if self.store.exists("records") else []
        records.append({"score": self.score, "date": time.strftime("%d.%m %H:%M")})
        records.sort(key=lambda r: r["score"], reverse=True)
        records = records[:10]
        self.store.put("records", list=records)

        self.restart_btn.opacity = 1
        self.restart_btn.disabled = False

        if hasattr(self, "_go_label"):
            self._go_score.text = (f"★ НОВЫЙ РЕКОРД: {self.score}" if self.score >= self.best_score
                                   else f"СЧЁТ: {self.score}  |  РЕКОРД: {self.best_score}")

    def restart(self, *args):
        for e in self.enemies:
            self.remove_widget(e)
        for p in self.powerups:
            self.remove_widget(p)
        self.enemies.clear()
        self.powerups.clear()
        self.particles.clear()
        self.score = 0
        self.spawn_timer = 0
        self.powerup_timer = 0
        self.nitro_time = 0
        self.shield_time = 0
        self.nitro_active = False
        self.shield_active = False
        self.player.pos = (self.width // 2 - 30, 90)
        self.game_over = False
        self.restart_btn.opacity = 0
        self.restart_btn.disabled = True
        self.sound.play("engine")

    # ─────── Отрисовка ───────
    def _sky_color(self):
        p = self.day_phase
        if p < 0.5:  # день
            t = p * 2
            r = 0.45 + 0.20 * math.sin(t * math.pi)
            g = 0.55 + 0.20 * math.sin(t * math.pi)
            b = 0.75 + 0.15 * math.sin(t * math.pi)
        else:  # ночь
            t = (p - 0.5) * 2
            r = 0.05 + 0.05 * math.sin(t * math.pi)
            g = 0.05 + 0.05 * math.sin(t * math.pi)
            b = 0.12 + 0.08 * math.sin(t * math.pi)
        return (r, g, b)

    def _redraw(self):
        self.canvas.before.clear()
        with self.canvas.before:
            # Небо
            Color(*self._sky_color())
            Rectangle(pos=(0, 0), size=(self.width, self.height))

            # Звёзды (видны ночью)
            night = max(0.0, 1.0 - self.day_phase * 2) if self.day_phase < 0.5 \
                else (self.day_phase - 0.5) * 2
            if night > 0.1:
                for sx, sy, sz in self.city.stars:
                    Color(1, 1, 1, night * 0.8)
                    Rectangle(pos=(sx, sy), size=(sz, sz))

            # Город слева
            for y, w, h, col in self.city.left:
                Color(*col)
                Rectangle(pos=(0, y), size=(w, h))
                Color(1, 0.85, 0.35, 0.5 if night > 0.3 else 0.15)
                for wy in range(int(y) + 10, int(y + h) - 10, 22):
                    for wx in range(6, w - 8, 16):
                        Rectangle(pos=(wx, wy), size=(5, 8))

            # Город справа
            for y, w, h, col in self.city.right:
                Color(*col)
                Rectangle(pos=(self.width - w, y), size=(w, h))
                Color(1, 0.85, 0.35, 0.5 if night > 0.3 else 0.15)
                for wy in range(int(y) + 10, int(y + h) - 10, 22):
                    for wx in range(6, w - 8, 16):
                        Rectangle(pos=(self.width - w + wx, wy), size=(5, 8))

            # Асфальт с градиентом (2 полосы для объёма)
            Color(0.09, 0.09, 0.12)
            Rectangle(pos=(self.road_x, 0),
                      size=(self.width - 2 * self.road_x, self.height))
            Color(0.13, 0.13, 0.17)
            Rectangle(pos=(self.road_x + 6, 0),
                      size=(self.width - 2 * self.road_x - 12, self.height))

            # Обочины
            Color(0.95, 0.95, 0.95)
            Rectangle(pos=(self.road_x - 5, 0), size=(5, self.height))
            Rectangle(pos=(self.width - self.road_x, 0), size=(5, self.height))

            # Разметка
            Color(1, 1, 0.35)
            for y in self.lines:
                Rectangle(pos=(self.width // 2 - 4, y), size=(8, 55))
                Rectangle(pos=(self.road_x + 4, y), size=(3, 40))
                Rectangle(pos=(self.width - self.road_x - 7, y), size=(3, 40))

            # Частицы
            for pt in self.particles:
                a = pt.life / pt.max_life
                Color(pt.color[0], pt.color[1], pt.color[2], pt.color[3] * a)
                Rectangle(pos=(pt.x, pt.y), size=(pt.size, pt.size))

            # Щит вокруг игрока
            if self.shield_active:
                pulse = 0.5 + 0.5 * math.sin(time.time() * 8)
                Color(1, 0.9, 0.2, 0.4 + 0.2 * pulse)
                Ellipse(
                    pos=(self.player.x - 12, self.player.y - 12),
                    size=(self.player.width + 24, self.player.height + 24))

            # HUD-панель
            Color(0, 0, 0, 0.55)
            RoundedRectangle(pos=(8, self.height - 100),
                             size=(220, 92), radius=[10])
            Color(0.3, 0.7, 1, 0.9)
            RoundedRectangle(pos=(8, self.height - 100),
                             size=(220, 92), radius=[10])
            Color(0, 0, 0, 0.75)
            RoundedRectangle(pos=(10, self.height - 98),
                             size=(216, 88), radius=[8])

            # Индикаторы нитро и щита
            if self.nitro_active:
                Color(0.2, 0.8, 1, 0.9)
                RoundedRectangle(
                    pos=(8, self.height - 130), size=(220, 24), radius=[6])
            if self.shield_active:
                Color(1, 0.9, 0.2, 0.9)
                RoundedRectangle(
                    pos=(8, self.height - 130 - (28 if self.nitro_active else 0)),
                    size=(220, 24), radius=[6])

        # Текстовый HUD
        if not self._ui_built:
            self._ui_built = True
            self._hud = Label(
                text="", font_size=19, color=(1, 1, 1, 1),
                pos=(16, self.height - 88), size_hint=(None, None),
                size=(210, 80), halign="left", valign="top")
            self._hud.bind(size=lambda i, v: setattr(i, "text_size", v))
            self.add_widget(self._hud)

            self._fps_label = Label(
                text="", font_size=13, color=(0.6, 1, 0.6, 1),
                pos=(self.width - 100, self.height - 26),
                size_hint=(None, None), size=(90, 22))
            self.add_widget(self._fps_label)

            self._nitro_lbl = Label(
                text="", font_size=15, bold=True, color=(1, 1, 1, 1),
                pos=(16, self.height - 128), size_hint=(None, None),
                size=(210, 22), halign="left")
            self._nitro_lbl.bind(size=lambda i, v: setattr(i, "text_size", v))
            self.add_widget(self._nitro_lbl)

            self._shield_lbl = Label(
                text="", font_size=15, bold=True, color=(1, 1, 1, 1),
                pos=(16, self.height - 128), size_hint=(None, None),
                size=(210, 22), halign="left")
            self._shield_lbl.bind(size=lambda i, v: setattr(i, "text_size", v))
            self.add_widget(self._shield_lbl)

        self._hud.text = (f"СЧЁТ:   {self.score}\n"
                          f"РЕКОРД: {self.best_score}\n"
                          f"РЕЖИМ:  {self.difficulty}")
        self._hud.pos = (16, self.height - 88)
        self._fps_label.text = f"{self.fps_display} FPS"
        self._fps_label.pos = (self.width - 100, self.height - 26)

        if self.nitro_active:
            self._nitro_lbl.text = f"⚡ НИТРО  {self.nitro_time:.1f}s"
            self._nitro_lbl.pos = (16, self.height - 128)
        else:
            self._nitro_lbl.text = ""

        if self.shield_active:
            offset = 28 if self.nitro_active else 0
            self._shield_lbl.text = f"🛡 ЩИТ  {self.shield_time:.1f}s"
            self._shield_lbl.pos = (16, self.height - 128 - offset)
        else:
            self._shield_lbl.text = ""

        # Game Over
        if self.game_over:
            if not hasattr(self, "_go_label"):
                self._go_label = Label(
                    text="GAME OVER", font_size=52, bold=True,
                    color=(1, 0.2, 0.2, 1),
                    pos_hint={"center_x": 0.5, "center_y": 0.65})
                self.add_widget(self._go_label)

                self._go_score = Label(
                    text="", font_size=20, color=(1, 1, 0.35, 1),
                    pos_hint={"center_x": 0.5, "center_y": 0.55})
                self.add_widget(self._go_score)

                recs = self.store.get("records").get("list", []) if self.store.exists("records") else []
                top_text = "🏆 ТОП-3:\n" + "\n".join(
                    f"{i+1}. {r['score']}  ({r['date']})"
                    for i, r in enumerate(recs[:3]))
                self._top_label = Label(
                    text=top_text, font_size=15, color=(0.9, 0.9, 1, 1),
                    pos_hint={"center_x": 0.5, "center_y": 0.45},
                    halign="center")
                self._top_label.bind(
                    size=lambda i, v: setattr(i, "text_size", v))
                self.add_widget(self._top_label)
        elif hasattr(self, "_go_label"):
            self.remove_widget(self._go_label)
            self.remove_widget(self._go_score)
            self.remove_widget(self._top_label)
            del self._go_label, self._go_score, self._top_label

    def on_size(self, *args):
        self.city = CityBackground(self.width, self.height)


# ═══════════════════════════════════════════════════════════════
#  APP
# ═══════════════════════════════════════════════════════════════
class GTRRacingApp(App):
    def build(self):
        self.title = "Nissan GT-R Racing"
        self.store = JsonStore("gtr_stats.json")
        self.sound = SoundManager()

        root = FloatLayout()
        game = GameWidget(sound=self.sound, store=self.store)
        root.add_widget(game)

        Clock.schedule_once(lambda dt: self.sound.play("engine"), 0.4)
        return root

    def on_stop(self):
        self.sound.stop("engine")
        self.sound.stop("nitro")


if __name__ == "__main__":
    GTRRacingApp().run()
