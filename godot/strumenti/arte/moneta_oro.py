"""La moneta d'oro vero: python moneta_oro.py   (basta numpy e pillow; dopo `ambiente_icone.py`, che la disegna)

Nel giro la faccia di tre quarti usciva marrone, e in volo la moneta sembrava bronzo. Qui ogni fotogramma tiene il suo disegno, ma le luci
vanno dall'ambra all'oro giallo e al giallo chiaro, uguali per tutto il giro. Scrive assets/ui/icons/coin.webp."""
import os
import numpy as np
from PIL import Image

DOVE = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'ui', 'icons', 'coin.webp')
LATO = 64
GRADINI = np.array([0.0, .22, .50, .80, 1.0])
ORO = np.array([(190, 118, 4), (246, 180, 18), (255, 210, 38), (255, 232, 96), (255, 248, 184)], float)

foglio = np.asarray(Image.open(DOVE).convert('RGBA'), float).copy()
for k in range(foglio.shape[1] // LATO):
    f = foglio[:, k * LATO:(k + 1) * LATO]
    luce, pieno = f[..., :3] @ (.35, .55, .10), f[..., 3] > 128
    basso, alto = np.percentile(luce[pieno], (3, 97))
    t = np.clip((luce - basso) / max(1.0, alto - basso), 0, 1)
    f[..., :3] = np.stack([np.interp(t, GRADINI, ORO[:, c]) for c in range(3)], -1)
Image.fromarray((foglio + .5).clip(0, 255).astype(np.uint8), 'RGBA').save(DOVE, lossless=True, method=6)
