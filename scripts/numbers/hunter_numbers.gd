class_name HunterNumbers
extends RefCounted
## What he himself has: health, feet, dodges and the spear. Only Balance turns them; all others read.

## He himself: his health, how fast he runs, his dodges and the seconds until one is back.
static var health := 30.0
static var run_speed := 235.0
static var dodges := 1
static var dodge_wait := 4.0
## The chance that a hit is critical. What else his skill does is in its rune (Bare.RUNES).
static var crit := 0.0
## The most his support runes together can add to one hit, and the most his artifacts together can: a hit is
## never more than this much above what it would be without them. Past it the hit is held back, whatever
## mix of more damage and added elements made it so. His skill rune's own damage and level are not held back.
static var support_gain := 0.6
static var artifact_gain := 0.4
## Hrimnir's Spear (Spear): how far a thrust reaches, what the third of them and a spin deal in percent of its damage,
## seconds of winding up for the spin and how far around him it hits, and what each way of a throw deals and how far it goes.
static var spear_reach := 135.0
static var spear_heavy := 120.0
static var spear_spin := 200.0
static var spear_charge := 0.6
static var spear_spin_reach := 130.0
static var spear_throw := 100.0
static var spear_throw_reach := 430.0
