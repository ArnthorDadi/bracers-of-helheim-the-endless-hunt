class_name Armor
extends Gear
## A helmet, a chest piece or boots. Each gives one bonus that fits where it is worn. Its grade says in
## what range that bonus lies, and the piece's own roll says where in it.

enum Slot { HELMET, CHEST, BOOTS }
enum Grade { F, D, C, B, A, S }

const NAMES: Array[String] = ["Helmet", "Chest", "Boots"]
## Pictures in RuneArt.
const PICTURES: Array[StringName] = [&"helm", &"mail", &"boots"]
const GRADES: Array[String] = ["F", "D", "C", "B", "A", "S"]
const GRADE_COLORS: Array[Color] = [Color("8a8f99"), Color("c8ccd4"), Color("6fcf7f"), Color("7d9bff"), Color("c58bff"), Color("ff8a3c")]
## What a grade counts as where gear is judged by rarity: picking up, breaking down.
const RARITIES: Array[Gear.Rarity] = [Gear.Rarity.NORMAL, Gear.Rarity.NORMAL, Gear.Rarity.MAGIC, Gear.Rarity.RARE, Gear.Rarity.RARE, Gear.Rarity.MYTHIC]

var slot := Slot.HELMET
var grade := Grade.F
## Where in its grade's range this piece lies: 0 the lowest, 1 the highest. An ember rolls it again.
var quality := 0.0


func color() -> Color:
	return GRADE_COLORS[grade]


func letter() -> String:
	return GRADES[grade]
