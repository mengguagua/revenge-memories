extends SceneTree
## Validate the runtime atlas (including the export paths), clock and direction
## against the three game definitions, independently from the review fixtures.
const Player=preload("res://core/map_skill_animation.gd")
const Vfx=preload("res://core/map_skill_vfx.gd")
var failures: Array[String]=[]
var pages=0
var regions=0
var map_actor_alpha={}

func check(ok:bool, reason:String):
	if not ok: failures.append(reason)

func _initialize():
	var db=Vfx.catalog()
	var definitions=Player.data().cases.duplicate()
	definitions.merge(Player.Healing.data().cases)
	definitions.merge(Player.Profession.data().cases)
	check(db.cases.size()==9 and definitions.size()==9,"MAP registry")
	for id in definitions:
		var art=db.cases[id]
		var sizes=[]
		for name in art.pages:
			var tex=load(db.root+name) as Texture2D
			check(tex!=null,"missing "+name)
			sizes.append(tex.get_size())
			pages+=1
		for track in art.tracks:
			var clip=art.tracks[track]
			var nonempty=false
			for r in clip.frames:
				if r.is_empty():continue
				nonempty=true
				var src=Rect2(r[1],r[2],r[3],r[4])
				check(src.has_area() and Rect2(Vector2.ZERO,sizes[int(r[0])]).encloses(src),id+" "+track+" out of bounds")
				regions+=1
			check(nonempty and clip.fps==60,id+" "+track+" invalid track")
		if art.has("actor"):
			var atlas=load(art.actor.path) as Texture2D
			check(atlas.get_width()==128*art.actor.columns and atlas.get_height()*art.actor.columns>=128*art.actor.frames,id+" actor dimensions")
			var player=Player.new(self)
			player.spec=definitions[id]
			for dx in [-1,1]:
				player.receipt={"key":id,"facing":[1,0],"male":false,"actor_unit":{"position":[2,5]},"center":[2+dx,5]}
				player.vfx.prepare(player)
				var ticks=art.actor.ticksLeft if dx<0 else art.actor.ticks
				check(player.vfx.mirror==(dx<0),id+" facing")
				check(player.vfx.pose(0)==0 and player.vfx.pose(player.spec.duration-1./60.)==0,id+" sword at both ends")
				check(player.vfx.pose(.28)!=0 and player.vfx.pose(.38)!=player.vfx.pose(.28),id+" chant and release")
				var last=-1
				for step in ticks:
					check(step[0]>last and step[1]>=0 and step[1]<art.actor.frames and player.vfx.pose(step[0]/60.)==step[1],id+" bad tick")
					last=step[0]
			# The hook bridge can be the only target; the caster must be
			# resting during the extra time needed for the terrain animation.
			player.receipt.opens_hook_bridge=true
			check(player.vfx.pose(player.duration())==0 and player.duration()>player.spec.duration,id+" bridge recovery")
			check(not definitions[id].actor.has("ticks"),id+" cached spec mutated")
	print("MAP_VFX ",pages," texture pages, ",regions," regions, failures=",failures)
	quit(0 if failures.is_empty() else 1)
