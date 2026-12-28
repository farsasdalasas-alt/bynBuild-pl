extends SceneTree
# standing, walking and running jumps; every locomotion transition
const INPUT={60:.5,120:1.0,180:0.0,360:-.5,540:-1.0,680:0.0} # frame: stick y
const JUMPS=[240,260,420,580] # 260 is a mid-air press and must be dropped
const WANT=["idle","walk","run","walk","idle",
	"unarmed_jump","fall","land","idle","walk",
	"unarmed_jump","fall","land","walk","run",
	"unarmed_jump","fall","land","run","walk","idle"]
var m
var f=0
var seen=[]
var lands=[]
var land_frames=0
var worst=0.0
var max_step=0.0
var last=0.0
var bad=[]
func _initialize():
	m=load("res://main.tscn").instantiate();root.add_child(m)
func _physics_process(_d):
	f+=1
	if INPUT.has(f): m.stick=Vector2(0,INPUT[f])
	if f in JUMPS: m.jump=true
	if m.anim==null or m.skel==null:
		if f>30: print("RESULT FAIL scene not ready");quit(1);return true
		return false
	var a=str(m.anim.current_animation)
	if seen.is_empty() or seen[-1]!=a:
		seen.append(a)
		print("frame ",f," -> '",a,"' speed ",m.body.velocity.length())
	if a=="land": land_frames+=1
	elif land_frames>0: lands.append(land_frames);land_frames=0
	var sp=Vector2(m.body.velocity.x,m.body.velocity.z).length()
	max_step=max(max_step,abs(sp-last));last=sp
	var low=m.sole_min()
	if is_nan(low):
		if not "bones missing" in bad: bad.append("bones missing")
	else: worst=min(worst,low)
	if f<780: return false
	if "" in seen: bad.append("empty animation name")
	if seen!=WANT: bad.append("states")
	if worst< -.01: bad.append("feet")
	if max_step>.2: bad.append("speed step")
	# standing land lasts about .45 s, moving land about .2 s
	if lands.size()!=3 or lands[0]<20 or lands[0]>32 or lands[1]<8 or lands[1]>18 or lands[2]<8 or lands[2]>18: bad.append("land length")
	print("STATES ",seen)
	print("LAND_FRAMES ",lands," WORST_SOLE_M ",worst," MAX_SPEED_STEP ",max_step)
	print("RESULT ","PASS" if bad.is_empty() else "FAIL "+str(bad))
	quit(0 if bad.is_empty() else 1)
	return true
