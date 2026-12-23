// Il telefono del secondo giocatore: una levetta che nasce dove si appoggia il pollice.
(function () {
	'use strict';

	const RADIUS = 60;          // punti di corsa per andare al massimo
	const status = document.getElementById('status');
	const base = document.getElementById('base');
	const knob = document.getElementById('knob');
	const json = (path, body) => fetch(path, body ? { method: 'POST', body: JSON.stringify(body) } : { cache: 'no-store' }).then((r) => r.json());
	const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

	let x = 0;
	let y = 0;
	let finger = null;
	let from = null;

	function show(dx, dy) {
		knob.style.transform = 'translate(' + dx + 'px,' + dy + 'px)';
	}

	document.addEventListener('pointerdown', (event) => {
		if (finger !== null) return;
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

	let peer = null;
	let channel = null;
	let relayed = false;
	const open = () => channel !== null && channel.readyState === 'open';

	async function call() {
		if (!('RTCPeerConnection' in window)) return;
		if (peer) peer.close();
		peer = new RTCPeerConnection();
		// Conta solo l'ultima posizione: un messaggio perso non si rimanda.
		channel = peer.createDataChannel('stick', { ordered: false, maxRetransmits: 0 });
		const pc = peer;
		const id = Math.random().toString(36).slice(2);
		await pc.setLocalDescription(await pc.createOffer());
		if (pc.iceGatheringState !== 'complete') {
			await Promise.race([wait(2000), new Promise((resolve) => pc.addEventListener('icegatheringstatechange', () => {
				if (pc.iceGatheringState === 'complete') resolve();
			}))]);
		}
		await json('/due/offer', { id, sdp: pc.localDescription.sdp });
		for (let i = 0; i < 12 && peer === pc; i++) {
			await wait(500);
			const reply = await json('/due/answer');
			if (reply && reply.id === id) {
				await pc.setRemoteDescription({ type: 'answer', sdp: reply.sdp });
				return;
			}
		}
	}

	// Finché non c'è il collegamento diretto si riprova ogni tanto.
	(async function keep() {
		for (;;) {
			if (!open() && !document.hidden) {
				try { await call(); } catch (e) { console.warn(e.message); }
			}
			await wait(8000);
		}
	}());

	(async function send() {
		for (;;) {
			if (!document.hidden) {
				const now = x.toFixed(2) + ',' + y.toFixed(2);
				if (open()) {
					channel.send(now);
					relayed = false;
				} else {
					try {
						await json('/due/stick', now);
						relayed = true;
					} catch (e) { relayed = false; }
				}
			}
			status.classList.toggle('on', open() || relayed);
			status.textContent = open() ? 'Connected (phone to phone)' : relayed ? 'Connected (through the computer)' : 'Looking for the game…';
			await wait(open() ? 25 : 40);
		}
	}());
}());
