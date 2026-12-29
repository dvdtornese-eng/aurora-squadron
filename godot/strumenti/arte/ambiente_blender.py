"""Base comune per cuocere gli elementi del terreno con Blender (bpy): scena ortografica dall'alto, sole a 315 gradi.

Coordinate del modello in unita' di gioco: x a destra, y in alto (nord dell'immagine), z verso la camera.
"""
import math, os, sys
import numpy as np
import bpy
import effetti_comune as C

FILI = int(os.environ.get("FILI", "2"))

def scena(sole=4.2, cielo=.75, angolo=2.5, campioni=28):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"; c = s.cycles
    c.device = "CPU"; c.samples = campioni; c.use_denoising = True
    try: c.denoiser = "OPENIMAGEDENOISE"
    except Exception: pass
    c.max_bounces = 5; c.diffuse_bounces = 3; c.transparent_max_bounces = 8; c.use_adaptive_sampling = True; c.adaptive_threshold = .03
    s.render.threads_mode = "FIXED"; s.render.threads = FILI
    s.render.film_transparent = True; c.pixel_filter_type = "BLACKMAN_HARRIS"; c.filter_width = 1.3
    s.view_settings.view_transform = "Standard"; s.view_settings.look = "None"
    s.render.image_settings.file_format = "PNG"; s.render.image_settings.color_mode = "RGBA"; s.render.image_settings.color_depth = "16"
    w = bpy.data.worlds.new("cielo"); s.world = w; w.use_nodes = True
    bg = w.node_tree.nodes.get("Background") or w.node_tree.nodes.new("ShaderNodeBackground")
    bg.inputs[0].default_value = (.52, .70, 1.0, 1); bg.inputs[1].default_value = cielo
    L = bpy.data.lights.new("sole", "SUN"); L.energy = sole; L.color = (1.0, .93, .80); L.angle = math.radians(angolo)
    o = bpy.data.objects.new("sole", L); s.collection.objects.link(o)
    from mathutils import Vector
    o.rotation_euler = Vector((-.4545, .4545, .766)).to_track_quat("Z", "Y").to_euler()
    cam = bpy.data.cameras.new("cam"); cam.type = "ORTHO"; cam.clip_end = 1000
    co = bpy.data.objects.new("cam", cam); s.collection.objects.link(co); co.location = (0, 0, 300); s.camera = co
    return s

def materiale(nome, ruv=.6, traslu=0.0, metallo=0.0, spec=.4, attr="Col", bump=None, colore=None):
    m = bpy.data.materials.get(nome)
    if m: return m
    m = bpy.data.materials.new(nome); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial"); b = nt.nodes.new("ShaderNodeBsdfPrincipled")
    b.inputs["Roughness"].default_value = ruv; b.inputs["Metallic"].default_value = metallo
    if "Specular IOR Level" in b.inputs: b.inputs["Specular IOR Level"].default_value = spec
    if colore is None:
        a = nt.nodes.new("ShaderNodeAttribute"); a.attribute_name = attr; src = a.outputs["Color"]; nt.links.new(src, b.inputs["Base Color"])
    else:
        b.inputs["Base Color"].default_value = (*colore, 1); src = None
    if bump:
        n = nt.nodes.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = bump[0]; n.inputs["Detail"].default_value = 6
        tc = nt.nodes.new("ShaderNodeTexCoord"); nt.links.new(tc.outputs["Object"], n.inputs["Vector"])
        bb = nt.nodes.new("ShaderNodeBump"); bb.inputs["Strength"].default_value = bump[1]; bb.inputs["Distance"].default_value = bump[2] if len(bump) > 2 else .3
        nt.links.new(n.outputs[0], bb.inputs["Height"]); nt.links.new(bb.outputs["Normal"], b.inputs["Normal"])
    if traslu > 0:
        t = nt.nodes.new("ShaderNodeBsdfTranslucent"); mx = nt.nodes.new("ShaderNodeMixShader"); mx.inputs[0].default_value = traslu
        if src: nt.links.new(src, t.inputs["Color"])
        nt.links.new(b.outputs[0], mx.inputs[1]); nt.links.new(t.outputs[0], mx.inputs[2]); nt.links.new(mx.outputs[0], out.inputs["Surface"])
    else: nt.links.new(b.outputs[0], out.inputs["Surface"])
    return m

def lin(c):
    if isinstance(c, str): c = [int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return C.lineare(np.asarray(c, np.float32))

class Mucchio:
    """accumula facce (stesso numero di lati per blocco) con un colore per faccia"""
    def __init__(s): s.v = []; s.f = []; s.c = []; s.n = 0
    def quad(s, P, col):
        """P: (N,4,3); col: (3,) o (N,3) lineare"""
        P = np.asarray(P, np.float32); N = len(P); s.v.append(P.reshape(-1, 3)); s.f.append(np.arange(N * 4).reshape(N, 4) + s.n); s.n += N * 4
        s.c.append(np.broadcast_to(np.asarray(col, np.float32), (N, 3)))
    def griglia(s, G, col):
        """G: (A,B,3) superficie a griglia; col (3,) o (A-1,B-1,3)"""
        a, b = G.shape[:2]; i = np.arange(a * b).reshape(a, b)
        F = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4) + s.n
        s.v.append(G.reshape(-1, 3).astype(np.float32)); s.f.append(F); s.n += a * b
        s.c.append(np.broadcast_to(np.asarray(col, np.float32).reshape(-1, 3), (len(F), 3)))
    def scatola(s, c, d, col, rot=0, svaso=1.0):
        """c centro, d dimensioni; svaso rimpicciolisce la faccia alta"""
        x, y, z = np.array(d) / 2.; b = np.array([[-x, -y, -z], [x, -y, -z], [x, y, -z], [-x, y, -z]]); t = b.copy(); t[:, 2] = z; t[:, :2] *= svaso
        p = np.r_[b, t]; r = np.array([[math.cos(rot), -math.sin(rot), 0], [math.sin(rot), math.cos(rot), 0], [0, 0, 1]]); p = p @ r.T + np.array(c)
        s.quad(np.array([[p[0], p[3], p[2], p[1]], [p[4], p[5], p[6], p[7]], [p[0], p[1], p[5], p[4]], [p[1], p[2], p[6], p[5]], [p[2], p[3], p[7], p[6]], [p[3], p[0], p[4], p[7]]]), col)
    def cilindro(s, a, b, r0, r1, col, n=12, tappo=True):
        a, b = np.array(a, float), np.array(b, float); d = b - a; d /= np.linalg.norm(d) + 1e-9
        u = np.cross(d, [0, 0, 1.0]); u = u / np.linalg.norm(u) if np.linalg.norm(u) > 1e-3 else np.array([1.0, 0, 0]); w = np.cross(d, u)
        t = np.linspace(0, 2 * np.pi, n + 1); anel = np.cos(t)[:, None] * u + np.sin(t)[:, None] * w
        A = a + anel * r0; B = b + anel * r1; s.quad(np.stack([A[:-1], A[1:], B[1:], B[:-1]], 1), col)
        if tappo:
            for ce, R in ((a, A), (b, B)): s.quad(np.stack([np.broadcast_to(ce, R[:-1].shape), R[:-1], R[1:], np.broadcast_to(ce, R[:-1].shape)], 1), col)
    def oggetto(s, nome, mat, liscia=False):
        v = np.concatenate(s.v); f = np.concatenate(s.f); c = np.concatenate(s.c)
        me = bpy.data.meshes.new(nome); me.vertices.add(len(v)); me.vertices.foreach_set("co", v.astype(np.float32).ravel())
        me.loops.add(f.size); me.loops.foreach_set("vertex_index", f.astype(np.int32).ravel())
        me.polygons.add(len(f)); me.polygons.foreach_set("loop_start", np.arange(0, f.size, 4, dtype=np.int32))
        try: me.polygons.foreach_set("loop_total", np.full(len(f), 4, np.int32))
        except Exception: pass
        a = me.attributes.new("Col", "FLOAT_COLOR", "CORNER"); cc = np.ones((f.size, 4), np.float32); cc[:, :3] = np.repeat(np.maximum(c, 0), 4, 0); a.data.foreach_set("color", cc.ravel())
        me.update(calc_edges=True); me.validate()
        if liscia:
            me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), bool)); me.update()
        me.materials.append(mat); o = bpy.data.objects.new(nome, me); bpy.context.scene.collection.objects.link(o); return o

def togli_tutto():
    for o in list(bpy.data.objects):
        if o.type == "MESH": bpy.data.objects.remove(o, do_unlink=True)
    for m in list(bpy.data.meshes):
        if m.users == 0: bpy.data.meshes.remove(m)

def scatta(w, h=None, scala=4, ss=2, cx=0, cy=0):
    """rende il riquadro w x h unita'; restituisce RGBA dritto float (sRGB)"""
    h = h or w; s = bpy.context.scene; W, H = round(w * scala * ss), round(h * scala * ss)
    s.render.resolution_x = W; s.render.resolution_y = H; s.render.resolution_percentage = 100
    cam = s.camera; cam.data.ortho_scale = max(w, h); cam.location.x = cx; cam.location.y = cy
    p = f"/tmp/aurora_prove/_r{os.getpid()}.exr"; s.render.image_settings.file_format = "OPEN_EXR"; s.render.image_settings.color_mode = "RGBA"; s.render.image_settings.color_depth = "32"
    s.render.filepath = p; fd = os.dup(1); nul = os.open(os.devnull, os.O_WRONLY); sys.stdout.flush(); os.dup2(nul, 1)
    try: bpy.ops.render.render(write_still=True)
    finally: os.dup2(fd, 1); os.close(fd); os.close(nul)
    im = bpy.data.images.load(p); a = np.empty(W * H * 4, np.float32); im.pixels.foreach_get(a); bpy.data.images.remove(im); os.remove(p)
    a = a.reshape(H, W, 4)[::-1].copy()                      # EXR: lineare premoltiplicato, riga 0 in basso
    al = np.clip(a[..., 3:4], 0, 1); c = a[..., :3] / np.maximum(al, 1e-4)
    c = c * 1.0; c = np.where(c > .78, .78 + .22 * (1 - np.exp(-(c - .78) / .22)), c)   # spalla morbida sulle alte luci
    o = np.concatenate([C.srgb(c), al], -1).astype(np.float32)
    return C.riduci(o, round(w * scala), round(h * scala)) if ss != 1 else o

def ritocca(im, contrasto=1.0, satura=1.0, lum=1.0):
    c = im[..., :3]; g = c @ np.array([.3, .59, .11], np.float32); c = g[..., None] + (c - g[..., None]) * satura
    c = np.clip((c - .45) * contrasto + .45, 0, 1) * lum; o = im.copy(); o[..., :3] = np.clip(c, 0, 1); return o
