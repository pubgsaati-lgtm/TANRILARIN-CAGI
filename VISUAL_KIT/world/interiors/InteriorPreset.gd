extends Resource
## Layout coordinates use the room's projected diamond space; center aisle stays free.
const KINDS := ["inn", "chapel", "lodge", "cottage", "merchant", "forge"]
static func furniture(kind: String) -> Array:
	var common := [["bookcase",Vector2(-310,-90),1.0],["bookcase",Vector2(310,-90),1.0],["plant",Vector2(-405,-15),0.8],["plant",Vector2(405,-15),0.8],["candle",Vector2(-130,-120),0.8],["candle",Vector2(130,-120),0.8],["banner",Vector2(0,-280),1.1]]
	match kind:
		"inn":
			common.append_array([["fireplace",Vector2(0,-125),1.2],["tea_table",Vector2(-220,25),1.1],["tea_table",Vector2(220,25),1.1],["cushion",Vector2(-285,65),0.9],["cushion",Vector2(-170,70),0.9],["cushion",Vector2(170,70),0.9],["cushion",Vector2(285,65),0.9],["crates",Vector2(325,-30),0.9]])
		"chapel":
			common.append_array([["tea_table",Vector2(0,-95),1.2],["lantern",Vector2(-240,-70),1.0],["lantern",Vector2(240,-70),1.0]])
			for y in [-5,55,115]:
				for x in [-240,-145,145,240]: common.append(["cushion",Vector2(x,y),0.85])
		"lodge":
			common.append_array([["tea_table",Vector2(0,-95),1.15],["fireplace",Vector2(365,20),1.0],["cushion",Vector2(0,-145),1.1],["lantern",Vector2(-230,-65),1.0]])
			common.append_array([["tea_table",Vector2(-335,30),0.8],["tea_table",Vector2(335,100),0.8],["candle",Vector2(-335,5),0.7],["candle",Vector2(330,72),0.7],["candle",Vector2(-80,-125),0.75],["candle",Vector2(80,-125),0.75],["plant",Vector2(-315,105),0.65]])
			for y in [-5,60,120]:
				for x in [-235,-135,135,235]: common.append(["cushion",Vector2(x,y),0.95])
		"cottage":
			common.append_array([["bed",Vector2(-210,-15),1.25],["tea_table",Vector2(205,25),1.0],["cushion",Vector2(160,95),0.85],["fireplace",Vector2(165,-110),1.0],["crates",Vector2(-320,-25),0.85],["plant",Vector2(285,75),0.7]])
		"merchant":
			common.append_array([["tea_table",Vector2(-170,-25),1.1],["tea_table",Vector2(175,-25),1.1],["crates",Vector2(-265,65),1.0],["crates",Vector2(260,65),1.0],["crates",Vector2(-195,-85),0.8],["crates",Vector2(205,-85),0.8],["lantern",Vector2(0,-75),0.9]])
		"forge":
			common.append_array([["fireplace",Vector2(0,-105),1.5],["tea_table",Vector2(-220,15),1.2],["crates",Vector2(220,15),1.1],["crates",Vector2(300,-45),1.0],["crates",Vector2(-300,65),1.0],["lantern",Vector2(190,-80),1.1]])
	return common
