extends RefCounted
## Temporary Roan follows behind the formal party from turn two. All choices
## use ordinary movement, bow combat and the existing escort risk forecast.
const HOME=Vector2i(6,21)
static func applies(g,u:Dictionary)->bool:
	return g.stage_id==203 and str(u.get("id",""))=="roan" and u.get("side","")=="player" and u.get("neutral",false) and u.get("temporary",false)
static func distance(a:Vector2i,b:Vector2i)->int:return absi(a.x-b.x)+absi(a.y-b.y)
static func hurt(u:Dictionary)->bool:return int(u.hp)*2<int(u.max_hp)
static func rear_anchor(g,formation:Array,enemies:Array)->Vector2i:
	if formation.is_empty():return HOME
	var center=Vector2.ZERO
	for ally in formation:center+=Vector2(g.pos(ally))
	var anchor=Vector2i((center/formation.size()).round())
	if enemies.is_empty():return anchor
	var nearest=g.pos(enemies[0])
	for enemy in enemies:
		if distance(anchor,g.pos(enemy))<distance(anchor,nearest):nearest=g.pos(enemy)
	var away=anchor-nearest
	return anchor+(Vector2i(signi(away.x)*2,0) if absi(away.x)>absi(away.y) else Vector2i(0,signi(away.y)*2))
static func rear_cells(g,graph:Dictionary,formation:Array,enemies:Array)->Dictionary:
	var result={}
	if formation.is_empty():return result
	var front=999
	for ally in formation:
		for enemy in enemies:front=mini(front,distance(g.pos(ally),g.pos(enemy)))
	for cell in graph.costs:
		if not g.can_stop(g.find_unit("roan"),cell):continue
		var cover=999;var enemy_distance=999
		for ally in formation:cover=mini(cover,distance(cell,g.pos(ally)))
		for enemy in enemies:enemy_distance=mini(enemy_distance,distance(cell,g.pos(enemy)))
		if cover<=4 and (enemies.is_empty() or enemy_distance>=front+1):result[cell]=true
	return result
static func action(g,u:Dictionary,gather:bool=false)->Dictionary:
	var wait={"destination":g.pos(u),"target":""}
	if int(u.hp)<=0 or u.get("acted",false):return wait
	var retreat=hurt(u)
	if int(g.turn)<2 and not retreat:
		var guard=u.duplicate(true);guard.move=0
		return g.TacticalAI.action(g,guard,false)
	var formation=g.living("player").filter(func(a):return g.party.has(str(a.id)) and not a.get("neutral",false) and not a.get("temporary",false))
	var enemies=g.living("enemy");var graph=g.reachable(u)
	var rear=rear_cells(g,graph,formation,enemies)
	if not retreat and not gather and not rear.is_empty():
		var attack=g.RefugeeTactics.safe_attack(g,u,.5,rear)
		if not attack.is_empty():attack.reason="roan_rear_support";return attack
	var anchor=HOME if retreat else rear_anchor(g,formation,enemies)
	var best=g.pos(u);var score=INF
	var cells=graph.costs.keys();cells.sort_custom(func(a,b):return a.y<b.y if a.y!=b.y else a.x<b.x)
	for cell in cells:
		if not g.can_stop(u,cell):continue
		if not retreat and not rear.is_empty() and not rear.has(cell):continue
		var risk=g.RefugeeTactics.evaluate(g,u,cell)
		var value=float(risk.incoming)*100+float(risk.threats)*10+distance(cell,anchor)*3+float(graph.costs[cell])*.1
		if value<score:score=value;best=cell
	return {"destination":best,"target":"","reason":"roan_retreat" if retreat else "roan_follow"}
