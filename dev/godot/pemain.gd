extends RefCounted
## Tokoh pemain yang bisa dipilih. Tambah id baru di sini, lalu bake
## `assets/runtime/pemain/<id>.glb` ke `baked/pemain/<id>.glb`.
## Id kode: male, female. Label UI tetap bahasa Indonesia.

const DEFAULT := "male"
const IDS := ["male", "female"]
const LABEL := {
	male = "Laki-laki",
	female = "Perempuan",
}


static func id(value: Variant) -> String:
	var key := str(value)
	return key if key in IDS else DEFAULT


static func baked(value: Variant) -> String:
	return "res://baked/pemain/%s.glb" % id(value)
