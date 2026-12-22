// Avvio del gioco nella pagina: caricamento, errori comprensibili e densità dello schermo.
(function () {
	'use strict';

	const config = JSON.parse(document.getElementById('config').textContent);
	const box = document.getElementById('loading');
	const bar = document.getElementById('bar');
	const note = document.getElementById('note');

	// Oltre 2 pixel reali per punto l'occhio non vede differenza ma la scheda grafica lavora più del doppio.
	// Il gioco può abbassare ancora il valore se il telefono fatica (vedi scripts/view/auto_quality.gd).
	const real = () => window.__realRatio || 1;
	const own = Object.getOwnPropertyDescriptor(window, 'devicePixelRatio');
	window.__realRatio = window.devicePixelRatio || 1;
	let limit = 2;
	try {
		Object.defineProperty(window, 'devicePixelRatio', {
			configurable: true,
			get: () => Math.min(limit, own && own.get ? own.get.call(window) : real()),
		});
	} catch (e) { /* il browser non lo permette: si resta alla densità piena */ }
	const edge = document.body.appendChild(document.createElement('div'));
	edge.id = 'edge';
	window.auroraDisplay = {
		setLimit(value) { limit = value; window.dispatchEvent(new Event('resize')); },
		getLimit() { return limit; },
		// Tacca e barra di casa: sinistra, alto, destra, basso, in frazioni della pagina (lo legge GameUI.safe_area).
		safe() {
			const p = getComputedStyle(edge);
			const w = window.innerWidth || 1, h = window.innerHeight || 1;
			return [parseFloat(p.paddingLeft) / w, parseFloat(p.paddingTop) / h, parseFloat(p.paddingRight) / w, parseFloat(p.paddingBottom) / h].join(',');
		},
	};

	function fail(text) {
		box.classList.add('failed');
		note.textContent = text;
	}

	document.addEventListener('contextmenu', (e) => e.preventDefault());
	document.addEventListener('gesturestart', (e) => e.preventDefault());
	document.addEventListener('dblclick', (e) => e.preventDefault());

	// ---- scaricamento a pezzi ----
	// Il sito manda circa mezzo MB al secondo e ogni tanto si ferma: i file stanno in pezzi da circa 1 MB, compressi. Un pezzo
	// fermo o caduto si richiede da solo, quelli già arrivati restano nel browser anche se si ricarica la pagina.
	// L'elenco lo scrive tools/esporta_web.sh: { nome: { size, parts: [[file, byte], …] } }.
	const PARALLEL = 4;             // pezzi in viaggio insieme
	const STALL = 12000;            // millisecondi senza ricevere niente prima di richiedere il pezzo
	const LOADING = 0, READY = 1, OFFLINE = 2, LOST = 3;
	const plainFetch = window.fetch.bind(window);
	const packs = {};
	const queue = [];               // i pacchi da scaricare, il primo ha la precedenza
	let running = 0;
	let failures = 0;               // tentativi falliti di seguito, su tutti i pezzi

	for (const name of Object.keys(config.packs)) {
		const spec = config.packs[name];
		packs[name] = {
			name, size: spec.size, status: LOADING, next: 0, data: null,
			parts: spec.parts.map(([file]) => {
				const part = { file, got: 0 };
				part.done = new Promise((resolve, reject) => { part.resolve = resolve; part.reject = reject; });
				part.done.catch(() => {});
				return part;
			}),
		};
	}

	const received = (pack) => pack.parts.reduce((sum, part) => sum + part.got, 0);
	const megabytes = (bytes) => (bytes / 1e6).toFixed(1);

	function pump() {
		while (running < PARALLEL) {
			const pack = queue.find((p) => p.next < p.parts.length);
			if (!pack) return;
			const part = pack.parts[pack.next++];
			running++;
			fetchPart(pack, part).then(part.resolve, (err) => {
				pack.status = LOST;
				part.reject(err);
			}).finally(() => { running--; pump(); });
		}
	}

	async function fetchPart(pack, part) {
		for (let attempt = 0; ; attempt++) {
			const stop = new AbortController();
			let watch = setTimeout(() => stop.abort(), STALL * 2);
			try {
				const answer = await plainFetch(part.file, { signal: stop.signal, credentials: 'same-origin' });
				// File sparito (versione nuova pubblicata) o pagina di accesso al suo posto: riprovare non serve.
				if (answer.status === 404 || answer.redirected || (answer.headers.get('Content-Type') || '').startsWith('text/html')) {
					throw Object.assign(new Error(part.file + ' non disponibile'), { final: true });
				}
				if (!answer.ok) throw new Error('HTTP ' + answer.status);
				const reader = answer.body.getReader();
				const chunks = [];
				for (;;) {
					const { done, value } = await reader.read();
					clearTimeout(watch);
					if (done) break;
					watch = setTimeout(() => stop.abort(), STALL);
					chunks.push(value);
					part.got += value.byteLength;
				}
				failures = 0;
				if (pack.status === OFFLINE) pack.status = LOADING;
				return new Blob(chunks);
			} catch (err) {
				clearTimeout(watch);
				part.got = 0;
				if (err.final) throw err;
				failures++;
				if (failures > 3 || navigator.onLine === false) pack.status = OFFLINE;
				await new Promise((resolve) => setTimeout(resolve, Math.min(8000, 500 * 2 ** attempt)));
			}
		}
	}

	// I pezzi in fila, già aperti: si leggono mentre gli altri stanno ancora arrivando.
	function unpacked(pack) {
		let i = 0;
		return new ReadableStream({
			async pull(out) {
				if (i === pack.parts.length) return out.close();
				const part = pack.parts[i++];
				out.enqueue(new Uint8Array(await (await part.done).arrayBuffer()));
				part.done = null;
			},
		}).pipeThrough(new DecompressionStream('gzip'));
	}

	// Il motore chiede i suoi due file con il nome di sempre: riceve quelli a pezzi.
	window.fetch = (what, options) => {
		const name = typeof what === 'string' ? what.split('/').pop() : '';
		if (!Object.prototype.hasOwnProperty.call(packs, name)) return plainFetch(what, options);
		return Promise.resolve(new Response(unpacked(packs[name]), {
			headers: { 'Content-Type': name.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream' },
		}));
	};

	const missing = Engine.getMissingFeatures({ threads: false });
	if (!('DecompressionStream' in window)) missing.push('DecompressionStream');
	if (missing.length) {
		fail('This browser cannot run the game. Please update it or try another one.');
		console.error(missing.join('\n'));
		return;
	}

	const engine = new Engine(config);

	// ---- pacchi che arrivano a gioco avviato: li apre scripts/services/extra_pack.gd ----
	const later = Object.keys(packs).filter((name) => !name.startsWith('index.'));
	window.auroraPacks = later.length ? {
		status: (name) => packs[name].status,
		progress: (name) => Math.min(0.99, received(packs[name]) / packs[name].size),
		amount: (name) => megabytes(received(packs[name])) + ' OF ' + megabytes(packs[name].size) + ' MB',
		want(name) {
			queue.sort((a, b) => (b.name === name) - (a.name === name));
		},
		mount(name) {
			const path = '/tmp/' + name + '.pck';
			engine.copyToFS(path, packs[name].data);
			packs[name].data = null;
			return path;
		},
	} : undefined;

	function fetchLater() {
		for (const name of later) {
			const pack = packs[name];
			queue.push(pack);
			new Response(unpacked(pack)).arrayBuffer().then((data) => {
				pack.data = data;
				pack.status = READY;
			}, (err) => {
				console.warn('Pack ' + name + ': ' + err.message);
				pack.status = LOST;
			});
		}
		pump();
	}

	// ---- avvio ----
	const first = [packs['index.wasm'], packs['index.pck']];
	const total = first.reduce((sum, pack) => sum + pack.size, 0);
	queue.push(...first);
	pump();
	fetchLater();     // in coda: partono quando i primi due hanno finito i pezzi da chiedere

	const meter = setInterval(() => {
		const got = first.reduce((sum, pack) => sum + received(pack), 0);
		bar.style.transform = 'scaleX(' + got / total + ')';
		if (first.some((pack) => pack.status === LOST)) {
			clearInterval(meter);
			fail('This page is out of date. Reload it to sign in again and get the latest version.');
		} else if (first.some((pack) => pack.status === OFFLINE)) {
			note.textContent = 'Connection lost. Trying again…';
		} else {
			note.textContent = got < total ? 'Loading ' + megabytes(got) + ' of ' + megabytes(total) + ' MB' : 'Starting engines';
		}
	}, 200);

	engine.startGame().then(() => {
		clearInterval(meter);
		box.classList.add('done');
		setTimeout(() => box.remove(), 700);
	}, (err) => {
		clearInterval(meter);
		console.error(err);
		if (!box.classList.contains('failed')) fail('Loading failed. Check your connection and reload the page.');
	});
}());
