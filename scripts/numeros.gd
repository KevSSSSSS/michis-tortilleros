class_name Numeros
## Escribe cantidades grandes en español: 12 500, 3.4 millones, 1.2 cuatrillones.

const ESCALAS := {
	1e24: ["cuatrillón", "cuatrillones"],
	1e21: ["mil trillones", "mil trillones"],
	1e18: ["trillón", "trillones"],
	1e15: ["mil billones", "mil billones"],
	1e12: ["billón", "billones"],
	1e9: ["mil millones", "mil millones"],
	1e6: ["millón", "millones"],
}


static func texto(n: float) -> String:
	for escala: float in ESCALAS:
		if n >= escala:
			var corto := "%.1f" % (floorf(n / escala * 10.0) / 10.0)
			corto = corto.trim_suffix(".0")
			return "%s %s" % [corto, ESCALAS[escala][0 if corto == "1" else 1]]
	var entero := str(int(n))
	return entero if n < 10000.0 else entero.left(-3) + " " + entero.right(3)


static func dinero(n: float) -> String:
	return "$" + texto(n)


## Como dinero(), pero con centavos en cantidades chicas.
static func precio(n: float) -> String:
	return ("$%.2f" % n).trim_suffix(".00") if n < 100.0 else dinero(n)
