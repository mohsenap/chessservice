extends "user://foodscene/shared/RecipeFlow.gd"

const VOICE_WELCOME := "user://foodscene/nimroo/sound/welcome.mp3" # [warm] سلااام سرآشپز! 👋 به آشپزخونه خوش اومدی. امروز مهمونمون یه صبحونه‌ی داغ سفارش داده. [curious] می‌دونی با دو تا تخم مرغ و یه قاشق روغن چی می‌شه ساخت؟ [excited] یه نیمروی خوش‌رنگ، با زرده‌هایی مثل دو تا خورشید کوچولو! 🍳 اول مواد و وسایلمون رو جمع می‌کنیم، بعد می‌ریم سراغ اجاق. آخرش هم خودت صبحونه رو می‌بری سر میز مهمون. پیش‌بندت بسته‌ست؟ آماده‌ای؟ [smiling] بزن بریم!
const VOICE_EGG := "user://foodscene/nimroo/sound/egg.mp3" # [playful] درِ یخچال رو باز کن. 🥚 دو تا تخم مرغ از شونه بردار. آروم، که پوسته‌شون سالم بمونه!
const VOICE_OIL := "user://foodscene/nimroo/sound/oil.mp3" # [bright] حالا بطری روغن رو بردار. ✨ برای نیمروی امروز فقط یه قاشق چای‌خوری لازم داریم.
const VOICE_SALT := "user://foodscene/nimroo/sound/salt.mp3" # [playful] نمکدون کجاست؟ 🧂 آها، همون‌جاست! برش دار، بعداً یه کوچولو نمک می‌پاشیم.
const VOICE_FRYINGPAN := "user://foodscene/sharedsounds/fryingpan.mp3" # [confident] نوبت ماهیتابه‌ست! 🍳 دسته‌ش رو بگیر و از توی کابینت بردارش.
const VOICE_SPATULA := "user://foodscene/nimroo/sound/spatula.mp3" # [warm] کفگیر رو هم بردار. ✨ تیغه‌ی پهنش کمک می‌کنه زرده‌هامون سالم به بشقاب برسن.
const VOICE_PICKUP_PLATE := "user://foodscene/nimroo/sound/pickup_plate.mp3" # [bright] یه بشقاب بردار. 🍽️ دو تا خورشید کوچولومون قراره اینجا بشینن!
const VOICE_BREAD := "user://foodscene/nimroo/sound/bread.mp3" # [warm] بوی نون رو حس می‌کنی؟ 🥖 یه تکه نون از جعبه بردار تا کنار نیمرو بذاریم.
const VOICE_DELIVER := "user://foodscene/sharedsounds/deliver.mp3" # [encouraging] آفرین! 👏 حالا بذارش روی میز کار.
const VOICE_DELIVER_EGGS := "user://foodscene/nimroo/sound/deliver_eggs.mp3" # [gentle] عالیه! 🥚 حالا هر دو تا رو آروم، کنار هم روی میز بذار.
const VOICE_IGNITE := "user://foodscene/nimroo/sound/ignite.mp3" # [focused] وسایل آماده‌ست. 🔥 حالا شعله رو روشن کن تا پخت رو شروع کنیم.
const VOICE_HEAT_OIL := "user://foodscene/nimroo/sound/heat_oil.mp3" # [guiding] ماهیتابه رو بذار روی شعله. 🥄 یه قاشق چای‌خوری روغن توش بریز تا گرم بشه.
const VOICE_CRACK_AND_SEASON := "user://foodscene/nimroo/sound/crack_and_season.mp3" # [quietly] حالا... تَق! 🥚 تخم مرغ‌ها رو یکی‌یکی توی تابه بشکن. زرده‌ها سالم بمونن! یه ذره هم نمک بپاش.
const VOICE_FRY := "user://foodscene/nimroo/sound/fry.mp3" # [curious] خوب نگاه کن! 👀 سفیده‌ها دارن از شفاف به سفید تغییر رنگ می‌دن. بذار خودشون رو بگیرن.
const VOICE_EXTINGUISH := "user://foodscene/nimroo/sound/extinguish.mp3" # [confident] سفیده‌ها بستن. 🔥 همین حالا شعله رو خاموش کن.
const VOICE_PLATE := "user://foodscene/nimroo/sound/plate.mp3" # [gentle] کفگیر رو آروم زیر نیمرو سُر بده... 🍳 حالا بلندش کن و توی بشقاب بذار. چه زرده‌های خوش‌رنگی!
const VOICE_BRING_CART := "user://foodscene/sharedsounds/bring_cart.mp3" # [bright] چرخ سرو رو بیار کنار میز. 🛎️ سفارش مهمون آماده‌ی حرکته!
const VOICE_PUSH_CART := "user://foodscene/sharedsounds/push_cart.mp3" # [excited] راه بیفتیم، سرآشپز! 🛎️ چرخ رو تا کنار میز مهمون ببر.
const VOICE_FINISHED := "user://foodscene/nimroo/sound/finished.mp3" # [delighted] وااای، چه صبحونه‌ای! 🎉 از شونه‌ی تخم مرغ تا میز مهمون، همه‌ش کار خودت بود. [excited] آفرین سرآشپز! نوش جان!
const STEP_VOICES := {
	"Egg": VOICE_EGG,
	"Oil": VOICE_OIL,
	"Salt": VOICE_SALT,
	"FryingPan": VOICE_FRYINGPAN,
	"Spatula": VOICE_SPATULA,
	"Plate": VOICE_PICKUP_PLATE,

	"Bread": VOICE_BREAD,
	"ignite": VOICE_IGNITE,
	"heat_oil": VOICE_HEAT_OIL,
	"crack_and_season": VOICE_CRACK_AND_SEASON,
	"fry": VOICE_FRY,
	"extinguish": VOICE_EXTINGUISH,
	"plate": VOICE_PLATE,

	"bring_cart": VOICE_BRING_CART,

	"push_cart": VOICE_PUSH_CART,

}
func voice_for(cue: String) -> AudioStream:
	match cue:
		"welcome": return ModelLibrary.voice(VOICE_WELCOME)
		"finished": return ModelLibrary.voice(VOICE_FINISHED)
		"deliver": return ModelLibrary.voice(VOICE_DELIVER)
		"deliver_eggs": return ModelLibrary.voice(VOICE_DELIVER_EGGS)
	return ModelLibrary.voice(STEP_VOICES.get(cue,""))

func interaction_point() -> Vector3:
	match steps[step].Action:
		"ignite", "extinguish": return service.dial.global_position
		"heat_oil": return picked.FryingPan.node.global_position
		"crack_and_season": return eggs[0].node.global_position
		"fry": return BURNER
		"plate": return picked.Spatula.node.global_position
		"load_cart", "deliver_table": return picked.Plate.node.global_position
		"bring_cart", "push_cart": return service.cart.global_position + Vector3.UP*.85
	return BURNER

func cook(action: String) -> void:
	if action in ["bring_cart","load_cart","push_cart","deliver_table"]:
		await super.cook(action)
		if action == "load_cart":
			var cart: Node3D = service.cart
			await transfer(picked.Bread,cart.to_global(Vector3(.28,.841,0)),"چرخ سرو",cart)
		elif action == "deliver_table":
			var table: Node3D = service.tables[int(steps[step].TableSeats)]
			await transfer(picked.Bread,table.to_global(Vector3(0,.761,-.25)),"میز مهمان",table)
			await visit(table.global_position+Vector3(.80,1.40,.65),picked.Plate.node.global_position,55.)
		return
	var above := BURNER + Vector3.UP*.17
	var pan: Node3D = picked.FryingPan.node
	var plate: Node3D = picked.Plate.node
	var pan_eye := BURNER + Vector3(-.23,.37,.16)
	var pan_focus := BURNER + Vector3(.035,.045,0)
	if action in ["heat_oil","crack_and_season","fry","plate"]:
		if action == "heat_oil":
			await visit(BURNER + Vector3(-.46,.56,.23),BURNER + Vector3(.10,.22,0),55.)
		else:
			await visit(pan_eye,pan_focus,48.)
	match action:
		"ignite", "extinguish":
			var control: Vector3 = service.dial.global_position
			await visit(control + Vector3(-.52,.30,.15),control,50.)
			game_audio.effect("burner" if action == "ignite" else "click")
			await slide(service.dial,"rotation:z",1.15 if action == "ignite" else 0.,.45)
			service.burner.visible = action == "ignite"
			if action == "extinguish": frying_active = false
			await visit(BURNER + Vector3(-.32,.28,.18),BURNER,48.)
			await get_tree().create_timer(.75).timeout
		"heat_oil":
			# The bowl is 9.6 cm along local -X and the grip points along +X.
			await slide(pan,"rotation:y",PI,.45)
			await transfer(picked.FryingPan,BURNER + Vector3(-.096,0,0),"اجاق")
			game_audio.say("pan_down")
			var bottle: Node3D = picked.Oil.node
			var mouth := Vector3.UP * .29
			var tilt := -1.95
			var landing := BURNER + Vector3.UP * .028
			var spout := landing + Vector3.UP * .125
			var bottle_base := spout - mouth.rotated(Vector3.BACK,tilt)
			await transfer(picked.Oil,bottle_base,"روی تابه")
			await visit(BURNER + Vector3(-.48,.46,.54),spout,52.)
			var cap := bottle.find_child("Screw cap*",true,false) as Node3D
			if cap: cap.hide()
			game_audio.say("pour")
			await slide(bottle,"rotation:z",tilt,.65)
			var film := MeshInstance3D.new()
			var disk := CylinderMesh.new()
			disk.top_radius = .084
			disk.bottom_radius = .084
			disk.height = .002
			var oil := StandardMaterial3D.new()
			oil.albedo_color = COOKING_OIL
			oil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			oil.roughness = .18
			disk.material = oil
			film.mesh = disk
			pan.add_child(film)
			film.global_position = BURNER + Vector3.UP*.028
			film.scale = Vector3(.12,1,.12)
			var stream := MeshInstance3D.new()
			var liquid := CylinderMesh.new()
			liquid.top_radius = .004
			liquid.bottom_radius = .005
			liquid.height = spout.distance_to(landing)
			liquid.material = oil
			stream.mesh = liquid
			add_child(stream)
			stream.global_position = (spout + landing)*.5
			game_audio.effect("pour")
			frying_active = service.burner.visible
			await slide(film,"scale",Vector3.ONE,1.2)
			stream.queue_free()
			await slide(bottle,"rotation:z",0.,.4)
			if cap: cap.show()
			await transfer(picked.Oil,picked.Oil.desk,"میز کار")
		"crack_and_season":
			for i in eggs.size():
				await transfer(eggs[i],above,"روی تابه")
				await slide(eggs[i].node,"position:y",BURNER.y+.045,.15)
				game_audio.effect("crack")
				eggs[i].node.hide()
				inventory.move(eggs[i],pan,"مصرف شده")
				var egg := inventory.stock("Prepared/FriedEgg",pan,Vector3.ZERO,"تابه")
				egg.available = false
				egg.node.global_position = BURNER + Vector3(0,.033,(i-.5)*.095)
				egg.node.rotation.y = .35 if i == 0 else -.6
				egg.node.scale = Vector3(.77,.85,.75)
				var white := egg.node.find_child("Fried white",true,false) as MeshInstance3D
				var finish := StandardMaterial3D.new()
				finish.albedo_color = Color(.78,.77,.64)
				finish.roughness = .34
				white.set_surface_override_material(0,finish)
				egg.white_finish = finish
				fried.append(egg)
			await transfer(picked.Salt,above+Vector3(.07,.12,0),"روی تابه")
			await visit(BURNER + Vector3(-.22,.44,.32),BURNER + Vector3(0,.12,0),50.)
			for shake in 3:
				game_audio.effect("shake")
				await slide(picked.Salt.node,"rotation:z",2.6,.13)
				var shaker: Node3D = picked.Salt.node
				var egg_center: Vector3 = fried[shake % fried.size()].node.global_position
				await pour_ingredient("Salt",shaker.to_global(Vector3.UP*.139),egg_center+Vector3.UP*.009,.36)
				await slide(picked.Salt.node,"rotation:z",1.9,.13)
			await slide(picked.Salt.node,"rotation:z",0.,.2)
			await transfer(picked.Salt,picked.Salt.desk,"میز کار")
		"fry":
			var setting := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			for egg in fried:
				setting.tween_property(egg.node,"scale",Vector3.ONE,2.4)
				setting.tween_property(egg.white_finish,"albedo_color",Color(.98,.96,.88),2.4)
			await setting.finished
		"plate":
			var spatula: Node3D = picked.Spatula.node
			var blade := spatula.find_child("Turner head",true,false) as MeshInstance3D
			var bounds := blade.get_aabb()
			var surface := bounds.get_center()
			surface.y = bounds.end.y
			var contact := blade.to_global(surface) - spatula.global_position
			var withdraw := Vector3(-contact.x,0,-contact.z).normalized()*.115
			for i in fried.size():
				var egg := fried[i]
				await visit(pan_eye,pan_focus,48.)
				var under: Vector3 = egg.node.global_position - contact
				await transfer(picked.Spatula,under + withdraw,"تابه")
				await slide(spatula,"global_position",under,.38)
				inventory.move(egg,spatula,"تیغهٔ کفگیر")
				var landing := plate.to_global(Vector3(0,.026,(i-.5)*.10))
				await transfer(picked.Spatula,landing - contact,"بشقاب")
				inventory.move(egg,plate,"بشقاب")
				await slide(spatula,"global_position",spatula.global_position + withdraw,.38)
			await transfer(picked.Spatula,picked.Spatula.desk,"میز کار")
