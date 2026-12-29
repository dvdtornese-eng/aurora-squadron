// Avvio del gioco nella pagina: caricamento, errori comprensibili e densità dello schermo.
(function () {
	'use strict';

	const config = JSON.parse(document.getElementById('config').textContent);
	const box = document.getElementById('loading');
	const bar = document.getElementById('bar');
	const note = document.getElementById('note');
	const left = document.getElementById('left');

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
		// Vero se qui la scheda grafica si è già persa mentre si giocava: il terreno si disegna senza la tela a parte (WorldScenery).
		oneCanvas() {
			try { return localStorage.getItem('aurora-una-tela') === '1'; } catch (e) { return false; }
		},
		// Altezza della pagina come la vede chi guarda: sui telefoni in orizzontale i menu si ingrandiscono (GameUI._magnify).
		tall() { return window.innerHeight || 1; },
		// Il nome vero del controller: Godot nel browser li chiama tutti allo stesso modo, e i tasti disegnati erano quelli dell'Xbox (Glyph).
		padName(index) {
			const pad = navigator.getGamepads ? navigator.getGamepads()[index] : null;
			return pad ? pad.id : '';
		},
		// Tacca e barra di casa: sinistra, alto, destra, basso, in frazioni della pagina (lo legge GameUI.safe_area).
		safe() {
			const p = getComputedStyle(edge);
			const w = window.innerWidth || 1, h = window.innerHeight || 1;
			return [parseFloat(p.paddingLeft) / w, parseFloat(p.paddingTop) / h, parseFloat(p.paddingRight) / w, parseFloat(p.paddingBottom) / h].join(',');
		},
	};

	// Vibrazione (scripts/ui/haptics.gd). Il motore di Godot nel browser fa vibrare solo il telefono: al controller pensa la pagina.
	// Safari su iPhone non permette né l'una né l'altra, Firefox su computer nemmeno: lì l'interruttore non compare.
	window.auroraHaptics = {
		can() {
			return 'vibrate' in navigator || ('Gamepad' in window && 'vibrationActuator' in Gamepad.prototype);
		},
		phone(ms) {
			if (navigator.vibrate) navigator.vibrate(ms);
		},
		// Torna che cosa è successo: «nopad» nessun controller, «nomotor» il browser non sa farlo vibrare, «sent» comando partito.
		pad(index, ms, weak, strong) {
			const pads = Array.from(navigator.getGamepads ? navigator.getGamepads() : []);
			const pad = pads[index] || pads.find(Boolean);
			if (!pad) return 'nopad';
			const motor = pad.vibrationActuator;
			if (!motor || !motor.playEffect) return 'nomotor';
			motor.playEffect('dual-rumble', { duration: ms, weakMagnitude: weak, strongMagnitude: strong }).catch(() => {});
			return 'sent';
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
	// fermo o caduto si richiede da solo; quelli arrivati restano nella memoria del browser, quindi ricaricando la pagina o
	// tornando un altro giorno non si riscaricano (nel nome c'è l'impronta: dopo un aggiornamento cambia solo ciò che è cambiato).
	// L'elenco lo scrive tools/esporta_web.sh: { nome: { size, xz, asked, parts: [[file, byte], …] } }; quelli «asked» partono solo se il
	// gioco li chiede.
	const PARALLEL = 4;             // pezzi in viaggio insieme
	const STALL = 6000;             // millisecondi senza ricevere niente prima di richiedere il pezzo
	const ANSWER = 12000;           // e prima che il sito cominci a rispondere: a ogni tentativo si aspetta di più
	const SHELF = 4000;             // la memoria del browser a volte non risponde: allora si scarica
	const REPAIRS = 3;              // quante volte si riscarica un pacco arrivato guasto
	const LOADING = 0, READY = 1, OFFLINE = 2, LOST = 3;
	const plainFetch = window.fetch.bind(window);
	const within = (promise, ms) => Promise.race([promise, new Promise((resolve) => setTimeout(resolve, ms, null))]).catch(() => null);
	const shelf = 'caches' in window ? within(caches.open('aurora-squadron-2d'), SHELF) : Promise.resolve(null);
	const packs = {};
	const queue = [];               // i pacchi da scaricare, il primo ha la precedenza
	let running = 0;
	let failures = 0;               // tentativi falliti di seguito, su tutti i pezzi

	for (const name of Object.keys(config.packs)) {
		const spec = config.packs[name];
		packs[name] = { name, size: spec.size, status: LOADING, data: null, repairs: 0 };
		arm(packs[name]);
	}

	// Mette in lista tutti i pezzi di un pacco.
	function arm(pack) {
		pack.next = 0;
		pack.parts = config.packs[pack.name].parts.map(([file, size]) => {
			const part = { file, size, got: 0 };
			part.done = new Promise((resolve, reject) => { part.resolve = resolve; part.reject = reject; });
			part.done.catch(() => {});
			return part;
		});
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
		const store = await shelf;
		const kept = store && await within(store.match(part.file).then((answer) => answer && answer.blob()), SHELF);
		if (kept && kept.size === part.size) {
			part.got = kept.size;
			return kept;
		}
		for (let attempt = 0; ; attempt++) {
			try {
				const whole = await download(part, attempt + pack.repairs);
				if (store) store.put(part.file, new Response(whole)).catch(() => {});
				return whole;
			} catch (err) {
				part.got = 0;
				if (err.final) throw err;
				failures++;
				if (failures > 3 || navigator.onLine === false) pack.status = OFFLINE;
				await new Promise((resolve) => setTimeout(resolve, Math.min(8000, 500 * 2 ** attempt)));
			}
		}
	}

	// Con XMLHttpRequest, non leggendo fetch() un poco per volta: Safari 26 si tiene i byte già arrivati quando la pagina è occupata,
	// e qui intanto gira il gioco. Il pezzo non finiva mai (https://bugs.webkit.org/show_bug.cgi?id=322545).
	function download(part, attempt) {
		return new Promise((resolve, reject) => {
			const call = new XMLHttpRequest();
			const patience = 1 + Math.min(attempt, 4);
			let watch = 0;
			const wait = (ms) => {
				const due = performance.now() + ms;
				clearTimeout(watch);
				// Se la pagina era ferma l'orologio suona in ritardo, prima delle notizie già arrivate: si aspetta ancora.
				watch = setTimeout(() => (performance.now() - due > 500 ? wait(ms) : call.abort()), ms);
			};
			const fail = (text, final) => { clearTimeout(watch); reject(Object.assign(new Error(part.file + ' ' + text), { final })); };
			// Dal secondo tentativo il nome cambia, per non riprendere un pezzo guasto dalla memoria del browser.
			call.open('GET', part.file + (attempt ? '?r=' + Date.now() : ''));
			call.responseType = 'blob';
			call.onprogress = (news) => {
				part.got = Math.min(news.loaded, part.size);
				failures = 0;
				for (const p of Object.values(packs)) if (p.status === OFFLINE) p.status = LOADING;
				wait(STALL * patience);
			};
			call.onerror = call.onabort = () => fail('interrotto');
			call.onload = () => {
				// File sparito (versione nuova pubblicata) o pagina di accesso al suo posto: riprovare non serve.
				const page = (call.getResponseHeader('Content-Type') || '').startsWith('text/html');
				if (call.status === 404 || page || !call.responseURL.split('?')[0].endsWith('/' + part.file)) return fail('non disponibile', true);
				if (call.status !== 200) return fail('HTTP ' + call.status);
				if (call.response.size !== part.size) return fail('incompleto');
				clearTimeout(watch);
				part.got = part.size;
				resolve(call.response);
			};
			wait(ANSWER * patience);
			call.send();
		});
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
		}).pipeThrough(config.packs[pack.name].xz ? window.auroraXz() : new DecompressionStream('gzip'));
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

	// ---- versione ----
	// Il telefono può tenere viva per ore la pagina aperta la mattina, o riaprirla dalla sua memoria senza chiedere al sito:
	// chi gioca vedrebbe il gioco di prima. All'avvio, ogni volta che si torna al gioco e quando dopo un volo si torna al menu
	// (chi gioca sul televisore non esce mai dalla pagina) si chiede al sito quale versione c'è; se è cambiata, appena non si
	// sta volando (lo dice scripts/services/web_page.gd) la pagina si ricarica da sola. I salvataggi stanno nel telefono e restano.
	let newer = '';
	let playing = false;
	function update() {
		if (!newer || playing || document.hidden) return;
		// Una sola volta per versione: se anche dopo il ricarico la pagina è quella di prima, non si gira in tondo.
		try {
			if (sessionStorage.getItem('aurora-versione') === newer) return;
			sessionStorage.setItem('aurora-versione', newer);
		} catch (e) { return; }
		location.reload();
	}
	async function lookForNewer() {
		try {
			const answer = await plainFetch(location.pathname, { cache: 'no-store' });
			// Con l'accesso scaduto arriva un'altra pagina, senza configurazione: non si tocca niente.
			const found = answer.ok && /id="config">(.*?)<\/script>/s.exec(await answer.text());
			const version = found && JSON.parse(found[1]).version;
			if (version) newer = version === config.version ? '' : version;
		} catch (e) { /* senza linea: si riprova al prossimo ritorno */ }
		update();
	}
	window.auroraVersion = {
		label: () => config.version || '',
		busy(value) {
			const landed = playing && !value;
			playing = value;
			if (landed) lookForNewer(); else update();
		},
		isBusy: () => playing,
	};
	document.addEventListener('visibilitychange', () => { if (!document.hidden) lookForNewer(); });
	window.addEventListener('pageshow', (event) => { if (event.persisted) lookForNewer(); });
	lookForNewer();

	const engine = new Engine(config);

	// ---- pacchi che arrivano a gioco avviato: li apre scripts/services/extra_pack.gd ----
	const later = Object.keys(packs).filter((name) => !name.startsWith('index.'));
	window.auroraPacks = later.length ? {
		status: (name) => packs[name].status,
		received: (name) => received(packs[name]),
		size: (name) => packs[name].size,
		want(name) {
			const pack = packs[name];
			if (!queue.includes(pack)) {
				queue.push(pack);
				bring(pack).catch(() => {});
			}
			queue.sort((a, b) => (b.name === name) - (a.name === name));
			pump();
		},
		mount(name) {
			const path = '/tmp/' + name + '.pck';
			if (packs[name].data) engine.copyToFS(path, packs[name].data);
			packs[name].data = null;
			return path;
		},
		// Il motore non è riuscito ad aprirlo.
		again(name) { repair(packs[name]).then(() => bring(packs[name])).catch(() => {}); },
		renew,
	} : undefined;

	// Sul sito c'è una versione nuova, o l'accesso è scaduto: ricaricando la pagina si riparte, e i pezzi rimasti uguali sono già
	// qui. Al massimo una volta al minuto: se non basta, lo si dice a chi gioca. Vero se la pagina si sta ricaricando.
	function renew() {
		try {
			const last = Number(sessionStorage.getItem('aurora-ricaricata'));
			if (Date.now() - last < 60000) return false;
			sessionStorage.setItem('aurora-ricaricata', Date.now());
		} catch (e) { return false; }
		location.reload();
		return true;
	}

	// Il telefono ha ripreso la scheda grafica (poca memoria, app cambiata a lungo): il motore non sa ricominciare a disegnare e
	// mostrerebbe un avviso in inglese tecnico, fermo per sempre. I progressi sono salvati a ogni quadro: la pagina si ricarica da sola.
	window.addEventListener('webglcontextlost', (event) => {
		event.stopImmediatePropagation();
		event.preventDefault();
		console.warn('WebGL context lost');
		if (!document.hidden) {
			try { localStorage.setItem('aurora-una-tela', '1'); } catch (e) { /* navigazione privata: si riparte uguale */ }
		}
		const back = () => {
			if (document.hidden || renew()) return;
			box.classList.remove('done');
			document.body.appendChild(box);
			fail('The graphics stopped working. Reload the page: your progress is saved.');
		};
		document.addEventListener('visibilitychange', back);
		back();
	}, true);

	// Un pacco arrivato ma guasto si riscarica da capo, senza fidarsi dei pezzi conservati.
	async function repair(pack) {
		if (++pack.repairs > REPAIRS) {
			pack.status = LOST;
			throw new Error('guasto');
		}
		pack.status = LOADING;
		const store = await shelf;
		if (store) await within(Promise.all(pack.parts.map((part) => store.delete(part.file))), SHELF);
		arm(pack);
		pump();
	}

	async function bring(pack) {
		for (;;) {
			try {
				pack.data = await new Response(unpacked(pack)).arrayBuffer();
				pack.status = READY;
				return;
			} catch (err) {
				console.warn('Pack ' + pack.name + ': ' + err.message);
				if (pack.status === LOST) throw err;
				await repair(pack);
			}
		}
	}

	function fetchLater() {
		const now = later.filter((name) => !config.packs[name].asked).map((name) => packs[name]);
		queue.push(...now);
		Promise.all(now.map(bring)).then(clearShelf).catch(() => {});
		pump();
	}

	// Arrivato tutto, i pezzi delle versioni passate non servono più.
	async function clearShelf() {
		const store = await shelf;
		if (!store) return;
		const good = new Set(Object.values(packs).flatMap((pack) => pack.parts.map((part) => part.file)));
		for (const kept of await store.keys()) {
			if (!good.has(kept.url.split('/').pop())) store.delete(kept);
		}
	}

	// ---- avvio ----
	const first = [packs['index.wasm'], packs['index.pck']];
	const total = first.reduce((sum, pack) => sum + pack.size, 0);
	queue.push(...first);
	pump();
	// Gli altri pacchi partono solo a primi due arrivati, per non rubare linea.
	Promise.all(first.flatMap((pack) => pack.parts.map((part) => part.done))).then(fetchLater, () => {});

	const started = performance.now();
	const meter = setInterval(() => {
		const got = first.reduce((sum, pack) => sum + received(pack), 0);
		const seconds = Math.ceil((total - got) / got * (performance.now() - started) / 1000);
		bar.style.clipPath = 'inset(0 ' + 100 * (1 - got / total) + '% 0 0)';
		// I primi istanti non dicono ancora quanto è veloce la linea.
		left.textContent = got < total && performance.now() - started > 2000 && seconds < 600 ? seconds + ' s left' : '';
		if (first.some((pack) => pack.status === LOST)) {
			clearInterval(meter);
			if (!renew()) fail('This page is out of date. Reload it to sign in again and get the latest version.');
		} else if (first.some((pack) => pack.status === OFFLINE)) {
			note.textContent = 'Connection lost. Trying again…';
		} else {
			note.textContent = got < total ? megabytes(got) + ' of ' + megabytes(total) + ' MB' : 'Starting engines';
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
