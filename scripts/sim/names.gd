class_name Names
## Names for mortals. Plain, rustic and slightly old-fashioned: people who
## have no idea what is about to happen to them.

const GIVEN := [
	"Agnes", "Alfred", "Bartholomew", "Beatrix", "Bertha", "Clement", "Cuthbert", "Cyril",
	"Delphine", "Dorcas", "Dulcie", "Ebenezer", "Edmund", "Elsie", "Fenwick", "Fergus",
	"Florence", "Gertrude", "Gideon", "Godfrey", "Hamish", "Hester", "Hortense", "Ida",
	"Ignatius", "Isolde", "Jasper", "Jemima", "Kezia", "Kit", "Lemuel", "Lettice",
	"Mabel", "Mordecai", "Ned", "Nell", "Obadiah", "Oswin", "Perpetua", "Prudence",
	"Quentin", "Rosalind", "Rufus", "Seraphina", "Silas", "Tabitha", "Thaddeus", "Ulric",
	"Ursula", "Violet", "Wat", "Wilfred", "Winifred", "Ysolde", "Zebedee", "Bram",
	"Hilda", "Osric", "Peg", "Tobias",
]


static func pick(rng: RandomNumberGenerator) -> String:
	return GIVEN[rng.randi_range(0, GIVEN.size() - 1)]
