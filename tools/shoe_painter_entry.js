import * as THREE from 'three';
import {GLTFLoader} from 'three/examples/jsm/loaders/GLTFLoader.js';
import {DRACOLoader} from 'three/examples/jsm/loaders/DRACOLoader.js';
import {OrbitControls} from 'three/examples/jsm/controls/OrbitControls.js';

const TEXTURE_SIZE = 1024;

function post(type, id, surface) {
  if (!window.DesignEvent) return;
  window.DesignEvent.postMessage(JSON.stringify({
    type,
    id: id || null,
    surface: surface || null,
  }));
}

function encodeTarget(materialIndex, u, v) {
  return `uv|${materialIndex}|${u.toFixed(7)}|${v.toFixed(7)}`;
}

function decodeTarget(value) {
  if (typeof value !== 'string') return null;
  const parts = value.split('|');
  if (parts.length !== 4 || parts[0] !== 'uv') return null;
  const materialIndex = Number(parts[1]);
  const u = Number(parts[2]);
  const v = Number(parts[3]);
  if (![materialIndex, u, v].every(Number.isFinite)) return null;
  return {materialIndex, u, v};
}

function parseHexColor(value) {
  const color = new THREE.Color(value || '#000000');
  return `#${color.getHexString()}`;
}

function loadStickerImage(src) {
  return new Promise((resolve, reject) => {
    const image = new Image();
    image.onload = () => {
      try {
        const canvas = document.createElement('canvas');
        const maxSide = 768;
        const ratio = Math.min(1, maxSide / Math.max(image.naturalWidth || image.width, image.naturalHeight || image.height));
        canvas.width = Math.max(1, Math.round((image.naturalWidth || image.width) * ratio));
        canvas.height = Math.max(1, Math.round((image.naturalHeight || image.height) * ratio));
        const ctx = canvas.getContext('2d', {willReadFrequently: true});
        ctx.drawImage(image, 0, 0, canvas.width, canvas.height);

        // ลบเฉพาะพื้นขาวที่เชื่อมกับขอบรูป เพื่อไม่ทำลายรายละเอียดสีขาวด้านในสติกเกอร์
        const pixels = ctx.getImageData(0, 0, canvas.width, canvas.height);
        const data = pixels.data;
        const width = canvas.width;
        const height = canvas.height;
        const visited = new Uint8Array(width * height);
        const queue = new Int32Array(width * height);
        let read = 0;
        let write = 0;
        const isBackground = (pixel) => {
          const offset = pixel * 4;
          if (data[offset + 3] <= 8) return true;
          const min = Math.min(data[offset], data[offset + 1], data[offset + 2]);
          const max = Math.max(data[offset], data[offset + 1], data[offset + 2]);
          return min >= 225 && max - min <= 18;
        };
        const enqueue = (pixel) => {
          if (visited[pixel] || !isBackground(pixel)) return;
          visited[pixel] = 1;
          queue[write++] = pixel;
        };
        for (let x = 0; x < width; x++) {
          enqueue(x);
          enqueue((height - 1) * width + x);
        }
        for (let y = 0; y < height; y++) {
          enqueue(y * width);
          enqueue(y * width + width - 1);
        }
        while (read < write) {
          const pixel = queue[read++];
          const x = pixel % width;
          const y = Math.floor(pixel / width);
          const offset = pixel * 4;
          const min = Math.min(data[offset], data[offset + 1], data[offset + 2]);
          data[offset + 3] = min >= 246 ? 0 : Math.round(data[offset + 3] * (246 - min) / 21);
          if (x > 0) enqueue(pixel - 1);
          if (x + 1 < width) enqueue(pixel + 1);
          if (y > 0) enqueue(pixel - width);
          if (y + 1 < height) enqueue(pixel + width);
        }
        // ทำขอบโปร่งใสที่ติดกับพื้นหลังให้นุ่มขึ้นหนึ่งพิกเซล
        for (let pixel = 0; pixel < visited.length; pixel++) {
          if (!visited[pixel]) continue;
          const x = pixel % width;
          const y = Math.floor(pixel / width);
          const neighbors = [];
          if (x > 0) neighbors.push(pixel - 1);
          if (x + 1 < width) neighbors.push(pixel + 1);
          if (y > 0) neighbors.push(pixel - width);
          if (y + 1 < height) neighbors.push(pixel + width);
          for (const neighbor of neighbors) {
            if (!visited[neighbor]) {
              const alphaOffset = neighbor * 4 + 3;
              data[alphaOffset] = Math.round(data[alphaOffset] * 0.82);
            }
          }
        }
        ctx.putImageData(pixels, 0, 0);
        resolve(canvas);
      } catch (error) {
        reject(error);
      }
    };
    image.onerror = reject;
    image.src = src;
  });
}

function startShoePainter(options) {
  if (window.shoePainter) return;

  const modelViewer = document.querySelector('model-viewer');
  const mount = document.createElement('div');
  mount.id = 'shoe-three-mount';
  mount.style.cssText = 'position:fixed;inset:0;overflow:hidden;background:#fff;touch-action:none;';
  document.body.appendChild(mount);

  const loading = document.createElement('div');
  loading.textContent = 'กำลังโหลดรองเท้า 3D...';
  loading.style.cssText = 'position:absolute;inset:0;display:flex;align-items:center;justify-content:center;color:#777;font:14px sans-serif;';
  mount.appendChild(loading);
  if (modelViewer) modelViewer.style.visibility = 'hidden';

  const renderer = new THREE.WebGLRenderer({antialias: true, alpha: true, preserveDrawingBuffer: true});
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
  renderer.setSize(window.innerWidth, window.innerHeight);
  renderer.outputEncoding = THREE.sRGBEncoding;
  renderer.domElement.style.cssText = 'position:absolute;inset:0;width:100%;height:100%;display:block;';
  mount.appendChild(renderer.domElement);

  const scene = new THREE.Scene();
  scene.background = new THREE.Color(0xffffff);
  const camera = new THREE.PerspectiveCamera(38, window.innerWidth / window.innerHeight, 0.01, 1000);
  const controls = new OrbitControls(camera, renderer.domElement);
  controls.enableDamping = true;
  controls.dampingFactor = 0.08;
  controls.enablePan = false;
  controls.minDistance = 0.1;

  scene.add(new THREE.HemisphereLight(0xffffff, 0x777788, 1.65));
  const keyLight = new THREE.DirectionalLight(0xffffff, 1.7);
  keyLight.position.set(4, 7, 6);
  scene.add(keyLight);
  const fillLight = new THREE.DirectionalLight(0xffffff, 0.8);
  fillLight.position.set(-5, 2, -4);
  scene.add(fillLight);

  const raycaster = new THREE.Raycaster();
  const pointer = new THREE.Vector2();
  const materialStates = new Map();
  const materialColors = new Map();
  const editor = {
    tool: 'color',
    color: '#000000',
    size: 7,
    brush: 'round',
    editable: false,
    pendingSticker: null,
    selectedStickerId: null,
    draggingStickerId: null,
    drawing: false,
    strokeId: null,
    lastClientX: -9999,
    lastClientY: -9999,
    stickers: [],
    strokes: [],
    loaded: false,
  };

  function resolveMaterial(hit) {
    const object = hit.object;
    let material = object.material;
    if (Array.isArray(material)) {
      material = material[hit.face?.materialIndex || 0];
    }
    const materialIndex = material?.userData?.gltfMaterialIndex;
    if (!Number.isInteger(materialIndex) || !hit.uv) return null;
    return {
      materialIndex,
      u: THREE.MathUtils.euclideanModulo(hit.uv.x, 1),
      v: THREE.MathUtils.euclideanModulo(hit.uv.y, 1),
    };
  }

  function hitAt(event) {
    if (!editor.loaded) return null;
    const rect = renderer.domElement.getBoundingClientRect();
    pointer.x = ((event.clientX - rect.left) / rect.width) * 2 - 1;
    pointer.y = -((event.clientY - rect.top) / rect.height) * 2 + 1;
    raycaster.setFromCamera(pointer, camera);
    const hits = raycaster.intersectObjects(scene.children, true);
    for (const hit of hits) {
      if (!hit.object.isMesh || hit.object.userData.ignorePaint) continue;
      const target = resolveMaterial(hit);
      if (target) return target;
    }
    return null;
  }

  function copyBaseImage(state) {
    const ctx = state.ctx;
    const size = state.canvas.width;
    ctx.save();
    ctx.globalCompositeOperation = 'source-over';
    ctx.globalAlpha = 1;
    ctx.clearRect(0, 0, size, size);
    if (state.originalCanvas) {
      ctx.drawImage(state.originalCanvas, 0, 0, size, size);
      ctx.globalCompositeOperation = 'multiply';
      ctx.fillStyle = state.color;
      ctx.fillRect(0, 0, size, size);
      ctx.globalCompositeOperation = 'destination-in';
      ctx.drawImage(state.originalCanvas, 0, 0, size, size);
    } else {
      ctx.fillStyle = state.color;
      ctx.fillRect(0, 0, size, size);
    }
    ctx.restore();
  }

  function drawSticker(state, sticker, selected = false) {
    if (!sticker.image) return;
    const target = decodeTarget(sticker.surface);
    if (!target || target.materialIndex !== state.index) return;
    const size = state.canvas.width;
    const width = 150 * Number(sticker.scale || 1);
    const aspect = sticker.image.width / Math.max(1, sticker.image.height);
    const height = width / Math.max(0.2, aspect);
    const x = target.u * size;
    const y = target.v * size;
    const ctx = state.ctx;
    ctx.save();
    ctx.translate(x, y);
    ctx.rotate(Number(sticker.rotation || 0));
    if (selected && editor.editable && editor.tool === 'sticker') {
      ctx.strokeStyle = '#7c3aed';
      ctx.lineWidth = 7;
      ctx.setLineDash([14, 8]);
      ctx.strokeRect(-width / 2 - 7, -height / 2 - 7, width + 14, height + 14);
    }
    ctx.drawImage(sticker.image, -width / 2, -height / 2, width, height);
    ctx.restore();
  }

  function setBrushStyle(ctx, stroke, size) {
    const base = Math.max(2, Number(stroke.size || 7)) * (size / 420);
    ctx.strokeStyle = parseHexColor(stroke.color);
    ctx.fillStyle = parseHexColor(stroke.color);
    ctx.lineCap = stroke.brush === 'marker' ? 'square' : 'round';
    ctx.lineJoin = 'round';
    ctx.lineWidth = stroke.brush === 'highlighter' ? base * 2.25 : base;
    ctx.globalAlpha = stroke.brush === 'highlighter' ? 0.34 : 1;
  }

  function drawStrokeOnState(state, stroke) {
    const points = (stroke.surfaces || []).map(decodeTarget).filter(Boolean);
    if (!points.length) return;
    const size = state.canvas.width;
    const ctx = state.ctx;
    ctx.save();
    setBrushStyle(ctx, stroke, size);
    let previous = null;
    for (let i = 0; i < points.length; i++) {
      const point = points[i];
      if (point.materialIndex !== state.index) {
        previous = null;
        continue;
      }
      const x = point.u * size;
      const y = point.v * size;
      if (stroke.brush === 'spray') {
        const radius = Math.max(4, Number(stroke.size || 7) * size / 380);
        let seed = (i + 1) * 9301;
        for (let dot = 0; dot < 10; dot++) {
          seed = (seed * 49297 + 233280) % 999983;
          const angle = (seed % 6283) / 1000;
          const distance = ((seed % 1000) / 1000) * radius;
          ctx.globalAlpha = 0.55;
          ctx.beginPath();
          ctx.arc(x + Math.cos(angle) * distance, y + Math.sin(angle) * distance, Math.max(1, radius * 0.1), 0, Math.PI * 2);
          ctx.fill();
        }
      } else if (previous && previous.materialIndex === point.materialIndex) {
        const dx = point.u - previous.u;
        const dy = point.v - previous.v;
        // ไม่ลากเส้นข้ามรอยต่อของ UV island
        if (dx * dx + dy * dy < 0.025) {
          ctx.beginPath();
          ctx.moveTo(previous.u * size, previous.v * size);
          ctx.lineTo(x, y);
          ctx.stroke();
        } else {
          ctx.beginPath();
          ctx.arc(x, y, ctx.lineWidth / 2, 0, Math.PI * 2);
          ctx.fill();
        }
      } else {
        ctx.beginPath();
        ctx.arc(x, y, ctx.lineWidth / 2, 0, Math.PI * 2);
        ctx.fill();
      }
      previous = point;
    }
    ctx.restore();
  }

  function rebuildMaterial(materialIndex) {
    const state = materialStates.get(Number(materialIndex));
    if (!state) return;
    copyBaseImage(state);
    for (const stroke of editor.strokes) drawStrokeOnState(state, stroke);
    for (const sticker of editor.stickers) {
      drawSticker(state, sticker, sticker.id === editor.selectedStickerId);
    }
    state.texture.needsUpdate = true;
  }

  function rebuildAll() {
    for (const index of materialStates.keys()) rebuildMaterial(index);
  }

  function ensureStickerImage(sticker) {
    if (!sticker?.src || sticker.image) return Promise.resolve(sticker);
    return loadStickerImage(sticker.src).then((image) => {
      sticker.image = image;
      return sticker;
    });
  }

  function stickerNear(target) {
    for (let i = editor.stickers.length - 1; i >= 0; i--) {
      const sticker = editor.stickers[i];
      const point = decodeTarget(sticker.surface);
      if (!point || point.materialIndex !== target.materialIndex) continue;
      const radius = 0.085 * Number(sticker.scale || 1);
      const du = target.u - point.u;
      const dv = target.v - point.v;
      if (du * du + dv * dv <= radius * radius) return sticker;
    }
    return null;
  }

  function selectSticker(id, notify = false) {
    const before = editor.selectedStickerId;
    editor.selectedStickerId = id == null ? null : String(id);
    if (before !== editor.selectedStickerId) rebuildAll();
    if (notify) post('stickerSelected', editor.selectedStickerId, null);
  }

  function addSticker(data, shouldPost = false) {
    if (!data?.id || !decodeTarget(data.surface)) return;
    const existing = editor.stickers.find((item) => item.id === String(data.id));
    const sticker = existing || {
      id: String(data.id),
      src: data.src,
      surface: data.surface,
      scale: Number(data.scale || 1),
      rotation: Number(data.rotation || 0),
      image: null,
    };
    Object.assign(sticker, {
      src: data.src || sticker.src,
      surface: data.surface || sticker.surface,
      scale: Number(data.scale == null ? sticker.scale : data.scale),
      rotation: Number(data.rotation == null ? sticker.rotation : data.rotation),
    });
    if (!existing) editor.stickers.push(sticker);
    ensureStickerImage(sticker).then(() => {
      selectSticker(sticker.id);
      rebuildAll();
      if (shouldPost) {
        post('stickerPlaced', sticker.id, sticker.surface);
        post('stickerSelected', sticker.id, null);
      }
    });
  }

  function startStroke(target) {
    editor.strokeId = `${Date.now()}-${Math.floor(Math.random() * 100000)}`;
    const surface = encodeTarget(target.materialIndex, target.u, target.v);
    const stroke = {
      id: editor.strokeId,
      surfaces: [surface],
      color: editor.color,
      size: editor.size,
      brush: editor.brush,
    };
    editor.strokes.push(stroke);
    rebuildMaterial(target.materialIndex);
    post('strokeStarted', stroke.id, surface);
  }

  function appendStroke(target) {
    const stroke = editor.strokes.find((item) => item.id === editor.strokeId);
    if (!stroke) return;
    const surface = encodeTarget(target.materialIndex, target.u, target.v);
    const previous = decodeTarget(stroke.surfaces[stroke.surfaces.length - 1]);
    if (previous && previous.materialIndex === target.materialIndex) {
      const du = previous.u - target.u;
      const dv = previous.v - target.v;
      if (du * du + dv * dv < 0.000004) return;
    }
    stroke.surfaces.push(surface);
    rebuildMaterial(target.materialIndex);
    if (previous && previous.materialIndex !== target.materialIndex) rebuildMaterial(previous.materialIndex);
    post('strokePoint', stroke.id, surface);
  }

  renderer.domElement.addEventListener('pointerdown', (event) => {
    if (!editor.editable || editor.tool === 'color') return;
    const target = hitAt(event);
    if (!target) return;
    renderer.domElement.setPointerCapture?.(event.pointerId);
    if (editor.tool === 'sticker') {
      if (editor.pendingSticker) {
        const data = Object.assign({}, editor.pendingSticker, {
          surface: encodeTarget(target.materialIndex, target.u, target.v),
        });
        editor.pendingSticker = null;
        addSticker(data, true);
      } else {
        const sticker = stickerNear(target);
        selectSticker(sticker?.id || null, true);
        editor.draggingStickerId = sticker?.id || null;
      }
    } else if (editor.tool === 'draw') {
      editor.drawing = true;
      editor.lastClientX = event.clientX;
      editor.lastClientY = event.clientY;
      startStroke(target);
    }
    event.preventDefault();
  });

  renderer.domElement.addEventListener('pointermove', (event) => {
    if (!editor.editable) return;
    if (editor.draggingStickerId) {
      const target = hitAt(event);
      const sticker = editor.stickers.find((item) => item.id === editor.draggingStickerId);
      if (target && sticker) {
        const old = decodeTarget(sticker.surface);
        sticker.surface = encodeTarget(target.materialIndex, target.u, target.v);
        rebuildMaterial(target.materialIndex);
        if (old && old.materialIndex !== target.materialIndex) rebuildMaterial(old.materialIndex);
        post('stickerMoved', sticker.id, sticker.surface);
      }
      event.preventDefault();
    } else if (editor.drawing && editor.tool === 'draw') {
      const dx = event.clientX - editor.lastClientX;
      const dy = event.clientY - editor.lastClientY;
      if (dx * dx + dy * dy < 9) return;
      editor.lastClientX = event.clientX;
      editor.lastClientY = event.clientY;
      const target = hitAt(event);
      if (target) appendStroke(target);
      event.preventDefault();
    }
  });

  function finishPointer(event) {
    editor.drawing = false;
    editor.draggingStickerId = null;
    editor.strokeId = null;
    if (event?.pointerId != null) renderer.domElement.releasePointerCapture?.(event.pointerId);
  }
  renderer.domElement.addEventListener('pointerup', finishPointer);
  renderer.domElement.addEventListener('pointercancel', finishPointer);

  function createPaintState(material, index) {
    const canvas = document.createElement('canvas');
    canvas.width = TEXTURE_SIZE;
    canvas.height = TEXTURE_SIZE;
    const ctx = canvas.getContext('2d', {willReadFrequently: false});
    let originalCanvas = null;
    const sourceImage = material.map?.image;
    if (sourceImage?.width && sourceImage?.height) {
      originalCanvas = document.createElement('canvas');
      originalCanvas.width = TEXTURE_SIZE;
      originalCanvas.height = TEXTURE_SIZE;
      originalCanvas.getContext('2d').drawImage(sourceImage, 0, 0, TEXTURE_SIZE, TEXTURE_SIZE);
    }
    const texture = new THREE.CanvasTexture(canvas);
    texture.flipY = false;
    texture.encoding = THREE.sRGBEncoding;
    texture.wrapS = material.map?.wrapS || THREE.RepeatWrapping;
    texture.wrapT = material.map?.wrapT || THREE.RepeatWrapping;
    texture.anisotropy = Math.min(8, renderer.capabilities.getMaxAnisotropy());
    const state = {
      index,
      canvas,
      ctx,
      texture,
      originalCanvas,
      color: materialColors.get(index) || `#${material.color.getHexString()}`,
      materials: [material],
    };
    material.map = texture;
    material.color.set(0xffffff);
    material.needsUpdate = true;
    materialStates.set(index, state);
    copyBaseImage(state);
    texture.needsUpdate = true;
    return state;
  }

  const loader = new GLTFLoader();
  const decoderManager = new THREE.LoadingManager();
  decoderManager.setURLModifier(() => options.dracoDecoderUrl);
  const draco = new DRACOLoader(decoderManager);
  draco.setDecoderConfig({type: 'js'});
  loader.setDRACOLoader(draco);
  loader.load(options.modelUrl, (gltf) => {
    const root = gltf.scene;
    root.traverse((object) => {
      if (!object.isMesh) return;
      object.frustumCulled = false;
      const materials = Array.isArray(object.material) ? object.material : [object.material];
      for (const material of materials) {
        const association = gltf.parser.associations.get(material);
        const index = association?.materials;
        if (!Number.isInteger(index)) continue;
        material.userData.gltfMaterialIndex = index;
        const existing = materialStates.get(index);
        if (existing) {
          material.map = existing.texture;
          material.color.set(0xffffff);
          existing.materials.push(material);
        } else {
          createPaintState(material, index);
        }
      }
    });

    scene.add(root);
    const box = new THREE.Box3().setFromObject(root);
    const center = box.getCenter(new THREE.Vector3());
    const size = box.getSize(new THREE.Vector3());
    const radius = Math.max(size.x, size.y, size.z);
    controls.target.copy(center);
    camera.position.set(center.x + radius * 1.7, center.y + radius * 0.65, center.z + radius * 1.9);
    camera.near = Math.max(0.001, radius / 1000);
    camera.far = radius * 100;
    camera.updateProjectionMatrix();
    controls.minDistance = radius * 0.8;
    controls.maxDistance = radius * 5;
    controls.update();

    editor.loaded = true;
    rebuildAll();
    loading.remove();
    if (modelViewer) modelViewer.style.display = 'none';
    if (window.ModelLoaded) window.ModelLoaded.postMessage('ready');
  }, undefined, (error) => {
    loading.textContent = 'โหลดโมเดล 3D ไม่สำเร็จ';
    console.error(error);
  });

  function resize() {
    const width = window.innerWidth;
    const height = window.innerHeight;
    camera.aspect = width / Math.max(1, height);
    camera.updateProjectionMatrix();
    renderer.setSize(width, height);
  }
  window.addEventListener('resize', resize);

  function animate() {
    requestAnimationFrame(animate);
    controls.update();
    renderer.render(scene, camera);
  }
  animate();

  window.shoePainter = {
    get isReady() {
      return editor.loaded;
    },
    setConfig(config) {
      if (!config) return;
      const previousTool = editor.tool;
      editor.tool = config.tool || 'color';
      editor.color = parseHexColor(config.color || '#000000');
      editor.size = Number(config.size || 7);
      editor.brush = config.brush || 'round';
      editor.editable = !!config.editable;
      controls.enabled = !editor.editable || editor.tool === 'color';
      renderer.domElement.style.touchAction = controls.enabled ? 'none' : 'none';
      if (previousTool !== editor.tool) rebuildAll();
    },
    setMaterialColor(indices, rgb) {
      const color = new THREE.Color(Number(rgb[0]), Number(rgb[1]), Number(rgb[2]));
      for (const index of indices || []) {
        const numericIndex = Number(index);
        const hex = `#${color.getHexString()}`;
        materialColors.set(numericIndex, hex);
        const state = materialStates.get(numericIndex);
        if (!state) continue;
        state.color = hex;
        rebuildMaterial(numericIndex);
      }
    },
    setPendingSticker(data) {
      editor.pendingSticker = data || null;
    },
    selectSticker(id) {
      selectSticker(id, false);
    },
    updateSticker(data) {
      const sticker = data && editor.stickers.find((item) => item.id === String(data.id));
      if (!sticker) return;
      const old = decodeTarget(sticker.surface);
      if (data.surface) sticker.surface = data.surface;
      if (data.scale != null) sticker.scale = Number(data.scale);
      if (data.rotation != null) sticker.rotation = Number(data.rotation);
      const next = decodeTarget(sticker.surface);
      if (old) rebuildMaterial(old.materialIndex);
      if (next && (!old || next.materialIndex !== old.materialIndex)) rebuildMaterial(next.materialIndex);
    },
    removeSticker(id) {
      const removed = editor.stickers.find((item) => item.id === String(id));
      editor.stickers = editor.stickers.filter((item) => item.id !== String(id));
      if (editor.selectedStickerId === String(id)) editor.selectedStickerId = null;
      const target = removed && decodeTarget(removed.surface);
      if (target) rebuildMaterial(target.materialIndex);
    },
    removeStroke(id) {
      const removed = editor.strokes.find((item) => item.id === String(id));
      editor.strokes = editor.strokes.filter((item) => item.id !== String(id));
      const materials = new Set((removed?.surfaces || []).map(decodeTarget).filter(Boolean).map((p) => p.materialIndex));
      materials.forEach(rebuildMaterial);
    },
    clearDrawing() {
      editor.strokes = [];
      rebuildAll();
    },
    renderAll(payload) {
      editor.strokes = (payload?.strokes || []).map((stroke) => ({...stroke, surfaces: [...(stroke.surfaces || [])]}));
      editor.stickers = (payload?.stickers || []).map((sticker) => ({...sticker, id: String(sticker.id), image: null}));
      Promise.all(editor.stickers.map(ensureStickerImage)).then(rebuildAll);
    },
  };
}

window.startShoePainter = startShoePainter;
