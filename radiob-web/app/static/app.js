(() => {
  "use strict";

  const state = {
    components: [],
    selectedComponentId: null,
    componentMode: "view", // view | edit | add
    documents: [],
    selectedDocumentId: null,
    documentMode: "view", // view | edit | add
  };

  const el = (id) => document.getElementById(id);

  async function api(path, options = {}) {
    const res = await fetch(path, {
      headers: options.body instanceof FormData ? {} : { "Content-Type": "application/json" },
      ...options,
    });
    if (res.status === 401) {
      showLogin();
      throw new Error("unauthorized");
    }
    if (!res.ok) {
      let detail = res.statusText;
      try {
        const data = await res.json();
        detail = data.detail || detail;
      } catch (_) {}
      throw new Error(detail);
    }
    if (res.status === 204) return null;
    const ct = res.headers.get("content-type") || "";
    return ct.includes("application/json") ? res.json() : null;
  }

  // ---------- Auth ----------
  function showLogin() {
    el("app-screen").classList.add("hidden");
    el("login-screen").classList.remove("hidden");
  }

  function showApp(user) {
    el("login-screen").classList.add("hidden");
    el("app-screen").classList.remove("hidden");
    el("current-user").textContent = user.full_name || user.username;
    bootstrapApp();
  }

  async function checkAuth() {
    try {
      const user = await api("/api/auth/me");
      showApp(user);
    } catch (_) {
      showLogin();
    }
  }

  el("login-form").addEventListener("submit", async (e) => {
    e.preventDefault();
    el("login-error").textContent = "";
    try {
      const user = await api("/api/auth/login", {
        method: "POST",
        body: JSON.stringify({
          username: el("login-username").value,
          password: el("login-password").value,
        }),
      });
      showApp(user);
    } catch (err) {
      el("login-error").textContent = err.message;
    }
  });

  el("logout-btn").addEventListener("click", async () => {
    await api("/api/auth/logout", { method: "POST" });
    showLogin();
  });

  // ---------- Bootstrap ----------
  let bootstrapped = false;
  function bootstrapApp() {
    if (bootstrapped) {
      loadComponents();
      return;
    }
    bootstrapped = true;
    loadMeta();
    loadComponents();
    setComponentMode("view");
    setDocumentMode("view");
  }

  async function loadMeta() {
    try {
      const [types, cases, cells] = await Promise.all([
        api("/api/meta/types"),
        api("/api/meta/cases"),
        api("/api/meta/cells"),
      ]);
      fillDatalist("dl-types", types);
      fillDatalist("dl-cases", cases);
      fillDatalist("dl-cells", cells);
    } catch (_) {}
  }

  function fillDatalist(id, values) {
    const dl = el(id);
    dl.innerHTML = "";
    values.forEach((v) => {
      const opt = document.createElement("option");
      opt.value = v;
      dl.appendChild(opt);
    });
  }

  // ---------- Components ----------
  let filterTimer = null;
  function scheduleFilter() {
    clearTimeout(filterTimer);
    filterTimer = setTimeout(loadComponents, 250);
  }
  el("filter-q").addEventListener("input", scheduleFilter);
  el("filter-cell").addEventListener("input", scheduleFilter);
  el("filter-clear").addEventListener("click", () => {
    el("filter-q").value = "";
    el("filter-cell").value = "";
    loadComponents();
  });

  async function loadComponents() {
    const q = el("filter-q").value.trim();
    const cell = el("filter-cell").value.trim();
    const params = new URLSearchParams();
    if (q) params.set("q", q);
    if (cell) params.set("cell", cell);
    try {
      state.components = await api("/api/components?" + params.toString());
      renderComponentRows();
    } catch (_) {}
  }

  function renderComponentRows() {
    const tbody = el("component-rows");
    tbody.innerHTML = "";
    state.components.forEach((c) => {
      const tr = document.createElement("tr");
      tr.dataset.id = c.id;
      if (c.id === state.selectedComponentId) tr.classList.add("selected");
      tr.innerHTML = `<td>${escapeHtml(c.nomin)}</td><td>${escapeHtml(c.type)}</td><td>${escapeHtml(c.case_type)}</td><td>${escapeHtml(c.cell)}</td>`;
      tr.addEventListener("click", () => selectComponent(c.id));
      tbody.appendChild(tr);
    });
  }

  function selectComponent(id) {
    state.selectedComponentId = id;
    const c = state.components.find((x) => x.id === id);
    fillComponentForm(c || emptyComponent());
    setComponentMode("view");
    renderComponentRows();
    loadDocuments();
  }

  function emptyComponent() {
    return { nomin: "", value: null, type: "", case_type: "", quantity: 0, cell: "", description: "" };
  }

  function fillComponentForm(c) {
    el("f-nomin").value = c.nomin || "";
    el("f-value").value = c.value ?? "";
    el("f-type").value = c.type || "";
    el("f-case").value = c.case_type || "";
    el("f-quantity").value = c.quantity ?? 0;
    el("f-cell").value = c.cell || "";
    el("f-description").value = c.description || "";
  }

  function readComponentForm() {
    return {
      nomin: el("f-nomin").value.trim(),
      value: el("f-value").value === "" ? null : Number(el("f-value").value),
      type: el("f-type").value.trim(),
      case_type: el("f-case").value.trim(),
      quantity: el("f-quantity").value === "" ? 0 : parseInt(el("f-quantity").value, 10),
      cell: el("f-cell").value.trim(),
      description: el("f-description").value.trim(),
    };
  }

  function setComponentMode(mode) {
    state.componentMode = mode;
    const editable = mode === "edit" || mode === "add";
    ["f-nomin", "f-value", "f-type", "f-case", "f-quantity", "f-cell", "f-description"].forEach((id) => {
      el(id).disabled = !editable;
    });
    el("btn-save").disabled = !editable;
    el("btn-edit").disabled = editable || !state.selectedComponentId;
    el("btn-delete").disabled = editable || !state.selectedComponentId;
    el("btn-copy").disabled = editable || !state.selectedComponentId;
  }

  el("btn-edit").addEventListener("click", () => {
    if (!state.selectedComponentId) return;
    setComponentMode("edit");
  });

  el("btn-add").addEventListener("click", () => {
    state.selectedComponentId = null;
    fillComponentForm(emptyComponent());
    renderComponentRows();
    setComponentMode("add");
    clearDocuments();
  });

  el("btn-delete").addEventListener("click", async () => {
    if (!state.selectedComponentId) return;
    if (!confirm("Удалить выбранный компонент вместе с документами?")) return;
    await api(`/api/components/${state.selectedComponentId}`, { method: "DELETE" });
    state.selectedComponentId = null;
    fillComponentForm(emptyComponent());
    clearDocuments();
    setComponentMode("view");
    await loadComponents();
  });

  el("btn-copy").addEventListener("click", async () => {
    if (!state.selectedComponentId) return;
    const copy = await api(`/api/components/${state.selectedComponentId}/copy`, { method: "POST" });
    await loadMeta();
    await loadComponents();
    selectComponent(copy.id);
  });

  el("component-form").addEventListener("submit", async (e) => {
    e.preventDefault();
    const payload = readComponentForm();
    let saved;
    if (state.componentMode === "add") {
      saved = await api("/api/components", { method: "POST", body: JSON.stringify(payload) });
    } else if (state.componentMode === "edit" && state.selectedComponentId) {
      saved = await api(`/api/components/${state.selectedComponentId}`, {
        method: "PUT",
        body: JSON.stringify(payload),
      });
    } else {
      return;
    }
    await loadMeta();
    await loadComponents();
    selectComponent(saved.id);
  });

  // ---------- Documents ----------
  el("doc-search").addEventListener("input", renderDocumentRows);

  function clearDocuments() {
    state.documents = [];
    state.selectedDocumentId = null;
    renderDocumentRows();
    fillDocumentForm(emptyDocument());
    setDocumentMode("view");
  }

  async function loadDocuments() {
    if (!state.selectedComponentId) {
      clearDocuments();
      return;
    }
    try {
      state.documents = await api(`/api/components/${state.selectedComponentId}/documents`);
      state.selectedDocumentId = null;
      fillDocumentForm(emptyDocument());
      setDocumentMode("view");
      renderDocumentRows();
    } catch (_) {}
  }

  function renderDocumentRows() {
    const search = el("doc-search").value.trim().toLowerCase();
    const ul = el("document-rows");
    ul.innerHTML = "";
    state.documents
      .filter((d) => !search || d.title.toLowerCase().includes(search))
      .forEach((d) => {
        const li = document.createElement("li");
        li.dataset.id = d.id;
        if (d.id === state.selectedDocumentId) li.classList.add("selected");
        const ext = (d.original_filename.split(".").pop() || "").toUpperCase().slice(0, 4);
        li.innerHTML = `<span class="doc-icon">${escapeHtml(ext)}</span><span>${escapeHtml(d.title)}</span><span class="doc-name">${escapeHtml(d.original_filename)}</span>`;
        li.addEventListener("click", () => selectDocument(d.id));
        ul.appendChild(li);
      });
  }

  function selectDocument(id) {
    state.selectedDocumentId = id;
    const d = state.documents.find((x) => x.id === id);
    fillDocumentForm(d || emptyDocument());
    setDocumentMode("view");
    renderDocumentRows();
  }

  function emptyDocument() {
    return { title: "", comment: "", original_filename: "" };
  }

  function fillDocumentForm(d) {
    el("d-title").value = d.title || "";
    el("d-comment").value = d.comment || "";
    el("d-filename").value = d.original_filename || "";
    el("d-file").value = "";
  }

  function setDocumentMode(mode) {
    state.documentMode = mode;
    const editable = mode === "edit" || mode === "add";
    el("d-title").disabled = !editable;
    el("d-comment").disabled = !editable;
    el("doc-btn-save").disabled = !editable;
    el("doc-btn-edit").disabled = editable || !state.selectedDocumentId;
    el("doc-btn-delete").disabled = editable || !state.selectedDocumentId;
    el("doc-btn-download").disabled = editable || !state.selectedDocumentId;
    el("d-upload-wrap").classList.toggle("hidden", mode !== "add");
    if (mode !== "add") el("d-file").value = "";
  }

  el("doc-btn-edit").addEventListener("click", () => {
    if (!state.selectedDocumentId) return;
    setDocumentMode("edit");
  });

  el("doc-btn-add").addEventListener("click", () => {
    if (!state.selectedComponentId) {
      alert("Сначала выберите компонент слева.");
      return;
    }
    state.selectedDocumentId = null;
    fillDocumentForm(emptyDocument());
    renderDocumentRows();
    setDocumentMode("add");
  });

  el("doc-btn-delete").addEventListener("click", async () => {
    if (!state.selectedDocumentId) return;
    if (!confirm("Удалить выбранный документ?")) return;
    await api(`/api/documents/${state.selectedDocumentId}`, { method: "DELETE" });
    await loadDocuments();
  });

  el("doc-btn-download").addEventListener("click", () => {
    if (!state.selectedDocumentId) return;
    window.open(`/api/documents/${state.selectedDocumentId}/download`, "_blank");
  });

  el("document-form").addEventListener("submit", async (e) => {
    e.preventDefault();
    if (state.documentMode === "add") {
      const file = el("d-file").files[0];
      if (!file) {
        alert("Выберите файл для загрузки.");
        return;
      }
      const fd = new FormData();
      fd.append("title", el("d-title").value.trim());
      fd.append("comment", el("d-comment").value.trim());
      fd.append("file", file);
      const saved = await api(`/api/components/${state.selectedComponentId}/documents`, {
        method: "POST",
        body: fd,
      });
      await loadDocuments();
      selectDocument(saved.id);
    } else if (state.documentMode === "edit" && state.selectedDocumentId) {
      const saved = await api(`/api/documents/${state.selectedDocumentId}`, {
        method: "PUT",
        body: JSON.stringify({
          title: el("d-title").value.trim(),
          comment: el("d-comment").value.trim(),
        }),
      });
      await loadDocuments();
      selectDocument(saved.id);
    }
  });

  function escapeHtml(str) {
    return String(str ?? "").replace(/[&<>"']/g, (c) => ({
      "&": "&amp;",
      "<": "&lt;",
      ">": "&gt;",
      '"': "&quot;",
      "'": "&#39;",
    }[c]));
  }

  checkAuth();
})();
