class_name RuneArt
extends RefCounted
## Small pixel pictures of runes and other items, which show what they do.

const SIDE := 12
## o is the rune's color, w is light, d is dark, s is wood.
const PICTURES := {
	# Rest on the road: a heart.
	&"rest": [
		"............", "..ooo..ooo..", ".owwooooood.", ".owoooooood.", ".oooooooood.", ".oooooooood.",
		"..oooooood..", "...oooood...", "....oood....", ".....od.....", "............", "............"],
	# The end boss: a crown.
	&"crown": [
		"............", "............", ".o...oo...o.", ".o...oo...o.", ".oo.oooo.oo.", ".oowoooowoo.",
		".oooooooooo.", ".owooowooow.", ".oooooooooo.", ".dddddddddd.", "............", "............"],
	# What he gathers. A coin.
	&"coin": [
		"............", "...oooooo...", "..owwwwood..", ".owwooooood.", ".owoowwoood.", ".owoowooood.",
		".owoowooood.", ".owoowwoood.", ".oooooooodd.", "..oooooodd..", "...dddddd...", "............"],
	# A soul: a wisp with two eyes, rising.
	&"soul": [
		"......w.....", ".....ww.....", "....wwo.....", "...wwooo....", "..wwooooo...", "..wodoodo...",
		"..wodoodo...", "..wooooooo..", "..woooooood.", "...oooooodd.", "....ooodd...", "............"],
	# Renown: a rune stone with his mark cut in it.
	&"renown": [
		"............", "....oooo....", "...owwwwo...", "..owoooood..", "..owowwood..", "..owowoowd..",
		"..owowwood..", "..owowoowd..", "..owowoowd..", "..oooooood..", ".dddddddddd.", "............"],
	# A hammer.
	&"mjolnir": [
		"............", "..wwwwwwww..", ".wooooooood.", ".wooooooood.", ".wooooooood.", "..dddddddd..",
		".....ss.....", ".....ss.....", ".....ss.....", ".....ss.....", ".....ss.....", "............"],
	# A blow that splits the ground.
	&"jotunn": [
		"....oooo....", "....oooo....", "....oooo....", "..oooooooo..", "...oooooo...", "....oooo....",
		".....oo.....", "............", "wwww....wwww", "dddww..wwddd", "ddddd..ddddd", "............"],
	# A snowflake.
	&"nifl": [
		".....ww.....", ".o...ww...o.", "..o..ww..o..", "...o.ww.o...", "....oooo....", "wwwwowwowwww",
		"wwwwowwowwww", "....oooo....", "...o.ww.o...", "..o..ww..o..", ".o...ww...o.", ".....ww....."],
	# A bolt of lightning.
	&"storm": [
		"......wwww..", ".....wooo...", "....wooo....", "...wooo.....", "..wooooooo..", "..dddwooo...",
		".....wooo...", "....wooo....", "...wooo.....", "...woo......", "...wo.......", "...d........"],
	# One way becomes three.
	&"splinter": [
		"oooo.ww.oooo", "oo..wwww..oo", "o.o.wwww.o.o", "o..o.ww.o..o", "....owwo....", ".....ww.....",
		".....ww.....", ".....ww.....", ".....dd.....", ".....dd.....", ".....dd.....", "............"],
	# Something that bounces on.
	&"leap": [
		"............", ".......ooooo", "..........oo", "..ooo....o.o", ".o...o..o..o", "o.....oo...o",
		"o.....oo....", "............", "ww...wwww...", "dd...dddd...", "............", "............"],
	# Arrows out to all sides.
	&"reach": [
		".....oo.....", "....oooo....", "...oooooo...", "............", "..o..ww..o..", ".oo.wwww.oo.",
		".oo.wwww.oo.", "..o..ww..o..", "............", "...oooooo...", "....oooo....", ".....oo....."],
	# Fast forward.
	&"haste": [
		"............", ".ww...oo....", "..ww...oo...", "...ww...oo..", "....ww...oo.", ".....ww...oo",
		".....ww...oo", "....ww...oo.", "...ww...oo..", "..ww...oo...", ".ww...oo....", "............"],
	# A flame.
	&"ember": [
		".....o......", ".....oo.....", "....ooo..o..", "...oooo.oo..", "..ooooooooo.", "..ooowooooo.",
		".oooowwoooo.", ".ooowwwwooo.", ".ooowwwwooo.", "..oowwwwoo..", "...oowwoo...", "............"],
	# Out and back again.
	&"recall": [
		"............", "...oooooo...", "..oooooooo..", ".........oo.", "..........oo", "...w......oo",
		"..ww......oo", ".wwwwwwwwoo.", "wwwwwwwwwo..", ".www........", "..ww........", "...w........"],
	# A spear through two rings.
	&"fang": [
		"............", "...oo...oo..", "..o..o.o..o.", "..o..o.o..o.", "..o..o.o..ow", "wwwwwwwwwwww",
		"wwwwwwwwwwww", "..o..o.o..ow", "..o..o.o..o.", "..o..o.o..o.", "...oo...oo..", "............"],
	# One blow, two rings on the ground.
	&"echo": [
		".....ww.....", ".....ww.....", "...wwwwww...", "....wwww....", ".....ww.....", "...oooooo...",
		"..o......o..", "...oooooo...", ".dd......dd.", "d..........d", ".dd......dd.", "...dddddd..."],
	# A weight with a ring on top.
	&"weight": [
		"....wwww....", "...ww..ww...", "...ww..ww...", "....wwww....", "..oooooooo..", "..oooooooo..",
		".oooooooooo.", ".oooooooooo.", ".oooooooooo.", "oooooooooooo", "dddddddddddd", "............"],
	# Icicles.
	&"rime": [
		"wwwwwwwwwwww", "oooooooooooo", "owoo.owo.owo", "owoo.owo.owo", "owoo.owo.owo", ".wo..owo..w.",
		".wo..owo..w.", ".wo...w...w.", "..o...w.....", "......w.....", "......w.....", "............"],
	# A drop of blood.
	&"oath": [
		".....oo.....", ".....oo.....", "....oooo....", "....oooo....", "...oooooo...", "..oowooooo..",
		"..owwooooo..", ".oowwoooooo.", ".oowooooooo.", ".ooooooooodo", "..ooooooddo.", "....oooo...."],
	# An eye.
	&"eye": [
		"............", "............", "...oooooo...", ".oowwwwwwoo.", "oowwwddwwwoo", "owwwddddwwwo",
		"owwwddddwwwo", "oowwwddwwwoo", ".oowwwwwwoo.", "...oooooo...", "............", "............"],
	# A dark hole that draws all in.
	&"maw": [
		"w..........w", ".w........w.", "..w.oooo.w..", "...oddddo...", "..oddddddo..", "..oddddddo..",
		"..oddddddo..", "..oddddddo..", "...oddddo...", "..w.oooo.w..", ".w........w.", "w..........w"],
	# Fire on the ground.
	&"pyre": [
		"............", ".....o......", "....oo......", "....ooo..o..", "..o.owo.oo..", "..ooowwooo..",
		".oowwwwwwoo.", ".owwwwwwwwo.", ".oowwwwwwoo.", "dddddddddddd", "dddddddddddd", "............"],
	# A spool of thread.
	&"thread": [
		"............", "..ssssssss..", "..ssssssss..", "...owoooo...", "...oowooo...", "...dddddd...",
		"...owoooo.o.", "...oowooo..o", "...dddddd..o", "..sssssssso.", "..ssssssss..", "............"],
	# An awl: a round handle and a spike, point down.
	&"awl": [
		"............", "....dddd....", "...dooood...", "...dowood...", "...dooood...", "....dddd....",
		".....ww.....", ".....ww.....", ".....wo.....", ".....wo.....", ".....w......", "............"],
	# A glowing coal.
	&"coal": [
		"............", "............", "....dddd....", "..ddooddd...", ".ddowwodddd.", ".dowwwoodod.",
		".doowoddood.", ".ddoodddwod.", ".dddoddoood.", "..ddddddod..", "...ddddd....", "............"],
	# An arm guard.
	&"cuff": [
		"............", "wwwwwwwwwwww", "wooooooooood", ".wddddddddd.", ".wooooooood.", ".wooowwoood.",
		".wooowwoood.", ".wooooooood.", "..wddddddd..", "..wooooood..", "..wwwwwwww..", "............"],
	# A bolt.
	&"flash": [
		"......oowo..", ".....oowo...", "....oowo....", "...oowo.....", "..ooowwooo..", "..ddowwood..",
		".....owoo...", "....owoo....", "...owoo.....", "..owod......", "..ood.......", "..d........."],
	# Two arrows side by side.
	&"volley": [
		"............", "..w.....w...", ".woo...woo..", "wooo..wooo..", "..o.....o...", "..o.....o...",
		"..o.....o...", "..o.....o...", "..o.....o...", ".dod...dod..", ".d.d...d.d..", "............"],
	# Two waves.
	&"tide": [
		"............", "............", "..ww....ww..", ".wooo..wooo.", "oo..oooo..oo", "............",
		"..ww....ww..", ".wooo..wooo.", "oo..oooo..oo", "dd..dddd..dd", "............", "............"],
	# A forked sprig with a berry.
	# A skull: what is nearly dead is hers.
	&"claim": [
		"............", "...oooooo...", "..oooooooo..", ".oooooooooo.", ".oo..oo..oo.", ".oo..oo..oo.",
		".oooooooooo.", "..oooo.ooo..", "...oooooo...", "...o.oo.o...", "...d.dd.d...", "............"],
	# Ground split by a crack, and a second ring about it.
	&"quake": [
		"............", "..dddddddd..", ".d........d.", "d....oo....d", "d...oo.....d", "d....oo....d",
		"d.....oo...d", "d....oo....d", ".d..oo....d.", "..dddddddd..", "............", "............"],
	# A well: water drawn to its dark middle.
	&"well": [
		"............", ".oooooooooo.", ".o........o.", ".o.wwwwww.o.", ".o.w....w.o.", ".o.w.dd.w.o.",
		".o.w.dd.w.o.", ".o.w....w.o.", ".o.wwwwww.o.", ".o........o.", ".oooooooooo.", "............"],
	# Wind in three sweeps.
	&"gale": [
		"............", "......ooo...", ".........o..", "oooooooooo..", "............", "wwwwwwwwwww.",
		"...........w", "..........w.", "oooooooo....", "........o...", ".......o....", "............"],
	# An arrow with frost at its head.
	&"ullr": [
		".....ww.....", "....wwww....", "...wwoowww..", ".....oo.....", ".....oo.....", ".....oo.....",
		".....oo.....", ".....oo.....", "....dood....", "...dd..dd...", "..dd....dd..", "............"],
	# A barbed head.
	&"barb": [
		"............", ".......wwww.", "........oww.", ".......ooow.", "..o...oo..w.", "..oo.oo.....",
		"...ooo......", "..dooo......", ".dd..oo.....", ".d....o.....", "............", "............"],
	# Many stones falling.
	&"hail": [
		"............", ".ww...ww....", ".wo...wo..ww", "......d...wo", "...ww.....d.", "...wo..ww...",
		"...d...wo...", ".ww....d..ww", ".wo.......wo", ".d........d.", "............", "............"],
	# A thread wound from spool to spool.
	&"skein": [
		"............", ".oo......oo.", ".oow....woo.", "..oww..wwo..", "...owwwwo...", "....owwo....",
		"....owwo....", "...owwwwo...", "..oww..wwo..", ".oow....woo.", ".dd......dd.", "............"],
	# A bolt that splits in two.
	&"ire": [
		"............", "......oo....", ".....oo.....", "....oo......", "...ooooo....", ".....ooo....",
		"....oo.oo...", "...ww...ww..", "..ww.....ww.", ".ww.......ww", ".d.........d", "............"],
	# A squirrel's leaps along a branch.
	&"errand": [
		"............", "............", "..oo...oo...", ".o..o.o..o..", "o....o....o.", "o....o....oo",
		"............", "wwwwwwwwwwww", "dddddddddddd", "............", "............", "............"],
	&"fork": [
		"............", ".o.......o..", ".oo.....oo..", "..oo...oo...", "...oo.oo....", "....ooo.....",
		".....o...ww.", ".....o..wwww", ".....o...ww.", ".....d......", ".....d......", "............"],
	# A boot coming down.
	&"focus": [
		"............", "...www......", "...woo......", "...woo......", "...woo......", "...woo......",
		"...woooo....", "...woooooo..", "...wooooood.", "...ddddddd..", "............", ".d..d..d..d."],
	# A healer's cross with a drop.
	&"mercy": [
		"............", "....www.....", "....woo.....", ".wwwwoowww..", ".woooooood..", ".woooooood..",
		".dddwooddd..", "....woo.....", "....ddd...w.", ".........woo", ".........ood", "............"],
	# A flame and a bolt, side by side.
	&"spite": [
		"............", "..o.......w.", "..oo.....wo.", ".ooo....wo..", ".oowo..wwoo.", ".owwo....wo.",
		".owwo...wo..", ".owwo..wo...", "..oo...o....", "..dd..d.....", "............", "............"],
	# A sun with its rays.
	&"glare": [
		".....o......", ".o...o...o..", "..o.....o...", "....ooo.....", "...owwwo....", "oo.owdwo.oo.",
		"...owwwo....", "....ooo.....", "..o.....o...", ".o...o...o..", ".....o......", "............"],
	# A bolt, and a spark beside it.
	&"spark": [
		"......oo....", ".....owo....", "....owo..o..", "...owo..owo.", "..owwooo.o..", ".oowwwwo....",
		"....owwoo...", "...owo......", "..owo.......", ".owo........", ".oo.........", "............"],
	# Lips, and a flake of frost.
	&"kiss": [
		"..w.........", ".www........", "..w.........", "............", "..ww...ww...", ".woow.woow..",
		"wooooooooow.", ".dddddddddd.", "..oooooooo..", "...dooood...", "....dddd....", "............"],
	# Three long locks of hair, falling.
	&"gold": [
		"..ww..ww..ww", "..wo..wo..wo", "..oo..oo..oo", ".woo.woo.woo", ".oo..oo..oo.", ".oo..oo..oo.",
		".ood.ood.ood", "..oo..oo..oo", "..od..od..od", ".od..od..od.", ".d...d...d..", "............"],
	# A clenched fist.
	&"rage": [
		"............", "..wwwwwww...", ".woooooooww.", ".wodododoow.", ".wodododooow", ".woooooooodw",
		".wooooooodd.", ".woooooodd..", "..woooodd...", "..woooodd...", "..dddddd....", "............"],
	# A spear of ice, point up and to the right.
	# A heavy spear, level, with what it has gone through behind it.
	&"lance": [
		"............", "............", "..d...d.....", "..d...d..w..", "..d...d..ww.", "ooooooooowww",
		"ooooooooowww", "..d...d..ww.", "..d...d..w..", "..d...d.....", "............", "............"],
	&"hrim": [
		"........www.", ".......wooo.", "......wooo..", ".....wooo...", "....wod.....", "...wod......",
		"..wod.......", ".wod........", "wod.........", "od..........", "d...........", "............"],
	# A burning sword, point down.
	&"surtr": [
		".....ww.....", "....wooo....", "....wood....", "..ooooooood.", "....wood....", "....wood....",
		".w..wood..w.", ".ow.wood.wo.", "..o.wood.o..", "....wood....", ".....od.....", "......d....."],
	# The artifacts, each by its id after "relic_".
	# A broken spear point.
	&"relic_gungnir": [
		"............", ".........ww.", "........wwo.", ".......wood.", "......wood..", ".....wood...",
		"....sodd....", "...ss.d.....", "..ss........", ".ss.........", ".s..........", "............"],
	# A whetstone, worn in the middle.
	&"relic_whetstone": [
		"............", "............", "..wwwwwww...", ".woooooood..", ".woooooodd..", ".wooddoood..",
		".woooooodd..", ".woooooood..", "..ddddddd...", "............", "............", "............"],
	# An open hand.
	&"relic_tyr_hand": [
		"............", "...w.w.w....", "...o.o.o.w..", "...o.o.o.o..", "...o.o.o.o..", ".w.ooooooo..",
		".oooooooood.", "..oooooooo..", "..oooooood..", "...oooood...", "...dddddd...", "............"],
	# A knotted thread.
	&"relic_gleipnir": [
		"............", "..ooo..ooo..", ".w..o.o..d..", ".w...o...d..", ".w..o.o..d..", "..oo...oo...",
		"....o.o.....", ".....o......", "....o.o.....", "...o...o....", "..d.....d...", "............"],
	# A raven feather.
	&"relic_feather": [
		"............", ".....ww.....", "....wodo....", "...wwodoo...", "...wodooo...", "...wwodoo...",
		"...wodooo...", "....wodo....", "....wodd....", ".....s......", ".....s......", "............"],
	# A knuckle bone.
	&"relic_knuckle": [
		"............", ".ww......ww.", "wooo....oood", "wooooooooooo", ".ooooooooood", ".ooooooooood",
		"wooooooooooo", "wooo....oood", ".dd......dd.", "............", "............", "............"],
	# A boar's golden bristle, bent.
	&"relic_bristle": [
		"............", ".........ww.", "........wod.", ".......wod..", "......wod...", ".....wod....",
		"....wod.....", "...wod......", "..wood......", "..ood.......", "..dd........", "............"],
	# A rider's spur with its wheel.
	&"relic_spur": [
		"............", ".oo.........", ".woo........", "..woo.......", "...wooooo...", "...wooooow..",
		"..woo...wow.", ".woo...wooow", ".oo.....wow.", ".........w..", "............", "............"],
	# A nail from the ship of the dead.
	&"relic_nail": [
		"............", "..wwwwwwww..", "..oooooood..", "....wood....", "....wood....", "....wood....",
		"....wood....", "....wood....", ".....od.....", ".....od.....", "......d.....", "............"],
	# A heap of ash with embers in it.
	&"relic_ash": [
		"............", "............", ".....w......", "........w...", "...w........", ".....dd.....",
		"....dddd....", "...ddwddd...", "..ddddddwd..", ".dddwdddddd.", "dddddddddddd", "............"],
	# A bear's pelt, spread out.
	&"relic_pelt": [
		"............", ".ww......ww.", ".woo....ood.", "..woooooood.", "..woooooood.", "...oooooo...",
		"...oooooo...", "..woooooood.", "..woooooood.", ".woo....ood.", ".dd......dd.", "............"],
	# Half a mask: one side whole, one side gone.
	&"relic_mask": [
		"............", "...wwwww....", "..wooooow...", ".woooooow...", ".wo.dooow...", ".wo.dooow...",
		".woooooow...", ".wooooood...", "..wo.dood...", "..wooood....", "...dddd.....", "............"],
	# An anvil.
	&"relic_anvil": [
		"............", "............", "wwwwwwwwww..", ".ooooooooodd", "..ooooooodd.", "....oooo....",
		"....oooo....", "....oooo....", "...oooooo...", "..wooooood..", "..dddddddd..", "............"],
	# A quiver, three arrows in it.
	&"relic_quiver": [
		"..w..w..w...", "..w..w..w...", "..o..o..o...", ".wwwwwwwww..", ".woooooood..", ".woooooood..",
		"..wooooood..", "..woooood...", "..woooood...", "...woood....", "...dddd.....", "............"],
	# One scale of the world serpent.
	&"relic_scale": [
		"............", ".....ww.....", "....wood....", "...woood....", "..woooood...", "..wooooood..",
		"..wooooood..", "..woooood...", "...woood....", "....wood....", ".....dd.....", "............"],
	# A live cinder, sparks over it.
	&"relic_cinder": [
		"............", "..w.....w...", ".....w......", "............", "....wwww....", "...woooow...",
		"..woowwood..", "..wowoowod..", "..woowwood..", "...oooood...", "....dddd....", "............"],
	# A wolf's jaw: two fangs under the gum.
	&"relic_tooth": [
		"............", "............", ".wwwwwwwwww.", ".oooooooood.", ".woodddwood.", ".woo....ood.",
		"..wo....od..", "..wo....od..", "...w....d...", "...w....d...", "............", "............"],
	# A ring with its stone.
	&"relic_ring": [
		"............", ".....ww.....", "....wood....", ".....dd.....", "...oooooo...", "..oo....oo..",
		"..o......o..", "..o......o..", "..oo....od..", "...oooodd...", "....dddd....", "............"],
	# A curved horn: wide mouth up to the right, thin tip up to the left.
	&"relic_horn": [
		"............", "..........ww", ".........woo", "w.......wood", "wo.....woood", "wo....woood.",
		".wo..woood..", ".wooooood...", "..wooood....", "...dddd.....", "............", "............"],
	# An iron glove, closed.
	&"relic_grip": [
		"............", "............", "..wwwwww....", ".woooooow...", ".wooooooow..", ".woooooood..",
		".wooooood...", "..wooood....", "..ddddd.....", "..woood.....", "..woood.....", "..ddddd....."],
	# A net.
	&"relic_net": [
		"............", ".w..w..w..w.", "..oo.oo.oo..", "..oo.oo.oo..", ".o..o..o..o.", "..oo.oo.oo..",
		"..oo.oo.oo..", ".o..o..o..o.", "..dd.dd.dd..", "..dd.dd.dd..", ".d..d..d..d.", "............"],
	# Three claw marks.
	&"relic_claw": [
		"............", "..w...w...w.", "..wo..wo..wo", "..wo..wo..wo", "..oo..oo..oo", "..oo..oo..oo",
		".ood.ood.ood", ".od..od..od.", ".od..od..od.", ".d...d...d..", ".d...d...d..", "............"],
	# One eye, given away.
	&"relic_bargain": [
		"............", "............", "...wwwwww...", "..woooooow..", ".woowwwwood.", ".wowddddwod.",
		".wowddddwod.", ".woowwwwood.", "..woooooood.", "...dddddd...", "............", "............"],
	# A hide, stretched.
	&"relic_hide": [
		"............", ".ww......ww.", ".woowwwwood.", "..wooooood..", "..woodoood..", "..wooooood..",
		"..wodooood..", "..wooooood..", ".wooooooood.", ".ood....ood.", ".dd......dd.", "............"],
	# A wing.
	&"relic_wing": [
		"............", "........ww..", "......wwood.", "....wwooood.", "..wwooooood.", ".wooooooood.",
		".woodoodood.", "..odwodwod..", "..d.wd.wd...", "....d..d....", "............", "............"],
	# A spiked collar.
	&"relic_collar": [
		"............", "....w..w....", "...wwwwww...", ".wwoooooodw.", ".woo....ood.", "wwo......odw",
		".wo......od.", ".woo....ood.", "..oooooodd..", "...dddddd...", "....d..d....", "............"],
	# A thick boot.
	&"relic_boot": [
		"............", "...wwww.....", "...wood.....", "...wood.....", "...wood.....", "...wood.....",
		"...woodww...", "..wooooooow.", "..woooooood.", "..dddddddddd", "............", "............"],
	# A horseshoe.
	&"relic_horseshoe": [
		"............", "...wwwwww...", "..woooooood.", ".woo....ood.", ".wo......od.", ".wo......od.",
		".wo......od.", ".wo......od.", ".wo......od.", ".ood....ood.", ".ddd....ddd.", "............"],
	# A belt with its buckle.
	&"relic_megingjord": [
		"............", "............", "............", "ooooowwwoooo", "oooowdddwooo", "ddddw...wddd",
		"oooowdddwooo", "ooooowwwoooo", "............", "............", "............", "............"],
	# A necklace with one stone.
	&"relic_brisingamen": [
		"............", ".o........o.", ".o........o.", "..o......o..", "..o......o..", "...o....o...",
		"....o..o....", ".....ww.....", "....woow....", "....oood....", ".....dd.....", "............"],
	# A seed with a first leaf.
	&"relic_seed": [
		"............", "......ww....", ".....woo....", ".....oo.....", "......o.....", "....ssss....",
		"...ssssss...", "..sswsssss..", "..sssssssd..", "...ssssdd...", "....sddd....", "............"],
	# A cauldron over its fire.
	&"relic_kettle": [
		"............", "...w..w.....", "....w..w....", "...w..w.....", ".oooooooooo.", ".dssssssssd.",
		"..osssssso..", "..osssssso..", "..dossssod..", "...dooood...", "...d.ww.d...", "....wwww...."],
	# A sprig of healing leaves, bound at the stem.
	&"relic_herbs": [
		"......w.....", ".....wow....", ".....woo....", "..ww..o..ww.", ".wooo.d.ooow", "..ood.dood..",
		"...oo.doo...", "..w..dd.....", ".wood.d.....", "......d.....", ".....sss....", "......d....."],
	# A wolf fang.
	&"relic_fang": [
		"............", "..wwoooood..", "..wooooood..", "..woooood...", "...wooood...", "...woood....",
		"....wood....", "....wood....", ".....wod....", ".....wd.....", "......d.....", "............"],
	# A coal with fire in it.
	&"relic_coal": [
		"............", "............", "....dddd....", "..ddooddd...", ".ddowwodddd.", ".dowwwoodod.",
		".doowoddood.", ".ddoodddwod.", ".dddoddoood.", "..ddddddod..", "...ddddd....", "............"],
	# A falling tear.
	&"relic_tear": [
		"............", ".....w......", ".....w......", "....wo......", "....woo.....", "...woood....",
		"..wwooood...", "..woooood...", "..wooooodd..", "..ooooodd...", "...ooddd....", "............"],
	# A small bolt.
	&"relic_spark": [
		"............", "......www...", ".....wwo....", "....wwo.....", "...wwo......", "..wwwwwww...",
		".....wwo....", "....wwo.....", "...wwo......", "..wo........", "..d.........", "............"],
	# An arm ring, open at the top.
	&"relic_draupnir": [
		"............", "...ww..ww...", "..woo..ood..", ".wo......od.", ".wo......od.", ".wo......od.",
		".wo......od.", ".woo....ood.", "..wooooood..", "...oooodd...", "....dddd....", "............"],
	# An open eye.
	&"relic_eye": [
		"............", "............", "....wwww....", "..wwooooww..", ".woowwwwood.", "woowwddwwood",
		"woowwddwwood", ".doowwwwood.", "..ddoooodd..", "....dddd....", "............", "............"],
	# A cloak hanging from its clasp.
	&"relic_cloak": [
		"............", "....wssw....", "...woooow...", "...wooood...", "..woooooo...", "..wooooood..",
		"..woooooodd.", ".wooooooood.", ".woooooooodd", ".wododoodod.", ".d.d.d.dd.d.", "............"],
	# A squirrel's tail, curled.
	&"relic_tail": [
		"............", "....wwoo....", "...wooooo...", "..wood.ood..", "..wod...od..", "..woo...od..",
		"...wooo.od..", "....woo.od..", ".......ood..", "......oodd..", "....ooodd...", "............"],
	# An hourglass, half run.
	&"relic_hourglass": [
		"............", "..ssssssss..", "..wo....od..", "..wooooood..", "...wooood...", "....wood....",
		"....w.od....", "...w.o..d...", "..w..o...d..", "..wooooood..", "..ssssssss..", "............"],
	# A mug of mead with its foam.
	&"relic_mead": [
		"............", "...wwwww....", "..wwwwwww...", "..soooood.dd", "..sooooodd.d", "..soooood..d",
		"..soooood..d", "..sooooodd.d", "..soooood.dd", "..soooood...", "..ssssssd...", "............"],
}

## How far the ink reaches out around a picture, in the pixels it is painted at.
const INK_WIDTH := 5.0
static var _textures: Dictionary[StringName, Texture2D] = {}


## What each resource is drawn in, wherever it is counted.
const RESOURCE_COLORS: Dictionary[StringName, Color] = {
	&"coin": Palette.GOLD, &"soul": Palette.SOUL, &"renown": Palette.RENOWN,
	# The orbs, by their pictures.
	&"thread": Orb.COLORS[Orb.Kind.THREAD], &"coal": Orb.COLORS[Orb.Kind.EMBER], &"awl": Orb.COLORS[Orb.Kind.AWL]}


## How wide a resource's picture stands beside words of this size, with the gap after it.
static func count_room(font_size: int) -> float:
	return roundf(font_size * 1.15) + roundf(font_size * 0.3)


## Where the picture of a resource stands when its count is written from `at`, the line the words stand on.
static func count_place(at: Vector2, font_size: int) -> Rect2:
	var side := roundf(font_size * 1.15)
	return Rect2(at.x, at.y - roundf(side * 0.86), side, side)


## A resource's picture and then its count, written from `at`. `at` is the line the words stand on, as with draw_string.
static func draw_count(canvas: CanvasItem, id: StringName, text: String, at: Vector2, font_size: int, color: Color, outline: int) -> void:
	var place := count_place(at, font_size)
	canvas.draw_texture_rect(picture(id, RESOURCE_COLORS[id]), place, false, Color(1, 1, 1, color.a))
	TitleCard.draw_text(canvas, text, at + Vector2(count_room(font_size), 0), font_size, color, outline)


## A picture set into a line of rich text, as high as words of `font_size`. Rich text finds pictures by path only,
## so the painted picture takes a path of its own that no file has.
static func inline(id: StringName, color: Color, font_size: int) -> String:
	var painted := picture(id, color)
	var path := "res://.painted/%s_%s.tres" % [id, color.to_html()]
	if painted.resource_path != path:
		painted.take_over_path(path)
	var side := roundi(font_size * 1.15)
	return "[img=%dx%d]%s[/img]" % [side, side, path]


## A resource's picture right after a row's words, where its price ends: "6" and then what the 6 is of.
## The row must stand in the tree, for its font is the theme's.
static func price_tag(row: Button, id: StringName, dimmed := false) -> TextureRect:
	var size := row.get_theme_font_size(&"font_size")
	var words := row.get_theme_font(&"font").get_string_size(row.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var after := words + 5.0
	if row.icon != null:
		after += row.get_theme_constant(&"icon_max_width") + row.get_theme_constant(&"h_separation")
	var side := roundf(size * 1.1)
	var tag := TextureRect.new()
	tag.name = "PriceTag"
	tag.texture = picture(id, RESOURCE_COLORS[id])
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Its size is ours to say, not the picture's.
	tag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tag.stretch_mode = TextureRect.STRETCH_SCALE
	tag.size = Vector2(side, side)
	tag.modulate.a = 0.45 if dimmed else 1.0
	row.add_child(tag)
	# A menu's rows glide in by their left margin: the picture goes with the words. A clipped row keeps it inside.
	var place := func() -> void:
		var most := maxf(row.custom_minimum_size.x, row.size.x) - side - 4.0
		tag.position = Vector2(minf(row.get_theme_stylebox(&"normal").get_margin(SIDE_LEFT) + after, most),
			roundf((maxf(row.custom_minimum_size.y, row.size.y) - side) / 2.0))
	place.call()
	row.draw.connect(place)
	return tag


static func texture(rune: Rune) -> Texture2D:
	return picture(rune.id, rune.color)


static func picture(id: StringName, color: Color) -> Texture2D:
	var key := StringName(String(id) + color.to_html())
	if not _textures.has(key):
		_textures[key] = _paint(PICTURES[id], color)
	return _textures[key]


## Cut from coloured paper like all else in the game: its steps are smoothed to slanted cuts, and ink runs around it.
static func _paint(rows: Array, color: Color) -> Texture2D:
	var colors := {"o": color, "w": color.lerp(Color.WHITE, 0.75), "d": color.darkened(0.5), "s": Color(0.62, 0.42, 0.26)}
	# A cell of room on every side, for the ink.
	var cells: Array[String] = [".".repeat(SIDE + 2)]
	for row: String in rows:
		cells.append(".%s." % row)
	cells.append(".".repeat(SIDE + 2))
	cells = _smoother(_smoother(cells))
	var wide := cells.size()
	var cut := Image.create(wide, wide, false, Image.FORMAT_RGBA8)
	var ink := Image.create(wide, wide, false, Image.FORMAT_RGBA8)
	for y: int in wide:
		for x: int in wide:
			if colors.has(cells[y][x]):
				cut.set_pixel(x, y, colors[cells[y][x]])
				ink.set_pixel(x, y, Palette.DARK)
	var size := wide * 2
	cut.resize(size, size, Image.INTERPOLATE_BILINEAR)
	ink.resize(size, size, Image.INTERPOLATE_BILINEAR)
	var whole := Rect2i(0, 0, size, size)
	var picture_of := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for i: int in 12:
		picture_of.blend_rect(ink, whole, Vector2i((Vector2.from_angle(TAU * i / 12.0) * INK_WIDTH).round()))
	picture_of.blend_rect(cut, whole, Vector2i.ZERO)
	picture_of.generate_mipmaps()
	# Drawn small in many places, by nodes that keep hard pixels: the texture says itself how it is to be read.
	var painted := CanvasTexture.new()
	painted.diffuse_texture = ImageTexture.create_from_image(picture_of)
	painted.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return painted


## Twice as fine, each corner of a stair cut off (the Scale2x rule).
static func _smoother(cells: Array[String]) -> Array[String]:
	var most := cells.size() - 1
	var finer: Array[String] = []
	for y: int in cells.size():
		var top := ""
		var bottom := ""
		for x: int in cells.size():
			var own := cells[y][x]
			var up := cells[maxi(y - 1, 0)][x]
			var down := cells[mini(y + 1, most)][x]
			var left := cells[y][maxi(x - 1, 0)]
			var right := cells[y][mini(x + 1, most)]
			var cuts := up != down and left != right
			top += (left if cuts and left == up else own) + (right if cuts and up == right else own)
			bottom += (left if cuts and left == down else own) + (right if cuts and down == right else own)
		finer.append(top)
		finer.append(bottom)
	return finer
