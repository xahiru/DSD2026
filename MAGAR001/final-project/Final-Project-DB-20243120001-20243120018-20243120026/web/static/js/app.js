(() => {
  'use strict';

  // Mobile sidebar
  const openSidebar = () => document.body.classList.add('sidebar-open');
  const closeSidebar = () => document.body.classList.remove('sidebar-open');

  document.querySelectorAll('[data-sidebar-open]').forEach((btn) => {
    btn.addEventListener('click', openSidebar);
  });
  document.querySelectorAll('[data-sidebar-close]').forEach((btn) => {
    btn.addEventListener('click', closeSidebar);
  });
  document.addEventListener('keydown', (event) => {
    if (event.key === 'Escape') closeSidebar();
  });

  // Login: tap a demo role to fill credentials
  const usernameInput = document.getElementById('username');
  const passwordInput = document.getElementById('password');

  document.querySelectorAll('.demo-chip').forEach((chip) => {
    chip.addEventListener('click', () => {
      if (!usernameInput || !passwordInput) return;
      usernameInput.value = chip.dataset.demoUsername || '';
      passwordInput.value = chip.dataset.demoPassword || '';
      document.querySelectorAll('.demo-chip').forEach((c) => c.classList.remove('is-picked'));
      chip.classList.add('is-picked');
      passwordInput.focus();
      passwordInput.select();
    });
  });

  // Flash toasts
  const dismissToast = (toast) => {
    toast.classList.add('is-leaving');
    window.setTimeout(() => toast.remove(), 180);
  };

  document.querySelectorAll('.flash').forEach((toast) => {
    const close = toast.querySelector('[data-dismiss]');
    if (close) close.addEventListener('click', () => dismissToast(toast));
    window.setTimeout(() => {
      if (toast.isConnected) dismissToast(toast);
    }, 5200);
  });

  // Confirm destructive / state-changing actions
  document.querySelectorAll('form[data-confirm]').forEach((form) => {
    form.addEventListener('submit', (event) => {
      const message = form.dataset.confirm || 'Continue?';
      if (!window.confirm(message)) event.preventDefault();
    });
  });
})();
