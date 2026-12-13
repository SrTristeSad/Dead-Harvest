extends SceneTree
const SOCIAL=preload("res://game/social.gd")
const RESIDENT=preload("res://game/resident.gd")
const SURVIVAL=preload("res://game/survival.gd")

func _initialize() -> void:
	var s=SOCIAL.new()
	for id in ["farm","supply","clinic"]:
		s.residents[id]=s.fresh(id)
		s.residents[id].work=Vector3.ZERO
	assert(not s.residents.farm.help_farm)
	s.toggle_help("farm")
	assert(not s.residents.farm.help_farm)
	s.residents.farm.bond=45
	s.date_person("farm")
	s.marry("farm")
	s.toggle_help("farm")
	assert(s.residents.farm.help_farm)
	var saved: Dictionary=s.record()
	assert(saved.residents.farm.help_farm)
	s.toggle_help("farm")
	assert(not s.residents.farm.help_farm)
	assert(saved.residents.farm.help_farm)
	s.damage("farm",100,6000.0)
	assert(s.replace_due("farm",7440.0))
	assert(not s.residents.farm.help_farm and s.partner=="")
	assert(RESIDENT.flat(Vector3(1,6,2),Vector3(4,20,6))==Vector3(3,0,4))
	var farm=SURVIVAL.new()
	# A harvested plot cannot be harvested a second time; absent entries need no world.
	assert(not farm.harvest_plot({"kind":"greens"},"Clara"))
	farm.free()
	print("Resident 0.07: optional help, identity reset, save isolation and harvest guard passed")
	quit()
