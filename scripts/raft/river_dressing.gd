class_name RiverDressing
extends RefCounted
## What the raft trips put along the Merced, in every Valley area it runs
## through: what stands in the river (RiverSnag), the rental stand at Curry
## Village (RaftStand) and the landing at Sentinel Beach (RaftLanding).
## StoryContent.attach calls [method dress] when an area is first set up.

## Off for a "before" picture.
static var enabled := true


static func dress(region: Region) -> void:
	if not enabled or region.indoors or region.entities == null or not ValleyAtlas.has(region.region_id):
		return
	var corner := ValleyAtlas.pos(region.region_id)
	for snag in River.all_snags():
		var middle := (snag.at + snag.to) * 0.5
		if River.home_of(middle) != region.region_id:
			continue
		var node := RiverSnag.new(snag)
		# a rock stands on its waterline, like the areas' own
		node.position = (middle + Vector2(0, 3) if snag.kind == River.Kind.ROCK else snag.at) - corner
		region.entities.add_child(node)
	if region.region_id == RaftStand.REGION:
		RaftStand.put_up(region)
	if region.region_id == RaftLanding.REGION:
		RaftLanding.put_up(region)
