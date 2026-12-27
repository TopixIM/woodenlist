import { renderSVG } from "uqr";

const QR_OVERLAY_ID = "topix-qr-login-overlay";
const QR_STYLE_ID = "topix-qr-login-style";

function ensureQrStyles() {
  if (document.getElementById(QR_STYLE_ID)) return;
  const style = document.createElement("style");
  style.id = QR_STYLE_ID;
  style.textContent = `
    .qr-overlay {
      position: fixed;
      inset: 0;
      z-index: 200;
      background: rgba(35, 25, 18, 0.56);
      backdrop-filter: blur(6px);
      -webkit-backdrop-filter: blur(6px);
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 18px;
    }
    .qr-modal {
      width: 100%;
      max-width: 380px;
      background: var(--md-surface-container-low, #ffffff);
      color: var(--md-on-surface, #231912);
      border: 1px solid var(--md-outline-variant, rgba(68, 42, 18, 0.09));
      border-radius: var(--radius-lg, 24px);
      padding: 22px 20px 20px;
      box-shadow: var(--md-shadow-2, 0 12px 28px rgba(68, 42, 18, 0.14));
      display: flex;
      flex-direction: column;
      align-items: center;
      gap: 14px;
      text-align: center;
    }
    .qr-title {
      font-size: 17px;
      font-weight: 700;
      margin: 0;
    }
    .qr-desc {
      font-size: 13px;
      color: var(--md-on-surface-variant, #6a5746);
      margin: 0;
      line-height: 1.5;
    }
    .qr-box {
      width: 228px;
      height: 228px;
      padding: 10px;
      border-radius: 16px;
      background: #ffffff;
      border: 1px solid var(--md-outline-variant, rgba(68, 42, 18, 0.12));
      display: flex;
      align-items: center;
      justify-content: center;
      position: relative;
      overflow: hidden;
    }
    .qr-box svg {
      width: 100%;
      height: 100%;
      display: block;
    }
    .qr-expired-mask {
      position: absolute;
      inset: 0;
      background: rgba(255, 255, 255, 0.9);
      display: flex;
      flex-direction: column;
      align-items: center;
      justify-content: center;
      gap: 8px;
      font-size: 13.5px;
      font-weight: 600;
      color: var(--md-on-surface, #231912);
    }
    .qr-countdown {
      font-size: 12.5px;
      font-weight: 600;
      color: var(--md-on-surface-variant, #6a5746);
      font-variant-numeric: tabular-nums;
    }
    .qr-status {
      font-size: 13px;
      padding: 8px 12px;
      border-radius: 12px;
      width: 100%;
      line-height: 1.45;
    }
    .qr-status-err {
      background: var(--md-danger-container, #ffdad6);
      color: var(--md-danger, #c62828);
    }
    .qr-status-ok {
      background: var(--md-ok-container, #dcf5e5);
      color: var(--md-ok, #1b6d3c);
    }
    .qr-status-info {
      background: var(--md-surface-container, #f3ebe1);
      color: var(--md-on-surface-variant, #6a5746);
    }
    .qr-video-wrap {
      width: 100%;
      max-width: 300px;
      aspect-ratio: 1 / 1;
      border-radius: 16px;
      overflow: hidden;
      background: #1a1410;
      position: relative;
    }
    .qr-video-wrap video {
      width: 100%;
      height: 100%;
      object-fit: cover;
      display: block;
    }
    .qr-reticle {
      position: absolute;
      inset: 18%;
      border: 2px solid rgba(255, 255, 255, 0.85);
      border-radius: 14px;
      box-shadow: 0 0 0 999px rgba(0, 0, 0, 0.28);
      pointer-events: none;
    }
    .qr-actions {
      display: flex;
      align-items: center;
      justify-content: center;
      gap: 10px;
      width: 100%;
      flex-wrap: wrap;
    }
    .qr-toast {
      position: fixed;
      top: 16px;
      left: 50%;
      transform: translateX(-50%);
      z-index: 250;
      padding: 10px 16px;
      border-radius: 999px;
      font-size: 13.5px;
      font-weight: 600;
      box-shadow: 0 6px 20px rgba(35, 25, 18, 0.18);
      max-width: calc(100vw - 32px);
      text-align: center;
    }
  `;
  document.head.appendChild(style);
}

function showToast(message, isError = false) {
  ensureQrStyles();
  const el = document.createElement("div");
  el.className = `qr-toast ${isError ? "qr-status-err" : "qr-status-ok"}`;
  el.textContent = message;
  document.body.appendChild(el);
  window.setTimeout(() => el.remove(), 4200);
}

function closeExistingOverlay() {
  const existing = document.getElementById(QR_OVERLAY_ID);
  if (existing) {
    if (typeof existing.__cleanup === "function") {
      existing.__cleanup();
    }
    existing.remove();
  }
}

function extractQrToken(rawValue) {
  if (!rawValue || typeof rawValue !== "string") return "";
  const trimmed = rawValue.trim();
  if (!trimmed) return "";
  try {
    const parsed = new URL(trimmed);
    const param = parsed.searchParams.get("qr_login");
    if (param && param.trim()) return param.trim();
  } catch {
    // Not a full URL; treat as raw token if it matches <nonce>.<ciphertext>
  }
  if (/^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$/.test(trimmed)) {
    return trimmed;
  }
  return "";
}

async function exchangeQrToken(token) {
  const resp = await fetch("/api/auth/qr-exchange", {
    method: "POST",
    credentials: "same-origin",
    headers: {
      "Content-Type": "application/json",
      Accept: "application/json",
    },
    body: JSON.stringify({ token }),
  });
  let data = null;
  try {
    data = await resp.json();
  } catch {
    // ignore non-JSON body
  }
  if (!resp.ok) {
    const msg =
      (data && (data.message || data.error)) ||
      `扫码登录失败（HTTP ${resp.status}）`;
    throw new Error(msg);
  }
  return data;
}

export async function consumeQrLoginFromUrl() {
  const url = new URL(window.location.href);
  const token = url.searchParams.get("qr_login");
  if (!token || !token.trim()) return false;

  url.searchParams.delete("qr_login");
  const cleanUrl = `${url.pathname}${url.search}${url.hash}`;
  window.history.replaceState(null, "", cleanUrl || "/");

  try {
    await exchangeQrToken(token.trim());
    return true;
  } catch (err) {
    console.error("[qr-login] exchange failed:", err);
    showToast(
      err instanceof Error ? err.message : "二维码已过期或无效，请重新扫码",
      true
    );
    return false;
  }
}

async function showQrLoginModal() {
  ensureQrStyles();
  closeExistingOverlay();

  let timerId = null;
  let closed = false;

  const overlay = document.createElement("div");
  overlay.id = QR_OVERLAY_ID;
  overlay.className = "qr-overlay";

  const modal = document.createElement("div");
  modal.className = "qr-modal";
  overlay.appendChild(modal);

  const title = document.createElement("h3");
  title.className = "qr-title";
  title.textContent = "手机扫码登录";
  modal.appendChild(title);

  const desc = document.createElement("p");
  desc.className = "qr-desc";
  desc.textContent =
    "使用手机 Woodenlist 登录页的「扫码登录」或手机系统相机扫描此二维码即可免密登录。";
  modal.appendChild(desc);

  const qrBox = document.createElement("div");
  qrBox.className = "qr-box";
  qrBox.textContent = "正在生成二维码...";
  modal.appendChild(qrBox);

  const countdown = document.createElement("div");
  countdown.className = "qr-countdown";
  countdown.textContent = "";
  modal.appendChild(countdown);

  const statusEl = document.createElement("div");
  statusEl.className = "qr-status qr-status-err";
  statusEl.style.display = "none";
  modal.appendChild(statusEl);

  const actions = document.createElement("div");
  actions.className = "qr-actions";

  const refreshBtn = document.createElement("button");
  refreshBtn.type = "button";
  refreshBtn.className = "btn btn-primary";
  refreshBtn.textContent = "刷新二维码";

  const closeBtn = document.createElement("button");
  closeBtn.type = "button";
  closeBtn.className = "btn";
  closeBtn.textContent = "关闭";

  actions.appendChild(refreshBtn);
  actions.appendChild(closeBtn);
  modal.appendChild(actions);

  const cleanup = () => {
    closed = true;
    if (timerId !== null) {
      window.clearInterval(timerId);
      timerId = null;
    }
    window.removeEventListener("keydown", onKeyDown);
  };
  overlay.__cleanup = cleanup;

  const close = () => {
    cleanup();
    overlay.remove();
  };

  const onKeyDown = (e) => {
    if (e.key === "Escape") close();
  };
  window.addEventListener("keydown", onKeyDown);

  overlay.addEventListener("click", (e) => {
    if (e.target === overlay) close();
  });
  closeBtn.addEventListener("click", close);

  async function loadQrToken() {
    if (timerId !== null) {
      window.clearInterval(timerId);
      timerId = null;
    }
    statusEl.style.display = "none";
    refreshBtn.disabled = true;
    qrBox.innerHTML = "";
    qrBox.textContent = "正在生成二维码...";
    countdown.textContent = "";

    try {
      const resp = await fetch("/api/auth/qr-token", {
        method: "POST",
        credentials: "same-origin",
        headers: {
          Accept: "application/json",
        },
      });
      let data = null;
      try {
        data = await resp.json();
      } catch {
        // ignore
      }
      if (!resp.ok || !data || !data.token) {
        const msg =
          (data && (data.message || data.error)) ||
          `生成登录二维码失败（HTTP ${resp.status}）`;
        throw new Error(msg);
      }
      if (closed) return;

      const loginUrl = `${window.location.origin}${window.location.pathname}?qr_login=${encodeURIComponent(data.token)}`;
      const svg = renderSVG(loginUrl, { border: 2 });
      qrBox.innerHTML = svg;

      const ttlMs =
        typeof data.expires_in_ms === "number" && data.expires_in_ms > 0
          ? data.expires_in_ms
          : 120000;
      const deadline = Date.now() + ttlMs;

      const updateCountdown = () => {
        if (closed) return;
        const leftSec = Math.max(0, Math.ceil((deadline - Date.now()) / 1000));
        if (leftSec <= 0) {
          if (timerId !== null) {
            window.clearInterval(timerId);
            timerId = null;
          }
          countdown.textContent = "二维码已过期";
          const mask = document.createElement("div");
          mask.className = "qr-expired-mask";
          mask.textContent = "二维码已过期，请点击刷新";
          qrBox.appendChild(mask);
        } else {
          countdown.textContent = `有效期剩余 ${leftSec} 秒`;
        }
      };

      updateCountdown();
      timerId = window.setInterval(updateCountdown, 1000);
    } catch (err) {
      if (closed) return;
      qrBox.textContent = "生成失败";
      statusEl.textContent =
        err instanceof Error ? err.message : "生成登录二维码失败";
      statusEl.style.display = "block";
    } finally {
      if (!closed) {
        refreshBtn.disabled = false;
      }
    }
  }

  refreshBtn.addEventListener("click", () => {
    void loadQrToken();
  });

  document.body.appendChild(overlay);
  await loadQrToken();
}

async function scanQrLoginModal() {
  ensureQrStyles();
  closeExistingOverlay();

  let stream = null;
  let rafId = null;
  let closed = false;
  let exchanging = false;

  const overlay = document.createElement("div");
  overlay.id = QR_OVERLAY_ID;
  overlay.className = "qr-overlay";

  const modal = document.createElement("div");
  modal.className = "qr-modal";
  overlay.appendChild(modal);

  const title = document.createElement("h3");
  title.className = "qr-title";
  title.textContent = "扫码登录";
  modal.appendChild(title);

  const desc = document.createElement("p");
  desc.className = "qr-desc";
  desc.textContent =
    "将摄像头对准已登录设备「我的 → 手机扫码登录」中的二维码。";
  modal.appendChild(desc);

  const bodySlot = document.createElement("div");
  bodySlot.style.width = "100%";
  bodySlot.style.display = "flex";
  bodySlot.style.flexDirection = "column";
  bodySlot.style.alignItems = "center";
  bodySlot.style.gap = "12px";
  modal.appendChild(bodySlot);

  const statusEl = document.createElement("div");
  statusEl.className = "qr-status qr-status-info";
  statusEl.textContent = "正在启动相机...";
  modal.appendChild(statusEl);

  const actions = document.createElement("div");
  actions.className = "qr-actions";

  const closeBtn = document.createElement("button");
  closeBtn.type = "button";
  closeBtn.className = "btn";
  closeBtn.textContent = "关闭";
  actions.appendChild(closeBtn);
  modal.appendChild(actions);

  const stopCamera = () => {
    if (rafId !== null) {
      window.cancelAnimationFrame(rafId);
      rafId = null;
    }
    if (stream) {
      for (const track of stream.getTracks()) {
        track.stop();
      }
      stream = null;
    }
  };

  const cleanup = () => {
    closed = true;
    stopCamera();
    window.removeEventListener("keydown", onKeyDown);
  };
  overlay.__cleanup = cleanup;

  const close = () => {
    cleanup();
    overlay.remove();
  };

  const onKeyDown = (e) => {
    if (e.key === "Escape") close();
  };
  window.addEventListener("keydown", onKeyDown);

  overlay.addEventListener("click", (e) => {
    if (e.target === overlay) close();
  });
  closeBtn.addEventListener("click", close);

  document.body.appendChild(overlay);

  const showSystemCameraFallback = (reason) => {
    stopCamera();
    bodySlot.innerHTML = "";
    statusEl.className = "qr-status qr-status-info";
    statusEl.textContent =
      reason +
      " 请直接使用手机系统相机扫描电脑端显示的二维码，点击识别出的链接即可自动登录。";
  };

  let detector = null;
  try {
    if (typeof window.BarcodeDetector === "function") {
      if (typeof window.BarcodeDetector.getSupportedFormats === "function") {
        const formats = await window.BarcodeDetector.getSupportedFormats();
        if (Array.isArray(formats) && formats.includes("qr_code")) {
          detector = new window.BarcodeDetector({ formats: ["qr_code"] });
        }
      } else {
        detector = new window.BarcodeDetector({ formats: ["qr_code"] });
      }
    }
  } catch {
    detector = null;
  }

  if (!detector) {
    showSystemCameraFallback("当前浏览器不支持原生网页扫码（BarcodeDetector）。");
    return;
  }

  if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) {
    showSystemCameraFallback("当前环境无法调用摄像头。");
    return;
  }

  try {
    stream = await navigator.mediaDevices.getUserMedia({
      video: { facingMode: { ideal: "environment" } },
      audio: false,
    });
  } catch (err) {
    console.warn("[qr-login] getUserMedia failed:", err);
    showSystemCameraFallback("未能获取摄像头权限。");
    return;
  }

  if (closed) {
    stopCamera();
    return;
  }

  const videoWrap = document.createElement("div");
  videoWrap.className = "qr-video-wrap";

  const video = document.createElement("video");
  video.autoplay = true;
  video.playsInline = true;
  video.muted = true;
  video.srcObject = stream;

  const reticle = document.createElement("div");
  reticle.className = "qr-reticle";

  videoWrap.appendChild(video);
  videoWrap.appendChild(reticle);
  bodySlot.appendChild(videoWrap);

  try {
    await video.play();
  } catch {
    // autoplay may already have started
  }

  statusEl.className = "qr-status qr-status-info";
  statusEl.textContent = "请对准二维码...";

  let lastDetectAt = 0;

  const tick = async (now) => {
    if (closed || exchanging) return;
    if (now - lastDetectAt >= 180 && video.readyState >= 2) {
      lastDetectAt = now;
      try {
        const codes = await detector.detect(video);
        for (const code of codes) {
          const token = extractQrToken(code.rawValue);
          if (token) {
            exchanging = true;
            stopCamera();
            statusEl.className = "qr-status qr-status-info";
            statusEl.textContent = "已识别二维码，正在验证登录...";
            try {
              await exchangeQrToken(token);
              if (closed) return;
              statusEl.className = "qr-status qr-status-ok";
              statusEl.textContent = "登录成功，正在进入...";
              window.setTimeout(() => {
                close();
                window.location.reload();
              }, 350);
              return;
            } catch (err) {
              exchanging = false;
              if (closed) return;
              statusEl.className = "qr-status qr-status-err";
              statusEl.textContent =
                err instanceof Error
                  ? err.message
                  : "二维码无效或已过期，请刷新后重试";
              return;
            }
          }
        }
      } catch (err) {
        console.warn("[qr-login] detect error:", err);
      }
    }
    if (!closed && !exchanging) {
      rafId = window.requestAnimationFrame(tick);
    }
  };

  rafId = window.requestAnimationFrame(tick);
}

export function installQrLoginHelpers() {
  window.__topixShowQrLogin = () => {
    void showQrLoginModal();
  };
  window.__topixScanQrLogin = () => {
    void scanQrLoginModal();
  };
}
