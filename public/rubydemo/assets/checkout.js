(() => {
  const page = document.getElementById("checkoutPage");
  if (!page) return;

  const API = "/rubydemo/api";
  const STORAGE_KEY = "cybs_uc_rails_checkout_key";
  const logBox = document.getElementById("ucScriptLog");
  const status = document.getElementById("paymentStatus");
  const state = document.getElementById("ucState");
  const container = document.getElementById("ucContainer");
  const mount = document.getElementById("ucMount");
  const modeBadge = document.getElementById("modeBadge");
  let checkoutKey = sessionStorage.getItem(STORAGE_KEY);
  let started = false;

  function log(value) { logBox.textContent += `[${new Date().toLocaleTimeString()}] ${value}\n`; logBox.scrollTop = logBox.scrollHeight; }
  function setStatus(value, kind = "") { status.textContent = value; status.className = `payment-status ${kind}`; }
  function setState(value, kind = "waiting") { state.textContent = value; state.className = `loading-chip ${kind}`; }
  function decodeJwtPayload(jwt) { const segment = jwt.split(".")[1].replace(/-/g, "+").replace(/_/g, "/"); return JSON.parse(atob(segment.padEnd(segment.length + ((4 - segment.length % 4) % 4), "="))); }
  function resultValue(result) { if (typeof result === "string" && result.split(".").length === 3) return decodeJwtPayload(result); if (result && typeof result === "object") return result; return { raw: result }; }
  function isSuccess(value) { return ["AUTHORIZED", "COMPLETED", "SUCCESS"].includes(String(value).toUpperCase()); }

  async function clearAndReturn() {
    try { if (checkoutKey) await fetch(`${API}/checkout-session/${encodeURIComponent(checkoutKey)}`, { method: "DELETE", headers: { Accept: "application/json" } }); }
    finally { sessionStorage.removeItem(STORAGE_KEY); window.location.assign("/rubydemo"); }
  }

  function makeResult({ success, title, message, payload }) {
    mount.className = `uc-mount uc-result ${success ? "is-success" : "is-error"}`;
    mount.replaceChildren();
    const icon = document.createElement("div"); icon.className = "result-icon"; icon.textContent = success ? "✓" : "!";
    const copy = document.createElement("div"); copy.className = "result-copy";
    copy.innerHTML = `<p class="eyebrow">${success ? "Payment result" : "Payment needs attention"}</p><h3></h3><p></p>`;
    copy.querySelector("h3").textContent = title; copy.querySelectorAll("p")[1].textContent = message;
    const actions = document.createElement("div"); actions.className = "result-actions";
    const restart = document.createElement("button"); restart.type = "button"; restart.className = success ? "secondary-button" : "primary-button"; restart.textContent = "Create new session"; restart.addEventListener("click", clearAndReturn); actions.appendChild(restart);
    const details = document.createElement("details"); details.className = "result-details";
    const summary = document.createElement("summary"); summary.textContent = "Show hosted checkout result";
    const pre = document.createElement("pre"); pre.textContent = JSON.stringify(payload, null, 2);
    details.append(summary, pre); mount.append(icon, copy, actions, details);
  }

  function showResult(result) {
    const payload = resultValue(result);
    const outcome = String(payload.status || payload.outcome || "Completed").toUpperCase();
    const success = isSuccess(outcome);
    makeResult({ success, title: success ? "Payment authorized" : "Payment result received", message: payload.message || (success ? "The hosted checkout flow returned an authorized payment result." : `CyberSource returned ${outcome}. Review the technical result below.`), payload });
    container.setAttribute("aria-busy", "false"); setState(success ? "Complete" : outcome, success ? "ready" : "error"); setStatus(success ? "Payment completed. The mount area now shows the result." : "Payment completed with a result that needs review.", success ? "success" : "warning"); log("Hosted payment flow returned a result and replaced the mount area.");
  }

  function showError(error) {
    const text = error?.message || "Unable to start Unified Checkout.";
    makeResult({ success: false, title: "Unable to start payment", message: text, payload: { error: text } });
    container.setAttribute("aria-busy", "false"); setState("Error", "error"); setStatus(text, "error"); log(`ERROR: ${text}`);
  }

  function prepareEmbeddedMount() { mount.className = "uc-mount uc-mount-embedded"; mount.replaceChildren(); const selection = document.createElement("div"); selection.id = "uc-payment-selection"; selection.className = "uc-payment-selection"; const screen = document.createElement("div"); screen.id = "uc-payment-screen"; screen.className = "uc-payment-screen"; mount.append(selection, screen); }

  function loadSdk(url, integrity) {
    return new Promise((resolve, reject) => {
      if (window.VAS?.UnifiedCheckout) return resolve();
      if (!url) return reject(new Error("Capture Context did not include clientLibrary. Review the Capture Context response."));
      const script = document.createElement("script"); script.src = url; script.async = true;
      if (integrity) { script.integrity = integrity; script.crossOrigin = "anonymous"; }
      script.onload = resolve; script.onerror = () => reject(new Error("Failed to load the Unified Checkout SDK. Check clientLibrary, integrity, certificate trust, and browser console.")); document.head.appendChild(script);
    });
  }

  async function start(session) {
    if (started) return;
    if (!session.captureContext) throw new Error("Capture Context JWT is missing. Return to the builder and create a new session.");
    started = true;
    const mode = session.displayMode === "EMBEDDED" ? "EMBEDDED" : "SIDEBAR";
    const order = session.order || {}; const total = `${order.totalAmount || "10.00"} ${order.currency || "USD"}`;
    document.getElementById("ticketAmount").textContent = total; document.getElementById("totalAmount").textContent = total;
    modeBadge.textContent = mode === "EMBEDDED" ? "Embedded" : "Sidebar";
    container.setAttribute("aria-busy", "true"); setState("Loading", "working"); setStatus(`Initializing Unified Checkout in ${mode === "EMBEDDED" ? "Embedded" : "Sidebar"} mode…`); log(`Checkout page loaded. Starting ${mode} Unified Checkout automatically.`);
    await loadSdk(session.clientLibrary, session.clientLibraryIntegrity);
    if (!window.VAS?.UnifiedCheckout) throw new Error("Unified Checkout SDK is unavailable after loading clientLibrary.");
    const uc = await window.VAS.UnifiedCheckout(session.captureContext); log("Unified Checkout client initialized.");
    const checkout = await uc.createCheckout({ autoProcessing: true }); log("Checkout instance created with auto-processing enabled.");
    let result;
    if (mode === "EMBEDDED") { prepareEmbeddedMount(); setStatus("Secure payment methods are ready in the embedded checkout area.", "success"); setState("Ready", "ready"); log("Mounting Embedded payment selection and payment screen."); result = await checkout.mount({ paymentSelection: "#uc-payment-selection", paymentScreen: "#uc-payment-screen" }); }
    else { mount.className = "uc-mount"; mount.replaceChildren(); setStatus("Secure payment methods are ready. Select a method to open the hosted sidebar.", "success"); setState("Ready", "ready"); log("Mounting Sidebar payment method list."); result = await checkout.mount("#ucMount"); }
    showResult(result);
  }

  (async () => {
    try {
      if (!checkoutKey) throw new Error("No active Capture Context was found in this browser tab. Return to the builder and create one first.");
      const response = await fetch(`${API}/checkout-session/${encodeURIComponent(checkoutKey)}`, { headers: { Accept: "application/json" } });
      const session = await response.json(); if (!response.ok || !session.ok) throw new Error(session.message || "No active Capture Context was found.");
      await start(session);
    } catch (error) { console.error(error); showError(error); }
  })();
})();
