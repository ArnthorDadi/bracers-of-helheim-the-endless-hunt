class_name Foe
extends RefCounted
## One kind of the dead, and all that is told of it in one place: its numbers, what it is called, what to do about it.
## Its body and its ways are its scene, which has its name. They all stand in Foes.

## The crowd, the named ones among them, and the lords.
enum Rank { PLAIN, ELITE, BOSS }

## The name of its scene, and its key in balance.cfg.
var id: StringName
var rank := Rank.PLAIN
## What the developer menu calls it, and what it says of it there.
var word := ""
var told := ""
## The stage it first comes on. 0 for those who have none: they always come, or stand at the end of one.
var first_stage := 0
var health := 1.0
## What a blow takes from him.
var damage := 0.0
var speed := 0.0
## What one of them is called, with the name of the place's dead (Lore.FOLK) where it says so.
var spoken := "%s"
## The name on its card, and what to do about it. A save knows it by this name, so it must never change. Empty for an
## elite that does nothing of its own.
var title := ""
var advice := ""
## What it does, one row for each thing, on the card of one seen for the first time: each [a picture of RuneArt, what it
## is called, what it is, how a stage shows it]. How is one of the ways of ShowStage, written out: "" by himself, "near"
## and "far" with the hunter right before him or well away, "falls" so that what his death does is seen, "company"
## with two wounded draugr beside him.
var does: Array = []
## What a lord has learned by the second round.
var learned := ""
## Its place among the cards of the dead. 0 for one who has none there; the lords come after all others.
var page := 0
## How many of them may be about to strike at the same time. 0 for as many as there are.
var most_at_once := 0
## An elite's colour and size, and what it does when it dies.
var color := Color.WHITE
var size := 1.0
var trait_name: StringName = &""


## An elite can be any of the crowd, and is shown as the commonest.
func scene_path() -> String:
	return "res://scenes/%s.tscn" % (&"draugr" if rank == Rank.ELITE else id)


func scene() -> PackedScene:
	return load(scene_path())
