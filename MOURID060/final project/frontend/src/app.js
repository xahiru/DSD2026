import { request, ApiError } from './api.js';
import { getLanguage, setLanguage, t } from './locales.js';

const app = document.querySelector('#app');
const modalRoot = document.querySelector('#modal-root');
const toastRegion = document.querySelector('#toast-region');
const pageState = { rooms: 1, reservations: 1, maintenance: 1, notifications: 1, search: '' };
let user = null;
let toastTimer;

const navigation = {
  STUDENT: [
    ['dashboard', 'dashboard', 'M3 10.5 12 3l9 7.5v9a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3 19.5z M9 21v-8h6v8'],
    ['rooms', 'rooms', 'M3 21h18 M5 21V5l7-2 7 2v16 M9 8h.01 M15 8h.01 M9 12h.01 M15 12h.01'],
    ['reservations', 'reservations', 'M8 2v4 M16 2v4 M3 9h18 M5 4h14a2 2 0 0 1 2 2v14H3V6a2 2 0 0 1 2-2z'],
    ['maintenance', 'maintenance', 'M14.7 6.3a5 5 0 0 0-6.4 6.4L3 18l3 3 5.3-5.3a5 5 0 0 0 6.4-6.4l-3 3-3-3z'],
    ['notifications', 'notifications', 'M18 8a6 6 0 0 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9 M10 21h4'],
    ['profile', 'profile', 'M20 21a8 8 0 0 0-16 0 M12 13a5 5 0 1 0 0-10 5 5 0 0 0 0 10z'],
  ],
  ADMIN: [
    ['dashboard', 'dashboard', 'M3 3h8v8H3z M13 3h8v5h-8z M13 10h8v11h-8z M3 13h8v8H3z'],
    ['buildings', 'buildings', 'M3 21h18 M5 21V5l7-2 7 2v16 M9 8h.01 M15 8h.01 M9 12h.01 M15 12h.01'],
    ['floors', 'floors', 'M4 5h16M4 12h16M4 19h16M7 3v4m10-4v4m-10 3v4m10-4v4m-10 3v4m10-4v4'],
    ['rooms', 'rooms', 'M3 21h18 M5 21V5l7-2 7 2v16 M9 8h.01 M15 8h.01 M9 12h.01 M15 12h.01'],
    ['facilities', 'facilities', 'M12 3v18 M3 12h18 M5.6 5.6l12.8 12.8m0-12.8L5.6 18.4'],
    ['users', 'users', 'M16 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2 M10 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8 M20 8v6m3-3h-6'],
    ['reservations', 'reservations', 'M8 2v4 M16 2v4 M3 9h18 M5 4h14a2 2 0 0 1 2 2v14H3V6a2 2 0 0 1 2-2z'],
    ['maintenance', 'maintenance', 'M14.7 6.3a5 5 0 0 0-6.4 6.4L3 18l3 3 5.3-5.3a5 5 0 0 0 6.4-6.4l-3 3-3-3z'],
    ['notifications', 'notifications', 'M18 8a6 6 0 0 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9 M10 21h4'],
    ['reports', 'reports', 'M4 19V5m0 14h16 M8 15l3-4 3 2 5-7'],
    ['profile', 'profile', 'M20 21a8 8 0 0 0-16 0 M12 13a5 5 0 1 0 0-10 5 5 0 0 0 0 10z'],
  ],
  TECHNICIAN: [
    ['dashboard', 'dashboard', 'M3 10.5 12 3l9 7.5v9a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3 19.5z M9 21v-8h6v8'],
    ['maintenance', 'maintenance', 'M14.7 6.3a5 5 0 0 0-6.4 6.4L3 18l3 3 5.3-5.3a5 5 0 0 0 6.4-6.4l-3 3-3-3z'],
    ['rooms', 'rooms', 'M3 21h18 M5 21V5l7-2 7 2v16 M9 8h.01 M15 8h.01 M9 12h.01 M15 12h.01'],
    ['profile', 'profile', 'M20 21a8 8 0 0 0-16 0 M12 13a5 5 0 1 0 0-10 5 5 0 0 0 0 10z'],
  ],
};

const entityConfig = {
  buildings: {
    title: 'buildings', path: '/buildings', id: 'building_id',
    fields: [
      ['building_name', 'buildingName', 'text', true],
      ['building_code', 'buildingCode', 'text', true],
      ['location', 'location', 'text'],
      ['description', 'description', 'textarea'],
    ],
    columns: [['building_name', 'buildingName'], ['building_code', 'buildingCode'], ['location', 'location']],
  },
  floors: {
    title: 'floors', path: '/floors', id: 'floor_id',
    fields: [
      ['building_id', 'building', 'select', true, 'buildings'],
      ['floor_number', 'floorNumber', 'number', true],
      ['floor_name', 'floorName', 'text'],
    ],
    columns: [['building_name', 'building'], ['floor_number', 'floorNumber'], ['floor_name', 'floorName']],
  },
  facilities: {
    title: 'facilities', path: '/facilities', id: 'facility_id',
    fields: [['facility_name', 'facilityName', 'text', true], ['description', 'description', 'textarea']],
    columns: [['facility_name', 'facilityName'], ['description', 'description']],
  },
};

function escapeHtml(value = '') {
  return String(value).replace(/[&<>"']/g, (char) => ({
    '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;',
  })[char]);
}

function normalizeUser(profile) {
  return { ...profile, role: profile.role ?? profile.role_name };
}

function icon(path, className = '') {
  return `<svg class="icon ${className}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="${path}"/></svg>`;
}

function statusText(value) {
  if (!value) return '—';
  const key = `status${value.toLowerCase().split('_').map((part) => part[0].toUpperCase() + part.slice(1)).join('')}`;
  return t(key);
}

function roleText(role) {
  return t({ STUDENT: 'roleStudent', ADMIN: 'roleAdmin', TECHNICIAN: 'roleTechnician' }[role] ?? role);
}

function priorityText(priority) {
  return t(`priority${priority[0]}${priority.slice(1).toLowerCase()}`);
}

function badge(value, type = 'status') {
  const normalized = String(value ?? '').toLowerCase().replaceAll('_', '-');
  const label = type === 'priority' ? priorityText(value) : statusText(value);
  return `<span class="badge badge-${escapeHtml(normalized)}">${escapeHtml(label)}</span>`;
}

function dateTime(value) {
  if (!value) return '—';
  return new Intl.DateTimeFormat(getLanguage() === 'zh' ? 'zh-CN' : 'en', {
    dateStyle: 'medium', timeStyle: 'short',
  }).format(new Date(value));
}

function toast(message, kind = 'success') {
  toastRegion.innerHTML = `<div class="toast toast-${kind}">${escapeHtml(message)}</div>`;
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => { toastRegion.innerHTML = ''; }, 4200);
}

async function api(path, options) {
  try {
    return await request(path, options);
  } catch (error) {
    if (error instanceof ApiError && error.status === 401 && sessionStorage.getItem('ynu-access-token')) {
      clearSession();
      location.hash = '#/login';
      toast(t('authRequired'), 'error');
    }
    throw error;
  }
}

function clearSession() {
  sessionStorage.removeItem('ynu-access-token');
  sessionStorage.removeItem('ynu-user');
  user = null;
}

function pageTitle(route) {
  return t(route.slice(1) || 'dashboard');
}

function pageHeader(title, subtitle, action = '') {
  return `<div class="page-heading"><div><p class="eyebrow">${escapeHtml(t('campusServices'))}</p><h1>${escapeHtml(title)}</h1>${subtitle ? `<p class="page-subtitle">${escapeHtml(subtitle)}</p>` : ''}</div>${action}</div>`;
}

function emptyState(message = t('noData')) {
  return `<div class="empty-state"><span class="empty-mark">—</span><p>${escapeHtml(message)}</p></div>`;
}

function loadingState() {
  return `<div class="loading-state"><span class="spinner"></span><span>${escapeHtml(t('loading'))}</span></div>`;
}

function button(label, action, attrs = '', style = 'secondary') {
  return `<button class="button button-${style}" type="button" data-action="${action}" ${attrs}>${label}</button>`;
}

function field(name, label, type = 'text', value = '', options = {}, required = false) {
  const id = `field-${name}`;
  const requiredAttr = required ? 'required' : '';
  const escapedValue = escapeHtml(value ?? '');
  const hint = options.hint ? `<small class="field-hint">${escapeHtml(options.hint)}</small>` : '';
  if (type === 'textarea') {
    return `<label class="field" for="${id}"><span>${escapeHtml(label)}</span><textarea id="${id}" name="${name}" rows="3" ${requiredAttr}>${escapedValue}</textarea>${hint}</label>`;
  }
  if (type === 'select') {
    const choices = options.items ?? [];
    return `<label class="field" for="${id}"><span>${escapeHtml(label)}</span><select id="${id}" name="${name}" ${requiredAttr}>${options.allowEmpty ? `<option value="">${escapeHtml(options.emptyLabel ?? '')}</option>` : ''}${choices.map((item) => `<option value="${escapeHtml(item.value)}" ${String(item.value) === String(value) ? 'selected' : ''}>${escapeHtml(item.label)}</option>`).join('')}</select>${hint}</label>`;
  }
  return `<label class="field" for="${id}"><span>${escapeHtml(label)}</span><input id="${id}" name="${name}" type="${type}" value="${escapedValue}" ${requiredAttr} ${options.min !== undefined ? `min="${options.min}"` : ''} ${options.max !== undefined ? `max="${options.max}"` : ''} ${options.minLength !== undefined ? `minlength="${options.minLength}"` : ''} ${options.maxLength !== undefined ? `maxlength="${options.maxLength}"` : ''} ${options.step ? `step="${options.step}"` : ''} ${options.autocomplete ? `autocomplete="${options.autocomplete}"` : ''}>${hint}</label>`;
}

function dialog(title, content, submitLabel = '', action = '') {
  modalRoot.innerHTML = `<div class="modal-shade" data-action="close-modal"><section class="modal-panel" role="dialog" aria-modal="true" aria-labelledby="modal-title"><header class="modal-header"><h2 id="modal-title">${escapeHtml(title)}</h2><button class="icon-button" type="button" aria-label="${escapeHtml(t('cancel'))}" data-action="close-modal">×</button></header>${content}${submitLabel ? `<footer class="modal-footer"><button class="button button-quiet" type="button" data-action="close-modal">${escapeHtml(t('cancel'))}</button><button class="button button-primary" type="submit" form="modal-form" data-action="${action}">${escapeHtml(submitLabel)}</button></footer>` : ''}</section></div>`;
  modalRoot.querySelector('.modal-header button')?.focus();
}

function closeDialog() {
  modalRoot.innerHTML = '';
}

function languageControl() {
  return `<label class="language-switch" aria-label="${escapeHtml(t('language'))}"><span class="sr-only">${escapeHtml(t('language'))}</span><select data-action="language" aria-label="${escapeHtml(t('language'))}"><option value="en" ${getLanguage() === 'en' ? 'selected' : ''}>EN</option><option value="zh" ${getLanguage() === 'zh' ? 'selected' : ''}>中文</option></select></label>`;
}

function loginView(register = false) {
  const content = register
    ? `<form id="auth-form" class="auth-form" data-auth-mode="register">
        ${field('full_name', t('fullName'), 'text', '', { autocomplete: 'name', maxLength: 150 }, true)}
        ${field('email', t('email'), 'email', '', { autocomplete: 'email', maxLength: 150 }, true)}
        ${field('student_number', t('studentNumber'), 'text', '', { autocomplete: 'off', maxLength: 50 })}
        <div class="password-field">${field('password', t('password'), 'password', '', { autocomplete: 'new-password', minLength: 12, maxLength: 72 }, true)}<button class="password-toggle" type="button" data-action="toggle-password" aria-label="${escapeHtml(t('showPassword'))}">${icon('M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7-10-7-10-7z M12 9a3 3 0 1 0 0 6 3 3 0 0 0 0-6z')}</button></div>
        <p class="form-note">${escapeHtml(t('passwordHint'))}</p>
        <div id="auth-error" class="inline-error" role="alert"></div>
        <button class="button button-primary button-wide" type="submit">${escapeHtml(t('createAccount'))}<span>→</span></button>
      </form>`
    : `<form id="auth-form" class="auth-form" data-auth-mode="login">
        ${field('email', t('email'), 'email', '', { autocomplete: 'email' }, true)}
        <div class="password-field">${field('password', t('password'), 'password', '', { autocomplete: 'current-password' }, true)}<button class="password-toggle" type="button" data-action="toggle-password" aria-label="${escapeHtml(t('showPassword'))}">${icon('M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7-10-7-10-7z M12 9a3 3 0 1 0 0 6 3 3 0 0 0 0-6z')}</button></div>
        <div id="auth-error" class="inline-error" role="alert"></div>
        <button class="button button-primary button-wide" type="submit">${escapeHtml(t('signIn'))}<span>→</span></button>
      </form>`;

  app.innerHTML = `<main class="auth-page">
    <aside class="auth-aside">
      <div class="brand-lockup brand-lockup-large"><span class="brand-logo-frame" aria-hidden="true"><img class="brand-logo" src="./assets/Yunnan_University_logo.png" alt=""></span><div><span class="brand-cn">${escapeHtml(t('university'))}</span><span class="brand-en">${escapeHtml(t('universityEnglish'))}</span></div></div>
      <div class="auth-hero-copy"><p class="eyebrow">${escapeHtml(t('appName'))}</p><h1>${escapeHtml(t('welcomeBack'))}</h1><p>${escapeHtml(t('loginIntro'))}</p><blockquote>${escapeHtml(t('motto'))}<span>${escapeHtml(t('mottoZh'))}</span></blockquote></div>
      <div class="auth-footnote"><span class="green-dot"></span>${escapeHtml(t('academicNotice'))}</div>
      <div class="auth-architecture" aria-hidden="true"><span></span><span></span><span></span><span></span><i></i></div>
    </aside>
    <section class="auth-main">
      <div class="auth-tools">${languageControl()}</div>
      <div class="auth-card">
        <div class="auth-card-heading"><p class="eyebrow">${escapeHtml(t('universityEnglish'))}</p><h2>${escapeHtml(register ? t('createAccountTitle') : t('signIn'))}</h2><p>${escapeHtml(register ? t('loginIntro') : t('welcomeBack'))}</p></div>
        ${content}
        <div class="auth-switch">${register ? escapeHtml(t('haveAccount')) : escapeHtml(t('noAccount'))} <button type="button" class="text-button" data-action="auth-switch">${escapeHtml(register ? t('signIn') : t('createAccount'))}</button></div>
      </div>
      <p class="auth-disclaimer">${escapeHtml(t('academicNotice'))}<br>${escapeHtml(t('noImageDisclaimer'))}</p>
    </section>
  </main>`;
}

function shell(content, route) {
  const role = user.role;
  const workspace = t(role === 'ADMIN' ? 'administratorWorkspace' : role === 'TECHNICIAN' ? 'technicianWorkspace' : 'studentWorkspace');
  const roleName = roleText(role);
  const nav = navigation[role] ?? navigation.STUDENT;
  const initials = (user.full_name ?? 'Y').split(/\s+/).slice(0, 2).map((part) => part[0]).join('').toUpperCase();
  return `<div class="app-shell">
    <aside class="sidebar" id="sidebar">
      <a class="brand-lockup sidebar-brand" href="#/dashboard" aria-label="${escapeHtml(t('university'))} ${escapeHtml(t('appName'))}"><span class="brand-logo-frame" aria-hidden="true"><img class="brand-logo" src="./assets/Yunnan_University_logo.png" alt=""></span><div><span class="brand-cn">${escapeHtml(t('university'))}</span><span class="brand-en">${escapeHtml(t('universityEnglish'))}</span></div></a>
      <div class="sidebar-context"><span class="context-dot"></span><span>${escapeHtml(workspace)}</span></div>
      <nav class="side-nav" aria-label="${escapeHtml(workspace)}">
        ${nav.map(([key, labelKey, path]) => `<a href="#/${key}" class="nav-link ${route === `/${key}` ? 'active' : ''}" ${route === `/${key}` ? 'aria-current="page"' : ''}>${icon(path)}<span>${escapeHtml(t(labelKey))}</span>${key === 'notifications' ? '<span class="nav-indicator"></span>' : ''}</a>`).join('')}
      </nav>
      <div class="sidebar-bottom">
        <div class="sidebar-caption">${escapeHtml(t('academicNotice'))}</div>
        <div class="user-card"><span class="avatar">${escapeHtml(initials)}</span><span class="user-card-copy"><strong>${escapeHtml(user.full_name)}</strong><small>${escapeHtml(roleName)}</small></span><button class="signout-button" type="button" data-action="logout" aria-label="${escapeHtml(t('signOut'))}" title="${escapeHtml(t('signOut'))}">↗</button></div>
      </div>
    </aside>
    <div class="main-column">
      <header class="topbar"><button class="icon-button mobile-menu" type="button" data-action="toggle-sidebar" aria-label="Menu">${icon('M4 6h16M4 12h16M4 18h16')}</button><div class="breadcrumb"><span>${escapeHtml(t('appName'))}</span><span class="breadcrumb-separator">/</span><strong>${escapeHtml(pageTitle(route))}</strong></div><div class="topbar-actions"><a class="topbar-notifications" href="#/notifications" aria-label="${escapeHtml(t('notifications'))}">${icon('M18 8a6 6 0 0 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9 M10 21h4')}</a>${languageControl()}<button class="topbar-profile" type="button" data-action="go-profile"><span class="avatar avatar-small">${escapeHtml(initials)}</span><span>${escapeHtml(user.full_name)}</span></button></div></header>
      <main class="content" id="page-content">${content}</main>
      <footer class="app-footer"><span>${escapeHtml(t('appName'))}</span><span>${escapeHtml(t('academicNotice'))}</span></footer>
    </div>
  </div>`;
}

async function boot() {
  const token = sessionStorage.getItem('ynu-access-token');
  if (!token) {
    location.hash = '#/login';
    loginView();
    return;
  }
  try {
    user = normalizeUser(await request('/auth/me'));
    sessionStorage.setItem('ynu-user', JSON.stringify(user));
    if (!location.hash || location.hash === '#/login' || location.hash === '#/register') location.hash = '#/dashboard';
    await renderRoute();
  } catch (error) {
    clearSession();
    location.hash = '#/login';
    loginView();
    if (error instanceof ApiError && error.status === 0) toast(t('apiUnavailable'), 'error');
  }
}

function currentRoute() {
  const route = location.hash.replace(/^#/, '').split('?')[0];
  return route || '/dashboard';
}

async function renderRoute() {
  if (!user || !sessionStorage.getItem('ynu-access-token')) {
    loginView(currentRoute() === '/register');
    return;
  }
  const route = currentRoute();
  app.innerHTML = shell(loadingState(), route);
  const page = document.querySelector('#page-content');
  document.querySelector('#sidebar')?.classList.remove('sidebar-open');
  try {
    const content = await pageFor(route);
    if (page) page.innerHTML = content;
  } catch (error) {
    if (page) page.innerHTML = `<section class="error-panel"><span class="error-mark">!</span><h2>${escapeHtml(t('loadingError'))}</h2><p>${escapeHtml(error.message ?? t('apiUnavailable'))}</p><button class="button button-secondary" type="button" data-action="refresh">${escapeHtml(t('reset'))}</button></section>`;
  }
}

async function pageFor(route) {
  const role = user.role;
  if (route === '/dashboard' || route === '/') return dashboardView(role);
  if (route === '/rooms') return roomsView();
  if (route === '/reservations' && role !== 'TECHNICIAN') return reservationsView(role);
  if (route === '/maintenance') return maintenanceView(role);
  if (route === '/notifications' && ['STUDENT', 'ADMIN'].includes(role)) return notificationsView(role);
  if (route === '/profile') return profileView();
  if (role === 'ADMIN' && entityConfig[route.slice(1)]) return entityView(route.slice(1));
  if (role === 'ADMIN' && route === '/users') return usersView();
  if (route === '/reports' && role === 'ADMIN') return dashboardView(role, true);
  location.hash = '#/dashboard';
  return dashboardView(role);
}

async function dashboardView(role, report = false) {
  const title = report ? t('reportsComing') : `${t('welcome')}, ${user.full_name.split(' ')[0]}`;
  const lead = t(role === 'ADMIN' ? 'adminLead' : role === 'TECHNICIAN' ? 'technicianLead' : 'studentLead');
  if (role === 'ADMIN') {
    const statuses = ['PENDING', 'CONFIRMED', 'CANCELLED', 'REJECTED', 'COMPLETED'];
    const [stats, reservations, maintenance, statusTotals] = await Promise.all([
      api('/dashboard/stats'),
      api('/reservations', { query: { page: 1, limit: 5 } }),
      api('/maintenance', { query: { page: 1, limit: 5 } }),
      Promise.all(statuses.map(async (status) => {
        const [, meta] = await apiWithMeta('/reservations', { page: 1, limit: 1, status });
        return { status, total: meta.total };
      })),
    ]);
    const metrics = [
      ['activeUsers', stats.active_users, 'people'],
      ['availableRooms', stats.available_rooms, 'rooms'],
      ['activeReservations', stats.active_reservations, 'reservations'],
      ['openRequests', stats.open_maintenance_requests, 'maintenance'],
    ];
    return `${pageHeader(title, lead)}
      <section class="metric-grid">${metrics.map(([label, value, glyph], index) => metric(label, value, glyph, index)).join('')}</section>
      <section class="dashboard-grid"><div class="panel"><div class="panel-heading"><div><p class="eyebrow">${escapeHtml(t('campusServices'))}</p><h2>${escapeHtml(t('recentActivity'))}</h2></div><a class="text-link" href="#/reservations">${escapeHtml(t('viewAll'))} →</a></div>${reservationTable(reservations, role, true)}</div>
      <div class="panel"><div class="panel-heading"><div><p class="eyebrow">${escapeHtml(t('maintenance'))}</p><h2>${escapeHtml(t('openRequests'))}</h2></div><a class="text-link" href="#/maintenance">${escapeHtml(t('viewAll'))} →</a></div>${maintenanceMini(maintenance.rows)}</div></section>
      <section class="panel chart-panel"><div class="panel-heading"><div><p class="eyebrow">${escapeHtml(t('reports'))}</p><h2>${escapeHtml(t('reservationStatusBreakdown'))}</h2></div><a class="text-link" href="#/reports">${escapeHtml(t('viewAll'))} →</a></div>${statusChart(statusTotals)}</section>
      <section class="quick-actions"><div><p class="eyebrow">${escapeHtml(t('quickActions'))}</p><h2>${escapeHtml(t('reportsComing'))}</h2></div><a class="quick-action" href="#/rooms">${icon('M3 21h18 M5 21V5l7-2 7 2v16')}${escapeHtml(t('rooms'))}<span>→</span></a><a class="quick-action" href="#/users">${icon('M16 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2')}${escapeHtml(t('users'))}<span>→</span></a><a class="quick-action" href="#/maintenance">${icon('M14.7 6.3a5 5 0 0 0-6.4 6.4L3 18l3 3')}${escapeHtml(t('maintenance'))}<span>→</span></a></section>`;
  }
  if (role === 'TECHNICIAN') {
    const [[rows, meta], [, openMeta], [, progressMeta]] = await Promise.all([
      apiWithMeta('/maintenance', { page: 1, limit: 6 }),
      apiWithMeta('/maintenance', { page: 1, limit: 1, status: 'OPEN' }),
      apiWithMeta('/maintenance', { page: 1, limit: 1, status: 'IN_PROGRESS' }),
    ]);
    return `${pageHeader(title, lead, `<a class="button button-primary" href="#/maintenance">${escapeHtml(t('assignedRequests'))}<span>→</span></a>`)}
      <section class="metric-grid">${metric('assignedRequests', meta.total, 'maintenance', 2)}${metric('openRequests', openMeta.total + progressMeta.total, 'activity', 1)}</section>
      <section class="panel"><div class="panel-heading"><div><p class="eyebrow">${escapeHtml(t('maintenance'))}</p><h2>${escapeHtml(t('assignedRequests'))}</h2></div></div>${maintenanceMini(rows, true)}</section>`;
  }
  const [[rooms, roomMeta], [reservations, reservationMeta], [, notificationsMeta], [, pendingMeta], [, confirmedMeta]] = await Promise.all([
    apiWithMeta('/rooms', { page: 1, limit: 5, status: 'AVAILABLE' }),
    apiWithMeta('/reservations/my', { page: 1, limit: 5 }),
    apiWithMeta('/notifications', { page: 1, limit: 1, unread: true }),
    apiWithMeta('/reservations/my', { page: 1, limit: 1, status: 'PENDING' }),
    apiWithMeta('/reservations/my', { page: 1, limit: 1, status: 'CONFIRMED' }),
  ]);
  return `${pageHeader(title, lead, `<a class="button button-primary" href="#/rooms">${escapeHtml(t('findRoom'))}<span>→</span></a>`)}
    <section class="metric-grid">${metric('availableRooms', roomMeta.total, 'rooms', 0)}${metric('activeReservations', pendingMeta.total + confirmedMeta.total, 'reservations', 1)}${metric('unreadMessages', notificationsMeta.total, 'notifications', 2)}</section>
    <section class="dashboard-grid"><div class="panel"><div class="panel-heading"><div><p class="eyebrow">${escapeHtml(t('reservations'))}</p><h2>${escapeHtml(t('upcomingReservations'))}</h2></div><a class="text-link" href="#/reservations">${escapeHtml(t('viewAll'))} →</a></div>${reservationTable(reservations, role, true)}</div>
    <div class="panel"><div class="panel-heading"><div><p class="eyebrow">${escapeHtml(t('rooms'))}</p><h2>${escapeHtml(t('findRoom'))}</h2></div></div>${roomMini(rooms)}<a class="panel-link" href="#/rooms">${escapeHtml(t('roomCatalogue'))} →</a></div></section>`;
}

function statusChart(items) {
  const maximum = Math.max(1, ...items.map((item) => item.total));
  return `<div class="status-chart" role="img" aria-label="${escapeHtml(t('reservationStatusBreakdown'))}">${items.map((item) => `<div class="chart-row"><span class="chart-label">${escapeHtml(statusText(item.status))}</span><div class="chart-track"><span class="chart-bar chart-${escapeHtml(item.status.toLowerCase())}" style="width:${Math.max(3, (item.total / maximum) * 100)}%"></span></div><strong class="chart-value">${escapeHtml(item.total)}</strong></div>`).join('')}</div>`;
}

function metric(labelKey, value, iconName, index = 0) {
  const marks = ['01', '02', '03', '04'];
  return `<article class="metric-card metric-${index}"><div class="metric-top"><span class="metric-label">${escapeHtml(t(labelKey))}</span><span class="metric-icon">${icon(iconName === 'rooms' ? 'M3 21h18 M5 21V5l7-2 7 2v16 M9 8h.01 M15 8h.01' : iconName === 'reservations' ? 'M8 2v4 M16 2v4 M3 9h18 M5 4h14a2 2 0 0 1 2 2v14H3V6a2 2 0 0 1 2-2z' : iconName === 'maintenance' ? 'M14.7 6.3a5 5 0 0 0-6.4 6.4L3 18l3 3 5.3-5.3a5 5 0 0 0 6.4-6.4l-3 3-3-3z' : iconName === 'notifications' ? 'M18 8a6 6 0 0 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9' : 'M16 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2 M10 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8')}</span></div><strong class="metric-value">${escapeHtml(value)}</strong><span class="metric-foot">${escapeHtml(t('campusServices'))}<span>${marks[index] ?? '01'}</span></span></article>`;
}

function reservationTable(rows, role, compact = false) {
  if (!rows.length) return emptyState(t('noResults'));
  return `<div class="table-wrap"><table><thead><tr><th>${escapeHtml(t('room'))}</th><th>${escapeHtml(t('date'))}</th><th>${escapeHtml(t('status'))}</th>${compact ? '' : `<th>${escapeHtml(t('actions'))}</th>`}</tr></thead><tbody>${rows.map((row) => `<tr><td><strong>${escapeHtml(row.room_name ?? row.room_code ?? `#${row.room_id}`)}</strong><small class="cell-sub">${escapeHtml(row.room_code ?? '')}</small></td><td>${escapeHtml(dateTime(row.start_at))}</td><td>${badge(row.status)}</td>${compact ? '' : `<td>${reservationActions(row, role)}</td>`}</tr>`).join('')}</tbody></table></div>`;
}

function reservationActions(row, role) {
  const historyButton = `<button class="table-action" data-action="reservation-history" data-id="${escapeHtml(row.reservation_id)}">${escapeHtml(t('history'))}</button>`;
  if (role === 'ADMIN') {
    const transitions = { PENDING: ['CONFIRMED', 'CANCELLED', 'REJECTED'], CONFIRMED: ['CANCELLED', 'COMPLETED'] };
    const nextStatuses = transitions[row.status] ?? [];
    return `${historyButton}${nextStatuses.length ? `<select class="table-select" data-action="reservation-status" data-id="${escapeHtml(row.reservation_id)}" aria-label="${escapeHtml(t('updateStatus'))}"><option value="">${escapeHtml(t('updateStatus'))}</option>${nextStatuses.map((status) => `<option value="${status}">${escapeHtml(statusText(status))}</option>`).join('')}</select>` : ''}`;
  }
  return `${historyButton}${['PENDING', 'CONFIRMED'].includes(row.status) ? `<button class="table-action danger-link" data-action="cancel-reservation" data-id="${escapeHtml(row.reservation_id)}">${escapeHtml(t('cancelReservation'))}</button>` : ''}`;
}

function roomMini(rows) {
  if (!rows.length) return emptyState(t('noResults'));
  return `<div class="mini-list">${rows.slice(0, 3).map((room) => `<a class="mini-row" href="#/rooms"><span class="mini-icon">${icon('M3 21h18 M5 21V5l7-2 7 2v16 M9 8h.01 M15 8h.01')}</span><span><strong>${escapeHtml(room.room_name)}</strong><small>${escapeHtml(room.building_name)} · ${escapeHtml(t('capacity'))} ${escapeHtml(room.capacity)}</small></span><span class="mini-arrow">↗</span></a>`).join('')}</div>`;
}

function maintenanceMini(rows, technician = false) {
  if (!rows?.length) return emptyState(t('noResults'));
  return `<div class="mini-list">${rows.map((item) => `<div class="mini-row"><span class="priority-marker priority-${escapeHtml(item.priority.toLowerCase())}"></span><span><strong>${escapeHtml(item.title)}</strong><small>${escapeHtml(item.room_name)} · ${escapeHtml(dateTime(item.created_at))}${technician ? '' : ` · ${escapeHtml(item.technician_name ?? t('unassigned'))}`}</small></span>${badge(item.status)}</div>`).join('')}</div>`;
}

async function roomsView() {
  const page = pageState.rooms;
  const params = {
    page, limit: 12, search: pageState.roomSearch,
    building_id: pageState.roomBuilding,
    floor_id: pageState.roomFloor,
    status: pageState.roomStatus,
    min_capacity: pageState.roomCapacity,
    room_type: pageState.roomType,
    facility_ids: pageState.roomFacilities?.join(','),
  };
  const [[items, meta], buildings, floors, facilities] = await Promise.all([
    apiWithMeta('/rooms', params),
    api('/buildings', { query: { page: 1, limit: 100 } }),
    api('/floors', { query: { page: 1, limit: 100 } }),
    api('/facilities', { query: { page: 1, limit: 100 } }),
  ]);
  const adminAction = user.role === 'ADMIN' ? button(`${t('add')} +`, 'create-entity', 'data-entity="rooms"', 'primary') : '';
  return `${pageHeader(t('roomCatalogue'), t('roomCatalogueLead'), adminAction)}
    <form class="filter-bar" id="room-filter-form">
      <label class="search-field">${icon('M20 20l-4-4 M18 10a8 8 0 1 1-16 0 8 8 0 0 1 16 0z')}<input name="search" value="${escapeHtml(pageState.roomSearch ?? '')}" placeholder="${escapeHtml(t('searchRooms'))}" aria-label="${escapeHtml(t('searchRooms'))}"></label>
      <select name="building_id" aria-label="${escapeHtml(t('building'))}"><option value="">${escapeHtml(t('allBuildings'))}</option>${buildings.map((row) => `<option value="${escapeHtml(row.building_id)}" ${String(pageState.roomBuilding ?? '') === String(row.building_id) ? 'selected' : ''}>${escapeHtml(row.building_name)}</option>`).join('')}</select>
      <select name="floor_id" aria-label="${escapeHtml(t('floor'))}"><option value="">${escapeHtml(t('allFloors'))}</option>${floors.filter((row) => !pageState.roomBuilding || String(row.building_id) === String(pageState.roomBuilding)).map((row) => `<option value="${escapeHtml(row.floor_id)}" ${String(pageState.roomFloor ?? '') === String(row.floor_id) ? 'selected' : ''}>${escapeHtml(row.building_name)} · ${escapeHtml(row.floor_name ?? row.floor_number)}</option>`).join('')}</select>
      <select name="status" aria-label="${escapeHtml(t('status'))}"><option value="">${escapeHtml(t('allStatuses'))}</option>${['AVAILABLE', 'UNAVAILABLE', 'MAINTENANCE'].map((status) => `<option value="${status}" ${pageState.roomStatus === status ? 'selected' : ''}>${escapeHtml(statusText(status))}</option>`).join('')}</select>
      <select name="min_capacity" aria-label="${escapeHtml(t('capacity'))}"><option value="">${escapeHtml(t('anyCapacity'))}</option>${[2, 4, 6, 8, 12, 20].map((n) => `<option value="${n}" ${String(pageState.roomCapacity ?? '') === String(n) ? 'selected' : ''}>${escapeHtml(t('capacity'))} ${n}+</option>`).join('')}</select>
      <input class="type-filter" name="room_type" value="${escapeHtml(pageState.roomType ?? '')}" placeholder="${escapeHtml(t('roomType'))}" aria-label="${escapeHtml(t('roomType'))}">
      <select name="facility_ids" multiple aria-label="${escapeHtml(t('facilitiesLabel'))}" title="${escapeHtml(t('facilitiesLabel'))}">${facilities.map((facility) => `<option value="${escapeHtml(facility.facility_id)}" ${(pageState.roomFacilities ?? []).includes(String(facility.facility_id)) ? 'selected' : ''}>${escapeHtml(facility.facility_name)}</option>`).join('')}</select>
      <button class="button button-secondary" type="submit">${escapeHtml(t('filter'))}</button>
    </form>
    ${items.length ? `<section class="room-grid">${items.map((room) => roomCard(room)).join('')}</section>` : emptyState(t('noRooms'))}
    ${paginationBar(page, Math.ceil(meta.total / 12), 'rooms')}`;
}

function roomCard(room) {
  const facilities = (room.facilities ?? []).slice(0, 3).map((item) => item.facility_name).join(' · ');
  return `<article class="room-card"><div class="room-card-top"><span class="room-type-label">${escapeHtml(room.room_type)}</span>${badge(room.status)}</div><div class="room-card-title"><p class="eyebrow">${escapeHtml(room.building_name)} · ${escapeHtml(room.floor_number)}F</p><h2>${escapeHtml(room.room_name)}</h2><p class="room-code">${escapeHtml(room.room_code)}</p></div><div class="room-card-meta"><span>${icon('M16 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2 M10 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8z')} ${escapeHtml(t('capacity'))} ${escapeHtml(room.capacity)}</span><span>${icon('M3 12h18 M12 3v18')} ${escapeHtml(facilities || t('facilitiesLabel'))}</span></div><div class="room-card-actions"><button class="button button-secondary" data-action="room-detail" data-id="${escapeHtml(room.room_id)}">${escapeHtml(t('viewDetails'))}</button>${user.role === 'STUDENT' && room.status === 'AVAILABLE' ? `<button class="button button-primary" data-action="book-room" data-id="${escapeHtml(room.room_id)}">${escapeHtml(t('reserve'))} →</button>` : ''}${user.role === 'ADMIN' ? `<button class="icon-button" data-action="assign-facilities" data-id="${escapeHtml(room.room_id)}" aria-label="${escapeHtml(t('facilitiesLabel'))}" title="${escapeHtml(t('facilitiesLabel'))}">＋</button><button class="icon-button" data-action="edit-entity" data-entity="rooms" data-id="${escapeHtml(room.room_id)}" aria-label="${escapeHtml(t('edit'))}">✎</button>` : ''}</div></article>`;
}

function paginationBar(page, pages, stateKey) {
  if (pages <= 1) return '';
  return `<div class="pagination"><button class="button button-quiet" data-action="page" data-state="${stateKey}" data-page="${page - 1}" ${page <= 1 ? 'disabled' : ''}>← ${escapeHtml(t('previous'))}</button><span>${escapeHtml(t('page'))} ${page} ${escapeHtml(t('of'))} ${pages}</span><button class="button button-quiet" data-action="page" data-state="${stateKey}" data-page="${page + 1}" ${page >= pages ? 'disabled' : ''}>${escapeHtml(t('next'))} →</button></div>`;
}

async function openRoomDialog(id) {
  const room = await api(`/rooms/${id}`);
  const roomFacilities = (room.facilities ?? []).map((item) => `<span class="facility-chip">${escapeHtml(item.facility_name)} <small>× ${escapeHtml(item.quantity)}</small></span>`).join('') || `<span class="muted">${escapeHtml(t('noResults'))}</span>`;
  const canBook = user.role === 'STUDENT' && room.status === 'AVAILABLE';
  dialog(t('roomDetails'), `<div class="room-detail-content"><div class="detail-lead"><p class="eyebrow">${escapeHtml(room.building_name)} · ${escapeHtml(room.floor_number)}F · ${escapeHtml(room.room_code)}</p><h3>${escapeHtml(room.room_name)}</h3><div>${badge(room.status)} <span class="detail-type">${escapeHtml(room.room_type)}</span></div></div><p>${escapeHtml(room.description ?? '')}</p><div class="detail-pair"><span>${escapeHtml(t('roomCapacity'))}</span><strong>${escapeHtml(room.capacity)}</strong></div><div><p class="eyebrow">${escapeHtml(t('facilitiesLabel'))}</p><div class="facility-list">${roomFacilities}</div></div>${canBook ? `<hr><form id="booking-form" class="modal-form" data-room-id="${escapeHtml(room.room_id)}">${field('start_at', t('startTime'), 'datetime-local', '', {}, true)}${field('end_at', t('endTime'), 'datetime-local', '', {}, true)}${field('attendee_count', t('attendees'), 'number', '1', { min: 1, max: room.capacity }, true)}<div id="availability-result" class="availability-result" aria-live="polite"></div><div class="booking-actions"><button class="button button-secondary" type="button" data-action="check-slot">${escapeHtml(t('checkAvailability'))}</button><button class="button button-primary" type="submit" data-action="submit-booking">${escapeHtml(t('reserve'))}</button></div></form>` : ''}</div>`);
  if (canBook) {
    const start = document.querySelector('#booking-form [name=start_at]');
    const end = document.querySelector('#booking-form [name=end_at]');
    if (start && end) {
      const local = new Date(Date.now() - new Date().getTimezoneOffset() * 60000).toISOString().slice(0, 16);
      start.min = local;
      end.min = local;
    }
  }
}

async function reservationsView(role) {
  const query = { page: pageState.reservations, limit: 15, status: pageState.reservationStatus };
  const path = role === 'STUDENT' ? '/reservations/my' : '/reservations';
  const [rows, meta] = await apiWithMeta(path, query);
  const action = role === 'STUDENT' ? '' : '';
  return `${pageHeader(t('reservations'), role === 'STUDENT' ? t('upcomingReservations') : t('recentActivity'), action)}
    <div class="toolbar"><label class="inline-filter"><span>${escapeHtml(t('status'))}</span><select data-action="reservation-filter"><option value="">${escapeHtml(t('allStatuses'))}</option>${['PENDING', 'CONFIRMED', 'CANCELLED', 'REJECTED', 'COMPLETED'].map((status) => `<option value="${status}" ${pageState.reservationStatus === status ? 'selected' : ''}>${escapeHtml(statusText(status))}</option>`).join('')}</select></label><span class="record-count">${escapeHtml(meta.total)} ${escapeHtml(t('reservations').toLowerCase())}</span></div>
    <section class="panel">${reservationTable(rows, role)}${rows.length ? paginationBar(pageState.reservations, Math.ceil(meta.total / 15), 'reservations') : emptyState(t('noResults'))}</section>`;
}

async function apiWithMeta(path, query) {
  const params = new URLSearchParams(Object.entries(query).filter(([, value]) => value !== undefined && value !== ''));
  const token = sessionStorage.getItem('ynu-access-token');
  let response;
  try {
    response = await fetch(`http://127.0.0.1:3000/api/v1${path}?${params}`, { headers: { Authorization: `Bearer ${token}` } });
  } catch {
    throw new ApiError(t('apiUnavailable'), 0, 'NETWORK_ERROR');
  }
  const payload = await response.json().catch(() => ({}));
  if (response.status === 401) {
    clearSession();
    location.hash = '#/login';
  }
  if (!response.ok) throw new ApiError(payload.error?.message ?? t('loadingError'), response.status, payload.error?.code);
  return [payload.data, payload.meta ?? { total: payload.data.length }];
}

async function maintenanceView(role) {
  const query = { page: pageState.maintenance, limit: 15, status: pageState.maintenanceStatus, priority: pageState.maintenancePriority };
  const [rows, meta] = await apiWithMeta('/maintenance', query);
  const createAction = ['STUDENT', 'ADMIN'].includes(role) ? button(`${t('reportMaintenance')} +`, 'create-maintenance', '', 'primary') : '';
  let technicians = [];
  if (role === 'ADMIN') technicians = await api('/users', { query: { role: 'TECHNICIAN', status: 'ACTIVE', limit: 100 } });
  return `${pageHeader(t('maintenanceRequests'), t('maintenanceLead'), createAction)}
    <div class="toolbar"><label class="inline-filter"><span>${escapeHtml(t('status'))}</span><select data-action="maintenance-filter-status"><option value="">${escapeHtml(t('allStatuses'))}</option>${['OPEN', 'IN_PROGRESS', 'RESOLVED', 'CLOSED', 'CANCELLED'].map((status) => `<option value="${status}" ${pageState.maintenanceStatus === status ? 'selected' : ''}>${escapeHtml(statusText(status))}</option>`).join('')}</select></label><label class="inline-filter"><span>${escapeHtml(t('priority'))}</span><select data-action="maintenance-filter-priority"><option value="">${escapeHtml(t('priority'))}</option>${['LOW', 'MEDIUM', 'HIGH', 'URGENT'].map((priority) => `<option value="${priority}" ${pageState.maintenancePriority === priority ? 'selected' : ''}>${escapeHtml(priorityText(priority))}</option>`).join('')}</select></label><span class="record-count">${escapeHtml(meta.total)} ${escapeHtml(t('maintenance').toLowerCase())}</span></div>
    ${rows.length ? `<section class="maintenance-list">${rows.map((item) => maintenanceCard(item, role, technicians)).join('')}</section>${paginationBar(pageState.maintenance, Math.ceil(meta.total / 15), 'maintenance')}` : emptyState(t('noResults'))}`;
}

function maintenanceCard(item, role, technicians = []) {
  const transitions = {
    OPEN: ['IN_PROGRESS', 'CANCELLED'],
    IN_PROGRESS: ['RESOLVED', 'CANCELLED'],
    RESOLVED: ['IN_PROGRESS', 'CLOSED'],
    CLOSED: [],
    CANCELLED: [],
  };
  const nextStatuses = transitions[item.status] ?? [];
  const actions = role === 'ADMIN'
    ? `    <label class="compact-select" title="${escapeHtml(t('assignTechnician'))}"><span>${escapeHtml(t('technician'))}</span><select data-action="assign-technician" data-id="${escapeHtml(item.request_id)}"><option value="">${escapeHtml(t('assignTechnician'))}</option><option value="__unassign__">${escapeHtml(t('unassigned'))}</option>${technicians.map((person) => `<option value="${escapeHtml(person.user_id)}" ${String(person.user_id) === String(item.assigned_to) ? 'selected' : ''}>${escapeHtml(person.full_name)}</option>`).join('')}</select></label>
       ${nextStatuses.length ? `<select class="compact-select" data-action="maintenance-status" data-id="${escapeHtml(item.request_id)}"><option value="">${escapeHtml(t('updateStatus'))}</option>${nextStatuses.map((status) => `<option value="${status}">${escapeHtml(statusText(status))}</option>`).join('')}</select>` : ''}
       <select class="compact-select" data-action="maintenance-priority" data-id="${escapeHtml(item.request_id)}"><option value="">${escapeHtml(t('priority'))}</option>${['LOW', 'MEDIUM', 'HIGH', 'URGENT'].map((priority) => `<option value="${priority}">${escapeHtml(priorityText(priority))}</option>`).join('')}</select>`
    : role === 'TECHNICIAN'
      ? `${nextStatuses.length ? `<select class="compact-select" data-action="maintenance-status" data-id="${escapeHtml(item.request_id)}"><option value="">${escapeHtml(t('updateStatus'))}</option>${nextStatuses.map((status) => `<option value="${status}">${escapeHtml(statusText(status))}</option>`).join('')}</select>` : ''}${['IN_PROGRESS', 'RESOLVED'].includes(item.status) ? `<button class="table-action" data-action="maintenance-log" data-id="${escapeHtml(item.request_id)}">${escapeHtml(t('addLog'))}</button>` : ''}`
      : '';
  const logs = role !== 'STUDENT' ? `<button class="table-action" data-action="maintenance-logs" data-id="${escapeHtml(item.request_id)}">${escapeHtml(t('logs'))}</button>` : '';
  return `<article class="maintenance-card"><div class="maintenance-priority priority-${escapeHtml(item.priority.toLowerCase())}"></div><div class="maintenance-main"><div class="maintenance-title-row"><div><p class="eyebrow">${escapeHtml(item.room_code)} · ${escapeHtml(item.room_name)}</p><h2>${escapeHtml(item.title)}</h2></div>${badge(item.priority, 'priority')}</div><p class="maintenance-description">${escapeHtml(item.description ?? '')}</p><div class="maintenance-meta"><span>${escapeHtml(t('reporter'))}: ${escapeHtml(item.reporter_name)}</span><span>${escapeHtml(t('technician'))}: ${escapeHtml(item.technician_name ?? t('unassigned'))}</span><span>${escapeHtml(dateTime(item.created_at))}</span><span>${badge(item.status)}</span></div><div class="maintenance-actions">${actions}${logs}</div></div></article>`;
}

async function notificationsView(role) {
  const query = { page: pageState.notifications, limit: 15 };
  if (pageState.unreadOnly) query.unread = 'true';
  const [rows, meta] = await apiWithMeta('/notifications', query);
  const action = role === 'ADMIN' ? button(`${t('sendNotification')} +`, 'create-notification', '', 'primary') : '';
  return `${pageHeader(t('notificationCenter'), t('notificationLead'), action)}
    <div class="toolbar"><label class="check-filter"><input type="checkbox" data-action="unread-toggle" ${pageState.unreadOnly ? 'checked' : ''}><span>${escapeHtml(t('unreadOnly'))}</span></label><span class="record-count">${escapeHtml(meta.total)} ${escapeHtml(t('notifications').toLowerCase())}</span></div>
    ${rows.length ? `<section class="notification-list">${rows.map((item) => `<article class="notification-row ${item.is_read ? 'is-read' : ''}"><span class="notification-mark">${icon(item.is_read ? 'M5 12l4 4L19 6' : 'M18 8a6 6 0 0 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9')}</span><div class="notification-copy"><h2>${escapeHtml(item.title)}</h2><p>${escapeHtml(item.message)}</p><small>${escapeHtml(dateTime(item.created_at))}${role === 'ADMIN' ? ` · ${escapeHtml(t('user'))} #${escapeHtml(item.user_id)}` : ''}</small></div><div class="notification-action">${item.is_read ? `<span class="badge badge-read">${escapeHtml(t('statusRead'))}</span>` : button(t('markRead'), 'mark-read', `data-id="${escapeHtml(item.notification_id)}"`)}</div></article>`).join('')}</section>${paginationBar(pageState.notifications, Math.ceil(meta.total / 15), 'notifications')}` : emptyState(t('noResults'))}`;
}

async function profileView() {
  return `${pageHeader(t('profile'), t('profileLead'))}
    <section class="panel profile-panel"><div class="profile-heading"><span class="avatar avatar-large">${escapeHtml(user.full_name.split(/\s+/).slice(0, 2).map((p) => p[0]).join('').toUpperCase())}</span><div><h2>${escapeHtml(user.full_name)}</h2><p>${escapeHtml(roleText(user.role))} · ${escapeHtml(statusText(user.account_status))}</p></div></div>
    <form id="profile-form" class="form-grid">${field('full_name', t('fullName'), 'text', user.full_name, {}, true)}${field('email', t('email'), 'email', user.email, {}, true)}${user.student_number !== undefined ? field('student_number', t('studentNumber'), 'text', user.student_number ?? '') : ''}<div class="form-actions"><button class="button button-primary" type="submit">${escapeHtml(t('saveProfile'))}</button></div></form></section>`;
}

async function entityView(entity) {
  const config = entityConfig[entity];
  const [rows, meta] = await apiWithMeta(config.path, { page: pageState[entity] ?? 1, limit: 20, search: pageState[`${entity}Search`] });
  const action = button(`${t('add')} +`, 'create-entity', `data-entity="${entity}"`, 'primary');
  const columns = config.columns.map(([key, label]) => `<th>${escapeHtml(t(label))}</th>`).join('');
  return `${pageHeader(t(config.title), '', action)}<form id="entity-search" class="filter-bar compact-filter"><label class="search-field">${icon('M20 20l-4-4 M18 10a8 8 0 1 1-16 0 8 8 0 0 1 16 0z')}<input name="search" value="${escapeHtml(pageState[`${entity}Search`] ?? '')}" placeholder="${escapeHtml(t('search'))} ${escapeHtml(t(config.title).toLowerCase())}"></label><button class="button button-secondary" type="submit">${escapeHtml(t('search'))}</button></form>
  <section class="panel"><div class="table-wrap"><table><thead><tr>${columns}<th>${escapeHtml(t('actions'))}</th></tr></thead><tbody>${rows.map((row) => `<tr>${config.columns.map(([key]) => `<td>${escapeHtml(row[key] ?? '—')}</td>`).join('')}<td><button class="table-action" data-action="edit-entity" data-entity="${entity}" data-id="${escapeHtml(row[config.id])}">${escapeHtml(t('edit'))}</button><button class="table-action danger-link" data-action="delete-entity" data-entity="${entity}" data-id="${escapeHtml(row[config.id])}">${escapeHtml(t('delete'))}</button></td></tr>`).join('')}</tbody></table></div>${rows.length ? paginationBar(pageState[entity] ?? 1, Math.ceil(meta.total / 20), entity) : emptyState()}</section>`;
}

async function usersView() {
  const [rows, meta] = await apiWithMeta('/users', {
    page: pageState.users ?? 1, limit: 20, search: pageState.userSearch,
    role: pageState.userRole, status: pageState.userStatus,
  });
  return `${pageHeader(t('users'), t('administratorWorkspace'))}
    <form id="user-filter-form" class="filter-bar"><label class="search-field">${icon('M20 20l-4-4 M18 10a8 8 0 1 1-16 0 8 8 0 0 1 16 0z')}<input name="search" value="${escapeHtml(pageState.userSearch ?? '')}" placeholder="${escapeHtml(t('searchPeople'))}"></label><select name="role"><option value="">${escapeHtml(t('allRoles'))}</option>${['STUDENT', 'ADMIN', 'TECHNICIAN'].map((role) => `<option value="${role}" ${pageState.userRole === role ? 'selected' : ''}>${escapeHtml(roleText(role))}</option>`).join('')}</select><select name="status"><option value="">${escapeHtml(t('allAccountStatuses'))}</option>${['ACTIVE', 'INACTIVE', 'SUSPENDED'].map((status) => `<option value="${status}" ${pageState.userStatus === status ? 'selected' : ''}>${escapeHtml(statusText(status))}</option>`).join('')}</select><button class="button button-secondary" type="submit">${escapeHtml(t('filter'))}</button></form>
    <section class="panel"><div class="table-wrap"><table><thead><tr><th>${escapeHtml(t('user'))}</th><th>${escapeHtml(t('role'))}</th><th>${escapeHtml(t('accountStatus'))}</th><th>${escapeHtml(t('studentNumber'))}</th><th>${escapeHtml(t('createdAt'))}</th><th>${escapeHtml(t('actions'))}</th></tr></thead><tbody>${rows.map((person) => `<tr><td><strong>${escapeHtml(person.full_name)}</strong><small class="cell-sub">${escapeHtml(person.email)}</small></td><td>${escapeHtml(roleText(person.role_name))}</td><td>${badge(person.account_status)}</td><td>${escapeHtml(person.student_number ?? '—')}</td><td>${escapeHtml(dateTime(person.created_at))}</td><td><select class="table-select" data-action="user-role" data-id="${escapeHtml(person.user_id)}" aria-label="${escapeHtml(t('updateRole'))}"><option value="">${escapeHtml(t('updateRole'))}</option>${['STUDENT', 'ADMIN', 'TECHNICIAN'].map((role) => `<option value="${role}" ${role === person.role_name ? 'disabled' : ''}>${escapeHtml(roleText(role))}</option>`).join('')}</select><select class="table-select" data-action="user-status" data-id="${escapeHtml(person.user_id)}" aria-label="${escapeHtml(t('updateAccountStatus'))}"><option value="">${escapeHtml(t('updateAccountStatus'))}</option>${['ACTIVE', 'INACTIVE', 'SUSPENDED'].map((status) => `<option value="${status}" ${status === person.account_status ? 'disabled' : ''}>${escapeHtml(statusText(status))}</option>`).join('')}</select></td></tr>`).join('')}</tbody></table></div>${rows.length ? paginationBar(pageState.users ?? 1, Math.ceil(meta.total / 20), 'users') : emptyState()}</section>`;
}

async function openEntityForm(entity, id = null) {
  const config = entityConfig[entity];
  let record = {};
  if (id) record = await api(`${config.path}/${id}`);
  const fields = [];
  for (const [name, labelKey, type, required = false, lookup] of config.fields) {
    let options = {};
    let inputType = type;
    if (lookup === 'buildings') {
      const buildings = await api('/buildings', { query: { page: 1, limit: 100 } });
      inputType = 'select';
      options = { items: buildings.map((item) => ({ value: item.building_id, label: item.building_name })) };
    }
    fields.push(field(name, t(labelKey), inputType, record[name] ?? '', options, required));
  }
  dialog(id ? t('edit') : t('add') + ` ${t(config.title)}`, `<form id="modal-form" class="modal-form" data-kind="entity" data-entity="${entity}" data-id="${id ?? ''}">${fields.join('')}</form>`, t('save'), 'submit-modal');
}

async function openRoomForm(id = null) {
  let room = {};
  if (id) room = await api(`/rooms/${id}`);
  const floors = await api('/floors', { query: { page: 1, limit: 100 } });
  const form = `<form id="modal-form" class="modal-form" data-kind="room" data-id="${id ?? ''}">
    ${field('floor_id', t('floor'), 'select', room.floor_id ?? '', { items: floors.map((floor) => ({ value: floor.floor_id, label: `${floor.building_name} · ${floor.floor_name ?? floor.floor_number}` })) }, true)}
    ${field('room_name', t('roomName'), 'text', room.room_name ?? '', {}, true)}
    ${field('room_code', t('roomCode'), 'text', room.room_code ?? '', {}, true)}
    ${field('room_type', t('roomType'), 'text', room.room_type ?? '', {}, true)}
    ${field('capacity', t('capacity'), 'number', room.capacity ?? 1, { min: 1 }, true)}
    ${field('status', t('status'), 'select', room.status ?? 'AVAILABLE', { items: ['AVAILABLE', 'UNAVAILABLE', 'MAINTENANCE'].map((status) => ({ value: status, label: statusText(status) })) }, true)}
    ${field('description', t('description'), 'textarea', room.description ?? '')}
  </form>`;
  dialog(id ? t('edit') : t('add') + ` ${t('rooms')}`, form, t('save'), 'submit-modal');
}

async function openAssignFacilities(roomId) {
  const [roomFacilities, allFacilities] = await Promise.all([
    api(`/rooms/${roomId}/facilities`),
    api('/facilities', { query: { page: 1, limit: 100 } }),
  ]);
  const selected = new Set(roomFacilities.map((item) => String(item.facility_id)));
  dialog(t('facilitiesLabel'), `<form id="modal-form" class="modal-form" data-kind="room-facilities" data-id="${escapeHtml(roomId)}"><p class="form-note">${escapeHtml(t('roomDetails'))}: ${escapeHtml(roomId)}</p><div class="checklist">${allFacilities.map((facility) => `<label class="check-row"><input type="checkbox" name="facility_ids" value="${escapeHtml(facility.facility_id)}" ${selected.has(String(facility.facility_id)) ? 'checked' : ''}><span>${escapeHtml(facility.facility_name)}</span></label>`).join('')}</div>${field('quantity', t('quantity'), 'number', '1', { min: 1 }, true)}</form>`, t('save'), 'submit-modal');
}

function openMaintenanceForm() {
  const roomOptions = async () => api('/rooms', { query: { page: 1, limit: 100, status: 'AVAILABLE' } });
  roomOptions().then((rooms) => {
    const form = `<form id="modal-form" class="modal-form" data-kind="maintenance-create">${field('room_id', t('room'), 'select', '', { items: rooms.map((room) => ({ value: room.room_id, label: `${room.room_name} · ${room.building_name}` })) }, true)}${field('title', t('requestTitle'), 'text', '', {}, true)}${field('description', t('description'), 'textarea')}${field('priority', t('priority'), 'select', 'LOW', { items: ['LOW', 'MEDIUM', 'HIGH', 'URGENT'].map((priority) => ({ value: priority, label: priorityText(priority) })) }, true)}</form>`;
    dialog(t('reportMaintenance'), form, t('submitRequest'), 'submit-modal');
  }).catch((error) => toast(error.message, 'error'));
}

async function openNotificationForm() {
  dialog(t('sendNotification'), `<form id="modal-form" class="modal-form" data-kind="notification-create">${field('user_id', t('recipient'), 'number', '', { min: 1 }, true)}${field('title', t('requestTitle'), 'text', '', {}, true)}${field('message', t('message'), 'textarea', '', {}, true)}</form>`, t('send'), 'submit-modal');
}

async function openHistory(id) {
  const history = await api(`/reservations/${id}/history`);
  const content = history.length ? `<ol class="timeline">${history.map((item) => `<li><span class="timeline-dot"></span><div><strong>${escapeHtml(statusText(item.new_status))}</strong><p>${escapeHtml(statusText(item.old_status))} → ${escapeHtml(statusText(item.new_status))}</p><small>${escapeHtml(dateTime(item.changed_at))} · ${escapeHtml(t('user'))} #${escapeHtml(item.changed_by ?? '—')}</small></div></li>`).join('')}</ol>` : emptyState(t('noResults'));
  dialog(t('reservationHistory'), content);
}

async function openMaintenanceLogs(id) {
  const logs = await api(`/maintenance/${id}/logs`);
  const content = logs.length ? `<ol class="timeline">${logs.map((item) => `<li><span class="timeline-dot timeline-green"></span><div><strong>${escapeHtml(t('logs'))}</strong><p>${escapeHtml(item.action_description)}</p><small>${escapeHtml(dateTime(item.created_at))}</small></div></li>`).join('')}</ol>` : emptyState(t('noResults'));
  dialog(t('logs'), content);
}

async function handleModalSubmit(form) {
  const kind = form.dataset.kind;
  const id = form.dataset.id;
  const data = Object.fromEntries(new FormData(form).entries());
  for (const [key, value] of Object.entries(data)) {
    if (['floor_number', 'capacity', 'quantity'].includes(key) && value !== '') data[key] = Number(value);
  }

  if (kind === 'entity') {
    const config = entityConfig[form.dataset.entity];
    await api(`${config.path}${id ? `/${id}` : ''}`, { method: id ? 'PATCH' : 'POST', body: data });
  } else if (kind === 'room') {
    await api(`/rooms${id ? `/${id}` : ''}`, { method: id ? 'PATCH' : 'POST', body: data });
  } else if (kind === 'room-facilities') {
    const ids = [...form.querySelectorAll('[name=facility_ids]:checked')].map((input) => input.value);
    const quantity = Number(form.elements.quantity.value);
    await api(`/rooms/${id}/facilities`, { method: 'PUT', body: { facilities: ids.map((facility_id) => ({ facility_id, quantity })) } });
  } else if (kind === 'maintenance-create') {
    await api('/maintenance', { method: 'POST', body: data });
    toast(t('requestSubmitted'));
  } else if (kind === 'notification-create') {
    await api('/notifications', { method: 'POST', body: data });
  } else if (kind === 'maintenance-log') {
    await api(`/maintenance/${id}/logs`, { method: 'POST', body: data });
  }
  if (kind !== 'maintenance-create') toast(t('changesSaved'));
  closeDialog();
  await renderRoute();
}

async function handleAuthSubmit(form) {
  const mode = form.dataset.authMode;
  const data = Object.fromEntries(new FormData(form).entries());
  if (mode === 'register' && !data.student_number) delete data.student_number;
  const errorBox = document.querySelector('#auth-error');
  const submitButton = form.querySelector('[type=submit]');
  submitButton.disabled = true;
  submitButton.classList.add('is-loading');
  try {
    const result = await request(`/auth/${mode}`, { method: 'POST', body: data, auth: false });
    sessionStorage.setItem('ynu-access-token', result.access_token);
    sessionStorage.setItem('ynu-user', JSON.stringify(result.user));
    user = normalizeUser(result.user);
    location.hash = '#/dashboard';
    await renderRoute();
  } catch (error) {
    if (error.code === 'VALIDATION_ERROR') {
      const fieldKeys = { full_name: 'fullName', email: 'email', password: 'password', student_number: 'studentNumber' };
      const details = Array.isArray(error.details)
        ? error.details.map((issue) => {
          const fieldKey = fieldKeys[issue.path?.[0]];
          return `${fieldKey ? t(fieldKey) : issue.path?.join('.') || ''}: ${issue.message}`;
        }).filter(Boolean).join(' · ')
        : '';
      errorBox.textContent = details || t(mode === 'register' ? 'registerValidationError' : 'validationError');
    } else {
      errorBox.textContent = error.message || t(mode === 'login' ? 'loginError' : 'registerError');
    }
    errorBox.classList.add('is-visible');
    submitButton.disabled = false;
    submitButton.classList.remove('is-loading');
  }
}

function formValues(form) {
  return Object.fromEntries(new FormData(form).entries());
}

document.addEventListener('submit', async (event) => {
  const form = event.target;
  if (!(form instanceof HTMLFormElement)) return;
  event.preventDefault();
  if (form.id === 'auth-form') return handleAuthSubmit(form);
  try {
    if (form.id === 'room-filter-form') {
      const values = formValues(form);
      pageState.roomSearch = values.search;
      pageState.roomBuilding = values.building_id;
      pageState.roomFloor = values.floor_id;
      pageState.roomStatus = values.status;
      pageState.roomCapacity = values.min_capacity;
      pageState.roomType = values.room_type;
      pageState.roomFacilities = new FormData(form).getAll('facility_ids');
      pageState.rooms = 1;
      return renderRoute();
    }
    if (form.id === 'entity-search') {
      const entity = currentRoute().slice(1);
      pageState[`${entity}Search`] = form.elements.search.value;
      pageState[entity] = 1;
      return renderRoute();
    }
    if (form.id === 'user-filter-form') {
      const values = formValues(form);
      pageState.userSearch = values.search;
      pageState.userRole = values.role;
      pageState.userStatus = values.status;
      pageState.users = 1;
      return renderRoute();
    }
    if (form.id === 'booking-form') {
      const start = form.elements.start_at.value;
      const end = form.elements.end_at.value;
      const result = await api(`/rooms/${form.dataset.roomId}/availability`, { query: {
        start_at: new Date(start).toISOString(),
        end_at: new Date(end).toISOString(),
        attendee_count: Number(form.elements.attendee_count.value),
      } });
      if (!result.available) throw new Error(t('unavailableForSlot'));
      await api('/reservations', { method: 'POST', body: {
        room_id: form.dataset.roomId,
        start_at: new Date(start).toISOString(),
        end_at: new Date(end).toISOString(),
        attendee_count: Number(form.elements.attendee_count.value),
      } });
      toast(t('reservationCreated'));
      closeDialog();
      location.hash = '#/reservations';
      return;
    }
    if (form.id === 'profile-form') {
      const updated = await api('/users/me', { method: 'PATCH', body: formValues(form) });
      user = { ...user, ...updated };
      sessionStorage.setItem('ynu-user', JSON.stringify(user));
      toast(t('changesSaved'));
      return renderRoute();
    }
  } catch (error) {
    toast(error.message ?? t('loadingError'), 'error');
  }
});

document.addEventListener('change', async (event) => {
  const control = event.target.closest('[data-action]');
  if (!control) return;
  try {
    if (control.dataset.action === 'unread-toggle') {
      pageState.unreadOnly = control.checked;
      pageState.notifications = 1;
      await renderRoute();
    } else if (control.dataset.action === 'reservation-filter') {
      pageState.reservationStatus = control.value;
      pageState.reservations = 1;
      await renderRoute();
    } else if (control.dataset.action === 'maintenance-filter-status') {
      pageState.maintenanceStatus = control.value;
      pageState.maintenance = 1;
      await renderRoute();
    } else if (control.dataset.action === 'maintenance-filter-priority') {
      pageState.maintenancePriority = control.value;
      pageState.maintenance = 1;
      await renderRoute();
    } else if (control.dataset.action === 'assign-technician') {
      const technicianId = control.value === '__unassign__' ? null : control.value;
      await api(`/maintenance/${control.dataset.id}/assign`, { method: 'PATCH', body: { technician_id: technicianId } });
      toast(t('changesSaved'));
      await renderRoute();
    } else if (control.dataset.action === 'maintenance-status' && control.value) {
      await api(`/maintenance/${control.dataset.id}`, { method: 'PATCH', body: { status: control.value } });
      toast(t('changesSaved'));
      await renderRoute();
    } else if (control.dataset.action === 'maintenance-priority' && control.value) {
      await api(`/maintenance/${control.dataset.id}`, { method: 'PATCH', body: { priority: control.value } });
      toast(t('changesSaved'));
      await renderRoute();
    } else if (control.dataset.action === 'user-role' && control.value) {
      await api(`/users/${control.dataset.id}/role`, { method: 'PATCH', body: { role_name: control.value } });
      toast(t('changesSaved'));
      await renderRoute();
    } else if (control.dataset.action === 'user-status' && control.value) {
      await api(`/users/${control.dataset.id}/status`, { method: 'PATCH', body: { account_status: control.value } });
      toast(t('changesSaved'));
      await renderRoute();
    }
  } catch (error) {
    toast(error.message ?? t('loadingError'), 'error');
  }
});

document.addEventListener('keydown', (event) => {
  if (event.key === 'Escape' && modalRoot.firstElementChild) closeDialog();
});

document.addEventListener('click', async (event) => {
  const control = event.target.closest('[data-action]');
  if (!control) return;
  const action = control.dataset.action;
  try {
    if (action === 'auth-switch') {
      location.hash = currentRoute() === '/register' ? '#/login' : '#/register';
      loginView(currentRoute() === '/register');
    } else if (action === 'toggle-password') {
      const input = control.parentElement.querySelector('input');
      input.type = input.type === 'password' ? 'text' : 'password';
      control.setAttribute('aria-label', input.type === 'password' ? t('showPassword') : t('hidePassword'));
    } else if (action === 'logout') {
      try { await request('/auth/logout', { method: 'POST' }); } catch { /* local session still must end */ }
      clearSession();
      location.hash = '#/login';
      loginView();
    } else if (action === 'toggle-sidebar') {
      document.querySelector('#sidebar').classList.toggle('sidebar-open');
    } else if (action === 'go-profile') {
      location.hash = '#/profile';
    } else if (action === 'refresh') {
      await renderRoute();
    } else if (action === 'close-modal') {
      if (event.target === control || control.classList.contains('icon-button')) closeDialog();
    } else if (action === 'room-detail' || action === 'book-room') {
      await openRoomDialog(control.dataset.id);
    } else if (action === 'assign-facilities') {
      await openAssignFacilities(control.dataset.id);
    } else if (action === 'create-entity') {
      if (control.dataset.entity === 'rooms') await openRoomForm();
      else await openEntityForm(control.dataset.entity);
    } else if (action === 'edit-entity') {
      if (control.dataset.entity === 'rooms') await openRoomForm(control.dataset.id);
      else await openEntityForm(control.dataset.entity, control.dataset.id);
    } else if (action === 'delete-entity') {
      const config = entityConfig[control.dataset.entity];
      if (confirm(t('confirmDelete'))) {
        await api(`${config.path}/${control.dataset.id}`, { method: 'DELETE' });
        toast(t('deleted'));
        await renderRoute();
      }
    } else if (action === 'create-maintenance') {
      openMaintenanceForm();
    } else if (action === 'create-notification') {
      await openNotificationForm();
    } else if (action === 'reservation-history') {
      await openHistory(control.dataset.id);
    } else if (action === 'cancel-reservation') {
      if (confirm(t('confirmCancel'))) {
        await api(`/reservations/${control.dataset.id}/cancel`, { method: 'PATCH' });
        toast(t('reservationCancelled'));
        await renderRoute();
      }
    } else if (action === 'maintenance-logs') {
      await openMaintenanceLogs(control.dataset.id);
    } else if (action === 'maintenance-log') {
      dialog(t('addLog'), `<form id="modal-form" class="modal-form" data-kind="maintenance-log" data-id="${escapeHtml(control.dataset.id)}">${field('action_description', t('workDescription'), 'textarea', '', {}, true)}</form>`, t('save'), 'submit-modal');
    } else if (action === 'mark-read') {
      await api(`/notifications/${control.dataset.id}/read`, { method: 'PATCH' });
      toast(t('notificationRead'));
      await renderRoute();
    } else if (action === 'page') {
      pageState[control.dataset.state] = Number(control.dataset.page);
      await renderRoute();
    } else if (action === 'submit-modal') {
      // The form submit event performs the API request.
    } else if (action === 'check-slot') {
      const form = document.querySelector('#booking-form');
      const start = form?.elements.start_at.value;
      const end = form?.elements.end_at.value;
      if (!start || !end || !form.reportValidity()) return;
      const result = await api(`/rooms/${form.dataset.roomId}/availability`, { query: {
        start_at: new Date(start).toISOString(),
        end_at: new Date(end).toISOString(),
        attendee_count: Number(form.elements.attendee_count.value),
      } });
      const resultBox = document.querySelector('#availability-result');
      resultBox.className = `availability-result ${result.available ? 'is-available' : 'is-unavailable'}`;
      resultBox.textContent = t(result.available ? 'availableForSlot' : 'unavailableForSlot');
    }
  } catch (error) {
    toast(error.message ?? t('loadingError'), 'error');
  }
});

document.addEventListener('change', (event) => {
  const control = event.target.closest('[data-action=language]');
  if (control) {
    setLanguage(control.value);
    if (user) renderRoute();
    else loginView(currentRoute() === '/register');
  }
});

document.addEventListener('submit', async (event) => {
  if (event.target?.id !== 'modal-form') return;
  event.preventDefault();
  try {
    await handleModalSubmit(event.target);
  } catch (error) {
    toast(error.message ?? t('loadingError'), 'error');
  }
});

document.addEventListener('change', async (event) => {
  const control = event.target.closest('[data-action=reservation-status]');
  if (control?.value) {
    try {
      await api(`/reservations/${control.dataset.id}/status`, { method: 'PATCH', body: { status: control.value } });
      toast(t('changesSaved'));
      await renderRoute();
    } catch (error) {
      toast(error.message ?? t('loadingError'), 'error');
    }
  }
});

window.addEventListener('hashchange', () => {
  if (!user && !['/login', '/register'].includes(currentRoute())) {
    location.hash = '#/login';
    return;
  }
  if (user && ['/login', '/register'].includes(currentRoute())) {
    location.hash = '#/dashboard';
    return;
  }
  renderRoute();
});

boot();
