// Le musiche suonate direttamente dal browser. Decodificarle nel motore ferma il gioco fino a due secondi su un telefono lento, e
// succede in volo, quando un brano arriva a partita iniziata; qui lo fa il browser per conto suo. Lo usa
// scripts/audio/musica_browser.gd; se questo browser non legge gli Ogg, le musiche tornano al motore.
(function () {
	'use strict';
	// iPhone e iPad: con l'interruttore del silenzioso l'audio di una pagina tace, anche quello di un gioco. Da Safari 16.4 la
	// pagina può dichiararsi «riproduzione» e suonare comunque. Col gioco muto torna «ambiente», così non ferma la musica
	// che chi gioca sta ascoltando. La chiama scripts/audio/audio.gd.
	window.auroraSessione = (muto) => {
		if (!navigator.audioSession) return;
		try { navigator.audioSession.type = muto ? 'ambient' : 'playback'; } catch (e) { /* resta com'era */ }
	};
	window.auroraSessione(false);

	const Contesto = window.AudioContext || window.webkitAudioContext;
	if (!Contesto) return;

	// Si usa l'uscita audio del motore: è lui a crearla e a riattivarla al primo tocco.
	let ctx = null;
	window.AudioContext = class extends Contesto {
		constructor(opzioni) { super(opzioni); ctx = this; }
	};

	// Pagina nascosta, telefono bloccato, altra app: tace tutto. Il gioco lì è fermo e non può spegnere i suoi rumori, e una
	// pagina «riproduzione» sull'iPhone continuerebbe a far girare il motore in sottofondo.
	document.addEventListener('visibilitychange', () => {
		if (!ctx) return;
		(document.hidden ? ctx.suspend() : ctx.resume()).catch(() => {});      // se non riparte da solo, riparte al primo tocco
	});

	const ANTICIPO = 0.02;      // secondi: gli strati partono tutti nello stesso istante, appena avanti
	const tracce = new Map();   // nome → { stato, buffer, durata, ciclo }
	const lettori = [null, null];
	const APERTO = 20000;       // hertz: da qui in su il filtro è come se non ci fosse
	let filtro = null;          // passa-basso comune: pausa, pericolo, momenti di calma

	function uscita() {
		if (!filtro) {
			filtro = ctx.createBiquadFilter();
			filtro.type = 'lowpass';
			filtro.Q.value = -3;    // in decibel: nessuna gobba prima del taglio
			filtro.frequency.value = APERTO;
			filtro.connect(ctx.destination);
		}
		return filtro;
	}

	// In fondo a un ciclo ci sono «coda» secondi del suo inizio: sfumati sull'attacco, la fine ci passa sopra senza scatti.
	function cuci(buffer, coda) {
		const c = Math.round(coda * buffer.sampleRate), n = buffer.length - c;
		for (let k = 0; k < buffer.numberOfChannels; k++) {
			const x = buffer.getChannelData(k);
			for (let i = 0; i < c; i++) x[i] = x[n + i] + (x[i] - x[n + i]) * i / c;
		}
		return n / buffer.sampleRate;
	}

	function trascorso(l) {
		return l.fermo ? l.da : Math.max(0, ctx.currentTime - l.inizio);
	}

	function avvia(l) {
		l.inizio = ctx.currentTime + ANTICIPO - l.da;
		l.sorgenti = l.strati.map((t, i) => {
			if (!t.ciclo && l.da >= t.durata) return null;
			const s = ctx.createBufferSource();
			s.buffer = t.buffer;
			s.loop = t.ciclo;
			s.loopEnd = t.durata;
			s.connect(l.guadagni[i]);
			s.start(ctx.currentTime + ANTICIPO, l.da % t.durata);
			return s;
		});
		l.fermo = false;
	}

	function zittisci(l) {
		l.da = trascorso(l);
		l.fermo = true;
		for (const s of l.sorgenti) if (s) s.stop();
	}

	window.auroraMusica = {
		disponibile: () => ctx !== null,

		// Comincia a decodificare. `testo` è il file in base64.
		apri(nome, testo, coda, ciclo) {
			const t = { stato: 0, buffer: null, durata: 0, ciclo };
			tracce.set(nome, t);
			const lettere = atob(testo), dati = new Uint8Array(lettere.length);
			for (let i = 0; i < dati.length; i++) dati[i] = lettere.charCodeAt(i);
			ctx.decodeAudioData(dati.buffer).then((buffer) => {
				t.durata = cuci(buffer, ciclo ? coda : 0);
				t.buffer = buffer;
				t.stato = 1;
			}).catch(() => { t.stato = -1; });
		},
		// 0 in corso, 1 pronta, -1 il browser non la legge.
		stato: (nome) => (tracce.has(nome) ? tracce.get(nome).stato : -1),
		libera(nome) { tracce.delete(nome); },

		// Avvia gli strati di un brano («teatro_01_base,teatro_01_ritmo») su uno dei due lettori.
		suona(i, nomi, a, b, c) {
			this.ferma(i);
			const strati = nomi.split(',').map((nome) => tracce.get(nome));
			const guadagni = strati.map((_, k) => {
				const g = ctx.createGain();
				g.gain.value = [a, b, c][k];
				g.connect(uscita());
				return g;
			});
			lettori[i] = { strati, guadagni, sorgenti: [], da: 0, inizio: 0, fermo: true };
			avvia(lettori[i]);
		},
		volumi(i, a, b, c) {
			const l = lettori[i];
			if (l) l.guadagni.forEach((g, k) => g.gain.setTargetAtTime([a, b, c][k], ctx.currentTime, 0.012));
		},
		taglio(hz) {
			uscita().frequency.setTargetAtTime(Math.min(hz, APERTO, ctx.sampleRate / 2), ctx.currentTime, 0.012);
		},
		ferma(i) {
			const l = lettori[i];
			if (!l) return;
			lettori[i] = null;
			for (const g of l.guadagni) g.gain.setTargetAtTime(0, ctx.currentTime, 0.004);
			for (const s of l.sorgenti) if (s && !l.fermo) s.stop(ctx.currentTime + 0.03);
			setTimeout(() => l.guadagni.forEach((g) => g.disconnect()), 200);
		},
		sospendi(i, si) {
			const l = lettori[i];
			if (!l || l.fermo === si) return;
			if (si) zittisci(l); else avvia(l);
		},
		posizione(i) {
			const l = lettori[i];
			if (!l) return 0;
			return l.strati[0].ciclo ? trascorso(l) % l.strati[0].durata : Math.min(trascorso(l), l.strati[0].durata);
		},
		finito(i) {
			const l = lettori[i];
			return !l || l.strati.every((t) => !t.ciclo && trascorso(l) >= t.durata);
		},
	};
})();
