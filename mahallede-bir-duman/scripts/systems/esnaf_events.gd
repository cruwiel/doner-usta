extends RefCounted
class_name EsnafEvents
## Handles morning supplier negotiation (Riza Usta), debt/credit, and municipal inspection (Cemil Bey).

const CHEAP_CHICKEN_COST: int = 90
const QUALITY_CHICKEN_COST: int = 140
const BEEF_SPIT_COST: int = 180
const BRIBE_BASE_AMOUNT: int = 100
const DEBT_PAYMENT_CHUNK: int = 100

const INSPECTOR_REASONS: Array[String] = [
	"Tezgâhta biriken yağ ve hijyen durumu",
	"Kaldırıma taşan tabureler ve duman şikâyeti",
	"Bıçak ve çalışma alanı temizlik kontrolü",
]


static func get_supplier_offer(day_number: int, size_mult: float = 1.0) -> Dictionary:
	var riza_trust: int = int(GameState.get_relationship_flag("riza", "trust_level", 0))
	var discount: int = clampi(riza_trust * 5, 0, 20)
	var cheap_price: int = maxi(40, int(round(float(maxi(60, CHEAP_CHICKEN_COST - discount)) * size_mult)))
	var quality_price: int = maxi(60, int(round(float(maxi(100, QUALITY_CHICKEN_COST - discount)) * size_mult)))
	var beef_price: int = maxi(80, int(round(float(maxi(130, BEEF_SPIT_COST - discount)) * size_mult)))

	var line: String
	if GameState.debt >= 500:
		line = "Borç kabarmaya başladı evladım. Bugün ya nakit al ya da az borçlan."
	elif day_number == 1:
		line = "Hüseyin'in emaneti bu. İlk şişte kolaylık yaparım, seç bakalım:"
	elif riza_trust >= 2:
		line = "Sözünün erisin usta, sana %d TL indirimli ayırtıp getirdim." % discount
	else:
		line = "Günaydın usta! Bugün elimde iki çeşit tavuk var, hangisini saralım?"

	return {
		"title": "Rıza Usta (Toptancı / Kasap)",
		"line": line,
		"cheap_price": cheap_price,
		"quality_price": quality_price,
		"beef_price": beef_price,
		"discount": discount,
	}


static func buy_beef(on_credit: bool, size_mult: float = 1.0) -> Dictionary:
	var offer: Dictionary = get_supplier_offer(GameState.current_day, size_mult)
	var price: int = int(offer["beef_price"])

	if on_credit:
		GameState.add_debt(price)
		return {
			"ok": true,
			"message": "Rıza Usta: \"Dana şişi %d TL veresiye yazdım. Vadesini unutma.\"" % price,
		}

	if GameState.money < price:
		return {
			"ok": false,
			"message": "Et döner için %d TL lazım. Veresiye alabilirsin." % price,
		}

	GameState.add_money(-price)
	var prev_trust: int = int(GameState.get_relationship_flag("riza", "trust_level", 0))
	GameState.set_relationship_flag("riza", "trust_level", mini(10, prev_trust + 1))
	return {
		"ok": true,
		"message": "Rıza Usta: \"Taze dana şişin hazır usta!\""
	}


static func buy_chicken(quality: String, on_credit: bool, size_mult: float = 1.0) -> Dictionary:
	var offer: Dictionary = get_supplier_offer(GameState.current_day, size_mult)
	var price: int = int(offer["quality_price"]) if quality == "quality" else int(offer["cheap_price"])

	if on_credit:
		GameState.add_debt(price)
		return {
			"ok": true,
			"quality": quality,
			"message": "Rıza Usta: \"Tamam, %d TL veresiye yazdım. Vadesini unutma.\"" % price,
		}

	if GameState.money < price:
		return {
			"ok": false,
			"quality": quality,
			"message": "Kasa yetersiz (%d TL lazım). Veresiye alabilirsin." % price,
		}

	GameState.add_money(-price)
	var prev_trust: int = int(GameState.get_relationship_flag("riza", "trust_level", 0))
	GameState.set_relationship_flag("riza", "trust_level", mini(10, prev_trust + 1))
	return {
		"ok": true,
		"quality": quality,
		"message": "Rıza Usta: \"Bereketli olsun usta, nakit çalışanı severim.\"",
	}


static func pay_debt_chunk() -> Dictionary:
	if GameState.debt <= 0:
		return {"ok": false, "message": "Rıza Usta'ya borcun yok!"}
	var amount: int = mini(DEBT_PAYMENT_CHUNK, GameState.debt)
	if GameState.money < amount:
		return {"ok": false, "message": "Borç ödemek için %d TL lazım." % amount}

	GameState.add_money(-amount)
	GameState.add_debt(-amount)
	var prev_trust: int = int(GameState.get_relationship_flag("riza", "trust_level", 0))
	GameState.set_relationship_flag("riza", "trust_level", mini(10, prev_trust + 1))
	return {
		"ok": true,
		"message": "Rıza Usta: \"%d TL düştüm. Kalan borç: %d TL. Sağ olasın!\"" % [amount, GameState.debt],
	}


static func should_trigger_inspection(day_number: int) -> bool:
	return day_number >= 2


static func create_inspection(day_number: int) -> Dictionary:
	var reason: String = INSPECTOR_REASONS[(day_number - 1) % INSPECTOR_REASONS.size()]
	var bribe_req: int = BRIBE_BASE_AMOUNT + GameState.bribe_count * 40
	var line: String
	if GameState.bribe_count > 0:
		line = "Yine geldim usta. Konu: %s. Geçen seferki gibi mi konuşacağız, kurala mı uyacağız?" % reason
	elif GameState.hygiene >= 75:
		line = "Belediye denetimi! Konu: %s. Tezgâh fena görünmüyor ama bakalım." % reason
	else:
		line = "Belediye denetimi! Konu: %s. Bu tezgâh biraz yağlanmış usta..." % reason

	EventBus.inspection_triggered.emit("cemil", reason)
	return {
		"inspector": "Cemil Bey (Belediye Zabıtası)",
		"reason": reason,
		"line": line,
		"bribe_amount": bribe_req,
	}


static func resolve_inspection(choice: String, bribe_amount: int) -> Dictionary:
	match choice:
		"honest":
			if GameState.hygiene >= 75:
				GameState.add_reputation(4)
				return {
					"message": "Cemil Bey: \"Düzenli çalışıyorsun, bu sefer sadece uyarı yazdım. Devam et.\"",
				}
			var fine: int = 85
			GameState.add_money(-fine)
			GameState.add_reputation(-3)
			return {
				"message": "Cemil Bey: \"Dürüstlüğün iyi ama tezgâh kirli. %d TL ceza kestim, temizle.\"" % fine,
			}

		"argue":
			if GameState.reputation >= 60:
				GameState.add_reputation(5)
				GameState.add_money(-40)
				return {
					"message": "Cemil Bey gerildi, mahalleli sana baktı. 40 TL ufak ceza kesip gitti (İtibar +5).",
				}
			var heavy_fine: int = 130
			GameState.add_money(-heavy_fine)
			GameState.add_reputation(-6)
			return {
				"message": "Cemil Bey: \"Benimle tartışma usta! %d TL ceza yazdım.\" (İtibar -6)" % heavy_fine,
			}

		"bribe":
			if GameState.money < bribe_amount:
				var rej_fine: int = 140
				GameState.add_money(-rej_fine)
				GameState.add_reputation(-8)
				GameState.record_bribe("cemil", bribe_amount, false)
				return {
					"message": "Cemil Bey: \"Paran da yok, üstüne bana teklif mi ediyorsun?\" %d TL ceza! (İtibar -8)" % rej_fine,
				}
			# First two bribes usually slip through; repeated bribery increases risk of exposure!
			var accepted: bool = GameState.bribe_count < 2 or (GameState.current_day % 2 == 1)
			GameState.record_bribe("cemil", bribe_amount, accepted)
			if accepted:
				GameState.add_reputation(-3)
				return {
					"message": "Cemil Bey zarfı cebine attı, dosya kapandı (-%d TL). Ama dedikodu çıkabilir..." % bribe_amount,
				}
			var bust_fine: int = 180
			GameState.add_money(-bust_fine)
			GameState.add_reputation(-12)
			return {
				"message": "Cemil Bey: \"Bu iş burada bitti, bir daha deneme!\" %d TL ağır ceza! (İtibar -12)" % bust_fine,
			}

	return {"message": "Denetim bitti."}
