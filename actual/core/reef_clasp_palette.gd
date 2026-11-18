extends RefCounted
## A map-only palette for the authored clasp carrier. Retain the approved
## source silhouette, alpha, pose frames and native pixel density exactly.
const UNIT_ID="F23_e4"
const PALETTES=[
	[Color8(46,25,49),Color8(51,24,43)],
	[Color8(82,42,101),Color8(111,36,65)],
	[Color8(133,65,143),Color8(173,53,84)],
	[Color8(192,120,173),Color8(216,108,133)],
	[Color8(217,175,202),Color8(229,163,181)],
]
static func applies(stage:int,actor:Dictionary)->bool:
	return stage==203 and actor.get("side","")=="enemy" and str(actor.get("id",""))==UNIT_ID and int(actor.get("class_id",0))==11

static func image(source:Image,art:Dictionary,spent:bool=false)->Image:
	var result=source.duplicate();result.convert(Image.FORMAT_RGBA8)
	var density=maxi(1,int(art.get("native_density",1)));var frame_width=int(art.frame_size[0]);var frame_height=int(art.frame_size[1])
	for y in range(result.get_height()):
		for x in range(result.get_width()):
			var color=result.get_pixel(x,y)
			if color.a<=0:continue
			var light=color.r*.299+color.g*.587+color.b*.114
			var shade=0 if light<.2 else 1 if light<.3 else 2 if light<.5 else 3 if light<.69 else 4
			# Two- to three-pixel patches, rather than per-pixel noise, remain
			# legible on phones. Apply in logical frame coordinates on all poses.
			var px=int((x%frame_width)/density);var py=int((y%frame_height)/density)
			var patch=int((int(px/2)*5+int(py/3)*3+int(px/2)*int(py/3))%7<3)
			var tinted:Color=PALETTES[shade][patch]
			if spent:tinted=tinted.darkened(.18)
			tinted.a=color.a;result.set_pixel(x,y,tinted)
	return result
