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

	// Motore e dati arrivano compressi, con un altro nome: qui si aprono mentre si scaricano (elenco scritto da tools/esporta_web.sh).
	const packed = config.packed || {};
	const plainFetch = window.fetch.bind(window);
	window.fetch = (what, options) => {
		const name = typeof what === 'string' ? what.split('/').pop() : '';
		if (!Object.prototype.hasOwnProperty.call(packed, name)) return plainFetch(what, options);
		return plainFetch(packed[name], options).then((answer) => (answer.ok
			? new Response(answer.body.pipeThrough(new DecompressionStream('gzip')), {
				headers: { 'Content-Type': name.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream' },
			})
			: answer));
	};

	const missing = Engine.getMissingFeatures({ threads: false });
	if (!('DecompressionStream' in window)) missing.push('DecompressionStream');
	if (missing.length) {
		fail('This browser cannot run the game. Please update it or try another one.');
		console.error(missing.join('\n'));
		return;
	}

	const engine = new Engine(config);

	// Secondo pacco (quadri dal 2 in poi): si scarica in silenzio a gioco avviato e lo apre scripts/services/extra_pack.gd.
	const extra = config.extra;
	let extraData = null;
	const LOADING = 0, READY = 1, OFFLINE = 2;
	window.auroraExtra = extra ? {
		status: LOADING,
		progress: 0,
		mount() {
			engine.copyToFS('/tmp/extra.pck', extraData);
			extraData = null;
			return '/tmp/extra.pck';
		},
	} : undefined;

	function fetchExtra() {
		const state = window.auroraExtra;
		let got = 0;
		plainFetch(extra.file).then((answer) => {
			if (!answer.ok) throw new Error('HTTP ' + answer.status);
			state.status = LOADING;
			const count = new TransformStream({
				transform(part, out) {
					got += part.byteLength;
					state.progress = Math.min(0.99, got / extra.size);
					out.enqueue(part);
				},
			});
			return new Response(answer.body.pipeThrough(count).pipeThrough(new DecompressionStream('gzip'))).arrayBuffer();
		}).then((data) => {
			extraData = data;
			state.status = READY;
		}).catch((err) => {
			console.warn('Second pack: ' + err.message);
			state.status = OFFLINE;
			setTimeout(fetchExtra, 4000);
		});
	}

	let last = 0;
	engine.startGame({
		onProgress(current, total) {
			if (total > 0) {
				// La barra non torna mai indietro, anche se il totale si scopre strada facendo.
				last = Math.max(last, current / total);
				bar.style.transform = 'scaleX(' + last + ')';
				note.textContent = last < 0.995 ? 'Loading ' + Math.round(last * 100) + '%' : 'Starting engines';
			}
		},
	}).then(() => {
		box.classList.add('done');
		if (extra) fetchExtra();
		setTimeout(() => box.remove(), 700);
	}, (err) => {
		console.error(err);
		fail('Loading failed. Check your connection and reload the page.');
	});
}());
