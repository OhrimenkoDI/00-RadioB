(() => {
  "use strict";

  const state = {
    users: [],
    currentUser: null,
    selectedUserId: null,
    mode: "view",
    snapshot: null,
  };
  let csrfToken = "";
  let busy = false;

  const el = (id) => document.getElementById(id);

  async function api(path, options = {}) {
    const headers = new Headers(options.headers || {});
    if (options.body !== undefined) headers.set("Content-Type", "application/json");
    const method = (options.method || "GET").toUpperCase();
    if (!["GET", "HEAD", "OPTIONS"].includes(method) && csrfToken) {
      headers.set("X-CSRF-Token", csrfToken);
    }
    const response = await fetch(path, { ...options, headers, credentials: "same-origin" });
    csrfToken = response.headers.get("X-CSRF-Token") || csrfToken;
    if (response.status === 401) {
      window.location.href = "/";
      throw new Error("Сессия завершена");
    }
    if (!response.ok) {
      let detail = response.statusText;
      try {
        const data = await response.json();
        detail = Array.isArray(data.detail)
          ? data.detail.map((item) => item.msg || String(item)).join("; ")
          : data.detail || detail;
      } catch (_) {}
      throw new Error(detail);
    }
    return response.status === 204 ? null : response.json();
  }

  function showStatus(message = "", isError = true) {
    const status = el("users-status");
    status.textContent = message;
    status.classList.toggle("error-text", isError && Boolean(message));
  }

  async function runMutation(operation) {
    if (busy) return;
    busy = true;
    showStatus("Выполняется…", false);
    try {
      await operation();
      showStatus("");
    } catch (error) {
      showStatus(error.message || "Операция не выполнена");
    } finally {
      busy = false;
    }
  }

  function emptyUser() {
    return { username: "", full_name: "", is_admin: false };
  }

  function fillForm(user) {
    el("u-username").value = user.username || "";
    el("u-full-name").value = user.full_name || "";
    el("u-is-admin").checked = Boolean(user.is_admin);
    el("u-password").value = "";
  }

  function renderRows() {
    const tbody = el("user-rows");
    tbody.innerHTML = "";
    state.users.forEach((user) => {
      const row = document.createElement("tr");
      if (user.id === state.selectedUserId) row.classList.add("selected");
      row.innerHTML = `<td>${escapeHtml(user.username)}</td><td>${escapeHtml(user.full_name)}</td><td>${user.is_admin ? "Администратор" : "Пользователь"}</td>`;
      row.addEventListener("click", () => {
        if (state.mode === "view") selectUser(user.id);
      });
      tbody.appendChild(row);
    });
  }

  function selectUser(id) {
    const user = state.users.find((item) => item.id === id);
    if (!user) return;
    state.selectedUserId = id;
    state.snapshot = null;
    fillForm(user);
    setMode("view");
    renderRows();
  }

  function setMode(mode) {
    state.mode = mode;
    const editable = mode === "edit" || mode === "add";
    ["u-username", "u-full-name", "u-is-admin", "u-password"].forEach((id) => {
      el(id).disabled = !editable;
    });
    el("u-password").required = mode === "add";
    el("u-password-hint").textContent = mode === "add"
      ? "Не менее 10 символов и не более 72 байт UTF-8."
      : "Оставьте пустым, чтобы сохранить текущий пароль.";
    el("user-btn-save").disabled = !editable;
    el("user-btn-edit").disabled = mode === "view" && !state.selectedUserId;
    el("user-btn-edit").textContent = editable ? "Отменить" : "Изменить";
    el("user-btn-add").disabled = editable;
    el("user-btn-delete").disabled = editable || !state.selectedUserId || state.selectedUserId === state.currentUser?.id;
  }

  function cancelEdit() {
    const snapshot = state.snapshot;
    state.snapshot = null;
    if (snapshot) {
      state.selectedUserId = snapshot.id;
      fillForm(snapshot);
    } else {
      state.selectedUserId = null;
      fillForm(emptyUser());
    }
    setMode("view");
    renderRows();
  }

  async function loadUsers(preferredId = null) {
    state.users = await api("/api/admin/users");
    renderRows();
    if (preferredId && state.users.some((user) => user.id === preferredId)) {
      selectUser(preferredId);
    } else if (state.selectedUserId && state.users.some((user) => user.id === state.selectedUserId)) {
      selectUser(state.selectedUserId);
    } else {
      state.selectedUserId = null;
      fillForm(emptyUser());
      setMode("view");
    }
  }

  el("user-btn-edit").addEventListener("click", () => {
    if (state.mode !== "view") {
      cancelEdit();
      return;
    }
    const user = state.users.find((item) => item.id === state.selectedUserId);
    if (!user) return;
    state.snapshot = { ...user };
    setMode("edit");
  });

  el("user-btn-add").addEventListener("click", () => {
    const selected = state.users.find((item) => item.id === state.selectedUserId);
    state.snapshot = selected ? { ...selected } : null;
    state.selectedUserId = null;
    fillForm(emptyUser());
    setMode("add");
    renderRows();
  });

  el("user-form").addEventListener("submit", (event) => {
    event.preventDefault();
    runMutation(async () => {
      const password = el("u-password").value;
      const payload = {
        username: el("u-username").value.trim(),
        full_name: el("u-full-name").value.trim(),
        is_admin: el("u-is-admin").checked,
      };
      let saved;
      if (state.mode === "add") {
        saved = await api("/api/admin/users", {
          method: "POST",
          body: JSON.stringify({ ...payload, password }),
        });
      } else if (state.mode === "edit" && state.selectedUserId) {
        saved = await api(`/api/admin/users/${state.selectedUserId}`, {
          method: "PUT",
          body: JSON.stringify({ ...payload, password: password || null }),
        });
      } else {
        return;
      }
      state.snapshot = null;
      setMode("view");
      await loadUsers(saved.id);
      if (saved.id === state.currentUser.id) {
        state.currentUser = saved;
        el("users-current-user").textContent = saved.full_name || saved.username;
      }
    });
  });

  el("user-btn-delete").addEventListener("click", () => {
    const user = state.users.find((item) => item.id === state.selectedUserId);
    if (!user || !confirm(`Удалить пользователя «${user.username}»?`)) return;
    runMutation(async () => {
      await api(`/api/admin/users/${user.id}`, { method: "DELETE" });
      state.selectedUserId = null;
      await loadUsers();
    });
  });

  el("users-logout-btn").addEventListener("click", () => {
    runMutation(async () => {
      await api("/api/auth/logout", { method: "POST" });
      window.location.href = "/";
    });
  });

  function escapeHtml(value) {
    return String(value ?? "").replace(/[&<>"']/g, (character) => ({
      "&": "&amp;",
      "<": "&lt;",
      ">": "&gt;",
      '"': "&quot;",
      "'": "&#39;",
    })[character]);
  }

  async function initialize() {
    try {
      const user = await api("/api/auth/me");
      if (!user.is_admin) {
        window.location.href = "/";
        return;
      }
      state.currentUser = user;
      el("users-current-user").textContent = user.full_name || user.username;
      setMode("view");
      await loadUsers();
    } catch (error) {
      showStatus(error.message);
    }
  }

  initialize();
})();
