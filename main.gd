extends Node3D
var body=CharacterBody3D.new()
var model:Node3D
var anim:AnimationPlayer
var cam=Camera3D.new()
var arm=SpringArm3D.new()
var label=Label.new()
var knob=ColorRect.new()
var move_id=-1
var look_id=-1
var origin=Vector2.ZERO
var stick=Vector2.ZERO
var yaw=0.0
var pitch=-0.25
var jump=false
var times=[]
var buttons={}
var info=RichTextLabel.new()
var info_bg=ColorRect.new()
var close_b=Button.new()
var note=""
var air=false
var land_t=0.0
var off_t=0.0
var jump_buf=0.0
var skel:Skeleton3D
var fling=0.0
const SOLE={"mixamorig_LeftLeg":[Vector3(0.0422,0.4992,0.1196),Vector3(0.0168,0.4525,0.1530),Vector3(0.0400,0.4980,0.1390),Vector3(-0.0393,0.5091,-0.0017),Vector3(-0.0195,0.5048,-0.0638),Vector3(0.0187,0.5013,-0.0680),Vector3(0.0476,0.5005,-0.0530),Vector3(-0.0484,0.4935,0.0551)],"mixamorig_LeftFoot":[Vector3(-0.0365,0.0945,-0.0636),Vector3(-0.0386,0.1755,-0.0219),Vector3(0.0214,-0.0447,-0.0374),Vector3(0.0340,0.0031,-0.0131),Vector3(0.0044,-0.0404,-0.0479)],"mixamorig_LeftToeBase":[Vector3(-0.0265,0.0017,-0.0209),Vector3(0.0416,0.0324,0.0149),Vector3(-0.0474,0.0237,0.0201),Vector3(-0.0320,0.0528,0.0050),Vector3(-0.0228,0.0551,0.0037)],"mixamorig_RightLeg":[Vector3(0.0620,0.4979,0.0883),Vector3(0.0547,0.5079,0.0593),Vector3(-0.0097,0.4496,0.1556),Vector3(0.0195,0.5048,-0.0638),Vector3(-0.0186,0.5013,-0.0680),Vector3(-0.0400,0.4980,0.1388),Vector3(-0.0475,0.5005,-0.0531)],"mixamorig_RightFoot":[Vector3(-0.0155,0.0637,0.0186),Vector3(0.0107,0.0794,0.0145),Vector3(-0.0340,-0.0447,-0.0265),Vector3(0.0216,0.0751,-0.0059),Vector3(0.0172,0.0797,0.0062),Vector3(0.0046,-0.0100,-0.0507),Vector3(-0.0364,0.0031,0.0008),Vector3(-0.0222,-0.0404,-0.0427)],"mixamorig_RightToeBase":[Vector3(0.0510,-0.0199,-0.0459),Vector3(0.0337,0.0407,-0.0173),Vector3(-0.0399,0.0473,-0.0005),Vector3(-0.0508,0.0051,-0.0093),Vector3(-0.0099,0.0564,-0.0011),Vector3(0.0478,-0.0259,-0.0336)]}
var nat={"walk":1.0,"run":5.9}
func box(pos,size,col):
	var s=StaticBody3D.new();var m=MeshInstance3D.new();var c=CollisionShape3D.new()
	m.mesh=BoxMesh.new();m.mesh.size=size;var mat=StandardMaterial3D.new();mat.albedo_color=col;m.material_override=mat
	c.shape=BoxShape3D.new();c.shape.size=size;s.position=pos;s.add_child(m);s.add_child(c);add_child(s)
func _ready():
	box(Vector3(0,-.5,0),Vector3(200,1,200),Color(.35,.4,.35))
	for i in 12: box(Vector3(cos(i*.52)*12,1,sin(i*.52)*12),Vector3(1,2,1),Color(.6,.5,.4))
	var sun=DirectionalLight3D.new();sun.rotation=Vector3(-1,.6,0);sun.shadow_enabled=true;add_child(sun)
	var we=WorldEnvironment.new();we.environment=Environment.new();we.environment.background_mode=Environment.BG_COLOR
	we.environment.background_color=Color(.55,.7,.85);we.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;we.environment.ambient_light_color=Color(.5,.5,.55);add_child(we)
	var cs=CollisionShape3D.new();cs.shape=CapsuleShape3D.new();cs.shape.radius=.3;cs.shape.height=1.75;cs.position.y=.875;body.add_child(cs)
	model=load("res://c.glb").instantiate();body.add_child(model);add_child(body)
	anim=model.find_children("*","AnimationPlayer",true,false)[0]
	for n in ["idle","walk","run","fall"]: anim.get_animation(n).loop_mode=Animation.LOOP_LINEAR
	arm.spring_length=3.2;arm.margin=.2;arm.add_excluded_object(body.get_rid());arm.add_child(cam);add_child(arm)
	var ui=CanvasLayer.new();add_child(ui);label.position=Vector2(20,20);ui.add_child(label)
	knob.size=Vector2(60,60);knob.color=Color(1,1,1,.4);knob.visible=false;ui.add_child(knob)
	var sa=DisplayServer.get_display_safe_area();var k=get_viewport().get_visible_rect().size/Vector2(DisplayServer.window_get_size())
	var safe=Rect2(Vector2(sa.position)*k,Vector2(sa.size)*k).intersection(get_viewport().get_visible_rect())
	if safe.size.x<100: safe=get_viewport().get_visible_rect()
	label.position=safe.position+Vector2(20,20)
	var x=safe.end.x-180
	for n in [["JUMP",safe.end.y-180,150],["SAVE",safe.position.y+20,70],["SHARE",safe.position.y+100,70],["LICENSES",safe.position.y+180,70]]:
		var r=Button.new();r.text=n[0];r.position=Vector2(x,n[1]);r.size=Vector2(150,n[2]);r.mouse_filter=Control.MOUSE_FILTER_IGNORE;ui.add_child(r);buttons[n[0]]=r.get_rect()
	info_bg.color=Color(0,0,0,.92);info_bg.position=safe.position;info_bg.size=safe.size;info_bg.visible=false;info_bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;ui.add_child(info_bg)
	info.add_theme_font_size_override("normal_font_size",28);info.add_theme_color_override("default_color",Color.WHITE);info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	info.position=Vector2(20,20);info.size=safe.size-Vector2(220,40);info.mouse_filter=Control.MOUSE_FILTER_IGNORE;info.scroll_active=true;info_bg.add_child(info)
	close_b.text="CLOSE";close_b.position=Vector2(safe.size.x-180,20);close_b.size=Vector2(150,80);close_b.mouse_filter=Control.MOUSE_FILTER_IGNORE;info_bg.add_child(close_b)
	info.text=license_text()
	skel=model.find_children("*","Skeleton3D",true,false)[0]
	anim.mixer_applied.connect(ground_guard)
	anim.animation_finished.connect(anim_done)
	get_tree().quit_on_go_back=false
	anim.play("idle")
func sole_min():
	var low=INF
	for n in SOLE:
		var i=skel.find_bone(n)
		if i<0: return NAN
		var t=skel.global_transform*skel.get_bone_global_pose(i)
		for p in SOLE[n]: low=min(low,(t*p).y)
	return low-body.global_position.y
func ground_guard():
	model.position.y=0.0
	var low=sole_min()
	if not is_nan(low) and low<0: model.position.y=-low
func license_text():
	var t=FileAccess.get_file_as_string("res://ASSET_NOTICES.txt")
	t+="\n\n===== Godot Engine =====\n"+Engine.get_license_text()+"\n===== Third-party components =====\n"
	for c in Engine.get_copyright_info():
		t+="\n"+c.name+"\n"
		for p in c.parts: t+="  (c) "+", ".join(p.copyright)+"\n  License: "+p.license+"\n"
	var all=Engine.get_license_info()
	for k in all: t+="\n===== "+k+" =====\n"+all[k]+"\n"
	return t
func report(share):
	var r={"version":"0.1.4","time":Time.get_datetime_string_from_system(),"device":OS.get_model_name(),"os":OS.get_version(),"fps":Engine.get_frames_per_second(),"frames_ms":times}
	var f=FileAccess.open("user://report.json",FileAccess.WRITE)
	if f==null: note="SAVE FAILED";return
	f.store_string(JSON.stringify(r));f.close()
	note="SAVED" if JSON.parse_string(FileAccess.get_file_as_string("user://report.json")) is Dictionary else "SAVE FAILED"
	if share and Engine.has_singleton("AndroidRuntime"):
		var I=JavaClassWrapper.wrap("android.content.Intent");var i=I.Intent(I.ACTION_SEND)
		i.setType("text/plain");i.putExtra(I.EXTRA_TEXT,JSON.stringify(r))
		Engine.get_singleton("AndroidRuntime").getActivity().startActivity(I.createChooser(i,"Report"))
func close_licenses():
	info_bg.visible=false;fling=0.0;move_id=-1;look_id=-1
func press(p):
	if info_bg.visible:
		if Rect2(info_bg.position+close_b.position,close_b.size).has_point(p): close_licenses()
		return true
	for n in buttons:
		if buttons[n].has_point(p):
			if n=="JUMP": jump=true
			elif n=="LICENSES": info_bg.visible=true;fling=0.0;move_id=-1;look_id=-1;stick=Vector2.ZERO;jump=false
			else: report(n=="SHARE")
			return true
	return false
func _unhandled_input(e):
	if info_bg.visible:
		if e is InputEventScreenDrag:
			info.get_v_scroll_bar().value-=e.relative.y;fling=-e.velocity.y
		elif e is InputEventScreenTouch and e.pressed: fling=0.0;press(e.position)
		return
	var half=get_viewport().get_visible_rect().size.x/2
	if e is InputEventScreenTouch:
		if e.pressed and press(e.position): return
		if e.pressed and e.position.x<half and move_id<0: move_id=e.index;origin=e.position
		elif e.pressed and e.position.x>=half and look_id<0: look_id=e.index
		elif not e.pressed:
			if e.index==move_id: move_id=-1;stick=Vector2.ZERO
			if e.index==look_id: look_id=-1
	elif e is InputEventScreenDrag:
		if e.index==move_id: stick=((e.position-origin)/100).limit_length(1)
		elif e.index==look_id: yaw-=e.relative.x*.006;pitch=clamp(pitch-e.relative.y*.004,-1.0,.35)
func _notification(w):
	if w==NOTIFICATION_WM_GO_BACK_REQUEST:
		if info_bg.visible: close_licenses()
		else: get_tree().quit()
	if w==NOTIFICATION_APPLICATION_PAUSED or w==NOTIFICATION_APPLICATION_FOCUS_OUT: move_id=-1;look_id=-1;stick=Vector2.ZERO;jump=false;jump_buf=0.0
func _physics_process(d):
	var dir=Vector3(stick.x,0,stick.y).rotated(Vector3.UP,yaw)
	var mag=stick.length()
	var target=mag/.5*1.3 if mag<=.5 else lerpf(1.3,5.0,(mag-.5)/.5)
	var h=Vector2(body.velocity.x,body.velocity.z).move_toward(Vector2(dir.x,dir.z).normalized()*target,10.0*d)
	body.velocity.x=h.x;body.velocity.z=h.y
	if body.position.y<-10: body.position=Vector3(0,1,0);body.velocity=Vector3.ZERO
	# a press in the air is remembered for 0.15 s, then dropped (no double jump)
	jump_buf=.15 if jump else jump_buf-d
	var go=jump_buf>0 and body.is_on_floor()
	if go: jump_buf=0.0
	body.velocity.y=4.5 if go else body.velocity.y-9.8*d
	jump=false;body.move_and_slide()
	if dir.length()>.05: model.rotation.y=lerp_angle(model.rotation.y,atan2(dir.x,dir.z),10*d)
	var sp=Vector2(body.velocity.x,body.velocity.z).length()
	land_t-=d
	var grounded=body.is_on_floor()
	off_t=0.0 if grounded else off_t+d
	if go:
		air=true;land_t=0.0;play("unarmed_jump",.1,anim.get_animation("unarmed_jump").length/.55)
	elif not grounded and (air or off_t>.15):
		air=true
		if body.velocity.y<0: play("fall",.25,1.0)
	elif air and grounded:
		air=false;land_t=.2 if sp>.1 else .45
		play("land",.1,anim.get_animation("land").length/.45)
	elif grounded and land_t<=0:
		locomotion(sp)
	arm.position=body.position+Vector3(0,1.5,0);arm.rotation=Vector3(pitch,yaw,0)
func locomotion(sp):
	# assigned_animation keeps the name after a one-shot clip ends; current_animation does not
	var cur=anim.assigned_animation
	var n="idle" if sp<.1 else ("run" if sp>(2.3 if cur=="run" else 2.7) else "walk")
	var phase=-1.0
	if n!=cur and n in nat and cur in nat: phase=anim.current_animation_position/anim.current_animation_length
	play(n,.25,sp/nat[n] if n in nat else 1.0)
	if phase>=0: anim.seek(phase*anim.current_animation_length)
func anim_done(done):
	# one-shot clips must hand over in the same frame, or the name is empty for a tick
	if done=="land":
		land_t=0.0
		locomotion(Vector2(body.velocity.x,body.velocity.z).length())
	elif done=="unarmed_jump":
		play("fall",.25,1.0)
func play(n,blend,speed):
	if anim.current_animation!=n: anim.play(n,blend)
	anim.speed_scale=speed
func _process(d):
	if info_bg.visible and look_id<0 and abs(fling)>5:
		info.get_v_scroll_bar().value+=fling*d;fling=move_toward(fling,0.0,2500*d)
	knob.visible=move_id>=0;knob.position=origin+stick*100-Vector2(30,30)
	times.append(d*1000)
	if times.size()>900: times.pop_front()
	var s=times.duplicate();s.sort()
	var sum=0.0
	for x in s: sum+=x
	label.text="FPS %d | avg %.1f ms | p95 %.1f | p99 %.1f\n%s | %s" % [Engine.get_frames_per_second(),sum/s.size(),s[int(s.size()*.95)],s[int(s.size()*.99)],OS.get_model_name(),OS.get_version()]+"  "+note
