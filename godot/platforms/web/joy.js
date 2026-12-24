// Il telefono del secondo giocatore: si scrive il codice, ci si collega al telefono che gioca (WebRTC, punto d'incontro
// incontro.php, accanto al gioco) e poi lo schermo è come quello di chi gioca: l'aereo segue il pollice trascinato, e sotto
// ci sono i tasti bomba, missili e speciale.
(function () {
	'use strict';

	const MEET = 'incontro.php';
	const SENS = 'aurora-joy-sensitivity';
	const $ = (id) => document.getElementById(id);
	const status = $('status');
	const dot = $('dot');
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
	let peer = null;
	let channel = null;
	let tries = 0;
	const open = () => channel !== null && channel.readyState === 'open';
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

	function screen(asking) {
		$('enter').hidden = !asking;
		$('pad').hidden = asking;
		document.body.classList.toggle('asking', asking);
		finger = null;
		dot.hidden = true;
	}

	function ask(text) {
		room = '';
		if (peer) peer.close();
		channel = null;
		screen(true);
		status.classList.remove('on');
		status.textContent = text;
	}
	screen(true);

	async function call() {
		if (peer) peer.close();
		peer = new RTCPeerConnection();
		const pc = peer;
		// Un messaggio perso non si rimanda (il dopo dice già tutto), ma uno vecchio non deve passare davanti a uno nuovo.
		channel = pc.createDataChannel('stick', { ordered: true, maxRetransmits: 0 });
		const id = Math.random().toString(36).slice(2);
		await pc.setLocalDescription(await pc.createOffer());
		if (pc.iceGatheringState !== 'complete') {
			await Promise.race([wait(2000), new Promise((resolve) => pc.addEventListener('icegatheringstatechange', () => {
				if (pc.iceGatheringState === 'complete') resolve();
			}))]);
		}
		await meet({ do: 'offer', code: room, id, sdp: pc.localDescription.sdp });
		for (let i = 0; i < 12 && peer === pc; i++) {
			await wait(700);
			const { answer } = await meet({ do: 'read', code: room });
			if (answer && answer.id === id) {
				await pc.setRemoteDescription({ type: 'answer', sdp: answer.sdp });
				return;
			}
		}
	}

	// Finché non c'è il collegamento si riprova; il codice sbagliato o scaduto si dice subito.
	async function keep(mine) {
		let next = 0;
		while (room === mine) {
			if (!open() && !document.hidden && Date.now() >= next) {
				next = Date.now() + 9000;
				try {
					await call();
					tries++;
				} catch (e) {
					if (e.gone) return ask('That code is not open. Check it on the other phone.');
				}
			}
			status.classList.toggle('on', open());
			status.textContent = open() ? 'Connected. Fly!' : tries > 1 ? 'No link yet. Are both phones on the same Wi-Fi?' : 'Connecting…';
			await wait(400);
		}
	}

	$('enter').addEventListener('submit', (event) => {
		event.preventDefault();
		const typed = $('code').value.trim().toUpperCase();
		if (typed.length !== 4) return;
		if (!('RTCPeerConnection' in window)) return ask('This browser cannot connect the two phones.');
		room = typed;
		tries = 0;
		$('code').blur();
		screen(false);
		keep(room);
	});

	setInterval(send, 25);

	// Il dito che trascina: uno solo, dovunque nel riquadro. Gli altri restano liberi per i tasti.
	const area = $('area');
	const show = (event) => { dot.style.transform = 'translate(' + event.clientX + 'px,' + event.clientY + 'px)'; };
	area.addEventListener('pointerdown', (event) => {
		event.preventDefault();
		if (finger !== null) return;
		finger = event.pointerId;
		last = [event.clientX, event.clientY];
		area.setPointerCapture(finger);
		dot.hidden = false;
		show(event);
	});
	area.addEventListener('pointermove', (event) => {
		if (event.pointerId !== finger) return;
		const k = Number(sens.value) / window.innerWidth;
		x += (event.clientX - last[0]) * k;
		y += (event.clientY - last[1]) * k;
		last = [event.clientX, event.clientY];
		show(event);
		send();      // subito, senza aspettare il prossimo giro: l'aereo sta col dito
	});
	const lift = (event) => {
		if (event.pointerId !== finger) return;
		finger = null;
		dot.hidden = true;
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
			if (navigator.vibrate) navigator.vibrate(20);
		});
	}
	document.addEventListener('contextmenu', (event) => event.preventDefault());
}());
