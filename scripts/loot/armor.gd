class_name Armor
extends Gear
## A helmet, a chest piece or boots. Bracers decide how he kills, armor everything else.

enum Slot { HELMET, CHEST, BOOTS }

const NAMES: Array[String] = ["Helmet", "Chest", "Boots"]
## Pictures in RuneArt.
const PICTURES: Array[StringName] = [&"helm", &"mail", &"boots"]

var slot := Slot.HELMET
