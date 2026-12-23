// Il lato di chi gioca: il riquadro «2P» con l'indirizzo per l'amico e la levetta che arriva dal suo telefono.
// Il gioco (scripts/services/remote_pad.gd) legge window.auroraDue.read() a ogni fotogramma.
(function () {
	'use strict';

	const chip = document.body.appendChild(document.createElement('button'));
	const card = document.body.appendChild(document.createElement('div'));
	chip.id = 'due-chip';
	chip.textContent = '2P';
	card.id = 'due-card';
	card.hidden = true;
	const line = (tag, text) => {
		const el = card.appendChild(document.createElement(tag));
		el.textContent = text;
		return el;
	};
	line('h2', 'PLAYER 2');
	line('p', 'On the other phone, same Wi-Fi, open:');
	const where = line('strong', '…');
	const status = line('p', 'Waiting…');
	line('small', 'Tap here to close.');
	chip.addEventListener('click', () => { card.hidden = !card.hidden; });
	card.addEventListener('click', () => { card.hidden = true; });

	const json = (path, body) => fetch(path, body ? { method: 'POST', body: JSON.stringify(body) } : { cache: 'no-store' }).then((r) => r.json());
	const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
	json('due/info').then((info) => { where.textContent = info.join.replace('http://', ''); }).catch(() => {});

	let stick = '';
	let at = 0;
	let channel = null;
	let peer = null;
	let seen = null;
	const direct = () => channel !== null && channel.readyState === 'open' && performance.now() - at < 1500;

	function take(text) {
		stick = text;
		at = performance.now();
	}

	window.auroraDue = { read: () => (performance.now() - at < 1500 ? stick : '') };

	async function answer(offer) {
		if (peer) peer.close();
		channel = null;
		peer = new RTCPeerConnection();
		peer.ondatachannel = (event) => {
			channel = event.channel;
			channel.onmessage = (message) => take(String(message.data));
		};
		await peer.setRemoteDescription({ type: 'offer', sdp: offer.sdp });
		await peer.setLocalDescription(await peer.createAnswer());
		await complete(peer);
		await json('due/answer', { id: offer.id, sdp: peer.localDescription.sdp });
	}

	// Un solo scambio: si aspetta di avere tutti gli indirizzi prima di mandarlo.
	function complete(pc) {
		if (pc.iceGatheringState === 'complete') return Promise.resolve();
		return Promise.race([wait(2000), new Promise((resolve) => pc.addEventListener('icegatheringstatechange', () => {
			if (pc.iceGatheringState === 'complete') resolve();
		}))]);
	}

	// Chi chiede di collegarsi.
	(async function meet() {
		for (;;) {
			try {
				const offer = await json('due/offer');
				if (offer && offer.id !== seen) {
					seen = offer.id;
					if ('RTCPeerConnection' in window) await answer(offer);
				}
			} catch (e) { console.warn('2P', e.message); }
			await wait(700);
		}
	}());

	// Se i due telefoni non si vedono direttamente, la levetta passa dal computer.
	(async function relay() {
		for (;;) {
			let got = null;
			if (!direct()) {
				try {
					got = await json('due/stick');
					if (got) take(got);
				} catch (e) { /* si riprova */ }
			}
			await wait(got ? 15 : 250);
		}
	}());

	setInterval(() => {
		const on = performance.now() - at < 1500;
		chip.classList.toggle('on', on);
		status.textContent = !on ? 'Waiting…' : direct() ? 'Connected (phone to phone).' : 'Connected (through the computer).';
	}, 500);
}());
