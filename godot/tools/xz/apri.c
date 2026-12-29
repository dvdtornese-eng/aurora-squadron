// Il decompressore .xz della pagina web: XZ Embedded (0BSD, https://github.com/tukaani-project/xz-embedded) in un file solo.
// La pagina scrive i byte compressi in `ingresso`, chiama `apri` finché restituisce qualcosa e legge da `uscita`.
// Si compila con tools/compila_xz_web.sh; lo usa platforms/web/xz.js.
#include "xz_config.h"
#include "xz_crc32.c"
#include "xz_dec_lzma2.c"
#include "xz_dec_stream.c"

#define FUORI(nome) __attribute__((export_name(#nome)))

static uint8_t dentro[1 << 16], fuori[1 << 18];
static struct xz_dec *stato;
static struct xz_buf b = { .in = dentro, .out = fuori, .out_size = sizeof fuori };

FUORI(ingresso) uint8_t *ingresso(void) { return dentro; }
FUORI(uscita) uint8_t *uscita(void) { return fuori; }

// Sono stati scritti `quanti` byte in `ingresso`.
FUORI(dai) void dai(uint32_t quanti) {
	b.in_pos = 0;
	b.in_size = quanti;
}

// Quanti byte ci sono in `uscita`: 0 servono altri byte in ingresso, -1 il file è finito, -2 è guasto. Quando il file finisce
// gli ultimi byte escono alla chiamata prima.
FUORI(apri) int32_t apri(void) {
	static enum xz_ret esito = XZ_OK;
	if (!stato) {
		xz_crc32_init();
		stato = xz_dec_init(XZ_PREALLOC, 1 << 22);
	}
	if (esito == XZ_STREAM_END) return -1;
	b.out_pos = 0;
	while (esito == XZ_OK && b.in_pos < b.in_size && b.out_pos < b.out_size) esito = xz_dec_run(stato, &b);
	if (esito != XZ_OK && esito != XZ_STREAM_END) return -2;
	return b.out_pos ? (int32_t)b.out_pos : esito == XZ_STREAM_END ? -1 : 0;
}
