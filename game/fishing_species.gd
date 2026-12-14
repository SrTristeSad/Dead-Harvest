extends RefCounted
## Gameplay balance, not a biological model. No randomized catch failures.
## The same profile controls the reaction window and cosmetic struggle.
const DEFAULT := {"label":"Peixe","window":3.0,"strength":1.0,"tempo":1.0}
const PROFILES := {
	"Tetra":{"label":"Tetra","window":2.2,"strength":0.78,"tempo":1.35},
	"ArmoredCatfish":{"label":"Cascudo","window":4.0,"strength":1.08,"tempo":0.76},
	"Koi":{"label":"Koi","window":3.1,"strength":1.22,"tempo":0.92},
	"Goldfish":{"label":"Peixe-dourado","window":3.8,"strength":0.82,"tempo":0.88},
	"Betta":{"label":"Betta","window":2.5,"strength":0.90,"tempo":1.24},
	"FlowerHorn":{"label":"Flowerhorn","window":2.8,"strength":1.35,"tempo":1.12}
}

static func profile(species: String) -> Dictionary:
	var data: Dictionary=PROFILES.get(species,DEFAULT)
	return data.duplicate()
