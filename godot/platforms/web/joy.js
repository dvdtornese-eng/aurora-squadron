// Il telefono del secondo giocatore: si scrive il codice, ci si collega al telefono che gioca (WebRTC, punto d'incontro
// incontro.php, accanto al gioco) e poi il pollice è una levetta, che nasce dove si appoggia.
(function () {
	'use strict';

	const MEET = 'incontro.php';
	const RADIUS = 60;          // punti di corsa per andare al massimo
	const $ = (id) => document.getElementById(id);
	const status = $('status');
	const base = $('base');
	const knob = $('knob');
	const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
	const meet = (body) => fetch(MEET, { method: 'POST', headers: { 'X-Aurora-Due': '1' }, body: JSON.stringify(body), cache: 'no-store' })
		.then((r) => {
			if (!r.ok) throw Object.assign(new Error('HTTP ' + r.status), { gone: r.status === 404 });
			return r.json();
		});

	let x = 0;
	let y = 0;
	let finger = null;
	let from = null;
	let room = '';
	let peer = null;
	let channel = null;
	let tries = 0;
	const open = () => channel !== null && channel.readyState === 'open';

	function ask(text) {
		room = '';
		if (peer) peer.close();
		channel = null;
		$('enter').hidden = false;
		$('hint').hidden = base.hidden = true;
		document.body.classList.add('asking');
		status.classList.remove('on');
		status.textContent = text;
	}
	document.body.classList.add('asking');

	async function call() {
		if (peer) peer.close();
		peer = new RTCPeerConnection();
		const pc = peer;
		// Conta solo l'ultima posizione: un messaggio perso non si rimanda.
		channel = pc.createDataChannel('stick', { ordered: false, maxRetransmits: 0 });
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
		$('enter').hidden = true;
		$('hint').hidden = false;
		document.body.classList.remove('asking');
		keep(room);
	});

	setInterval(() => {
		if (open() && !document.hidden) channel.send(x.toFixed(2) + ',' + y.toFixed(2));
	}, 25);

	const show = (dx, dy) => { knob.style.transform = 'translate(' + dx + 'px,' + dy + 'px)'; };
	document.addEventListener('pointerdown', (event) => {
		if (finger !== null || document.body.classList.contains('asking')) return;
		finger = event.pointerId;
		from = [event.clientX, event.clientY];
		base.style.left = from[0] + 'px';
		base.style.top = from[1] + 'px';
		base.hidden = false;
		show(0, 0);
	});
	document.addEventListener('pointermove', (event) => {
		if (event.pointerId !== finger) return;
		let dx = event.clientX - from[0];
		let dy = event.clientY - from[1];
		const far = Math.hypot(dx, dy);
		if (far > RADIUS) {
			dx *= RADIUS / far;
			dy *= RADIUS / far;
		}
		x = dx / RADIUS;
		y = dy / RADIUS;
		show(dx, dy);
	});
	const lift = (event) => {
		if (event.pointerId !== finger) return;
		finger = null;
		x = y = 0;
		base.hidden = true;
	};
	document.addEventListener('pointerup', lift);
	document.addEventListener('pointercancel', lift);
	document.addEventListener('contextmenu', (event) => event.preventDefault());
}());
