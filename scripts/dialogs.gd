class_name Dialogs
extends RefCounted

## Semua teks dialog diambil dari DIALOG.txt di root proyek.
## Tiap baris berupa Dictionary:
##   {"text": "..."}                  -> dialog biasa
##   {"speaker": "Cibun", "text": "..."} -> dialog dengan nama pembicara
##   {"narration": "..."}             -> narasi di tengah layar

const PROLOG := [
	{"text": "Ibu ke mana? Kok gak ada siapa-siapa?"},
	{"text": "Mungkin lagi keluar? Aku tunggu aja aja deh."},
	{"narration": "beberapa saat kemudian"},
	{"text": "Kok Ibu belum pulang, sih?"},
	{"text": "Ibu udah kelamaan diluar, apa jangan-jangan..."},
	{"text": "Ah! Aku cari keluar aja."},
]

const STAGE1_CATCH_PRE := [
	{"text": "Akhh!!"},
	{"narration": "Cibun tertangkap kucing!"},
	{"narration": "Ekor Cibun lepas, lalu ia berlari."},
]

const STAGE1_CATCH_POST := [
	{"text": "Huft~ Hampir saja."},
	{"text": "Ternyata ekorku bisa lepas begitu ya."},
	{"text": "Oke! Aku harus lebih hati-hati, ayo lanjut!"},
]

const ENDING := [
	{"text": "Petualanganku masih panjang."},
	{"text": "Aku pasti bakal menghadapi banyak kesulitan."},
	{"text": "Tapi, aku harus tetap bertahan."},
	{"text": "Aku harus menemukan Ibu!"},
	{"text": "Temani perjalananku terus, ya?"},
	{"text": "Sampai jumpa di chapter selanjutnya..."},
]
