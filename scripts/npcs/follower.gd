class_name Follower
extends Npc
## A party member who walks behind `leader`, along the leader's footsteps (like in RPG Maker).
## Levels add one when Game.flags["maria_follows"] is true (see Follower.add_maria).
## She has no collision and never blocks anyone. Set `following` to false to stop her
## (for example to use walk_to in a cutscene), and back to true to carry on.

const GAP := 22.0     # How far behind the leader she walks, along the path
const SPEED := 170.0  # A little faster than running, so she keeps up
const FAR := 120.0    # Further behind than this, she hurries
## Followers are in this group; E (talk_party) talks to the one following the player.
const PARTY_GROUP := "party"

var leader: Actor
var following := true
## Dialogue key she says when the player talks to her.
var talk_key := "maria_follow"
var _trail: Array[Vector2] = []


## Makes Maria and adds her to `level`, just behind `player`. Returns null (and adds
## nothing) if Maria hasn't joined yet.
static func add_maria(level: Node, player: Actor) -> Follower:
	if not Game.flags.get("maria_follows", false):
		return null
	var f := maria()
	f.leader = player
	level.add_child(f)
	f.place_behind()
	return f


static func maria() -> Follower:
	var f := Follower.new()
	f.dress_color = Color("#6d9bd8")
	f.hair_color = Color("#c9a26a")
	return f


func _ready() -> void:
	add_to_group(PARTY_GROUP)
	collision_layer = 0
	collision_mask = 0
	var talk := Interactable.new("follower", Rect2(-14, -30, 28, 34))
	talk.interacted.connect(_on_talk)
	add_child(talk)


## Puts her right behind the leader (when a level starts or the area changes).
func place_behind() -> void:
	position = leader.position - leader.facing * GAP
	facing = leader.facing
	_trail = [position, leader.position]


## Starts following from where she stands now (she walks up to the leader first).
func start_following() -> void:
	following = true
	_trail = [position, leader.position]


func _physics_process(delta: float) -> void:
	if not following or leader == null:
		return
	var lp := leader.position
	if _trail.is_empty() or _trail.back().distance_to(lp) > 2.0:
		_trail.append(lp)
	# Find the point GAP behind the leader along the trail, and forget older footsteps.
	var target: Vector2 = _trail[0]
	var left := GAP
	var p := lp
	for k in range(_trail.size() - 1, -1, -1):
		var q: Vector2 = _trail[k]
		var seg := p.distance_to(q)
		if seg >= left:
			target = p.move_toward(q, left)
			if k > 0:
				_trail = _trail.slice(k)
			break
		left -= seg
		p = q
	var to := target - position
	var dist := to.length()
	var step := minf(dist, SPEED * (3.0 if dist > FAR else 1.0) * delta)
	if step > 0.3:
		position += to / dist * step
		facing = dir_to_facing(to)
		moving = true
	else:
		moving = false


## Maria and the leader turn to face each other (before a conversation).
func face_leader() -> void:
	facing = dir_to_facing(leader.position - position)
	leader.facing = dir_to_facing(position - leader.position)


## Talked to with E (from anywhere): they turn to each other, then she says talk_key.
func talk() -> void:
	face_leader()
	await Game.say(talk_key)


func _on_talk(_id: String) -> void:
	var was := facing
	facing = dir_to_facing(leader.position - position)
	await Game.say(talk_key)
	if not following:
		facing = was  # Back to what she was doing
