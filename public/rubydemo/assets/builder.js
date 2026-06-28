(() => {
  const page = document.getElementById("builderPage");
  if (!page) return;

  const API = "/rubydemo/api";
  const STORAGE_KEY = "cybs_uc_rails_checkout_key";
  const payloadBox = document.getElementById("payloadBox");
  const originLabel = document.getElementById("appOrigin");
  const originHint = document.getElementById("originHint");
  const generateButton = document.getElementById("generateButton");
  const restoreButton = document.getElementById("restoreTemplateButton");
  const jsonState = document.getElementById("jsonState");
  const message = document.getElementById("builderMessage");
  const sessionResult = document.getElementById("sessionResult");
  const responseBox = document.getElementById("responseBox");
  const summary = document.getElementById("sessionSummary");
  let appOrigin = "https://localhost:9999";

  const pretty = (value) => JSON.stringify(value, null, 2);
  const selectedMode = () => document.querySelector('input[name="uc-display-mode"]:checked')?.value === "EMBEDDED" ? "EMBEDDED" : "SIDEBAR";
  const modeLabel = (mode) => mode === "EMBEDDED" ? "Embedded" : "Sidebar";

  function setMessage(text = "", state = "") { message.textContent = text; message.className = `inline-message ${state}`; }
  function setBusy(value) { generateButton.disabled = value; generateButton.classList.toggle("is-loading", value); }
  function setCards() { document.querySelectorAll(".mode-option-card").forEach((card) => card.classList.toggle("is-selected", card.querySelector("input").checked)); }

  function validatePayload() {
    try {
      const payload = JSON.parse(payloadBox.value);
      const valid = Array.isArray(payload.targetOrigins) && payload.targetOrigins.includes(appOrigin);
      jsonState.textContent = valid ? "Ready" : "Origin needs sync";
      jsonState.className = `state-pill ${valid ? "success" : "warning"}`;
      generateButton.disabled = !valid;
      if (!valid) setMessage(`targetOrigins must contain ${appOrigin}. Do not include /rubydemo.`, "warning");
      return valid;
    } catch (error) {
      jsonState.textContent = "Invalid JSON";
      jsonState.className = "state-pill error";
      generateButton.disabled = true;
      setMessage(`Fix JSON before creating the Capture Context: ${error.message}`, "error");
      return false;
    }
  }

  async function loadConfiguration() {
    const response = await fetch(`${API}/config`, { headers: { Accept: "application/json" } });
    const config = await response.json();
    if (!response.ok || !config.ok) throw new Error(config.message || "Unable to load local demo configuration.");
    appOrigin = config.appOrigin;
    originLabel.textContent = appOrigin;
    originHint.textContent = appOrigin;
  }

  async function restoreTemplate() {
    try {
      const response = await fetch(`${API}/payload-template`, { headers: { Accept: "application/json" } });
      const payload = await response.json();
      if (!response.ok) throw new Error(payload.message || "Unable to load the payload template.");
      payloadBox.value = pretty(payload);
      validatePayload();
      setMessage("Default payload restored for this local origin.", "success");
    } catch (error) { setMessage(error.message, "error"); }
  }

  async function createCaptureContext() {
    if (!validatePayload()) return;
    let captureContextRequest;
    try { captureContextRequest = JSON.parse(payloadBox.value); } catch { return; }
    const displayMode = selectedMode();
    setBusy(true); sessionResult.hidden = true;
    setMessage("Creating the signed Capture Context through Rails…", "info");
    try {
      const response = await fetch(`${API}/capture-context`, {
        method: "POST", headers: { "Content-Type": "application/json", Accept: "application/json" },
        body: JSON.stringify({ captureContextRequest, displayMode })
      });
      const data = await response.json();
      if (!response.ok || !data.ok) throw new Error(data.error || data.message || "CyberSource did not create a Capture Context.");
      sessionStorage.setItem(STORAGE_KEY, data.checkoutKey);
      responseBox.textContent = pretty({ cyberSourceStatusCode: data.cyberSourceStatusCode, effectiveTargetOrigin: data.effectiveTargetOrigin, cyberSourceResponse: data.cyberSourceResponse });
      summary.textContent = `${modeLabel(displayMode)} mode is ready. The checkout page opens automatically now.`;
      sessionResult.hidden = false;
      setMessage("Capture Context created. Opening secure checkout…", "success");
      window.setTimeout(() => window.location.assign("/rubydemo/checkout.html"), 450);
    } catch (error) { setMessage(error.message, "error"); }
    finally { setBusy(false); validatePayload(); }
  }

  payloadBox.addEventListener("input", validatePayload);
  restoreButton.addEventListener("click", restoreTemplate);
  generateButton.addEventListener("click", createCaptureContext);
  document.querySelectorAll('input[name="uc-display-mode"]').forEach((input) => input.addEventListener("change", setCards));

  (async () => {
    try { await loadConfiguration(); await restoreTemplate(); setCards(); }
    catch (error) { setMessage(error.message, "error"); jsonState.textContent = "Configuration error"; jsonState.className = "state-pill error"; }
  })();
})();
