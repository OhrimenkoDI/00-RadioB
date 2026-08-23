(() => {
  "use strict";

  const state = {
    components: [],
    selectedComponentId: null,
    componentMode: "view", // view | edit | add
    documents: [],
    selectedDocumentId: null,
    documentMode: "view", // view | edit | add
    currentUser: null,
    componentSnapshot: null,
    documentSnapshot: null,
  };

  let csrfToken = "";
  let mutationInProgress = false;
  let componentRequestController = null;

  const el = (id) => document.getElementById(id);

  async function api(path, options = {}) {
    const headers = new Headers(options.headers || {});
    if (options.body !== undefined && !(options.body instanceof FormData)) {
      headers.set("Content-Type", "application/json");
    }
    const method = (options.method || "GET").toUpperCase();
    if (!["GET", "HEAD", "OPTIONS"].includes(method) && csrfToken && path !== "/api/auth/login") {
      headers.set("X-CSRF-Token", csrfToken);
    }
    const res = await fetch(path, {
      ...options,
      headers,
      credentials: "same-origin",
    });
    csrfToken = res.headers.get("X-CSRF-Token") || csrfToken;
    if (res.status === 401) {
      showLogin();
      throw new Error("unauthorized");
    }
    if (!res.ok) {
      let detail = res.statusText;
      try {
        const data = await res.json();
        if (Array.isArray(data.detail)) {
          detail = data.detail.map((item) => item.msg || String(item)).join("; ");
        } else {
          detail = data.detail || detail;
        }
      } catch (_) {}
      throw new Error(detail);
    }
    if (res.status === 204) return null;
    const ct = res.headers.get("content-type") || "";
    return ct.includes("application/json") ? res.json() : null;
  }

  function showStatus(message = "", isError = true) {
    const status = el("app-status");
    status.textContent = message;
    status.classList.toggle("error-text", isError && Boolean(message));
  }

  async function runMutation(operation) {
    if (mutationInProgress) return null;
    mutationInProgress = true;
    showStatus("Выполняется…", false);
    try {
      const result = await operation();
      showStatus("");
      return result;
    } catch (err) {
      showStatus(err.message || "Операция не выполнена");
      return null;
    } finally {
      mutationInProgress = false;
    }
  }

  // ---------- Auth ----------
  function showLogin() {
    el("app-screen").classList.add("hidden");
    el("login-screen").classList.remove("hidden");
    state.currentUser = null;
    csrfToken = "";
  }

  function showApp(user) {
    el("login-screen").classList.add("hidden");
    el("app-screen").classList.remove("hidden");
    el("current-user").textContent = user.full_name || user.username;
    state.currentUser = user;
    el("admin-users-btn").hidden = !user.is_admin;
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

  el("logout-btn").addEventListener("click", () => {
    runMutation(async () => {
      await api("/api/auth/logout", { method: "POST" });
      csrfToken = "";
      state.currentUser = null;
      showLogin();
    });
  });

  el("admin-users-btn").addEventListener("click", () => {
    window.location.href = "/admin/users";
  });

  // ---------- Bootstrap ----------
  let bootstrapped = false;
  function bootstrapApp() {
    if (bootstrapped) {
      state.selectedComponentId = null;
      state.componentSnapshot = null;
      state.documentSnapshot = null;
      fillComponentForm(emptyComponent());
      setComponentMode("view");
      clearDocuments();
      loadMeta();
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
    } catch (err) {
      showStatus(err.message);
    }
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
    if (componentRequestController) componentRequestController.abort();
    componentRequestController = new AbortController();
    try {
      state.components = await api("/api/components?" + params.toString(), {
        signal: componentRequestController.signal,
      });
      renderComponentRows();
      return state.components;
    } catch (err) {
      if (err.name !== "AbortError") showStatus(err.message);
      return null;
    }
  }

  function renderComponentRows() {
    const tbody = el("component-rows");
    tbody.innerHTML = "";
    state.components.forEach((c) => {
      const tr = document.createElement("tr");
      tr.dataset.id = c.id;
      if (c.id === state.selectedComponentId) tr.classList.add("selected");
      tr.innerHTML = `<td>${escapeHtml(c.nomin)}</td><td>${escapeHtml(c.type)}</td><td>${escapeHtml(c.case_type)}</td><td>${escapeHtml(c.cell)}</td>`;
      tr.addEventListener("click", () => {
        if (state.componentMode === "view") selectComponent(c.id);
      });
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
      value: el("f-value").value === "" ? null : el("f-value").value,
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
    el("btn-edit").disabled = mode === "view" && !state.selectedComponentId;
    el("btn-edit").textContent = editable ? "Отменить" : "Изменить";
    el("btn-delete").disabled = editable || !state.selectedComponentId;
    el("btn-copy").disabled = editable || !state.selectedComponentId;
    el("btn-add").disabled = editable;
    el("btn-delete").hidden = !state.currentUser?.is_admin;
    el("filter-q").disabled = editable;
    el("filter-cell").disabled = editable;
    el("filter-clear").disabled = editable;
    if (editable && componentRequestController) componentRequestController.abort();
  }

  el("btn-edit").addEventListener("click", () => {
    if (state.componentMode !== "view") {
      cancelComponentEdit();
      return;
    }
    if (!state.selectedComponentId) return;
    state.componentSnapshot = {
      id: state.selectedComponentId,
      value: { ...state.components.find((x) => x.id === state.selectedComponentId) },
    };
    setComponentMode("edit");
  });

  function cancelComponentEdit() {
    const snapshot = state.componentSnapshot;
    state.componentSnapshot = null;
    setComponentMode("view");
    if (snapshot?.id) {
      state.selectedComponentId = snapshot.id;
      fillComponentForm(snapshot.value);
      renderComponentRows();
      setComponentMode("view");
      loadDocuments();
    } else {
      state.selectedComponentId = null;
      fillComponentForm(emptyComponent());
      clearDocuments();
      renderComponentRows();
      setComponentMode("view");
    }
  }

  function beginComponentAdd(seed = emptyComponent()) {
    const current = state.components.find((x) => x.id === state.selectedComponentId);
    state.componentSnapshot = current ? { id: current.id, value: { ...current } } : null;
    state.selectedComponentId = null;
    fillComponentForm(seed);
    renderComponentRows();
    setComponentMode("add");
    clearDocuments();
  }

  el("btn-add").addEventListener("click", () => {
    beginComponentAdd();
  });

  el("btn-delete").addEventListener("click", () => {
    if (!state.selectedComponentId) return;
    if (!confirm("Удалить выбранный компонент вместе с документами?")) return;
    runMutation(async () => {
      await api(`/api/components/${state.selectedComponentId}`, { method: "DELETE" });
      state.selectedComponentId = null;
      fillComponentForm(emptyComponent());
      clearDocuments();
      setComponentMode("view");
      await loadComponents();
    });
  });

  el("btn-copy").addEventListener("click", () => {
    if (!state.selectedComponentId) return;
    const source = state.components.find((x) => x.id === state.selectedComponentId);
    if (source) beginComponentAdd({ ...source });
  });

  el("component-form").addEventListener("submit", (e) => {
    e.preventDefault();
    const payload = readComponentForm();
    runMutation(async () => {
      let saved;
      if (state.componentMode === "add") {
        saved = await api("/api/components", { method: "POST", body: JSON.stringify(payload) });
      } else if (state.componentMode === "edit" && state.selectedComponentId) {
        const current = state.components.find((x) => x.id === state.selectedComponentId) || state.componentSnapshot?.value;
        if (!current) throw new Error("Компонент больше не найден; обновите список.");
        saved = await api(`/api/components/${state.selectedComponentId}`, {
          method: "PUT",
          body: JSON.stringify({ ...payload, version_id: current.version_id }),
        });
      } else {
        return;
      }
      state.componentSnapshot = null;
      setComponentMode("view");
      await loadMeta();
      await loadComponents();
      if (!state.components.some((c) => c.id === saved.id)) {
        el("filter-q").value = "";
        el("filter-cell").value = "";
        await loadComponents();
      }
      selectComponent(saved.id);
    });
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
    } catch (err) {
      showStatus(err.message);
    }
  }

  function renderDocumentRows() {
    const search = el("doc-search").value.trim().toLowerCase();
    const ul = el("document-rows");
    ul.innerHTML = "";
    state.documents
      .filter((d) => {
        const title = String(d.title || "").toLowerCase();
        const comment = String(d.comment || "").toLowerCase();
        return !search || title.includes(search) || comment.includes(search);
      })
      .forEach((d) => {
        const li = document.createElement("li");
        li.dataset.id = d.id;
        if (d.id === state.selectedDocumentId) li.classList.add("selected");
        const ext = (d.original_filename.split(".").pop() || "").toUpperCase().slice(0, 4);
        li.innerHTML = `<span class="doc-icon">${escapeHtml(ext)}</span><span>${escapeHtml(d.title)}</span><span class="doc-name">${escapeHtml(d.original_filename)}</span>`;
        li.addEventListener("click", () => {
          if (state.documentMode === "view") selectDocument(d.id);
        });
        li.addEventListener("dblclick", () => {
          window.open(`/api/documents/${d.id}/download`, "_blank", "noopener");
        });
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
    el("doc-btn-edit").disabled = mode === "view" && !state.selectedDocumentId;
    el("doc-btn-edit").textContent = editable ? "Отменить" : "Изменить";
    el("doc-btn-delete").disabled = editable || !state.selectedDocumentId;
    el("doc-btn-download").disabled = editable || !state.selectedDocumentId;
    el("d-upload-wrap").classList.toggle("hidden", mode !== "add");
    if (mode !== "add") el("d-file").value = "";
    el("doc-btn-add").disabled = editable || !state.selectedComponentId;
    el("doc-btn-delete").hidden = !state.currentUser?.is_admin;
    el("doc-search").disabled = editable;
  }

  el("doc-btn-edit").addEventListener("click", () => {
    if (state.documentMode !== "view") {
      cancelDocumentEdit();
      return;
    }
    if (!state.selectedDocumentId) return;
    const current = state.documents.find((x) => x.id === state.selectedDocumentId);
    state.documentSnapshot = current ? { id: current.id, value: { ...current } } : null;
    setDocumentMode("edit");
  });

  function cancelDocumentEdit() {
    const snapshot = state.documentSnapshot;
    state.documentSnapshot = null;
    setDocumentMode("view");
    if (snapshot?.id) {
      state.selectedDocumentId = snapshot.id;
      fillDocumentForm(snapshot.value);
      renderDocumentRows();
      setDocumentMode("view");
    } else {
      state.selectedDocumentId = null;
      fillDocumentForm(emptyDocument());
      renderDocumentRows();
      setDocumentMode("view");
    }
  }

  el("doc-btn-add").addEventListener("click", () => {
    if (!state.selectedComponentId) {
      alert("Сначала выберите компонент слева.");
      return;
    }
    const current = state.documents.find((x) => x.id === state.selectedDocumentId);
    state.documentSnapshot = current ? { id: current.id, value: { ...current } } : null;
    state.selectedDocumentId = null;
    fillDocumentForm(emptyDocument());
    renderDocumentRows();
    setDocumentMode("add");
  });

  el("doc-btn-delete").addEventListener("click", () => {
    if (!state.selectedDocumentId) return;
    if (!confirm("Удалить выбранный документ?")) return;
    runMutation(async () => {
      await api(`/api/documents/${state.selectedDocumentId}`, { method: "DELETE" });
      await loadDocuments();
    });
  });

  el("doc-btn-download").addEventListener("click", () => {
    if (!state.selectedDocumentId) return;
    window.open(`/api/documents/${state.selectedDocumentId}/download`, "_blank");
  });

  el("document-form").addEventListener("submit", (e) => {
    e.preventDefault();
    runMutation(async () => {
      let saved;
      if (state.documentMode === "add") {
        const file = el("d-file").files[0];
        if (!file) throw new Error("Выберите файл для загрузки.");
        const fd = new FormData();
        fd.append("title", el("d-title").value.trim());
        fd.append("comment", el("d-comment").value.trim());
        fd.append("file", file);
        saved = await api(`/api/components/${state.selectedComponentId}/documents`, {
          method: "POST",
          body: fd,
        });
      } else if (state.documentMode === "edit" && state.selectedDocumentId) {
        saved = await api(`/api/documents/${state.selectedDocumentId}`, {
          method: "PUT",
          body: JSON.stringify({
            title: el("d-title").value.trim(),
            comment: el("d-comment").value.trim(),
          }),
        });
      } else {
        return;
      }
      state.documentSnapshot = null;
      setDocumentMode("view");
      await loadDocuments();
      selectDocument(saved.id);
    });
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
