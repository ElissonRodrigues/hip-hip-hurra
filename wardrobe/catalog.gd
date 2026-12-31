class_name Catalog
## Tudo o que dá para escolher no estilo.
## Uma opção nova = uma linha aqui e os arquivos na pasta dela.

const GENDERS: Array[String] = ["male", "female"]
const DEFAULT := "default"  # a roupa que já vem no body.fbx
# Como cada personagem vem, para quem só aparece de coadjuvante.
const PLAIN_LOOK := {
	outfit = DEFAULT,
	costume = "none",
	hairstyle = "original",
	hair_color = "natural",
	makeup = "none",
	jewelry = "none",
	accessory = "none",
}
# Primeira opção = a que vale quando nada foi escolhido. Roupas e cabelos têm uma pasta por opção.
const OUTFITS := {
	"male":
	{
		DEFAULT: "Casual",
		"football_kit": "Jogador",
		"suit": "Terno",
		"doctor": "Médico",
		"tracksuit": "Agasalho"
	},
	"female":
	{
		DEFAULT: "Casual",
		"dress_shirt": "Social",
		"suit": "Terno",
		"doctor": "Médica",
		"blazer": "Blazer"
	},
}
const HAIRSTYLES := {
	"male":
	{
		"original": "Ondulado",
		"short": "Curto",
		"straight": "Liso",
		"afro": "Black power",
		"dreads": "Dreads",
		"shaved": "Raspado"
	},
	"female":
	{
		"original": "Rabo de cavalo",
		"bob": "Chanel",
		"long": "Longo liso",
		"wavy": "Longo ondulado",
		"curly": "Cacheado",
		"coily": "Crespo"
	},
}
const HAIR_COLORS := {
	"natural": "Natural",
	"black": "Preto",
	"brown": "Castanho",
	"blonde": "Loiro",
	"red": "Ruivo",
	"pink": "Rosa",
	"blue": "Azul",
	"purple": "Roxo",
}
const HAIR_TINTS := {
	"black": Color(0.09, 0.08, 0.09),
	"brown": Color(0.32, 0.19, 0.12),
	"blonde": Color(0.82, 0.64, 0.38),
	"red": Color(0.62, 0.24, 0.1),
	"pink": Color(0.95, 0.4, 0.65),
	"blue": Color(0.2, 0.42, 0.9),
	"purple": Color(0.5, 0.26, 0.75),
}
const MAKEUPS := {
	"none": "Sem maquiagem",
	"natural": "Natural",
	"party": "Festa",
	"pink": "Rosa",
	"fan": "Torcida",
	"kitten": "Gatinho",
}
const JEWELRY := {
	"none": "Sem joias",
	"earrings": "Brincos",
	"hoops": "Argolas",
	"necklace": "Colar",
	"set": "Brincos e colar"
}
const ACCESSORIES := {"none": "Nenhum", "glasses": "Óculos", "crown": "Coroa", "flowers": "Flores"}
const COSTUMES := {
	"none": "Sem fantasia",
	"fairy": "Fada",
	"unicorn": "Unicórnio",
	"bear": "Urso",
	"bee": "Abelha",
	"cow": "Vaquinha",
	"dinosaur": "Dinossauro",
	"shark": "Tubarão",
	"panda": "Panda",
	"rabbit": "Coelho",
	"donkey": "Burro",
	"butterfly": "Borboleta",
	"coxinha": "Coxinha",
}
# Toda fantasia cobre o corpo inteiro. As de pelúcia têm capuz.
const FAIRY_COLOR := Color(0.8, 0.3, 0.52)
const PLUSH_COLORS := {
	"unicorn": Color(0.8, 0.76, 0.84),
	"bear": Color(0.42, 0.24, 0.12),
	"bee": Color(0.98, 0.72, 0.08),
	"cow": Color(0.88, 0.86, 0.83),
	"dinosaur": Color(0.22, 0.55, 0.2),
	"shark": Color(0.28, 0.42, 0.55),
	"panda": Color(0.88, 0.87, 0.85),
	"rabbit": Color(0.68, 0.6, 0.58),
	"donkey": Color(0.42, 0.4, 0.42),
	"butterfly": Color(0.12, 0.09, 0.14),
	"coxinha": Color(0.93, 0.87, 0.74),  # só braços e pernas; a gota é frita
}
# Desenho da pelúcia: listras com esta largura em metros, manchas, barriga ou braços e pernas.
const PLUSH_PATTERNS := {
	"bee": {stripe_width = 0.085, second_color = Color(0.05, 0.04, 0.04)},
	"cow": {has_patches = true, second_color = Color(0.05, 0.045, 0.045)},
	"shark": {has_belly = true, second_color = Color(0.9, 0.92, 0.93)},
	"panda": {has_limbs = true, second_color = Color(0.05, 0.03, 0.03)},
}
# Brilho médio do cabelo em cada head.png, para a tinta sair na cor certa.
const HAIR_BRIGHTNESS := {
	"male":
	{
		"original": 0.166,
		"afro": 0.104,
		"straight": 0.119,
		"dreads": 0.077,
		"short": 0.112,
		"shaved": 0.0
	},
	"female":
	{"original": 0.389, "bob": 0.086, "long": 0.139, "wavy": 0.251, "coily": 0.11, "curly": 0.633}
}
