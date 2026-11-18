extends RefCounted
## Every battle permits turns 1–40, including both phases of turn 40.
const LIMIT := 40
const WARNING_TURN := 30

static func urgent(turn: int) -> bool:
	return turn >= WARNING_TURN

static func remaining(turn: int) -> int:
	return maxi(0, LIMIT - turn)

static func label(turn: int) -> String:
	return "剩余%d回合" % remaining(turn) if urgent(turn) else "第%d回合" % turn

static func exceeded(turn: int) -> bool:
	return turn > LIMIT

static func rule() -> String:
	return "战斗上限40回合，第40回合结束仍未完成目标则失败；第30回合起显示红色倒计时。"
