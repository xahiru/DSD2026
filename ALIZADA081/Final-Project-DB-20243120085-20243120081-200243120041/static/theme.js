(() => {
  const key = "eventdesk-theme";
  const root = document.documentElement;
  const system = window.matchMedia("(prefers-color-scheme: dark)");

  function loadPreference() {
    try {
      const saved = localStorage.getItem(key);
      if (saved === "light" || saved === "dark") {
        root.dataset.theme = saved;
        return;
      }
    } catch {
      // Private browsing may block local storage.
    }
    delete root.dataset.theme;
  }

  // Set the theme before the stylesheet paints the first page.
  loadPreference();

  document.addEventListener("DOMContentLoaded", () => {
    const button = document.getElementById("theme-toggle");
    if (!button) return;

    function nextTheme() {
      const current = root.dataset.theme || (system.matches ? "dark" : "light");
      return current === "dark" ? "light" : "dark";
    }

    function updateLabel() {
      button.textContent = nextTheme() === "light" ? "Light mode" : "Dark mode";
    }

    button.addEventListener("click", () => {
      root.dataset.theme = nextTheme();
      updateLabel();
      try {
        localStorage.setItem(key, root.dataset.theme);
      } catch {
        // The current page still uses the selected theme.
      }
    });

    window.addEventListener("storage", (event) => {
      if (event.key === key || event.key === null) {
        loadPreference();
        updateLabel();
      }
    });
    if (system.addEventListener) system.addEventListener("change", updateLabel);
    else system.addListener(updateLabel);
    updateLabel();
    button.hidden = false;
  });
})();
