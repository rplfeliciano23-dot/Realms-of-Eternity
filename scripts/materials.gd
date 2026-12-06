class_name Materials
extends RefCounted
## Materiais coletáveis (Marco 4 — coleta e inventário).
## Lógica pura, sem nós: os mapas e o GameState usam-na para nomes,
## cores e descrições. Os materiais foram escolhidos para alimentar a
## fabricação do próximo item do Marco 4 (combinação livre de
## componentes, secção 6 do documento de visão: pedra+madeira,
## madeira+metal, metal+couro...): Madeira e Pedra são a base das
## ferramentas, Ferro é o metal, Ervas e Cogumelo são da floresta e o
## Cristal guarda a luz da lua.
##
## Regras da coleta (documentadas aqui e no README):
## - Cada coleta rende 1 a 2 unidades do material do nó.
## - Cada nó aguenta 3 coletas e depois esgota.
## - Um nó esgotado volta a crescer 6 horas de jogo depois de esgotar.
## - O inventário tem capacidade total de 50 unidades.

const WOOD := "madeira"
const STONE := "pedra"
const IRON := "ferro"
const HERBS := "ervas"
const MUSHROOM := "cogumelo"
const CRYSTAL := "cristal"

const DEFS := {
	WOOD: {
		"name": "Madeira",
		"color": Color("#8a6a3a"),
		"description": "Madeira resistente das árvores. Serve para cabos, arcos e construções.",
	},
	STONE: {
		"name": "Pedra",
		"color": Color("#8a8a8a"),
		"description": "Pedra sólida das pedreiras. Base de ferramentas e construções.",
	},
	IRON: {
		"name": "Ferro",
		"color": Color("#c07a3a"),
		"description": "Metal bruto dos veios. Com madeira ou couro, vira ferramentas e armas.",
	},
	HERBS: {
		"name": "Ervas",
		"color": Color("#6aa84f"),
		"description": "Ervas medicinais e aromáticas, colhidas nos jardins e nas clareiras.",
	},
	MUSHROOM: {
		"name": "Cogumelo",
		"color": Color("#b04a3a"),
		"description": "Cogumelos da floresta. Alguns alimentam, outros curam — e outros nem tanto.",
	},
	CRYSTAL: {
		"name": "Cristal",
		"color": Color("#6ac8d8"),
		"description": "Cristal que brilha com luz própria. Os elfos dizem que guarda a luz da lua.",
	},
}

const ALL: Array[String] = [WOOD, STONE, IRON, HERBS, MUSHROOM, CRYSTAL]

# Ficheiro de arte de cada material (assets/art/ — ver
# docs/visual_identity.md). Os ids dos materiais são em português e
# os ficheiros em inglês, por isso o mapa vive aqui e não espalhado.
const ART_FILES := {
	WOOD: "node_wood.png",
	STONE: "node_stone.png",
	IRON: "node_iron.png",
	HERBS: "node_herbs.png",
	MUSHROOM: "node_mushroom.png",
	CRYSTAL: "node_crystal.png",
}

static func art_file(material_id: String) -> String:
	return String(ART_FILES.get(material_id, ""))

static func display_name(material_id: String) -> String:
	var def: Dictionary = DEFS.get(material_id, {})
	return String(def.get("name", material_id))

static func color_of(material_id: String) -> Color:
	var def: Dictionary = DEFS.get(material_id, {})
	return def.get("color", Color("#f2eee5"))

static func description_of(material_id: String) -> String:
	var def: Dictionary = DEFS.get(material_id, {})
	return String(def.get("description", ""))
