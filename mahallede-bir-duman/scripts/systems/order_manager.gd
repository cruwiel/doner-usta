extends RefCounted
class_name OrderManager
## Generates Day 1-style chicken doner orders and evaluates player service quality.

const BREADS: Array[String] = ["Lavaş", "Ekmek", "Tombik"]
const TOPPINGS: Array[String] = ["Patates", "Turşu", "Domates", "Soğan", "Ketçap", "Mayonez", "Acı Sos"]
const DRINKS: Array[String] = ["Ayran", "Şalgam", "Kola", "Gazoz"]

const CUSTOMERS: Array[Dictionary] = [
	{
		"id": "arda",
		"name": "Arda",
		"role": "Öğrenci",
		"gender": "m",
		"patience": 58.0,
		"line": "Usta acıkmışım, %s içinde %s olsun.",
		"raw_line": "Abi bu tavuk hâlâ soğuk gibi, biraz daha pişseymiş keşke.",
		"burn_line": "Usta biraz fazla mı yakmışsın, acı geldi.",
		"good_line": "Efsane olmuş usta, yarın arkadaşları da getiririm!",
	},
	{
		"id": "selma",
		"name": "Selma Abla",
		"role": "Hemşire",
		"gender": "f",
		"patience": 62.0,
		"line": "Nöbetten çıktım, %s; %s koyalım lütfen.",
		"raw_line": "Oğlum bu tavuk hâlâ ötüyor, ocağı biraz daha yak da öyle kes!",
		"burn_line": "Biraz yanmış bu, yorulmuşsun herhalde.",
		"good_line": "Ellerine sağlık, tam kıvamında olmuş.",
	},
	{
		"id": "kemal",
		"name": "Kemal Dayı",
		"role": "Emekli",
		"gender": "m",
		"patience": 70.0,
		"line": "Evladım bana bir %s hazırla, içine %s at.",
		"raw_line": "Çiğ kalmış oğlum, mideme oturur bu.",
		"burn_line": "Bunu biraz kaçırmışsın evladım.",
		"good_line": "Hüseyin Usta'nın eline benzemiş, sağ olasın.",
	},
	{
		"id": "turgay",
		"name": "Turgay",
		"role": "Taksici",
		"gender": "m",
		"patience": 46.0,
		"line": "Acelem var usta! %s sar, %s olsun.",
		"raw_line": "Yok abi bu çiğ, durakta bekleyemem şimdi!",
		"burn_line": "Yaktın be usta, kömür gibi olmuş.",
		"good_line": "Süper hızlı, süper lezzet! Bereketli olsun.",
	},
	{
		"id": "muzeyyen",
		"name": "Müzeyyen Teyze",
		"role": "Komşu",
		"gender": "f",
		"patience": 60.0,
		"line": "Oğlum güzelinden %s yap, %s koy.",
		"raw_line": "Ay bu pişmemiş! Mahalleye rezil olursun sonra.",
		"burn_line": "Kararmış bu, ateşini kıs biraz.",
		"good_line": "Mis gibi koktu valla, karşıdaki bunu yapamaz!",
	},
]


static func create_day_queue(count: int = 5, has_chicken: bool = true, has_beef: bool = false) -> Array[Dictionary]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()

	var meat_modes: Array[String] = []
	if has_chicken:
		meat_modes.append("chicken")
	if has_beef:
		meat_modes.append("beef")
	if has_chicken and has_beef:
		# Note: No "yarim tavuk, yarim et" — only Tavuk, Et, or Karisik!
		meat_modes.append("mixed")
	if meat_modes.is_empty():
		meat_modes.append("chicken")

	var queue: Array[Dictionary] = []
	for i in range(count):
		var cust: Dictionary = CUSTOMERS[i % CUSTOMERS.size()]
		var bread: String = BREADS[rng.randi_range(0, BREADS.size() - 1)]
		var meat_mode: String = meat_modes[rng.randi_range(0, meat_modes.size() - 1)]
		var meat_label: String = "Tavuk" if meat_mode == "chicken" else ("Et" if meat_mode == "beef" else "Karışık")

		var wanted: Array[String] = []
		var count_toppings: int = rng.randi_range(2, 3)
		var pool: Array[String] = TOPPINGS.duplicate()
		pool.shuffle()
		for t_i in range(count_toppings):
			wanted.append(pool[t_i])

		var text_toppings: String = ", ".join(wanted)
		var base_line: String = str(cust["line"]) % [bread, text_toppings]
		var wants_double_lavas: bool = (bread == "Lavaş" and rng.randf() < 0.45)
		if wants_double_lavas:
			base_line += " Çift lavaş olsun!"
		var drink: String = ""
		if rng.randf() < 0.65:
			drink = DRINKS[rng.randi_range(0, DRINKS.size() - 1)]
			base_line += " Yanına da %s." % drink
		var prompt: String = "[%s] %s" % [meat_label, base_line]
		var price: int = 85 if bread == "Lavaş" else 75
		if meat_mode == "beef":
			price += 35
		elif meat_mode == "mixed":
			price += 20
		if wants_double_lavas:
			price += 15
		if drink != "":
			price += 20

		queue.append({
			"customer_id": cust["id"],
			"customer_name": cust["name"],
			"customer_role": cust["role"],
			"gender": cust["gender"],
			"patience": float(cust["patience"]),
			"bread": bread,
			"drink": drink,
			"wants_double_lavas": wants_double_lavas,
			"meat_mode": meat_mode,
			"meat_label": meat_label,
			"toppings": wanted,
			"prompt": prompt,
			"raw_line": cust["raw_line"],
			"burn_line": cust["burn_line"],
			"good_line": cust["good_line"],
			"base_price": price,
		})
	return queue


static func evaluate_order(
	order: Dictionary,
	chosen_bread: String,
	topping_counts: Dictionary,
	meat_slices: Array[Dictionary],
	chosen_drink: String = "",
	double_lavas: bool = false
) -> Dictionary:
	var base_price: int = int(order.get("base_price", 80))
	if meat_slices.is_empty():
		return {
			"ok": false,
			"payment": 0,
			"reputation_delta": -5,
			"reaction": "Et koymayı unuttun usta! Önce tepsiden ete dokunup lavaşta gezdir.",
			"tag": "no_meat",
		}

	var raw_count: int = 0
	var burned_count: int = 0
	var crispy_count: int = 0
	var thick_count: int = 0
	var chicken_count: int = 0
	var beef_count: int = 0
	var cold_count: int = 0
	for s in meat_slices:
		match str(s.get("cook", "raw")):
			"raw":
				raw_count += 1
			"burned":
				burned_count += 1
			"crispy":
				crispy_count += 1
		if str(s.get("thickness", "thin")) == "thick":
			thick_count += 1
		if bool(s.get("cold", false)):
			cold_count += 1
		if str(s.get("meat_type", "chicken")) == "beef":
			beef_count += 1
		else:
			chicken_count += 1

	var meat_mode: String = str(order.get("meat_mode", "chicken"))
	var meat_match: bool = true
	if meat_mode == "chicken":
		meat_match = chicken_count > 0 and beef_count == 0
	elif meat_mode == "beef":
		meat_match = beef_count > 0 and chicken_count == 0
	elif meat_mode == "mixed":
		meat_match = chicken_count > 0 and beef_count > 0

	var bread_match: bool = chosen_bread == str(order.get("bread", ""))
	var wanted_list: Array = order.get("toppings", [])
	var missing_count: int = 0
	var light_count: int = 0
	var extra_count: int = 0
	for w in wanted_list:
		var c: int = int(topping_counts.get(str(w), 0))
		if c == 0:
			missing_count += 1
		elif c < 2:
			light_count += 1
	for k in topping_counts.keys():
		if int(topping_counts[k]) > 0 and not wanted_list.has(str(k)):
			extra_count += 1

	if raw_count > 0:
		return {
			"ok": false,
			"payment": maxi(10, int(base_price * 0.25)),
			"reputation_delta": -8,
			"reaction": str(order.get("raw_line", "Bu et çiğ kalmış!")),
			"tag": "raw",
		}

	if burned_count > 0:
		return {
			"ok": false,
			"payment": maxi(15, int(base_price * 0.40)),
			"reputation_delta": -6,
			"reaction": str(order.get("burn_line", "Bu biraz yanmış.")),
			"tag": "burned",
		}

	var score: int = 100
	var wanted_drink: String = str(order.get("drink", ""))
	var wants_double_lavas: bool = bool(order.get("wants_double_lavas", false))
	var drink_match: bool = (wanted_drink == "" and chosen_drink == "") or (wanted_drink == chosen_drink)
	var total_meat: int = meat_slices.size()
	if total_meat < 2:
		score -= 28
	elif total_meat < 3:
		score -= 10
	if not meat_match:
		score -= 35
	if not bread_match:
		score -= 22
	if not drink_match:
		score -= 12
	if wants_double_lavas and not double_lavas:
		score -= 14
	elif not wants_double_lavas and double_lavas:
		score -= 4
	if cold_count > 0:
		score -= 12
	score -= missing_count * 12
	score -= light_count * 5
	score -= extra_count * 10
	score -= thick_count * 6
	if crispy_count > 0:
		score += 10
	score = clampi(score, 0, 110)

	# Refund / reduced pay when the customer is disappointed!
	var tip: int = 20 if score >= 95 else (10 if score >= 82 else 0)
	var payment: int
	var rep_delta: int
	if score >= 75:
		payment = base_price + tip
		rep_delta = 5 if score >= 95 else 2
	elif score >= 50:
		payment = int(round(float(base_price) * 0.50))
		rep_delta = -4
	else:
		# Very bad order: customer demands refund / refuses to pay!
		payment = 0
		rep_delta = -8

	var reaction: String
	if score < 50:
		reaction = "Kusura bakma usta, bu olmamış — geri veriyorum, para ödemem!"
	elif total_meat < 2:
		reaction = "Tek parça et mi konur usta? Bu ekmek bomboş, yarısını öderim!"
	elif wants_double_lavas and not double_lavas:
		reaction = "Çift lavaş istemiştim usta, tek gelmiş."
	elif not meat_match:
		reaction = "Ben %s istemiştim usta!" % str(order.get("meat_label", "Tavuk"))
	elif not drink_match and wanted_drink != "":
		reaction = "Yanına %s istemiştim ama sağlık olsun." % wanted_drink
	elif cold_count > 0:
		reaction = "Et tepside biraz soğumuş usta."
	elif score >= 90:
		reaction = str(order.get("good_line", "Harika olmuş usta!"))
	elif not bread_match:
		reaction = "Ben %s istemiştim ama idare eder." % str(order.get("bread", ""))
	elif extra_count > 0:
		reaction = "İstemediğim malzeme girmiş ama yine de yedim."
	elif missing_count > 0:
		reaction = "Bazı malzemeler eksik kalmış usta."
	elif light_count > 0:
		reaction = "Malzemeyi biraz cimri koymuşsun be usta!"
	else:
		reaction = "İyiydi usta, biraz daha çıtır olsa tam olur."

	return {
		"ok": score >= 70,
		"payment": payment,
		"reputation_delta": rep_delta,
		"reaction": reaction,
		"tag": "ok" if score >= 70 else "meh",
		"score": score,
	}
