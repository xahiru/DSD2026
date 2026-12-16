/* Aurelia Hotel demo · front-end behaviour */
(function () {
  "use strict";

  const $ = (sel, root = document) => root.querySelector(sel);
  const $$ = (sel, root = document) => Array.from(root.querySelectorAll(sel));
  const TODAY = (document.body && document.body.dataset.today) || new Date().toISOString().slice(0, 10);
  const numberFmt = new Intl.NumberFormat("en-US");
  const reducedMotion = window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  function money(value) {
    return "¥" + numberFmt.format(Math.round(Number(value) || 0));
  }

  function addDays(iso, days) {
    const d = new Date(iso + "T00:00:00Z");
    d.setUTCDate(d.getUTCDate() + days);
    return d.toISOString().slice(0, 10);
  }

  function dayDiff(startIso, endIso) {
    return Math.round((new Date(endIso + "T00:00:00Z") - new Date(startIso + "T00:00:00Z")) / 86400000);
  }

  async function readJson(res) {
    try {
      return await res.json();
    } catch (err) {
      return {};
    }
  }

  /* ---------------------------------------------------------------------
     Toasts
     --------------------------------------------------------------------- */
  function toast(message, type = "success") {
    const stack = $("#toastStack");
    if (!stack) return;
    const el = document.createElement("div");
    el.className = "toast toast-" + type;
    const iconWrap = document.createElement("span");
    iconWrap.className = "toast-icon";
    const iconName = type === "error" ? "i-x" : type === "info" ? "i-info" : "i-check";
    iconWrap.innerHTML = '<svg class="icon"><use href="#' + iconName + '"></use></svg>';
    const text = document.createElement("span");
    text.textContent = message;
    el.appendChild(iconWrap);
    el.appendChild(text);
    stack.appendChild(el);
    window.setTimeout(() => {
      el.classList.add("is-leaving");
      window.setTimeout(() => el.remove(), 280);
    }, 4400);
  }

  /* ---------------------------------------------------------------------
     Modals + confirm dialog
     --------------------------------------------------------------------- */
  const confirmModal = $("#confirmModal");
  let confirmResolve = null;

  function openModal(modal) {
    if (!modal) return;
    modal.hidden = false;
    document.body.classList.add("modal-open");
  }

  function closeModal(modal) {
    if (!modal) return;
    modal.hidden = true;
    if (!$(".modal-backdrop:not([hidden])")) {
      document.body.classList.remove("modal-open");
    }
  }

  function askConfirm({ title, text, okLabel = "Confirm", tone = "gold", icon = "i-info" }) {
    return new Promise((resolve) => {
      if (!confirmModal) {
        resolve(window.confirm(text));
        return;
      }
      confirmResolve = resolve;
      $("#confirmTitle").textContent = title;
      $("#confirmText").textContent = text;
      const ok = $("#confirmOk");
      ok.textContent = okLabel;
      ok.classList.toggle("is-danger", tone === "danger");
      const iconBox = $("#confirmIcon");
      iconBox.className = "confirm-icon" + (tone === "danger" ? " is-danger" : tone === "teal" ? " is-teal" : tone === "blue" ? " is-blue" : "");
      iconBox.innerHTML = '<svg class="icon"><use href="#' + icon + '"></use></svg>';
      openModal(confirmModal);
    });
  }

  function settleConfirm(value) {
    if (!confirmResolve) return;
    const resolve = confirmResolve;
    confirmResolve = null;
    closeModal(confirmModal);
    resolve(value);
  }

  if (confirmModal) {
    $("#confirmOk").addEventListener("click", () => settleConfirm(true));
    $("#confirmCancel").addEventListener("click", () => settleConfirm(false));
    confirmModal.addEventListener("mousedown", (event) => {
      if (event.target === confirmModal) settleConfirm(false);
    });
  }

  $$(".modal-backdrop").forEach((backdrop) => {
    if (backdrop.id === "confirmModal") return;
    backdrop.addEventListener("mousedown", (event) => {
      if (event.target === backdrop) closeModal(backdrop);
    });
  });

  document.addEventListener("click", (event) => {
    const closer = event.target.closest("[data-close-modal]");
    if (closer) closeModal(closer.closest(".modal-backdrop"));
  });

  document.addEventListener("keydown", (event) => {
    if (event.key !== "Escape") return;
    if (confirmModal && !confirmModal.hidden) {
      settleConfirm(false);
      return;
    }
    const open = $$(".modal-backdrop:not([hidden])").pop();
    if (open) closeModal(open);
  });

  /* ---------------------------------------------------------------------
     Sidebar (mobile)
     --------------------------------------------------------------------- */
  const sidebar = $("#sidebar");
  const sidebarBackdrop = $("#sidebarBackdrop");
  function setSidebar(open) {
    if (!sidebar) return;
    sidebar.classList.toggle("is-open", open);
    if (sidebarBackdrop) sidebarBackdrop.classList.toggle("is-open", open);
  }
  const menuBtn = $("#menuBtn");
  if (menuBtn) menuBtn.addEventListener("click", () => setSidebar(true));
  if (sidebarBackdrop) sidebarBackdrop.addEventListener("click", () => setSidebar(false));
  if (sidebar) {
    $$(".nav-link", sidebar).forEach((link) => {
      link.addEventListener("click", () => setSidebar(false));
    });
  }

  /* ---------------------------------------------------------------------
     Animated counters
     --------------------------------------------------------------------- */
  function initCounters() {
    $$("[data-count]").forEach((el) => {
      const target = parseFloat(el.dataset.count);
      if (Number.isNaN(target)) return;
      const prefix = el.dataset.prefix || "";
      const suffix = el.dataset.suffix || "";
      const decimals = parseInt(el.dataset.decimals || "0", 10);
      const format = (v) =>
        prefix +
        v.toLocaleString("en-US", { minimumFractionDigits: decimals, maximumFractionDigits: decimals }) +
        suffix;
      if (reducedMotion) {
        el.textContent = format(target);
        return;
      }
      const duration = 950;
      const start = performance.now();
      function step(now) {
        const progress = Math.min(1, (now - start) / duration);
        const eased = 1 - Math.pow(1 - progress, 3);
        el.textContent = format(target * eased);
        if (progress < 1) {
          window.requestAnimationFrame(step);
        } else {
          el.textContent = format(target);
        }
      }
      window.requestAnimationFrame(step);
    });
  }

  /* ---------------------------------------------------------------------
     Booking modal
     --------------------------------------------------------------------- */
  function initBookingModal() {
    const modal = $("#bookingModal");
    if (!modal) return;

    const form = $("#bookingForm");
    const guestSel = $("#bfGuest");
    const checkin = $("#bfCheckin");
    const checkout = $("#bfCheckout");
    const typeSel = $("#bfType");
    const roomSel = $("#bfRoom");
    const staffSel = $("#bfStaff");
    const errorBox = $("#bookingError");
    const submitBtn = $("#bookingSubmit");
    const submitLabel = $(".btn-label", submitBtn);
    const sumNights = $("#sumNights");
    const sumRoom = $("#sumRoom");
    const sumTotal = $("#sumTotal");

    let rooms = [];
    let preferred = null;
    let loadSeq = 0;

    function showError(message) {
      errorBox.textContent = message;
      errorBox.hidden = false;
    }
    function hideError() {
      errorBox.hidden = true;
      errorBox.textContent = "";
    }
    function setLoading(loading) {
      submitBtn.disabled = loading;
      submitLabel.textContent = loading ? "Saving booking…" : "Confirm booking";
    }
    function selectedRoom() {
      return rooms.find((r) => String(r.room_id) === String(roomSel.value)) || null;
    }
    function updateSummary() {
      const nights = checkin.value && checkout.value && checkout.value > checkin.value ? dayDiff(checkin.value, checkout.value) : 0;
      sumNights.textContent = nights ? nights + (nights === 1 ? " night" : " nights") : "—";
      const room = selectedRoom();
      sumRoom.textContent = room ? "Room " + room.room_number + " · " + room.type_name : "—";
      sumTotal.textContent = room && nights ? money(Number(room.base_price) * nights) : "¥0";
    }

    async function loadRooms() {
      const seq = ++loadSeq;
      const ci = checkin.value;
      const co = checkout.value;
      hideError();

      if (!ci || !co) {
        rooms = [];
        roomSel.innerHTML = '<option value="">Choose dates first</option>';
        roomSel.disabled = true;
        updateSummary();
        return;
      }
      if (co <= ci) {
        rooms = [];
        roomSel.innerHTML = '<option value="">Check-out must be after check-in</option>';
        roomSel.disabled = true;
        showError("Check-out must be after check-in.");
        updateSummary();
        return;
      }

      roomSel.disabled = true;
      roomSel.innerHTML = '<option value="">Checking availability…</option>';
      const wanted = preferred;
      preferred = null;

      const params = new URLSearchParams({ check_in: ci, check_out: co });
      if (typeSel.value) params.set("type_id", typeSel.value);

      try {
        const res = await fetch("/api/available-rooms?" + params.toString());
        const data = await readJson(res);
        if (seq !== loadSeq) return;
        if (!res.ok || !data.ok) throw new Error(data.message || "Could not load rooms.");
        rooms = data.rooms || [];
        renderRooms(wanted);
      } catch (err) {
        if (seq !== loadSeq) return;
        rooms = [];
        roomSel.innerHTML = '<option value="">Could not load rooms</option>';
        roomSel.disabled = true;
        showError(err.message || "Could not load rooms. Check that the server is running.");
        updateSummary();
      }
    }

    function renderRooms(wanted) {
      roomSel.innerHTML = "";
      if (!rooms.length) {
        const empty = document.createElement("option");
        empty.value = "";
        empty.textContent = "No rooms free for these dates";
        roomSel.appendChild(empty);
        roomSel.disabled = true;
        showError("No rooms are free for this date range and room type. Try other dates or another room type.");
        updateSummary();
        return;
      }
      rooms.forEach((r) => {
        const opt = document.createElement("option");
        opt.value = String(r.room_id);
        opt.textContent = "Room " + r.room_number + " · " + r.type_name + " · ¥" + numberFmt.format(Number(r.base_price)) + "/night";
        roomSel.appendChild(opt);
      });
      roomSel.disabled = false;

      let message = "";
      if (wanted) {
        const found = rooms.some((r) => String(r.room_id) === String(wanted.id));
        if (found) {
          roomSel.value = String(wanted.id);
        } else {
          message = "Room " + (wanted.number || wanted.id) + " is not free for these dates. Pick another room below or change the dates.";
        }
      }
      if (!roomSel.value && rooms.length) roomSel.selectedIndex = 0;
      if (message) showError(message);
      updateSummary();
    }

    function openBooking(prefill = {}) {
      form.reset();
      hideError();
      setLoading(false);

      checkin.min = TODAY;
      checkin.value = addDays(TODAY, 1);
      checkout.min = addDays(checkin.value, 1);
      checkout.value = addDays(TODAY, 4);

      typeSel.value = prefill.typeId || "";
      if (prefill.roomId) {
        preferred = { id: prefill.roomId, number: prefill.roomNumber || "" };
      } else {
        preferred = null;
      }

      openModal(modal);
      loadRooms();
    }

    checkin.addEventListener("change", () => {
      if (!checkin.value) return;
      checkin.min = TODAY;
      const minOut = addDays(checkin.value, 1);
      checkout.min = minOut;
      if (!checkout.value || checkout.value < minOut) {
        checkout.value = addDays(checkin.value, 3);
      }
      loadRooms();
    });
    checkout.addEventListener("change", loadRooms);
    typeSel.addEventListener("change", loadRooms);
    roomSel.addEventListener("change", () => {
      hideError();
      updateSummary();
    });

    form.addEventListener("submit", async (event) => {
      event.preventDefault();
      hideError();
      if (!guestSel.value) return showError("Choose a guest.");
      if (!checkin.value || !checkout.value) return showError("Choose the check-in and check-out dates.");
      if (checkout.value <= checkin.value) return showError("Check-out must be after check-in.");
      if (!roomSel.value) return showError("Choose a room that is free for these dates.");
      if (!staffSel.value) return showError("Choose the staff member who takes the booking.");
      const methodInput = form.querySelector('input[name="bfMethod"]:checked');
      const method = methodInput ? methodInput.value : "Card";

      setLoading(true);
      try {
        const res = await fetch("/api/bookings", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            guest_id: guestSel.value,
            room_id: roomSel.value,
            staff_id: staffSel.value,
            check_in: checkin.value,
            check_out: checkout.value,
            method: method,
          }),
        });
        const data = await readJson(res);
        if (!res.ok || !data.ok) throw new Error(data.message || "The booking could not be saved.");
        closeModal(modal);
        const detail = String(data.message || "").replace(/^Booking created\.\s*/i, "");
        toast("Booking #" + data.booking_id + " created" + (detail ? " · " + detail : ""), "success");
        window.setTimeout(() => window.location.reload(), 1150);
      } catch (err) {
        const message = err.message || "The booking could not be saved.";
        setLoading(false);
        showError(message);
        // Refresh the room list, then keep the server message visible.
        loadRooms().then(() => {
          if (message) showError(message);
        });
      }
    });

    $$("[data-open-booking]").forEach((btn) => {
      btn.addEventListener("click", () => {
        openBooking({
          roomId: btn.dataset.roomId || "",
          roomNumber: btn.dataset.roomNumber || "",
          typeId: btn.dataset.typeId || "",
        });
      });
    });
  }

  /* ---------------------------------------------------------------------
     Booking row actions (check-in / check-out / cancel)
     --------------------------------------------------------------------- */
  function initBookingActions() {
    $$("[data-booking-action]").forEach((btn) => {
      btn.addEventListener("click", async () => {
        const action = btn.dataset.bookingAction;
        const id = btn.dataset.id;
        const guest = btn.dataset.guest || "This guest";
        const room = btn.dataset.room || "";
        const method = btn.dataset.method || "Cash";
        let ok = false;

        if (action === "check-in") {
          ok = await askConfirm({
            title: "Check this guest in?",
            text: guest + " will move into room " + room + ". The booking becomes Checked in and the room becomes Occupied.",
            okLabel: "Check in",
            tone: "teal",
            icon: "i-login",
          });
        } else if (action === "check-out") {
          ok = await askConfirm({
            title: "Complete the check-out?",
            text: "Booking #" + id + " for " + guest + " in room " + room + " will be marked Paid (" + method + "). The room becomes Available again.",
            okLabel: "Check out",
            tone: "blue",
            icon: "i-logout",
          });
        } else if (action === "cancel") {
          ok = await askConfirm({
            title: "Cancel this booking?",
            text: "Booking #" + id + " for " + guest + " in room " + room + " will be cancelled and the payment marked Refunded. This cannot be undone.",
            okLabel: "Cancel booking",
            tone: "danger",
            icon: "i-x",
          });
        }
        if (!ok) return;

        btn.disabled = true;
        try {
          let url = "/api/bookings/" + id + "/" + action;
          const options = { method: "POST", headers: { "Content-Type": "application/json" } };
          if (action === "check-out") options.body = JSON.stringify({ method: method });
          const res = await fetch(url, options);
          const data = await readJson(res);
          if (!res.ok || !data.ok) throw new Error(data.message || "The action failed.");
          toast(data.message || "Done", "success");
          window.setTimeout(() => window.location.reload(), 900);
        } catch (err) {
          toast(err.message || "The action failed.", "error");
          btn.disabled = false;
        }
      });
    });
  }

  /* ---------------------------------------------------------------------
     Rooms page filters
     --------------------------------------------------------------------- */
  function initRoomsPage() {
    const grid = $("#roomGrid");
    if (!grid) return;
    const cards = $$(".room-card", grid);
    const tabs = $$("#roomStatusTabs .pill");
    const search = $("#roomSearch");
    const typeFilter = $("#roomTypeFilter");
    const countEl = $("#roomVisibleCount");
    const emptyEl = $("#roomsEmpty");
    const state = { status: "All", type: "", query: "" };

    function apply() {
      let visible = 0;
      cards.forEach((card) => {
        const haystack = (card.dataset.roomNumber + " " + card.dataset.roomType + " " + card.dataset.roomStatus + " " + card.textContent).toLowerCase();
        const matches =
          (state.status === "All" || card.dataset.roomStatus === state.status) &&
          (!state.type || card.dataset.roomType === state.type) &&
          (!state.query || haystack.includes(state.query));
        card.style.display = matches ? "" : "none";
        if (matches) visible += 1;
      });
      countEl.textContent = "Showing " + visible + " " + (visible === 1 ? "room" : "rooms");
      if (emptyEl) emptyEl.hidden = visible > 0;
    }

    tabs.forEach((tab) => {
      tab.addEventListener("click", () => {
        state.status = tab.dataset.roomStatus;
        tabs.forEach((t) => t.classList.toggle("is-active", t === tab));
        apply();
      });
    });
    if (search) search.addEventListener("input", () => { state.query = search.value.trim().toLowerCase(); apply(); });
    if (typeFilter) typeFilter.addEventListener("change", () => { state.type = typeFilter.value; apply(); });
    const clearBtn = $("#roomClearFilters");
    if (clearBtn) {
      clearBtn.addEventListener("click", () => {
        state.status = "All";
        state.type = "";
        state.query = "";
        if (search) search.value = "";
        if (typeFilter) typeFilter.value = "";
        tabs.forEach((t, i) => t.classList.toggle("is-active", i === 0));
        apply();
      });
    }

    const highlight = new URLSearchParams(window.location.search).get("highlight");
    if (highlight) {
      const card = cards.find((c) => c.dataset.roomNumber === highlight);
      if (card) {
        card.classList.add("is-highlighted");
        window.setTimeout(() => card.scrollIntoView({ behavior: reducedMotion ? "auto" : "smooth", block: "center" }), 380);
        window.setTimeout(() => card.classList.remove("is-highlighted"), 5200);
      }
    }
  }

  /* ---------------------------------------------------------------------
     Bookings page filters
     --------------------------------------------------------------------- */
  function initBookingsPage() {
    const table = $("#bookingsTable");
    if (!table) return;
    const rows = $$("tbody tr", table);
    const tabs = $$("#bookingTabs .pill");
    const search = $("#bookingSearch");
    const countEl = $("#bookingVisibleCount");
    const emptyEl = $("#bookingsEmpty");
    const state = { status: "All", query: "" };

    function apply() {
      let visible = 0;
      rows.forEach((row) => {
        const haystack = (row.dataset.bookingId + " " + row.textContent).toLowerCase();
        const matches = (state.status === "All" || row.dataset.bookingStatus === state.status) && (!state.query || haystack.includes(state.query));
        row.classList.toggle("is-hidden", !matches);
        if (matches) visible += 1;
      });
      countEl.textContent = "Showing " + visible + " " + (visible === 1 ? "booking" : "bookings");
      if (emptyEl) emptyEl.hidden = visible > 0;
    }

    tabs.forEach((tab) => {
      tab.addEventListener("click", () => {
        state.status = tab.dataset.bookingFilter;
        tabs.forEach((t) => t.classList.toggle("is-active", t === tab));
        apply();
      });
    });
    if (search) search.addEventListener("input", () => { state.query = search.value.trim().toLowerCase(); apply(); });
    const clearBtn = $("#bookingClearFilters");
    if (clearBtn) {
      clearBtn.addEventListener("click", () => {
        state.status = "All";
        state.query = "";
        if (search) search.value = "";
        tabs.forEach((t, i) => t.classList.toggle("is-active", i === 0));
        apply();
      });
    }
  }

  /* ---------------------------------------------------------------------
     Guests page filters + add guest
     --------------------------------------------------------------------- */
  function initGuestsPage() {
    const grid = $("#guestGrid");
    const guestModal = $("#guestModal");
    if (grid) {
      const cards = $$(".guest-card", grid);
      const search = $("#guestSearch");
      const countryFilter = $("#guestCountryFilter");
      const countEl = $("#guestVisibleCount");
      const emptyEl = $("#guestsEmpty");
      const state = { query: "", country: "" };

      function apply() {
        let visible = 0;
        cards.forEach((card) => {
          const matches =
            (!state.query || card.dataset.guestSearch.toLowerCase().includes(state.query)) &&
            (!state.country || card.dataset.country === state.country);
          card.classList.toggle("is-hidden", !matches);
          if (matches) visible += 1;
        });
        countEl.textContent = "Showing " + visible + " " + (visible === 1 ? "guest" : "guests");
        if (emptyEl) emptyEl.hidden = visible > 0;
      }
      if (search) search.addEventListener("input", () => { state.query = search.value.trim().toLowerCase(); apply(); });
      if (countryFilter) countryFilter.addEventListener("change", () => { state.country = countryFilter.value; apply(); });
      const clearBtn = $("#guestClearFilters");
      if (clearBtn) {
        clearBtn.addEventListener("click", () => {
          state.query = "";
          state.country = "";
          if (search) search.value = "";
          if (countryFilter) countryFilter.value = "";
          apply();
        });
      }
    }

    if (guestModal) {
      const form = $("#guestForm");
      const errorBox = $("#guestError");
      const submitBtn = $("#guestSubmit");
      const submitLabel = $(".btn-label", submitBtn);
      const openBtn = $("#openGuestModal");

      function showError(message) {
        errorBox.textContent = message;
        errorBox.hidden = false;
      }

      if (openBtn) {
        openBtn.addEventListener("click", () => {
          form.reset();
          errorBox.hidden = true;
          submitBtn.disabled = false;
          submitLabel.textContent = "Save guest";
          const countryInput = $("#gfCountry");
          if (countryInput) countryInput.value = "China";
          openModal(guestModal);
          window.setTimeout(() => $("#gfFirst").focus(), 90);
        });
      }

      form.addEventListener("submit", async (event) => {
        event.preventDefault();
        errorBox.hidden = true;
        const payload = {
          first_name: $("#gfFirst").value.trim(),
          last_name: $("#gfLast").value.trim(),
          email: $("#gfEmail").value.trim(),
          phone: $("#gfPhone").value.trim(),
          country: $("#gfCountry").value.trim(),
        };
        if (!payload.first_name || !payload.last_name) return showError("First name and last name are required.");
        if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(payload.email)) return showError("Enter a valid email address, for example guest@example.com.");
        submitBtn.disabled = true;
        submitLabel.textContent = "Saving guest…";
        try {
          const res = await fetch("/api/guests", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify(payload),
          });
          const data = await readJson(res);
          if (!res.ok || !data.ok) throw new Error(data.message || "The guest could not be saved.");
          closeModal(guestModal);
          toast(data.message + " · guest #" + data.guest_id, "success");
          window.setTimeout(() => window.location.reload(), 850);
        } catch (err) {
          showError(err.message || "The guest could not be saved.");
          submitBtn.disabled = false;
          submitLabel.textContent = "Save guest";
        }
      });
    }
  }

  /* ---------------------------------------------------------------------
     SQL Workbench
     --------------------------------------------------------------------- */
  function initWorkbench() {
    const wb = $("#wbSql");
    if (!wb) return;
    const presets = window.QUERY_PRESETS || [];
    const items = $$(".query-item");
    const titleEl = $("#wbTitle");
    const descEl = $("#wbDesc");
    const metaEl = $("#wbMeta");
    const wrap = $("#wbTableWrap");
    const runBtn = $("#wbRun");
    const resetBtn = $("#wbReset");
    let current = 0;

    function setActive(index) {
      current = index;
      items.forEach((item, i) => item.classList.toggle("is-active", i === index));
      const preset = presets[index];
      if (preset) {
        titleEl.textContent = preset.title;
        descEl.textContent = preset.description;
        wb.value = preset.sql;
      }
    }

    function setMeta(parts) {
      metaEl.className = "result-meta";
      metaEl.textContent = "";
      parts.forEach((part) => {
        const span = document.createElement("span");
        if (part.chip) span.className = "meta-chip";
        span.textContent = part.text;
        metaEl.appendChild(span);
      });
    }

    function renderResult(data) {
      setMeta([
        { text: data.row_count + " " + (data.row_count === 1 ? "row" : "rows"), chip: true },
        { text: data.elapsed_ms.toFixed(2) + " ms" },
        { text: "· " + data.columns.length + " " + (data.columns.length === 1 ? "column" : "columns") },
      ]);
      wrap.innerHTML = "";
      if (!data.rows.length || !data.columns.length) {
        const empty = document.createElement("div");
        empty.className = "result-empty";
        empty.textContent = "The query ran and returned 0 rows.";
        wrap.appendChild(empty);
        return;
      }
      const table = document.createElement("table");
      const thead = document.createElement("thead");
      const headRow = document.createElement("tr");
      data.columns.forEach((col) => {
        const th = document.createElement("th");
        th.scope = "col";
        th.textContent = col;
        headRow.appendChild(th);
      });
      thead.appendChild(headRow);
      table.appendChild(thead);
      const tbody = document.createElement("tbody");
      data.rows.slice(0, 500).forEach((row) => {
        const tr = document.createElement("tr");
        data.columns.forEach((col) => {
          const td = document.createElement("td");
          const value = row[col];
          if (value === null || value === undefined) {
            td.textContent = "NULL";
            td.className = "null-val";
          } else {
            td.textContent = String(value);
          }
          tr.appendChild(td);
        });
        tbody.appendChild(tr);
      });
      table.appendChild(tbody);
      wrap.appendChild(table);
      if (data.row_count > 500) {
        const note = document.createElement("div");
        note.className = "result-empty";
        note.textContent = "Showing the first 500 rows.";
        wrap.appendChild(note);
      }
    }

    function showQueryError(message) {
      metaEl.className = "result-meta is-error";
      metaEl.textContent = "Query could not run";
      wrap.innerHTML = "";
      const box = document.createElement("div");
      box.className = "result-error";
      box.textContent = message;
      wrap.appendChild(box);
    }

    async function runQuery() {
      const sql = wb.value.trim();
      wrap.innerHTML = "";
      if (!sql) {
        showQueryError("Write a SQL query first.");
        return;
      }
      runBtn.disabled = true;
      metaEl.className = "result-meta";
      metaEl.innerHTML = '<span class="loading-dot"></span> Running query…';
      try {
        const res = await fetch("/api/query", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ sql: sql }),
        });
        const data = await readJson(res);
        if (!res.ok || !data.ok) throw new Error(data.message || "The query failed.");
        renderResult(data);
      } catch (err) {
        showQueryError(err.message || "The query failed. Check the SQL and try again.");
      } finally {
        runBtn.disabled = false;
      }
    }

    items.forEach((item, index) => {
      item.addEventListener("click", () => {
        setActive(index);
        runQuery();
      });
    });
    runBtn.addEventListener("click", runQuery);
    if (resetBtn) {
      resetBtn.addEventListener("click", () => {
        if (presets[current]) {
          wb.value = presets[current].sql;
          runQuery();
        } else if (presets.length) {
          setActive(0);
          runQuery();
        }
      });
    }
    wb.addEventListener("keydown", (event) => {
      if ((event.ctrlKey || event.metaKey) && event.key === "Enter") {
        event.preventDefault();
        runQuery();
      }
    });

    if (presets.length) {
      setActive(0);
      runQuery();
    }
  }

  /* ---------------------------------------------------------------------
     Boot
     --------------------------------------------------------------------- */
  document.addEventListener("DOMContentLoaded", () => {
    initCounters();
    initBookingModal();
    initBookingActions();
    initRoomsPage();
    initBookingsPage();
    initGuestsPage();
    initWorkbench();
  });
})();
