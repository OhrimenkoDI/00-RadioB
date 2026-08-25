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
    locations: [],
    selectedLocationId: null,
    locationMode: "view",
    stock: [],
    componentImages: [],
    componentImageChanges: {},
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
      clearComponentStorage();
      loadMeta();
      loadLocations();
      loadComponents();
      return;
    }
    bootstrapped = true;
    loadMeta();
    loadLocations();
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
    clearPendingComponentImages();
    state.selectedComponentId = id;
    const c = state.components.find((x) => x.id === id);
    fillComponentForm(c || emptyComponent());
    setComponentMode("view");
    renderComponentRows();
    loadDocuments();
    loadComponentStorage();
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
    ["f-nomin", "f-value", "f-type", "f-case", "f-description"].forEach((id) => {
      el(id).disabled = !editable;
    });
    el("f-quantity").disabled = true;
    el("f-cell").disabled = true;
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
    el("component-images").classList.toggle("editable", mode === "edit");
    document.querySelectorAll("#component-images .image-drop").forEach((zone) => {
      zone.tabIndex = mode === "edit" ? 0 : -1;
    });
    renderComponentImages();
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
    clearPendingComponentImages();
    setComponentMode("edit");
  });

  function cancelComponentEdit() {
    const snapshot = state.componentSnapshot;
    state.componentSnapshot = null;
    clearPendingComponentImages();
    setComponentMode("view");
    if (snapshot?.id) {
      state.selectedComponentId = snapshot.id;
      fillComponentForm(snapshot.value);
      renderComponentRows();
      setComponentMode("view");
      loadDocuments();
      loadComponentStorage();
    } else {
      state.selectedComponentId = null;
      fillComponentForm(emptyComponent());
      clearDocuments();
      clearComponentStorage();
      renderComponentRows();
      setComponentMode("view");
    }
  }

  function beginComponentAdd(seed = emptyComponent()) {
    clearPendingComponentImages();
    const current = state.components.find((x) => x.id === state.selectedComponentId);
    state.componentSnapshot = current ? { id: current.id, value: { ...current } } : null;
    state.selectedComponentId = null;
    fillComponentForm(seed);
    renderComponentRows();
    setComponentMode("add");
    clearDocuments();
    clearComponentStorage();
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
      clearPendingComponentImages();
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
      await applyComponentImageChanges(saved.id);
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

  // ---------- Storage locations ----------
  const locationKindNames = {
    warehouse: "Склад",
    rack: "Стеллаж",
    box: "Коробка",
    zone: "Зона",
  };
  const expectedParentKind = { warehouse: null, rack: "warehouse", box: "rack", zone: "box" };

  async function loadLocations() {
    try {
      state.locations = await api("/api/storage-locations");
      renderLocations();
      fillLocationParentOptions();
      fillMovementLocations();
    } catch (err) {
      showStatus(err.message);
    }
  }

  function renderLocations() {
    const list = el("location-list");
    list.innerHTML = "";
    state.locations.forEach((location) => {
      const li = document.createElement("li");
      li.dataset.id = location.id;
      li.style.paddingLeft = `${8 + location.depth * 18}px`;
      li.classList.toggle("selected", location.id === state.selectedLocationId);
      li.innerHTML = `<span class="location-kind">${escapeHtml(locationKindNames[location.kind])}</span>${escapeHtml(location.name)}`;
      li.addEventListener("click", () => selectLocation(location.id));
      list.appendChild(li);
    });
  }

  function selectLocation(id) {
    const location = state.locations.find((item) => item.id === id);
    if (!location) return;
    state.selectedLocationId = id;
    el("location-kind").value = location.kind;
    fillLocationParentOptions();
    el("location-parent").value = location.parent_id ?? "";
    el("location-name").value = location.name;
    el("location-description").value = location.description || "";
    renderLocationImage(location.image_asset_id ? `/api/images/${location.image_asset_id}` : "");
    el("location-delete").hidden = !state.currentUser?.is_admin;
    renderLocations();
  }

  function resetLocationForm() {
    state.selectedLocationId = null;
    el("location-kind").value = "warehouse";
    el("location-name").value = "";
    el("location-description").value = "";
    fillLocationParentOptions();
    renderLocationImage("");
    el("location-delete").hidden = true;
    renderLocations();
  }

  function fillLocationParentOptions() {
    const select = el("location-parent");
    const requiredKind = expectedParentKind[el("location-kind").value];
    const previous = select.value;
    select.innerHTML = '<option value="">— нет —</option>';
    state.locations
      .filter((item) => item.kind === requiredKind && item.id !== state.selectedLocationId)
      .forEach((item) => {
        const option = document.createElement("option");
        option.value = item.id;
        option.textContent = item.path;
        select.appendChild(option);
      });
    select.disabled = requiredKind === null;
    if ([...select.options].some((option) => option.value === previous)) select.value = previous;
  }

  el("storage-btn").addEventListener("click", async () => {
    await loadLocations();
    el("storage-dialog").showModal();
  });
  el("storage-close").addEventListener("click", () => el("storage-dialog").close());
  el("location-add").addEventListener("click", resetLocationForm);
  el("location-kind").addEventListener("change", fillLocationParentOptions);

  el("location-form").addEventListener("submit", (event) => {
    event.preventDefault();
    runMutation(async () => {
      const payload = {
        kind: el("location-kind").value,
        parent_id: el("location-parent").value ? Number(el("location-parent").value) : null,
        name: el("location-name").value.trim(),
        description: el("location-description").value.trim(),
      };
      let saved;
      if (state.selectedLocationId) {
        const current = state.locations.find((item) => item.id === state.selectedLocationId);
        saved = await api(`/api/storage-locations/${state.selectedLocationId}`, {
          method: "PUT",
          body: JSON.stringify({ ...payload, version_id: current.version_id }),
        });
      } else {
        saved = await api("/api/storage-locations", { method: "POST", body: JSON.stringify(payload) });
      }
      await loadLocations();
      selectLocation(saved.id);
    });
  });

  el("location-delete").addEventListener("click", () => {
    if (!state.selectedLocationId || !confirm("Удалить выбранное место хранения?")) return;
    runMutation(async () => {
      await api(`/api/storage-locations/${state.selectedLocationId}`, { method: "DELETE" });
      resetLocationForm();
      await loadLocations();
    });
  });

  // ---------- Images ----------
  function setDropImage(zone, url) {
    const image = zone.querySelector("img");
    image.hidden = !url;
    image.src = url || "";
    zone.classList.toggle("has-image", Boolean(url));
  }

  function setupDropZone(zone, upload, remove, canEdit = () => true) {
    const input = zone.querySelector('input[type="file"]');
    zone.addEventListener("click", (event) => {
      if (event.target.closest(".image-delete")) return;
      if (!canEdit()) return;
      input.click();
    });
    input.addEventListener("change", () => {
      if (canEdit() && input.files[0]) upload(input.files[0]);
      input.value = "";
    });
    ["dragenter", "dragover"].forEach((name) => zone.addEventListener(name, (event) => {
      event.preventDefault();
      if (canEdit()) zone.classList.add("drag-over");
    }));
    ["dragleave", "drop"].forEach((name) => zone.addEventListener(name, (event) => {
      event.preventDefault();
      zone.classList.remove("drag-over");
    }));
    zone.addEventListener("drop", (event) => {
      if (!canEdit()) return;
      const file = [...event.dataTransfer.files].find((item) => item.type.startsWith("image/"));
      if (file) upload(file);
    });
    zone.addEventListener("paste", (event) => {
      if (!canEdit()) return;
      const item = [...event.clipboardData.items].find((entry) => entry.type.startsWith("image/"));
      if (item) {
        event.preventDefault();
        upload(item.getAsFile());
      }
    });
    zone.querySelector(".image-delete").addEventListener("click", (event) => {
      event.stopPropagation();
      if (canEdit()) remove();
    });
  }

  document.querySelectorAll("#component-images .image-drop").forEach((zone) => {
    const position = Number(zone.dataset.position);
    setupDropZone(
      zone,
      (file) => stageComponentImage(position, file),
      () => stageComponentImageDelete(position),
      () => state.componentMode === "edit",
    );
  });

  function clearPendingComponentImages() {
    Object.values(state.componentImageChanges).forEach((change) => {
      if (change.previewUrl) URL.revokeObjectURL(change.previewUrl);
    });
    state.componentImageChanges = {};
    renderComponentImages();
  }

  function stageComponentImage(position, file) {
    if (state.componentMode !== "edit" || !state.selectedComponentId) return;
    const previous = state.componentImageChanges[position];
    if (previous?.previewUrl) URL.revokeObjectURL(previous.previewUrl);
    state.componentImageChanges[position] = {
      action: "upload",
      file,
      previewUrl: URL.createObjectURL(file),
    };
    showStatus("Рисунок подготовлен. Нажмите «Сохранить», чтобы применить изменения.", false);
    renderComponentImages();
  }

  function stageComponentImageDelete(position) {
    if (state.componentMode !== "edit" || !state.selectedComponentId) return;
    const previous = state.componentImageChanges[position];
    if (previous?.previewUrl) URL.revokeObjectURL(previous.previewUrl);
    const original = state.componentImages.find((item) => item.position === position);
    if (original) {
      state.componentImageChanges[position] = { action: "delete" };
      showStatus("Рисунок будет удалён только после сохранения карточки.", false);
    } else {
      delete state.componentImageChanges[position];
    }
    renderComponentImages();
  }

  async function applyComponentImageChanges(componentId) {
    for (const position of [1, 2, 3, 4]) {
      const change = state.componentImageChanges[position];
      if (!change) continue;
      if (change.action === "upload") {
        const data = new FormData();
        data.append("file", change.file, change.file.name || "clipboard.png");
        await api(`/api/components/${componentId}/images/${position}`, { method: "POST", body: data });
      } else if (
        change.action === "delete"
        && state.componentImages.some((item) => item.position === position)
      ) {
        await api(`/api/components/${componentId}/images/${position}`, { method: "DELETE" });
      }
    }
    clearPendingComponentImages();
  }

  function renderComponentImages() {
    document.querySelectorAll("#component-images .image-drop").forEach((zone) => {
      const position = Number(zone.dataset.position);
      const asset = state.componentImages.find((item) => item.position === position);
      const change = state.componentImageChanges[position];
      const url = change?.action === "upload"
        ? change.previewUrl
        : change?.action === "delete"
          ? ""
          : asset ? `${asset.url}?v=${asset.id}` : "";
      setDropImage(zone, url);
      zone.classList.toggle("pending-change", Boolean(change));
    });
  }

  const locationImageZone = el("location-image");
  setupDropZone(
    locationImageZone,
    async (file) => {
      if (!state.selectedLocationId) {
        showStatus("Сначала сохраните место хранения.");
        return;
      }
      await runMutation(async () => {
        const data = new FormData();
        data.append("file", file, file.name || "clipboard.png");
        await api(`/api/storage-locations/${state.selectedLocationId}/image`, { method: "POST", body: data });
        await loadLocations();
        selectLocation(state.selectedLocationId);
      });
    },
    async () => {
      if (!state.selectedLocationId) return;
      await runMutation(async () => {
        await api(`/api/storage-locations/${state.selectedLocationId}/image`, { method: "DELETE" });
        await loadLocations();
        selectLocation(state.selectedLocationId);
      });
    },
  );

  function renderLocationImage(url) {
    setDropImage(locationImageZone, url ? `${url}?v=${Date.now()}` : "");
  }

  // ---------- Inventory ----------
  function clearComponentStorage() {
    state.stock = [];
    state.componentImages = [];
    renderStock();
    renderComponentImages();
    updateMovementForm();
  }

  async function loadComponentStorage() {
    if (!state.selectedComponentId) {
      clearComponentStorage();
      return;
    }
    try {
      const [stock, images] = await Promise.all([
        api(`/api/components/${state.selectedComponentId}/stock`),
        api(`/api/components/${state.selectedComponentId}/images`),
      ]);
      state.stock = stock;
      state.componentImages = images;
      renderStock();
      renderComponentImages();
      updateMovementForm();
    } catch (err) {
      showStatus(err.message);
    }
  }

  function renderStock() {
    const body = el("stock-rows");
    body.innerHTML = "";
    state.stock.forEach((item) => {
      const row = document.createElement("tr");
      row.innerHTML = `<td>${escapeHtml(item.location_path)}</td><td>${item.quantity}</td>`;
      body.appendChild(row);
    });
  }

  function fillMovementLocations() {
    const usable = state.locations.filter((item) => item.kind === "box" || item.kind === "zone");
    ["movement-source", "movement-destination"].forEach((id) => {
      const select = el(id);
      const previous = select.value;
      select.innerHTML = '<option value="">— выберите —</option>';
      usable.forEach((location) => {
        const option = document.createElement("option");
        option.value = location.id;
        option.textContent = location.path;
        select.appendChild(option);
      });
      if ([...select.options].some((option) => option.value === previous)) select.value = previous;
    });
    updateMovementForm();
  }

  function updateMovementForm() {
    const type = el("movement-type").value;
    el("movement-source-wrap").classList.toggle("hidden", type === "receipt");
    el("movement-destination-wrap").classList.toggle("hidden", type === "issue");
    el("movement-submit").disabled = !state.selectedComponentId || !state.locations.some((item) => ["box", "zone"].includes(item.kind));
  }
  el("movement-type").addEventListener("change", updateMovementForm);

  el("movement-submit").addEventListener("click", () => {
    if (!state.selectedComponentId) return;
    runMutation(async () => {
      const type = el("movement-type").value;
      const payload = {
        component_id: state.selectedComponentId,
        movement_type: type,
        source_location_id: type === "receipt" ? null : Number(el("movement-source").value) || null,
        destination_location_id: type === "issue" ? null : Number(el("movement-destination").value) || null,
        quantity: Number(el("movement-quantity").value),
        note: el("movement-note").value.trim(),
      };
      await api("/api/inventory-movements", { method: "POST", body: JSON.stringify(payload) });
      const componentId = state.selectedComponentId;
      el("movement-note").value = "";
      await loadComponents();
      selectComponent(componentId);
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
