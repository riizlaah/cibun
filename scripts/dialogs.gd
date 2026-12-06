class_name Dialogs
extends RefCounted

## Semua teks dialog diambil dari DIALOG.txt di root proyek.
## Tiap baris berupa Dictionary:
##   {"text": "...", "vo": "res://..."}   -> dialog biasa + voice over
##   {"speaker": "Cibun", "text": "..."}  -> dialog dengan nama pembicara
##   {"narration": "..."}                 -> narasi di tengah layar (tanpa VO)
## File voice over ada di assets/sounds/voice-over/<urutan dialog>/.

const VO_PROLOG := "res://assets/sounds/voice-over/1/"
const VO_STAGE1 := "res://assets/sounds/voice-over/2/"
const VO_ENDING := "res://assets/sounds/voice-over/3/"

const PROLOG := [
	{"text": "Ibu ke mana? Kok gak ada siapa-siapa?", "vo": VO_PROLOG + "vo11.m4a.ogg"},
	{"text": "Mungkin lagi keluar? Aku tunggu aja aja deh.", "vo": VO_PROLOG + "vo12.m4a.ogg"},
	{"narration": "beberapa saat kemudian"},
	{"text": "Kok Ibu belum pulang, sih?", "vo": VO_PROLOG + "vo13.m4a.ogg"},
	{"text": "Ibu udah kelamaan diluar, apa jangan-jangan...", "vo": VO_PROLOG + "vo14.m4a.ogg"},
	{"text": "Ah! Aku cari keluar aja.", "vo": VO_PROLOG + "vo15.m4a.ogg"},
]

const STAGE1_CATCH_PRE := [
	{"text": "Akhh!!", "vo": VO_STAGE1 + "vo21.m4a.ogg"},
	{"narration": "Cibun tertangkap kucing!"},
	{"narration": "Ekor Cibun lepas, lalu ia berlari."},
]

const STAGE1_CATCH_POST := [
	{"text": "Huft~ Hampir saja.", "vo": VO_STAGE1 + "vo22.m4a.ogg"},
	{"text": "Ternyata ekorku bisa lepas begitu ya.", "vo": VO_STAGE1 + "vo23.m4a.ogg"},
	{"text": "Oke! Aku harus lebih hati-hati, ayo lanjut!", "vo": VO_STAGE1 + "vo24.m4a.ogg"},
]

const ENDING := [
	{"text": "Petualanganku masih panjang.", "vo": VO_ENDING + "vo31.m4a.ogg"},
	{"text": "Aku pasti bakal menghadapi banyak kesulitan.", "vo": VO_ENDING + "vo32.m4a.ogg"},
	{"text": "Tapi, aku harus tetap bertahan.", "vo": VO_ENDING + "vo33.m4a.ogg"},
	{"text": "Aku harus menemukan Ibu!", "vo": VO_ENDING + "vo34.m4a.ogg"},
	{"text": "Temani perjalananku terus, ya?", "vo": VO_ENDING + "vo35.m4a.ogg"},
	{"text": "Sampai jumpa di chapter selanjutnya...", "vo": VO_ENDING + "vo36.m4a.ogg"},
]
