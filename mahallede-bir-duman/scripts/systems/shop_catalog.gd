extends RefCounted
class_name ShopCatalog
## Persistent kitchen/shop upgrades available in the Market modal + realistic unit ingredient costs.

const INGREDIENT_COSTS: Dictionary = {
	"Patates": 3,
	"Turşu": 2,
	"Domates": 2,
	"Soğan": 1,
	"Ketçap": 2,
	"Mayonez": 2,
	"Acı Sos": 2,
}

const DRINK_COSTS: Dictionary = {
	"Ayran": 8,
	"Şalgam": 9,
	"Kola": 12,
	"Gazoz": 9,
}

const DOUBLE_LAVAS_COST: int = 6

const UPGRADES: Array[Dictionary] = [
	{
		"id": "tray_warmer",
		"name": "Tepsi Isıtıcı",
		"cost": 250,
		"desc": "Tepsideki et soğumaz.",
	},
	{
		"id": "lavas_deal",
		"name": "Lavaşçı Anlaşması",
		"cost": 200,
		"desc": "Çift lavaş maliyeti 6₺ → 4₺ düşer.",
	},
	{
		"id": "big_kettle",
		"name": "Büyük Çaydanlık",
		"cost": 180,
		"desc": "Çay ikramı +28 sn sabır & +2 itibar.",
	},
	{
		"id": "fancy_sign",
		"name": "Şık Tabela & Dekor",
		"cost": 350,
		"desc": "Memnun müşteriden +10 TL bahşiş.",
	},
	{
		"id": "vent_hood",
		"name": "Otomatik Havalandırma",
		"cost": 280,
		"desc": "Tezgâh yarı hızda kirlenir.",
	},
]
