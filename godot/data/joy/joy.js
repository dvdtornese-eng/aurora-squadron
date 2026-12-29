// Il telefono del secondo giocatore: si scrive il codice, ci si collega al telefono che gioca (WebRTC, punto d'incontro
// incontro.php, accanto al gioco) e poi lo schermo è un controller: a sinistra la levetta, a destra i tre tasti vicini. La
// levetta si vede come una levetta ma vale come il dito di chi gioca: l'aereo fa la stessa strada del pollice.
// Presa dal gioco installato (scripts/native/lan_duo.gd) la pagina ha già il codice nel suo indirizzo e parla direttamente con
// chi gliel'ha data (WebSocket, sulla porta dopo): niente sito e niente da scrivere.
// Il collegamento dura finché non si esce con LEAVE (o chi gioca chiude la partita in due): se cade, si riprende da solo.
(function () {
	'use strict';

	const MEET = 'incontro.php';
	const SENS = 'aurora-joy-sensitivity';
	const KEPT = 'aurora-joy-room';
	const RECENT = 30 * 60 * 1000;      // un codice più vecchio non si riprova da solo
	const SILENT = 4000;                // chi gioca batte un colpo al secondo: tanto silenzio è collegamento perso
	const near = 'near' in document.documentElement.dataset;
	const $ = (id) => document.getElementById(id);
	const status = $('status');
	const base = $('stick');
	const knob = $('knob');
	const sens = $('sens');
	const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
	const meet = (body) => fetch(MEET, { method: 'POST', headers: { 'X-Aurora-Due': '1' }, body: JSON.stringify(body), cache: 'no-store' })
		.then((r) => {
			if (!r.ok) throw Object.assign(new Error('HTTP ' + r.status), { gone: r.status === 404 });
			return r.json();
		});

	// Totali e non passi: la strada fatta dal dito (in larghezze dello schermo) e quante volte è stato toccato ogni tasto.
	let x = 0;
	let y = 0;
	const taps = { bomb: 0, missiles: 0, special: 0, pause: 0 };
	let finger = null;
	let last = null;
	let room = '';
	let turn = 0;          // cambia a ogni entrata e uscita: il giro di prima si ferma, anche con lo stesso codice
	let peer = null;
	let channel = null;
	let tries = 0;
	let heard = -1e9;      // l'ultimo battito dall'altro telefono
	let linked = false;    // con questo codice ci si è collegati almeno una volta
	let next = 0;          // quando riprovare
	let from = null;       // dove il pollice si è appoggiato
	const open = () => channel !== null && channel.readyState === (near ? WebSocket.OPEN : 'open');
	const alive = () => open() && performance.now() - heard < SILENT;
	const keepCode = () => {
		try { localStorage.setItem(KEPT, JSON.stringify({ code: room, at: Date.now() })); } catch (e) { /* navigazione privata */ }
	};
	const dropCode = () => {
		try { localStorage.removeItem(KEPT); } catch (e) { /* come sopra */ }
	};
	const send = () => {
		if (open() && !document.hidden) channel.send([x.toFixed(4), y.toFixed(4), taps.bomb, taps.missiles, taps.special, taps.pause].join(','));
	};

	// Il «1.0x» è la stessa strada che fa il dito di chi gioca sul suo telefono.
	try { sens.value = localStorage.getItem(SENS) || sens.value; } catch (e) { /* navigazione privata: resta quella di partenza */ }
	const shown = () => { $('sens-value').textContent = Number(sens.value).toFixed(1) + '×'; };
	sens.addEventListener('input', () => {
		shown();
		try { localStorage.setItem(SENS, sens.value); } catch (e) { /* come sopra */ }
	});
	shown();

	function rest() {
		finger = null;
		base.style.left = base.style.top = '';
		base.classList.remove('held');
		knob.style.transform = '';
	}

	function screen(asking) {
		$('enter').hidden = !asking;
		$('pad').hidden = asking;
		document.body.classList.toggle('asking', asking);
		rest();
	}

	function ask(text) {
		turn++;
		room = '';
		if (peer) peer.close();
		peer = channel = null;
		screen(true);
		status.classList.remove('on');
		status.textContent = text;
		awake(false);
	}
	screen(true);

	// Lo schermo non si spegne a metà partita.
	let lock = null;
	let asked = false;      // una richiesta alla volta: ogni blocco in più resterebbe acceso per sempre
	async function awake(on) {
		try {
			if (on && lock === null && !asked && 'wakeLock' in navigator && !document.hidden) {
				asked = true;
				lock = await navigator.wakeLock.request('screen');
				lock.addEventListener('release', () => { lock = null; });
			} else if (!on && lock !== null) {
				await lock.release();
			}
		} catch (e) { /* il telefono lo nega con poca batteria: si gioca lo stesso */ }
		asked = false;
	}

	function listen(mine) {
		channel = mine;
		mine.onopen = () => { if (channel === mine) heard = performance.now(); };
		mine.onmessage = (message) => {
			if (channel !== mine) return;
			if (message.data === 'bye') {
				dropCode();
				return ask('The other player ended the session.');
			}
			heard = performance.now();
		};
	}

	async function call() {
		if (peer) peer.close();
		if (near) {
			peer = new WebSocket('ws://' + location.hostname + ':' + (Number(location.port) + 1) + '/' + room);
			return listen(peer);
		}
		peer = new RTCPeerConnection();
		const pc = peer;
		// Un messaggio perso non si rimanda (il dopo dice già tutto), ma uno vecchio non deve passare davanti a uno nuovo.
		listen(pc.createDataChannel('stick', { ordered: true, maxRetransmits: 0 }));
		pc.onconnectionstatechange = () => { if (pc.connectionState === 'failed' && peer === pc) heard = -1e9; };
		const id = Math.random().toString(36).slice(2);
		await pc.setLocalDescription(await pc.createOffer());
		if (pc.iceGatheringState !== 'complete') {
			await Promise.race([wait(2000), new Promise((resolve) => pc.addEventListener('icegatheringstatechange', () => {
				if (pc.iceGatheringState === 'complete') resolve();
			}))]);
		}
		if (peer !== pc) return;
		await meet({ do: 'offer', code: room, id, sdp: pc.localDescription.sdp });
		for (let i = 0; i < 12 && peer === pc; i++) {
			await wait(700);
			const { answer } = await meet({ do: 'read', code: room });
			if (answer && answer.id === id && peer === pc) {
				await pc.setRemoteDescription({ type: 'answer', sdp: answer.sdp });
				return;
			}
		}
	}

	function say() {
		const on = alive();
		status.classList.toggle('on', on);
		$('pad').classList.toggle('off', !on);
		status.textContent = on ? 'Connected. Fly!' : linked ? 'Reconnecting…' : tries > 1 ? 'No link yet. Are both phones on the same Wi-Fi?' : 'Connecting…';
	}

	// Finché non si esce, il collegamento si tiene: se manca si riprova. Il codice sbagliato si dice subito.
	async function keep(mine, code) {
		let saved = 0;
		let found = performance.now();
		next = 0;
		while (turn === mine) {
			if (alive()) {
				linked = true;
				next = 0;
				found = performance.now();
				if (found - saved > 5000) { saved = found; keepCode(); }
			} else if (!document.hidden && Date.now() >= next) {
				next = Date.now() + (near ? 2500 : 9000);
				try {
					say();
					await call();
					tries++;
				} catch (e) {
					// Dopo esserci stati, la stanza può mancare un momento: chi gioca la riapre con lo stesso codice.
					if (e.gone && turn === mine && (!linked || performance.now() - found > RECENT)) {
						dropCode();
						$('code').value = code;
						return ask('That code is not open. Check it on the other phone.');
					}
				}
			}
			if (turn !== mine) return;
			say();
			awake(true);
			await wait(400);
		}
	}

	function join(code) {
		if (!near && !('RTCPeerConnection' in window)) return ask('This browser cannot connect the two phones.');
		room = code;
		tries = 0;
		linked = false;
		heard = -1e9;
		$('code').blur();
		screen(false);
		say();
		keep(++turn, room);
	}

	$('enter').addEventListener('submit', (event) => {
		event.preventDefault();
		const typed = near ? location.pathname.slice(1) : $('code').value.trim().toUpperCase();
		if (typed.length === 4) join(typed);
	});

	$('leave').addEventListener('click', () => {
		dropCode();
		const old = peer;
		if (open()) channel.send('bye');
		peer = channel = null;
		if (old) setTimeout(() => old.close(), 200);
		ask('You left the game.');
	});

	// Tornando sulla pagina si dà al collegamento il tempo di farsi sentire.
	document.addEventListener('visibilitychange', () => {
		if (document.hidden) return rest();
		if (open()) heard = performance.now();
		next = 0;
	});

	setInterval(send, 25);

	// La levetta: il pollice si appoggia dovunque nel riquadro e la base gli va sotto; il pomello lo segue fino al bordo, ma
	// quello che conta è la strada fatta, punto per punto, come il dito di chi gioca.
	const area = $('area');
	const tilt = (event) => {
		const reach = base.offsetWidth * 0.32;
		let dx = event.clientX - from[0];
		let dy = event.clientY - from[1];
		const far = Math.hypot(dx, dy);
		if (far > reach) {
			dx *= reach / far;
			dy *= reach / far;
		}
		knob.style.transform = 'translate(' + dx + 'px,' + dy + 'px)';
	};
	area.addEventListener('pointerdown', (event) => {
		event.preventDefault();
		if (finger !== null) return;
		finger = event.pointerId;
		from = last = [event.clientX, event.clientY];
		area.setPointerCapture(finger);
		const box = area.getBoundingClientRect();
		base.style.left = event.clientX - box.left - base.offsetWidth / 2 + 'px';
		base.style.top = event.clientY - box.top - base.offsetHeight / 2 + 'px';
		base.classList.add('held');
		tilt(event);
	});
	area.addEventListener('pointermove', (event) => {
		if (event.pointerId !== finger) return;
		const k = Number(sens.value) / Math.min(window.innerWidth, window.innerHeight);
		x += (event.clientX - last[0]) * k;
		y += (event.clientY - last[1]) * k;
		last = [event.clientX, event.clientY];
		tilt(event);
		send();      // subito, senza aspettare il prossimo giro: l'aereo sta col dito
	});
	const lift = (event) => {
		if (event.pointerId === finger) rest();
	};
	area.addEventListener('pointerup', lift);
	area.addEventListener('pointercancel', lift);

	for (const key of document.querySelectorAll('[data-tap]')) {
		key.addEventListener('pointerdown', (event) => {
			event.preventDefault();
			taps[key.dataset.tap]++;
			send();
			key.classList.add('hit');
			setTimeout(() => key.classList.remove('hit'), 120);
		});
	}
	document.addEventListener('contextmenu', (event) => event.preventDefault());

	// Ricaricata o riaperta (l'iPhone chiude le pagine in secondo piano): si rientra da soli con il codice di prima.
	if (near) {
		$('code').hidden = document.querySelector('#enter a').hidden = true;
		return join(location.pathname.slice(1));
	}
	try {
		const kept = JSON.parse(localStorage.getItem(KEPT));
		if (kept && Date.now() - kept.at < RECENT) join(String(kept.code));
	} catch (e) { /* niente codice tenuto */ }
}());
