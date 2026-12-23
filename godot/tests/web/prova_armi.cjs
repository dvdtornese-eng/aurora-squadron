// Le armi raccolte, le mosse speciali e i tonfi escono davvero dal browser? Registra ciò che va all'uscita mentre armi_browser.gd le usa una per una:
// ogni suono atteso deve partire e l'uscita non deve tagliare. Che raggio e fiamma non ronzino lo controlla prova_versi.gd. Vedi prova_armi.sh.
//   node prova_armi.cjs <cartella esportata> [cartella dove salvare le registrazioni]
'use strict';
const http = require('http'), fs = require('fs'), path = require('path');
const { chromium } = require('playwright');

const [cartella, salva] = process.argv.slice(2);
const TIPI = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.wasm': 'application/wasm' };
const server = http.createServer((richiesta, risposta) => {
	let file = path.join(cartella, path.normalize(decodeURIComponent(richiesta.url.split('?')[0])));
	if (file.endsWith(path.sep)) file += 'index.html';
	fs.readFile(file, (errore, dati) => {
		if (errore) { risposta.writeHead(404); return risposta.end(); }
		risposta.writeHead(200, { 'Content-Type': TIPI[path.extname(file)] || 'application/octet-stream' });
		risposta.end(dati);
	});
});

// Nella pagina: quali suoni partono (per durata) e tutto quello che arriva all'uscita, in mono.
function ascolta() {
	const prese = window.__armi = { partiti: [], blocchi: [], tagli: 0, picco: 0, hz: 0 };
	const collega = AudioNode.prototype.connect;
	const orecchi = new WeakMap();
	AudioNode.prototype.connect = function (verso, ...resto) {
		if (verso instanceof AudioDestinationNode) {
			let orecchio = orecchi.get(this.context);
			if (!orecchio) {
				prese.hz = this.context.sampleRate;
				orecchio = this.context.createScriptProcessor(4096, 2, 2);
				orecchio.onaudioprocess = (e) => {
					const a = e.inputBuffer.getChannelData(0), b = e.inputBuffer.getChannelData(1), blocco = new Int16Array(a.length);
					for (let i = 0; i < a.length; i++) {
						const forte = Math.max(Math.abs(a[i]), Math.abs(b[i]));
						if (forte > prese.picco) prese.picco = forte;
						if (forte > 1) prese.tagli++;
						blocco[i] = Math.max(-1, Math.min(1, (a[i] + b[i]) / 2)) * 32767;
					}
					prese.blocchi.push(blocco);
				};
				orecchi.set(this.context, orecchio);
				collega.call(orecchio, verso);
			}
			collega.call(this, orecchio);
		}
		return collega.call(this, verso, ...resto);
	};
	const avvia = AudioBufferSourceNode.prototype.start;
	AudioBufferSourceNode.prototype.start = function (...a) {
		if (this.buffer) prese.partiti.push(this.buffer.duration);
		return avvia.apply(this, a);
	};
	window.__finora = () => {
		const { partiti, tagli, picco, hz } = prese;
		const tutti = new Int16Array(prese.blocchi.reduce((n, b) => n + b.length, 0));
		let i = 0;
		for (const b of prese.blocchi) { tutti.set(b, i); i += b.length; }
		const byte = new Uint8Array(tutti.buffer);
		let testo = '';
		for (let k = 0; k < byte.length; k += 32768) testo += String.fromCharCode(...byte.subarray(k, k + 32768));
		Object.assign(prese, { partiti: [], blocchi: [], tagli: 0, picco: 0 });
		return { partiti, tagli, picco, hz, campioni: btoa(testo) };
	};
}

function wav(campioni, hz) {
	const testa = Buffer.alloc(44);
	testa.write('RIFF', 0); testa.writeUInt32LE(36 + campioni.length, 4); testa.write('WAVEfmt ', 8); testa.writeUInt32LE(16, 16);
	testa.writeUInt16LE(1, 20); testa.writeUInt16LE(1, 22); testa.writeUInt32LE(hz, 24); testa.writeUInt32LE(hz * 2, 28); testa.writeUInt16LE(2, 32);
	testa.writeUInt16LE(16, 34); testa.write('data', 36); testa.writeUInt32LE(campioni.length, 40);
	return Buffer.concat([testa, campioni]);
}

server.listen(0, async () => {
	const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
	const difetti = [], sentite = [];
	let adesso = null, coda = Promise.resolve(), finita = false;
	try {
		const pagina = await browser.newPage({ viewport: { width: 390, height: 844 }, hasTouch: true });
		await pagina.addInitScript(ascolta);
		const chiudi = async () => {
			const s = await pagina.evaluate(() => window.__finora());
			if (!adesso) return;
			const suoni = Object.entries(adesso.suoni).map(([nome, durate]) => [nome, s.partiti.filter((d) => durate.some((v) => Math.abs(v - d) < 0.0006)).length]);
			const campioni = Buffer.from(s.campioni, 'base64');
			let somma = 0;
			for (let i = 0; i < campioni.length; i += 2) somma += (campioni.readInt16LE(i) / 32768) ** 2;
			const livello = 10 * Math.log10(somma / (campioni.length / 2) + 1e-12);
			const tagli = s.tagli / (campioni.length / 2);
			for (const [nome, volte] of suoni) if (!volte && nome !== 'impatto_abbattuto' && nome !== 'impatto_tonfo') difetti.push(`${adesso.cosa}: ${nome} non è mai partito`);
			if (!(livello > -45)) difetti.push(`${adesso.cosa}: dall'uscita non esce niente (${livello.toFixed(1)} dB)`);
			if (tagli > 0.001) difetti.push(`${adesso.cosa}: l'uscita taglia (${(tagli * 100).toFixed(2)} % dei campioni, picco ${s.picco.toFixed(2)})`);
			console.log(adesso.cosa.padEnd(8), `${livello.toFixed(1)} dB, picco ${s.picco.toFixed(2)}, tagli ${(tagli * 100).toFixed(3)} %  `, suoni.map(([n, v]) => `${n} ${v}`).join(', '));
			sentite.push(...suoni.filter(([, v]) => v).map(([n]) => n));
			if (salva) { fs.mkdirSync(salva, { recursive: true }); fs.writeFileSync(path.join(salva, adesso.cosa + '.wav'), wav(campioni, s.hz)); }
		};
		pagina.on('console', (m) => {
			const testo = m.text();
			if (testo.includes('SCRIPT ERROR')) difetti.push(testo.slice(0, 200));
			if (!testo.startsWith('ARMI ')) return;
			const prossima = testo === 'ARMI fine' ? null : JSON.parse(testo.slice(5));
			coda = coda.then(chiudi).then(() => { adesso = prossima; finita = !prossima; });
		});
		await pagina.goto(`http://127.0.0.1:${server.address().port}/index.html`);
		const limite = Date.now() + 12 * 60000;
		for (let i = 0; !finita && Date.now() < limite; i++) {
			if (!adesso && !finita) await pagina.touchscreen.tap(195, 420).then(() => pagina.keyboard.press('Shift', { delay: 300 }));
			await pagina.waitForTimeout(1500);
		}
		await coda;
		if (!finita) difetti.push('il giro non è arrivato in fondo');
		for (const nome of ['impatto_tonfo', 'impatto_abbattuto']) if (!sentite.includes(nome)) difetti.push(`${nome} non è mai partito`);
	} finally {
		await browser.close();
		server.close();
		for (const d of [...new Set(difetti)]) console.log('DIFETTO', d);
		console.log(difetti.length ? `${difetti.length} difetti` : 'TUTTO BENE');
		process.exitCode = difetti.length ? 1 : 0;
	}
});
