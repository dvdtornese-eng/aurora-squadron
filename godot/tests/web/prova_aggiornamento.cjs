// Un telefono che ha in mano la versione di prima prende da solo quella nuova? Si serve la versione esportata, poi il
// «sito» ne pubblica un'altra (cambia la versione scritta nella pagina) e si guarda che la pagina si ricarichi: tornando al
// gioco, finito un volo senza esserne mai usciti, e anche se l'aveva riaperta dalla sua memoria. Mai mentre si vola, mai in tondo, senza perdere i salvataggi.
//   node godot/tests/web/prova_aggiornamento.cjs <cartella esportata>
'use strict';
const http = require('http'), fs = require('fs'), path = require('path');
const { chromium } = require('playwright');

const cartella = process.argv[2];
const TIPI = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.css': 'text/css', '.wasm': 'application/wasm' };
const sito = { pagina: 'prova A', domanda: 'prova A' };      // la versione data a chi apre la pagina e a chi la richiede

const server = http.createServer((richiesta, risposta) => {
	let file = path.join(cartella, path.normalize(decodeURIComponent(richiesta.url.split('?')[0])));
	if (file.endsWith(path.sep)) file += 'index.html';
	fs.readFile(file, (errore, dati) => {
		if (errore) { risposta.writeHead(404); return risposta.end(); }
		if (path.basename(file) === 'index.html') {
			const versione = richiesta.headers['sec-fetch-dest'] === 'document' ? sito.pagina : sito.domanda;
			dati = dati.toString().replace(/"version":"(?:[^"\\]|\\.)*"/, `"version":"${versione}"`);
		}
		risposta.writeHead(200, { 'Content-Type': TIPI[path.extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-cache' });
		risposta.end(dati);
	});
});

server.listen(0, async () => {
	const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
	const difetti = [];
	const controlla = (cosa, vale) => { if (vale) console.log('ok     ', cosa); else difetti.push(cosa); };
	try {
		if (!/"version":"[^"]+"/.test(fs.readFileSync(path.join(cartella, 'index.html'), 'utf8'))) {
			difetti.push('la pagina esportata non dice la sua versione');
			return;
		}
		const pagina = await browser.newPage({ viewport: { width: 390, height: 844 }, hasTouch: true });
		let aperture = 0;
		pagina.on('framenavigated', (f) => { if (f === pagina.mainFrame()) aperture++; });
		pagina.on('console', (m) => { if (m.text().includes('SCRIPT ERROR')) difetti.push(m.text().slice(0, 200)); });
		const avviato = () => pagina.waitForFunction(() => window.auroraVersion && !document.getElementById('loading'), null, { timeout: 150000 });
		const versione = () => pagina.evaluate(() => window.auroraVersion.label());
		const torna = () => pagina.evaluate(() => document.dispatchEvent(new Event('visibilitychange')));
		const ferma = () => pagina.waitForTimeout(4000);

		await pagina.goto(`http://127.0.0.1:${server.address().port}/index.html`);
		await avviato();
		await pagina.evaluate(() => localStorage.setItem('prova-salvataggio', 'c-è'));

		await torna(); await ferma();
		controlla('senza versioni nuove tornando al gioco non succede niente', aperture === 1);

		sito.pagina = sito.domanda = 'prova B';
		await pagina.evaluate(() => window.auroraVersion.busy(true));
		await torna(); await ferma();
		controlla('mentre si vola non si ricarica', aperture === 1);
		await pagina.evaluate(() => window.auroraVersion.busy(false));
		await pagina.waitForTimeout(1000);
		await avviato();
		controlla('finito il volo prende la versione nuova', aperture === 2 && await versione() === 'prova B');
		controlla('i salvataggi restano', await pagina.evaluate(() => localStorage.getItem('prova-salvataggio')) === 'c-è');

		// Riaperta dalla memoria del telefono: la pagina è la vecchia, il sito ne ha una nuova.
		sito.domanda = 'prova C';
		await torna();
		await pagina.waitForTimeout(1000);
		await avviato(); await ferma();
		controlla('con la pagina rimasta vecchia prova una volta sola, senza girare in tondo', aperture === 3);
		sito.pagina = 'prova C';
		await pagina.reload();
		await avviato(); await ferma();
		controlla('arrivata la pagina nuova resta ferma', aperture === 4 && await versione() === 'prova C');

		// Il telefono sempre acceso sul televisore: chi gioca un volo dopo l'altro non esce mai dalla pagina.
		sito.pagina = sito.domanda = 'prova D';
		await pagina.evaluate(() => { window.auroraVersion.busy(true); window.auroraVersion.busy(false); });
		await pagina.waitForTimeout(1000);
		await avviato(); await ferma();
		controlla('finito un volo cerca la versione nuova anche senza essere mai usciti dal gioco', aperture === 5 && await versione() === 'prova D');
	} catch (errore) {
		difetti.push(String(errore).slice(0, 300));
	} finally {
		await browser.close();
		server.close();
		for (const d of difetti) console.log('DIFETTO', d);
		console.log(difetti.length ? `${difetti.length} difetti` : 'TUTTO BENE');
		process.exitCode = difetti.length ? 1 : 0;
	}
});
