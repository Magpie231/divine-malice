class_name Names
## Names for mortals: the island's own naming, African-inspired but
## invented for this fictional culture rather than taken wholesale from one
## real language. Two or three open syllables, soft consonants and nasal
## clusters (mb, nd, ng, nk), mostly ending in a vowel. Plain everyday
## names: no gods, heroes or famous people. These are people who have no
## idea what is about to happen to them.

const GIVEN := [
	"Abeko", "Adenu", "Akwa", "Amali", "Ayobe", "Bamike", "Basu", "Bekwi",
	"Bolani", "Chabo", "Chidu", "Chiwa", "Dabesi", "Dakimu", "Delu", "Doyo",
	"Dumani", "Ebeke", "Efoma", "Ekwo", "Elamu", "Enyo", "Fala", "Femu",
	"Folu", "Gamba", "Ikano", "Ileya", "Imbe", "Isoka", "Itubo", "Jabu",
	"Jelani", "Kafo", "Kamu", "Kasole", "Keza", "Kibwe", "Kofo", "Kunle",
	"Lamide", "Lindu", "Lowe", "Lubo", "Mabela", "Makwe", "Malu", "Mbali",
	"Mosi", "Mudo", "Ndali", "Ndeko", "Ngozi", "Nkemi", "Nomsa", "Nyeko",
	"Odame", "Ojo", "Okana", "Olu", "Sabo", "Sefa", "Sekai", "Sowe",
	"Tamu", "Tendai", "Thabo", "Tiwa", "Tobi", "Tuma", "Uche", "Udo",
	"Umeko", "Wanjo", "Wole", "Yaro", "Yemi", "Zandi", "Zola", "Nankwe",
]


## Names for the villages the good gods' faithful found away from home.
const VILLAGES := [
	"Ndolu", "Kambesi", "Ayowa", "Lindeko", "Sabeni", "Efunde", "Tolimbe",
	"Wazumi", "Ikembe", "Nyandu", "Odalwe", "Bemasi",
]


## The first village name not in [param taken]; after the list runs out,
## a numbered one.
static func village(taken: Array) -> String:
	for name: String in VILLAGES:
		if not taken.has(name):
			return name
	var k := 2
	while taken.has("%s %d" % [VILLAGES[0], k]):
		k += 1
	return "%s %d" % [VILLAGES[0], k]


static func pick(rng: RandomNumberGenerator) -> String:
	return GIVEN[rng.randi_range(0, GIVEN.size() - 1)]
