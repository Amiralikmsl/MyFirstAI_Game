class_name CarDatabase
extends RefCounted
## Data for every vehicle in the game: Iranian cars (selectable in the garage)
## and utility traffic vehicles (van, truck, bus).
##
## Dimensions are in metres, speeds in m/s (vmax) and accelerations in m/s^2.
## Visual parameters drive the procedural body builder in car_visuals.gd so
## every car gets its own silhouette, proportions and light layout.

const STARTING_CAR := "peugeot_206"
const MAX_UPGRADE_LEVEL := 5
const UPGRADE_TYPES: Array[String] = ["engine", "brakes", "tires", "handling"]
const UPGRADE_NAMES := {
	"engine": "ENGINE",
	"brakes": "BRAKES",
	"tires": "TIRES",
	"handling": "HANDLING / STEERING",
}
const UPGRADE_BASE_COST := {
	"engine": 700,
	"brakes": 500,
	"tires": 600,
	"handling": 500,
}
const UPGRADE_LEVEL_FACTOR: Array[float] = [1.0, 1.5, 2.2, 3.0, 4.0]

const CAR_ORDER: Array[String] = [
	"peugeot_206", "pride", "quick", "tiba", "peugeot_405",
	"samand", "peugeot_pars", "tondar_90", "dena",
]

## AI traffic uses recognizable foreign cars with different shapes and sizes.
const TRAFFIC_MIX: Array[String] = [
	"bmw_3", "mercedes_c", "toyota_camry", "hyundai_elantra",
	"kia_cerato", "vw_golf", "nissan_x_trail", "honda_civic",
	"audi_a4", "hyundai_tucson", "toyota_camry", "bmw_3",
	"vw_golf", "audi_a4", "van", "truck", "bus",
]

static var _specs: Dictionary = {}


static func _c(r: float, g: float, b: float) -> Color:
	return Color(r, g, b)


static func _build_specs() -> void:
	if not _specs.is_empty():
		return
	_specs = {
		# --- Peugeot 206: compact rounded hatchback, tall vertical tail lights ---
		"peugeot_206": {
			"name": "PEUGEOT 206", "iranian": true, "price": 0,
			"desc": "Compact hatchback. Light and agile in city traffic.",
			"mass": 1050.0, "accel": 3.0, "vmax": 56.0, "brake": 9.0, "grip": 9.2, "steer": 3.3,
			"length": 3.83, "width": 1.65, "height": 1.44, "wheelbase": 2.44,
			"wheel_radius": 0.29, "ride": 0.17,
			"hatch": true, "hood": 0.94, "cabin": 2.12, "roof_frac": 0.56,
			"tail_style": "vertical", "tail_w": 0.17, "tail_h": 0.34, "tail_y": 0.84,
			"head_style": "swept", "grille": "slit",
			"colors": [_c(0.93, 0.93, 0.93), _c(0.74, 0.1, 0.1), _c(0.66, 0.68, 0.72), _c(0.1, 0.25, 0.58), _c(0.55, 0.57, 0.6), _c(0.08, 0.08, 0.09), _c(0.92, 0.74, 0.15)],
		},
		# --- Pride: tiny boxy hatchback, upright rear glass ---
		"pride": {
			"name": "SAIPA PRIDE", "iranian": true, "price": 1200,
			"desc": "Small, simple and cheap. Easy to drive, not fast.",
			"mass": 880.0, "accel": 2.2, "vmax": 46.0, "brake": 7.5, "grip": 7.8, "steer": 3.0,
			"length": 3.52, "width": 1.60, "height": 1.45, "wheelbase": 2.32,
			"wheel_radius": 0.28, "ride": 0.17,
			"hatch": true, "hood": 0.72, "cabin": 1.98, "roof_frac": 0.70,
			"tail_style": "vertical", "tail_w": 0.13, "tail_h": 0.26, "tail_y": 0.86,
			"head_style": "rect", "grille": "slit",
			"colors": [_c(0.94, 0.94, 0.92), _c(0.72, 0.73, 0.76), _c(0.84, 0.8, 0.7), _c(0.66, 0.12, 0.1), _c(0.12, 0.2, 0.42), _c(0.2, 0.42, 0.3)],
		},
		# --- Quick: very small tall city hatchback ---
		"quick": {
			"name": "SAIPA QUICK", "iranian": true, "price": 1800,
			"desc": "Tiny city hatchback. Short and nimble at low speed.",
			"mass": 900.0, "accel": 2.4, "vmax": 48.0, "brake": 7.8, "grip": 8.0, "steer": 3.1,
			"length": 3.56, "width": 1.62, "height": 1.50, "wheelbase": 2.34,
			"wheel_radius": 0.28, "ride": 0.18,
			"hatch": true, "hood": 0.68, "cabin": 2.08, "roof_frac": 0.72,
			"tail_style": "compact", "tail_w": 0.15, "tail_h": 0.24, "tail_y": 0.92,
			"head_style": "round", "grille": "slit",
			"colors": [_c(0.95, 0.95, 0.95), _c(0.82, 0.15, 0.12), _c(0.35, 0.66, 0.86), _c(0.7, 0.72, 0.75), _c(0.93, 0.55, 0.15)],
		},
		# --- Tiba: compact three-box sedan ---
		"tiba": {
			"name": "SAIPA TIBA", "iranian": true, "price": 2800,
			"desc": "Compact sedan. Balanced comfort and control.",
			"mass": 950.0, "accel": 2.6, "vmax": 50.0, "brake": 8.0, "grip": 8.1, "steer": 3.0,
			"length": 3.98, "width": 1.67, "height": 1.46, "wheelbase": 2.40,
			"wheel_radius": 0.29, "ride": 0.18,
			"hatch": false, "hood": 0.96, "trunk": 0.86, "cabin": 1.90, "roof_frac": 0.56,
			"tail_style": "horizontal", "tail_w": 0.23, "tail_h": 0.14, "tail_y": 0.84,
			"head_style": "swept", "grille": "slit",
			"colors": [_c(0.94, 0.94, 0.94), _c(0.72, 0.74, 0.77), _c(0.42, 0.44, 0.47), _c(0.7, 0.12, 0.1), _c(0.12, 0.3, 0.6)],
		},
		# --- Peugeot 405: classic boxy sedan, wide low horizontal lights ---
		"peugeot_405": {
			"name": "PEUGEOT 405", "iranian": true, "price": 4200,
			"desc": "Classic rear-comfort sedan. Strong top speed, steady ride.",
			"mass": 1150.0, "accel": 3.0, "vmax": 58.0, "brake": 8.8, "grip": 8.4, "steer": 3.0,
			"length": 4.41, "width": 1.69, "height": 1.40, "wheelbase": 2.67,
			"wheel_radius": 0.32, "ride": 0.17,
			"hatch": false, "hood": 1.16, "trunk": 1.04, "cabin": 1.94, "roof_frac": 0.62,
			"tail_style": "wide", "tail_w": 0.30, "tail_h": 0.11, "tail_y": 0.82,
			"head_style": "rect", "grille": "chrome_slit",
			"colors": [_c(0.93, 0.93, 0.92), _c(0.68, 0.7, 0.73), _c(0.1, 0.17, 0.38), _c(0.42, 0.09, 0.1), _c(0.32, 0.33, 0.35), _c(0.07, 0.07, 0.08)],
		},
		# --- Samand: full-size sedan with tall vertical rear lights ---
		"samand": {
			"name": "IKCO SAMAND", "iranian": true, "price": 5500,
			"desc": "Large family sedan. Stable at speed with soft grip.",
			"mass": 1250.0, "accel": 3.2, "vmax": 61.0, "brake": 9.2, "grip": 8.6, "steer": 2.9,
			"length": 4.50, "width": 1.72, "height": 1.46, "wheelbase": 2.67,
			"wheel_radius": 0.32, "ride": 0.18,
			"hatch": false, "hood": 1.10, "trunk": 0.96, "cabin": 2.04, "roof_frac": 0.58,
			"tail_style": "vertical", "tail_w": 0.17, "tail_h": 0.27, "tail_y": 0.88,
			"head_style": "swept", "grille": "chrome_slit",
			"colors": [_c(0.94, 0.94, 0.94), _c(0.7, 0.72, 0.75), _c(0.08, 0.08, 0.09), _c(0.42, 0.44, 0.46), _c(0.1, 0.24, 0.52), _c(0.64, 0.1, 0.1)],
		},
		# --- Peugeot Pars: modern sedan front, horizontal rear lamps ---
		"peugeot_pars": {
			"name": "PEUGEOT PARS", "iranian": true, "price": 7500,
			"desc": "Refined sedan. Quick engine and confident braking.",
			"mass": 1220.0, "accel": 3.4, "vmax": 63.0, "brake": 9.4, "grip": 8.8, "steer": 2.9,
			"length": 4.45, "width": 1.70, "height": 1.42, "wheelbase": 2.67,
			"wheel_radius": 0.32, "ride": 0.17,
			"hatch": false, "hood": 1.12, "trunk": 0.94, "cabin": 2.02, "roof_frac": 0.60,
			"tail_style": "horizontal", "tail_w": 0.27, "tail_h": 0.14, "tail_y": 0.84,
			"head_style": "swept", "grille": "chrome_slit",
			"colors": [_c(0.95, 0.95, 0.95), _c(0.72, 0.74, 0.78), _c(0.35, 0.37, 0.4), _c(0.06, 0.06, 0.07), _c(0.1, 0.22, 0.5), _c(0.5, 0.32, 0.18)],
		},
		# --- Renault Tondar 90 (L90): tall, high-ride sedan ---
		"tondar_90": {
			"name": "RENAULT TONDAR 90", "iranian": true, "price": 9000,
			"desc": "Tall high-ride sedan. Long gears and a strong top end.",
			"mass": 1180.0, "accel": 3.3, "vmax": 62.0, "brake": 9.3, "grip": 8.9, "steer": 2.8,
			"length": 4.25, "width": 1.74, "height": 1.53, "wheelbase": 2.63,
			"wheel_radius": 0.32, "ride": 0.22,
			"hatch": false, "hood": 1.06, "trunk": 0.94, "cabin": 2.06, "roof_frac": 0.58,
			"tail_style": "vertical", "tail_w": 0.15, "tail_h": 0.32, "tail_y": 0.98,
			"head_style": "swept", "grille": "slit",
			"colors": [_c(0.95, 0.95, 0.95), _c(0.7, 0.72, 0.74), _c(0.4, 0.42, 0.44), _c(0.09, 0.16, 0.36), _c(0.64, 0.11, 0.1), _c(0.08, 0.08, 0.09)],
		},
		# --- Dena: modern sedan, wide swept tail lamps, premium paint ---
		"dena": {
			"name": "IKCO DENA", "iranian": true, "price": 12000,
			"desc": "Top model. Powerful engine, best brakes and the highest grip.",
			"mass": 1300.0, "accel": 3.8, "vmax": 67.0, "brake": 9.8, "grip": 9.2, "steer": 3.1,
			"length": 4.55, "width": 1.78, "height": 1.47, "wheelbase": 2.67,
			"wheel_radius": 0.33, "ride": 0.17,
			"hatch": false, "hood": 1.16, "trunk": 0.84, "cabin": 2.14, "roof_frac": 0.54,
			"tail_style": "wide", "tail_w": 0.31, "tail_h": 0.13, "tail_y": 0.86,
			"head_style": "swept", "grille": "chrome_slit",
			"colors": [_c(0.96, 0.96, 0.96), _c(0.74, 0.76, 0.8), _c(0.05, 0.05, 0.06), _c(0.08, 0.2, 0.52), _c(0.66, 0.08, 0.08), _c(0.78, 0.8, 0.84)],
		},
		# --- Foreign traffic cars (AI only, not sold in the garage) ---
		# BMW 3 Series: sporty sedan, wide low stance.
		"bmw_3": {
			"name": "BMW 3 SERIES", "iranian": false, "price": 0, "traffic_only": true,
			"desc": "", "mass": 1500.0, "accel": 3.6, "vmax": 60.0, "brake": 9.2, "grip": 8.8, "steer": 2.8,
			"length": 4.63, "width": 1.81, "height": 1.43, "wheelbase": 2.81,
			"wheel_radius": 0.33, "ride": 0.16,
			"hatch": false, "hood": 1.20, "trunk": 1.00, "cabin": 2.05, "roof_frac": 0.58,
			"tail_style": "wide", "tail_w": 0.30, "tail_h": 0.11, "tail_y": 0.84,
			"head_style": "swept", "grille": "chrome_slit",
			"colors": [_c(0.12, 0.13, 0.15), _c(0.9, 0.9, 0.91), _c(0.15, 0.3, 0.62), _c(0.5, 0.52, 0.55), _c(0.62, 0.1, 0.1)],
			"traffic_min_speed": 13.0, "traffic_max_speed": 28.0,
		},
		# Mercedes-Benz C-Class: elegant sedan with chrome trim.
		"mercedes_c": {
			"name": "MERCEDES-BENZ C-CLASS", "iranian": false, "price": 0, "traffic_only": true,
			"desc": "", "mass": 1580.0, "accel": 3.4, "vmax": 60.0, "brake": 9.2, "grip": 8.8, "steer": 2.8,
			"length": 4.68, "width": 1.81, "height": 1.44, "wheelbase": 2.84,
			"wheel_radius": 0.33, "ride": 0.16,
			"hatch": false, "hood": 1.18, "trunk": 1.00, "cabin": 2.12, "roof_frac": 0.60,
			"tail_style": "horizontal", "tail_w": 0.26, "tail_h": 0.13, "tail_y": 0.84,
			"head_style": "swept", "grille": "chrome_slit",
			"colors": [_c(0.08, 0.08, 0.09), _c(0.78, 0.8, 0.83), _c(0.93, 0.93, 0.92), _c(0.2, 0.24, 0.32), _c(0.4, 0.42, 0.45)],
			"traffic_min_speed": 13.0, "traffic_max_speed": 27.0,
		},
		# Toyota Camry: large comfortable family sedan.
		"toyota_camry": {
			"name": "TOYOTA CAMRY", "iranian": false, "price": 0, "traffic_only": true,
			"desc": "", "mass": 1550.0, "accel": 3.2, "vmax": 58.0, "brake": 9.0, "grip": 8.6, "steer": 2.7,
			"length": 4.88, "width": 1.84, "height": 1.45, "wheelbase": 2.82,
			"wheel_radius": 0.33, "ride": 0.17,
			"hatch": false, "hood": 1.20, "trunk": 1.14, "cabin": 2.04, "roof_frac": 0.56,
			"tail_style": "wide", "tail_w": 0.32, "tail_h": 0.12, "tail_y": 0.86,
			"head_style": "swept", "grille": "slit",
			"colors": [_c(0.93, 0.93, 0.92), _c(0.72, 0.74, 0.77), _c(0.07, 0.07, 0.09), _c(0.16, 0.22, 0.34), _c(0.6, 0.12, 0.12)],
			"traffic_min_speed": 12.0, "traffic_max_speed": 26.0,
		},
		# Hyundai Elantra: sharp-edged compact sedan.
		"hyundai_elantra": {
			"name": "HYUNDAI ELANTRA", "iranian": false, "price": 0, "traffic_only": true,
			"desc": "", "mass": 1300.0, "accel": 3.2, "vmax": 58.0, "brake": 9.0, "grip": 8.6, "steer": 2.9,
			"length": 4.60, "width": 1.80, "height": 1.44, "wheelbase": 2.70,
			"wheel_radius": 0.32, "ride": 0.16,
			"hatch": false, "hood": 1.16, "trunk": 0.98, "cabin": 2.06, "roof_frac": 0.54,
			"tail_style": "horizontal", "tail_w": 0.27, "tail_h": 0.12, "tail_y": 0.88,
			"head_style": "swept", "grille": "slit",
			"colors": [_c(0.9, 0.91, 0.93), _c(0.2, 0.34, 0.58), _c(0.55, 0.57, 0.6), _c(0.7, 0.72, 0.75), _c(0.64, 0.1, 0.1)],
			"traffic_min_speed": 12.0, "traffic_max_speed": 27.0,
		},
		# Kia Cerato: neat compact sedan.
		"kia_cerato": {
			"name": "KIA CERATO", "iranian": false, "price": 0, "traffic_only": true,
			"desc": "", "mass": 1280.0, "accel": 3.1, "vmax": 57.0, "brake": 8.8, "grip": 8.5, "steer": 2.9,
			"length": 4.64, "width": 1.78, "height": 1.44, "wheelbase": 2.70,
			"wheel_radius": 0.32, "ride": 0.16,
			"hatch": false, "hood": 1.14, "trunk": 0.96, "cabin": 2.08, "roof_frac": 0.56,
			"tail_style": "horizontal", "tail_w": 0.28, "tail_h": 0.12, "tail_y": 0.86,
			"head_style": "swept", "grille": "slit",
			"colors": [_c(0.94, 0.94, 0.93), _c(0.7, 0.72, 0.75), _c(0.4, 0.42, 0.45), _c(0.1, 0.2, 0.44), _c(0.78, 0.55, 0.14)],
			"traffic_min_speed": 12.0, "traffic_max_speed": 26.0,
		},
		# Volkswagen Golf: compact hatchback, upright rear glass.
		"vw_golf": {
			"name": "VOLKSWAGEN GOLF", "iranian": false, "price": 0, "traffic_only": true,
			"desc": "", "mass": 1300.0, "accel": 3.2, "vmax": 58.0, "brake": 9.0, "grip": 8.7, "steer": 3.0,
			"length": 4.28, "width": 1.79, "height": 1.46, "wheelbase": 2.62,
			"wheel_radius": 0.32, "ride": 0.16,
			"hatch": true, "hood": 0.98, "cabin": 2.32, "roof_frac": 0.62,
			"tail_style": "compact", "tail_w": 0.18, "tail_h": 0.22, "tail_y": 0.9,
			"head_style": "swept", "grille": "slit",
			"colors": [_c(0.92, 0.92, 0.92), _c(0.5, 0.52, 0.55), _c(0.64, 0.1, 0.1), _c(0.12, 0.3, 0.6), _c(0.2, 0.42, 0.32)],
			"traffic_min_speed": 12.0, "traffic_max_speed": 27.0,
		},
		# Nissan X-Trail: tall family SUV.
		"nissan_x_trail": {
			"name": "NISSAN X-TRAIL", "iranian": false, "price": 0, "traffic_only": true,
			"desc": "", "mass": 1650.0, "accel": 2.7, "vmax": 54.0, "brake": 8.6, "grip": 8.0, "steer": 2.5,
			"length": 4.64, "width": 1.82, "height": 1.72, "wheelbase": 2.70,
			"wheel_radius": 0.36, "ride": 0.26,
			"hatch": true, "hood": 1.02, "cabin": 2.36, "roof_frac": 0.66,
			"tail_style": "vertical", "tail_w": 0.17, "tail_h": 0.30, "tail_y": 1.06,
			"head_style": "swept", "grille": "chrome_slit",
			"colors": [_c(0.9, 0.9, 0.89), _c(0.26, 0.28, 0.32), _c(0.55, 0.58, 0.62), _c(0.22, 0.38, 0.54), _c(0.66, 0.12, 0.1)],
			"traffic_min_speed": 11.0, "traffic_max_speed": 23.0,
		},
		# Honda Civic: low sporty sedan.
		"honda_civic": {
			"name": "HONDA CIVIC", "iranian": false, "price": 0, "traffic_only": true,
			"desc": "", "mass": 1300.0, "accel": 3.4, "vmax": 59.0, "brake": 9.0, "grip": 8.8, "steer": 2.9,
			"length": 4.55, "width": 1.80, "height": 1.41, "wheelbase": 2.70,
			"wheel_radius": 0.32, "ride": 0.15,
			"hatch": false, "hood": 1.12, "trunk": 0.94, "cabin": 2.08, "roof_frac": 0.52,
			"tail_style": "horizontal", "tail_w": 0.27, "tail_h": 0.11, "tail_y": 0.86,
			"head_style": "swept", "grille": "slit",
			"colors": [_c(0.92, 0.92, 0.93), _c(0.42, 0.44, 0.47), _c(0.08, 0.08, 0.1), _c(0.68, 0.1, 0.1), _c(0.16, 0.3, 0.58)],
			"traffic_min_speed": 13.0, "traffic_max_speed": 29.0,
		},
		# Audi A4: long low executive sedan.
		"audi_a4": {
			"name": "AUDI A4", "iranian": false, "price": 0, "traffic_only": true,
			"desc": "", "mass": 1520.0, "accel": 3.5, "vmax": 60.0, "brake": 9.2, "grip": 8.9, "steer": 2.8,
			"length": 4.73, "width": 1.84, "height": 1.43, "wheelbase": 2.82,
			"wheel_radius": 0.33, "ride": 0.16,
			"hatch": false, "hood": 1.20, "trunk": 1.02, "cabin": 2.06, "roof_frac": 0.58,
			"tail_style": "horizontal", "tail_w": 0.28, "tail_h": 0.12, "tail_y": 0.86,
			"head_style": "swept", "grille": "chrome_slit",
			"colors": [_c(0.1, 0.11, 0.13), _c(0.8, 0.82, 0.85), _c(0.92, 0.92, 0.92), _c(0.36, 0.38, 0.42), _c(0.14, 0.2, 0.36)],
			"traffic_min_speed": 13.0, "traffic_max_speed": 28.0,
		},
		# Hyundai Tucson: compact crossover SUV.
		"hyundai_tucson": {
			"name": "HYUNDAI TUCSON", "iranian": false, "price": 0, "traffic_only": true,
			"desc": "", "mass": 1600.0, "accel": 2.8, "vmax": 55.0, "brake": 8.6, "grip": 8.1, "steer": 2.6,
			"length": 4.50, "width": 1.86, "height": 1.65, "wheelbase": 2.68,
			"wheel_radius": 0.35, "ride": 0.24,
			"hatch": true, "hood": 0.98, "cabin": 2.30, "roof_frac": 0.64,
			"tail_style": "wide", "tail_w": 0.29, "tail_h": 0.15, "tail_y": 1.02,
			"head_style": "swept", "grille": "chrome_slit",
			"colors": [_c(0.92, 0.92, 0.91), _c(0.62, 0.64, 0.67), _c(0.14, 0.16, 0.2), _c(0.7, 0.15, 0.12), _c(0.2, 0.34, 0.52)],
			"traffic_min_speed": 11.0, "traffic_max_speed": 23.0,
		},
		# --- Utility traffic vehicles ---
		"van": {
			"name": "CARGO VAN", "iranian": false, "price": 0, "traffic_only": true,
			"desc": "", "mass": 2100.0, "accel": 1.6, "vmax": 23.0, "brake": 7.0, "grip": 7.0, "steer": 1.8,
			"length": 4.90, "width": 2.00, "height": 2.15, "wheelbase": 3.0,
			"wheel_radius": 0.37, "ride": 0.22,
			"colors": [_c(0.93, 0.93, 0.94), _c(0.85, 0.87, 0.9), _c(0.62, 0.66, 0.72), _c(0.82, 0.82, 0.78)],
			"traffic_min_speed": 9.0, "traffic_max_speed": 16.0,
		},
		"truck": {
			"name": "CARGO TRUCK", "iranian": false, "price": 0, "traffic_only": true,
			"desc": "", "mass": 5200.0, "accel": 1.0, "vmax": 20.0, "brake": 6.0, "grip": 6.4, "steer": 1.4,
			"length": 6.40, "width": 2.30, "height": 3.10, "wheelbase": 4.0,
			"wheel_radius": 0.44, "ride": 0.30,
			"colors": [_c(0.86, 0.87, 0.9), _c(0.24, 0.42, 0.68), _c(0.8, 0.32, 0.2), _c(0.56, 0.6, 0.64)],
			"traffic_min_speed": 8.0, "traffic_max_speed": 14.0,
		},
		"bus": {
			"name": "CITY BUS", "iranian": false, "price": 0, "traffic_only": true,
			"desc": "", "mass": 7500.0, "accel": 0.9, "vmax": 21.0, "brake": 6.2, "grip": 6.5, "steer": 1.4,
			"length": 8.60, "width": 2.45, "height": 3.05, "wheelbase": 5.2,
			"wheel_radius": 0.46, "ride": 0.32,
			"colors": [_c(0.9, 0.9, 0.88), _c(0.16, 0.55, 0.62), _c(0.86, 0.7, 0.2), _c(0.75, 0.26, 0.22)],
			"traffic_min_speed": 9.0, "traffic_max_speed": 15.0,
		},
	}


static func get_spec(id: String) -> Dictionary:
	_build_specs()
	if not _specs.has(id):
		return _specs[STARTING_CAR]
	return _specs[id]


static func has_car(id: String) -> bool:
	_build_specs()
	return _specs.has(id)


static func selectable_cars() -> Array[String]:
	var out: Array[String] = []
	for id in CAR_ORDER:
		out.append(id)
	return out


static func is_iranian(id: String) -> bool:
	return bool(get_spec(id).get("iranian", false))


static func color_count(id: String) -> int:
	return (get_spec(id)["colors"] as Array).size()


static func color_of(id: String, index: int) -> Color:
	var colors: Array = get_spec(id)["colors"]
	return colors[posmod(index, colors.size())]


static func upgrade_cost(car_id: String, stat: String, current_level: int) -> int:
	if current_level >= MAX_UPGRADE_LEVEL or not UPGRADE_BASE_COST.has(stat):
		return -1
	var spec := get_spec(car_id)
	var tier := 1.0 + float(spec["price"]) / 6000.0
	var raw: float = float(UPGRADE_BASE_COST[stat]) * tier * UPGRADE_LEVEL_FACTOR[clampi(current_level, 0, UPGRADE_LEVEL_FACTOR.size() - 1)]
	return int(round(raw / 50.0)) * 50


## Returns the base stats with upgrade bonuses applied.
static func effective_stats(car_id: String, upgrades: Dictionary) -> Dictionary:
	var base := get_spec(car_id)
	var stats := base.duplicate(true)
	var engine := int(upgrades.get("engine", 0))
	var brakes := int(upgrades.get("brakes", 0))
	var tires := int(upgrades.get("tires", 0))
	var handling := int(upgrades.get("handling", 0))
	stats["accel"] = float(base["accel"]) * (1.0 + 0.06 * engine)
	stats["vmax"] = float(base["vmax"]) * (1.0 + 0.025 * engine)
	stats["brake"] = minf(float(base["brake"]) * (1.0 + 0.08 * brakes), 12.5)
	stats["grip"] = minf(float(base["grip"]) * (1.0 + 0.04 * tires), 11.6)
	stats["steer"] = float(base["steer"]) * (1.0 + 0.05 * handling)
	stats["level_engine"] = engine
	stats["level_brakes"] = brakes
	stats["level_tires"] = tires
	stats["level_handling"] = handling
	return stats
