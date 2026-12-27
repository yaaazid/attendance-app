/* Pembaca wajah di browser. Semua dihitung di perangkat ini, gambar kamera tidak pernah dikirim ke mana pun. */
window.Wajah = (() => {
  const dasar = new URL('.', document.currentScript.src).href;
  let video, aliran, siap, sibuk = false;
  const skrip = (u) => new Promise((ya, tidak) => { const s = document.createElement('script'); s.src = u; s.onload = ya; s.onerror = () => tidak(new Error('mesin')); document.head.append(s); });
  const muat = () => (siap ??= (async () => {
    await skrip(dasar + 'face-api.js');
    const f = window.faceapi;
    try { await f.tf.setBackend('webgl'); await f.tf.ready(); } catch { await f.tf.setBackend('cpu'); await f.tf.ready(); }
    await Promise.all([f.nets.tinyFaceDetector, f.nets.faceLandmark68Net, f.nets.faceRecognitionNet].map((n) => n.loadFromUri(dasar + 'model')));
  })().catch((e) => { siap = null; throw e; }));
  const pilihan = (n) => new faceapi.TinyFaceDetectorOptions({ inputSize: n, scoreThreshold: 0.35 });
  return {
    async mulai(el) {
      if (!navigator.mediaDevices?.getUserMedia) throw new Error('tanpa-kamera');
      video = el;
      try { aliran = await navigator.mediaDevices.getUserMedia({ audio: false, video: { facingMode: 'user', width: { ideal: 960 }, height: { ideal: 1280 } } }); }
      catch (e) { throw new Error(e.name === 'NotAllowedError' ? 'ditolak' : 'tanpa-kamera'); }
      Object.assign(el, { srcObject: aliran, muted: true, playsInline: true }); await el.play(); await muat();
      // hitungan pertama paling lambat, jadi dipanaskan dulu
      await faceapi.detectAllFaces(el, pilihan(320)).withFaceLandmarks();
    },
    /* [jumlah wajah, tengah x, tengah y, tinggi (0..1 dari gambar), toleh (-1..1, positif = ke kiri orangnya), miring] */
    async baca() {
      if (sibuk || !video || video.readyState < 2) return null;
      sibuk = true;
      try {
        const d = await faceapi.detectAllFaces(video, pilihan(320)).withFaceLandmarks(), W = video.videoWidth, H = video.videoHeight; if (!d.length) return [0, 0, 0, 0, 0, 0];
        const a = d.reduce((m, x) => (x.detection.box.area > m.detection.box.area ? x : m)), b = a.detection.box, p = a.landmarks.positions, k = p[0], n = p[16], h = p[30], t = ((h.x - k.x) * (n.x - k.x) + (h.y - k.y) * (n.y - k.y)) / ((n.x - k.x) ** 2 + (n.y - k.y) ** 2);
        return [d.filter((x) => x.detection.box.area > b.area * 0.25).length, (b.x + b.width / 2) / W, (b.y + b.height / 2) / H, b.height / H, Math.max(-1, Math.min(1, (t - 0.5) * 2)), Math.atan2(n.y - k.y, n.x - k.x)];
      } finally { sibuk = false; }
    },
    /* 128 angka ciri wajah, rata-rata dari tiga gambar supaya stabil */
    async sidik() {
      const s = []; for (let i = 0; i < 6 && s.length < 3; i++) { const d = await faceapi.detectSingleFace(video, pilihan(416)).withFaceLandmarks().withFaceDescriptor(); if (d) s.push(d.descriptor); }
      return s.length ? Array.from(s[0], (_, i) => s.reduce((a, d) => a + d[i], 0) / s.length) : [];
    },
    berhenti() { aliran?.getTracks().forEach((t) => t.stop()); aliran = null; if (video) video.srcObject = null; video = null; },
  };
})();
