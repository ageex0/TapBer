(function () {
  'use strict';

  var STORAGE_KEY = 'tapberkah_admin_demo_v2';
  var SERVER_CFG_KEY = 'tapberkah_server_cfg_v1';
  var PAGE_SIZE = 5;

  var SECTION_META = {
    overview: 'Statistik & Grafik Aplikasi',
    users: 'Manajemen Pengguna',
    packages: 'Manajemen 5 Paket & Misi (100 Tap)',
    withdraws: 'Jadwal & Approval Withdraw',
    transactions: 'Transaksi & QRIS Simulasi',
    charity: 'Manajemen Event & Tier Bonus',
    referral: 'Pengaturan Referral & Pengumuman'
  };

  var DAY_NAMES = {
    1: 'Senin',
    2: 'Selasa',
    3: 'Rabu',
    4: 'Kamis',
    5: 'Jumat',
    6: 'Sabtu',
    7: 'Minggu',
    queue: 'Antrean Kerja'
  };

  function defaultApiBase() {
    if (window.location.protocol === 'http:' || window.location.protocol === 'https:') {
      if (window.location.hostname === 'tapber.fmatour.com') {
        return window.location.origin + '/api';
      }
    }
    return 'https://tapber.fmatour.com/api';
  }

  function loadServerConfig() {
    try {
      var raw = localStorage.getItem(SERVER_CFG_KEY);
      if (raw) return JSON.parse(raw);
    } catch (e) {}
    return { apiBase: defaultApiBase(), token: '' };
  }

  var state = {
    activeSection: 'overview',
    userPage: 1,
    withdrawPage: 1,
    txPage: 1,
    cache: {},
    db: null,
    liveConnected: false,
    server: loadServerConfig()
  };

  function saveServerConfig() {
    localStorage.setItem(SERVER_CFG_KEY, JSON.stringify(state.server));
  }

  function createSeedData() {
    return {
      packages: [
        { id: 'bronze', name: 'Bronze', price: 50000, dailyReward: 1000, dailyTapTarget: 100, durationDays: 365, withdrawDay: 2, isPopular: false },
        { id: 'silver', name: 'Silver', price: 100000, dailyReward: 2500, dailyTapTarget: 100, durationDays: 365, withdrawDay: 3, isPopular: false },
        { id: 'gold', name: 'Gold', price: 250000, dailyReward: 5000, dailyTapTarget: 100, durationDays: 365, withdrawDay: 4, isPopular: true },
        { id: 'platinum', name: 'Platinum', price: 500000, dailyReward: 10000, dailyTapTarget: 100, durationDays: 365, withdrawDay: 5, isPopular: false },
        { id: 'diamond', name: 'Diamond', price: 1000000, dailyReward: 20000, dailyTapTarget: 100, durationDays: 365, withdrawDay: 5, isPopular: false }
      ],
      settings: {
        minWithdraw: 10000,
        maxWithdraw: 500000,
        diamondDay: '5',
        referralPercent: 30
      },
      users: [
        { id: 'usr-jayy-001', name: 'Jayy Pratama', phone: '081122334455', packageId: 'silver', rewardBalance: 32500, referralBalance: 45000, referralCode: 'JAYY123', active: true },
        { id: 'usr-demo-002', name: 'Raka Mahendra', phone: '081234567890', packageId: 'gold', rewardBalance: 25000, referralBalance: 15000, referralCode: 'RAKA789', active: true }
      ],
      withdraws: [
        { txCode: 'WD-20261218-001', userName: 'Raka Mahendra', packageName: 'Gold', amount: 25000, dest: 'DANA Demo - 081234567890', status: 'Pending' }
      ],
      transactions: [
        { txCode: 'DEP-20261218-001', userName: 'Raka Mahendra', category: 'deposit', amount: 250000, status: 'Paid', desc: 'Deposit QRIS Sample (DEMO)', time: '2026-12-18 09:15' },
        { txCode: 'RWD-20261218-001', userName: 'Raka Mahendra', category: 'reward', amount: 5000, status: 'Completed', desc: 'Reward Tap Mission Gold (DEMO)', time: '2026-12-18 10:02' }
      ],
      eventPrograms: [
        { id: 'evt-weekly-001', title: 'Event Sprint Mingguan (7 Hari)', period: 'weekly', durationDays: 7, minDeposit: 50000, totalPool: 3500000, participants: 24, description: 'Simulasi bonus bertingkat mingguan sesuai besar deposit.' },
        { id: 'evt-monthly-001', title: 'Event Eksklusif 1 Bulan (30 Hari)', period: 'monthly', durationDays: 30, minDeposit: 50000, totalPool: 12500000, participants: 41, description: 'Simulasi bonus bertingkat 30 hari sesuai besar deposit.' }
      ],
      eventTiers: {
        weekly: [{ min: 50000, percent: 5 }, { min: 250000, percent: 8 }, { min: 1000000, percent: 12 }],
        monthly: [{ min: 50000, percent: 12 }, { min: 250000, percent: 20 }, { min: 1000000, percent: 30 }]
      },
      referralLedger: [
        { txCode: 'REF-20261217-001', referrer: 'Jayy Pratama', referred: 'Raka Mahendra', pkg: 'Gold', bonus: 75000 }
      ],
      announcements: [
        { id: 'ann-1', title: 'Mode DEMO Aktif', body: 'Seluruh transaksi keuangan bersifat simulasi di tapber.fmatour.com.', active: true }
      ],
      dailyActivity: [
        { label: 'Sen', taps: 18400, activeUsers: 42 },
        { label: 'Sel', taps: 24100, activeUsers: 58 },
        { label: 'Rab', taps: 21800, activeUsers: 51 },
        { label: 'Kam', taps: 31200, activeUsers: 67 },
        { label: 'Jum', taps: 29500, activeUsers: 64 },
        { label: 'Sab', taps: 19200, activeUsers: 48 },
        { label: 'Min', taps: 26800, activeUsers: 61 }
      ]
    };
  }

  function loadDb() {
    try {
      var raw = localStorage.getItem(STORAGE_KEY);
      if (raw) return JSON.parse(raw);
    } catch (e) {}
    var seeded = createSeedData();
    localStorage.setItem(STORAGE_KEY, JSON.stringify(seeded));
    return seeded;
  }

  function saveDb() {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(state.db));
    state.cache = {};
  }

  function apiFetch(path, method, payload) {
    var url = state.server.apiBase.replace(/\/+$/, '') + '/' + path.replace(/^\/+/, '');
    var headers = { 'Content-Type': 'application/json' };
    if (state.server.token) {
      headers.Authorization = 'Bearer ' + state.server.token;
    }
    var opts = { method: method || 'GET', headers: headers };
    if (payload) {
      opts.body = JSON.stringify(payload);
    }
    return fetch(url, opts).then(function (res) {
      return res.json().then(function (json) {
        if (!res.ok) {
          throw new Error(json.error || 'Permintaan server gagal');
        }
        return json;
      });
    });
  }

  function syncDashboardFromApi() {
    if (!state.server.token) return Promise.resolve(false);
    return apiFetch('admin/dashboard', 'GET').then(function (res) {
      if (res && res.ok && res.data) {
        var existingDaily = (state.db && state.db.dailyActivity) || createSeedData().dailyActivity;
        state.db = Object.assign({}, res.data, { dailyActivity: existingDaily });
        state.liveConnected = true;
        document.getElementById('connectionBadge').textContent =
          'Terhubung Live: tapber.fmatour.com (MySQL: fmatourc_tapber)';
        saveDb();
        return true;
      }
      return false;
    }).catch(function () {
      return false;
    });
  }

  function formatRp(num) {
    return 'Rp' + Number(num || 0).toLocaleString('id-ID');
  }

  function nextSequentialTxCode(prefix) {
    var d = new Date();
    var y = d.getFullYear();
    var m = String(d.getMonth() + 1).padStart(2, '0');
    var day = String(d.getDate()).padStart(2, '0');
    var pattern = prefix + '-' + y + m + day + '-';
    var maxSeq = 0;
    var all = state.db.transactions.concat(state.db.withdraws);
    for (var i = 0; i < all.length; i++) {
      var code = all[i].txCode || '';
      if (code.indexOf(pattern) === 0) {
        var seq = parseInt(code.slice(pattern.length), 10) || 0;
        if (seq > maxSeq) maxSeq = seq;
      }
    }
    return pattern + String(maxSeq + 1).padStart(3, '0');
  }

  function showToast(msg, isError) {
    var box = document.getElementById('toastContainer');
    var el = document.createElement('div');
    el.className = 'toast-msg' + (isError ? ' error' : '');
    el.textContent = msg;
    box.appendChild(el);
    setTimeout(function () {
      if (el.parentNode) el.parentNode.removeChild(el);
    }, 3200);
  }

  function openModal(title, htmlContent) {
    document.getElementById('modalTitle').textContent = title;
    document.getElementById('modalBody').innerHTML = htmlContent;
    document.getElementById('customModalBackdrop').classList.remove('hidden');
  }

  function closeModal() {
    document.getElementById('customModalBackdrop').classList.add('hidden');
  }

  function queryUsers(search, status, page) {
    var q = (search || '').toLowerCase().trim();
    var filtered = state.db.users.filter(function (u) {
      var matchQ = !q || u.name.toLowerCase().indexOf(q) !== -1 || u.phone.indexOf(q) !== -1;
      var matchS = status === 'all' || (status === 'active' ? u.active : !u.active);
      return matchQ && matchS;
    });
    var total = filtered.length;
    var offset = (page - 1) * PAGE_SIZE;
    return { items: filtered.slice(offset, offset + PAGE_SIZE), total: total, page: page };
  }

  function queryWithdraws(status, page) {
    var filtered = state.db.withdraws.filter(function (w) {
      return status === 'all' || w.status === status;
    });
    var total = filtered.length;
    var offset = (page - 1) * PAGE_SIZE;
    return { items: filtered.slice(offset, offset + PAGE_SIZE), total: total, page: page };
  }

  function queryTransactions(search, category, page) {
    var q = (search || '').toLowerCase().trim();
    var filtered = state.db.transactions.filter(function (t) {
      var matchQ = !q || t.txCode.toLowerCase().indexOf(q) !== -1 || t.desc.toLowerCase().indexOf(q) !== -1 || t.userName.toLowerCase().indexOf(q) !== -1;
      var matchC = category === 'all' || t.category === category;
      return matchQ && matchC;
    });
    var total = filtered.length;
    var offset = (page - 1) * PAGE_SIZE;
    return { items: filtered.slice(offset, offset + PAGE_SIZE), total: total, page: page };
  }

  function buildBarSvg(items, colorHex, valueFormatter) {
    var maxVal = 1;
    for (var i = 0; i < items.length; i++) {
      if (items[i].value > maxVal) maxVal = items[i].value;
    }
    var width = 360;
    var height = 145;
    var barWidth = Math.floor((width - 40) / Math.max(1, items.length)) - 10;
    var bars = '';

    for (var j = 0; j < items.length; j++) {
      var it = items[j];
      var h = Math.max(8, Math.round((it.value / maxVal) * 90));
      var x = 20 + j * (barWidth + 10);
      var y = 108 - h;
      bars += '<rect x="' + x + '" y="' + y + '" width="' + barWidth + '" height="' + h + '" rx="6" fill="' + colorHex + '"></rect>';
      bars += '<text x="' + (x + barWidth / 2) + '" y="126" text-anchor="middle" font-size="10" fill="#5d7072">' + it.label + '</text>';
      bars += '<text x="' + (x + barWidth / 2) + '" y="' + (y - 4) + '" text-anchor="middle" font-size="9" font-weight="700" fill="#033236">' + valueFormatter(it.value) + '</text>';
    }

    return '<svg viewBox="0 0 ' + width + ' ' + height + '" width="100%" height="145">' + bars + '</svg>';
  }

  function renderOverview() {
    var users = state.db.users;
    var activeUsers = users.filter(function (u) { return u.active; }).length;
    var totalDeposit = state.db.transactions
      .filter(function (t) { return t.category === 'deposit' && (t.status === 'Paid' || t.status === 'Completed'); })
      .reduce(function (s, t) { return s + t.amount; }, 0);
    var totalReward = users.reduce(function (s, u) { return s + u.rewardBalance; }, 0);
    var totalReferral = state.db.referralLedger.reduce(function (s, r) { return s + r.bonus; }, 0);
    var todayTaps = state.db.dailyActivity[state.db.dailyActivity.length - 1].taps;

    var kpis = [
      { label: 'Total Pengguna', value: users.length + ' Akun', sub: 'Database fmatourc_tapber' },
      { label: 'Pengguna Aktif', value: activeUsers + ' Aktif', sub: Math.round((activeUsers / Math.max(1, users.length)) * 100) + '% rasio aktif' },
      { label: 'Total Deposit Simulasi', value: formatRp(totalDeposit), sub: 'Via QRIS Sample DEMO' },
      { label: 'Total Reward Simulasi', value: formatRp(totalReward), sub: 'Akumulasi saldo misi tap' },
      { label: 'Total Bonus Referral', value: formatRp(totalReferral), sub: state.db.settings.referralPercent + '% anggaran promosi' },
      { label: 'Aktivitas Tap Harian', value: todayTaps.toLocaleString('id-ID') + ' Tap', sub: 'Data aktivitas terbaru' }
    ];

    var kpiHtml = '';
    for (var i = 0; i < kpis.length; i++) {
      kpiHtml += '<div class="kpi-card">' +
        '<div class="kpi-label">' + kpis[i].label + '</div>' +
        '<div class="kpi-value">' + kpis[i].value + '</div>' +
        '<div class="kpi-sub">' + kpis[i].sub + '</div>' +
      '</div>';
    }
    document.getElementById('kpiGrid').innerHTML = kpiHtml;

    var pkgDist = state.db.packages.map(function (p) {
      var count = users.filter(function (u) { return u.packageId === p.id; }).length;
      return { label: p.name.slice(0, 4), value: count };
    });

    var charts = [
      { title: '1. Total Pengguna per Paket', svg: buildBarSvg(pkgDist, '#033236', function (v) { return String(v); }) },
      { title: '2. Pengguna Aktif Harian (7 Hari)', svg: buildBarSvg(state.db.dailyActivity.map(function (d) { return { label: d.label, value: d.activeUsers }; }), '#0a4e54', function (v) { return String(v); }) },
      { title: '3. Total Deposit Simulasi (Ribu Rp)', svg: buildBarSvg([{ label: 'Sen', value: 150 }, { label: 'Sel', value: 250 }, { label: 'Rab', value: 100 }, { label: 'Kam', value: 500 }, { label: 'Jum', value: Math.round(totalDeposit / 1000) }], '#d4af37', function (v) { return v + 'k'; }) },
      { title: '4. Total Reward Harian per Tier (Ribu Rp)', svg: buildBarSvg(state.db.packages.map(function (p) { return { label: p.name.slice(0, 4), value: Math.round(p.dailyReward / 1000) }; }), '#15803d', function (v) { return v + 'k'; }) },
      { title: '5. Total Referral per Paket (Ribu Rp)', svg: buildBarSvg([{ label: 'Brz', value: 15 }, { label: 'Slv', value: 30 }, { label: 'Gld', value: 75 }, { label: 'Plt', value: 150 }, { label: 'Dmd', value: 300 }], '#033236', function (v) { return v + 'k'; }) },
      { title: '6. Aktivitas Tap Harian (Ribu Tap)', svg: buildBarSvg(state.db.dailyActivity.map(function (d) { return { label: d.label, value: Math.round(d.taps / 1000) }; }), '#0a4e54', function (v) { return v + 'k'; }) }
    ];

    var chartHtml = '';
    for (var c = 0; c < charts.length; c++) {
      chartHtml += '<div class="chart-card"><div class="chart-title">' + charts[c].title + '</div>' + charts[c].svg + '</div>';
    }
    document.getElementById('chartsGrid').innerHTML = chartHtml;
  }

  function renderUsers() {
    var search = document.getElementById('userSearchInput').value;
    var status = document.getElementById('userStatusFilter').value;
    var res = queryUsers(search, status, state.userPage);

    var html = '';
    for (var i = 0; i < res.items.length; i++) {
      var u = res.items[i];
      var statusCls = u.active ? 'status-active' : 'status-inactive';
      var statusLabel = u.active ? 'Aktif' : 'Nonaktif';
      html += '<tr>' +
        '<td><strong>' + u.name + '</strong><br><small>' + u.phone + ' • Kode: ' + u.referralCode + '</small></td>' +
        '<td>' + String(u.packageId).toUpperCase() + '</td>' +
        '<td>' + formatRp(u.rewardBalance) + '</td>' +
        '<td>' + formatRp(u.referralBalance) + '</td>' +
        '<td><span class="status-pill ' + statusCls + '">' + statusLabel + '</span></td>' +
        '<td><button class="btn btn-outline btn-sm btn-toggle-user" data-id="' + u.id + '">' +
        (u.active ? 'Nonaktifkan' : 'Aktifkan') + '</button></td>' +
      '</tr>';
    }
    document.getElementById('usersTableBody').innerHTML = html || '<tr><td colspan="6">Tidak ada data.</td></tr>';
    renderPagination('usersPagination', res.total, res.page, function (nextPage) {
      state.userPage = nextPage;
      renderUsers();
    });
  }

  function renderPackages() {
    var html = '';
    for (var i = 0; i < state.db.packages.length; i++) {
      var p = state.db.packages[i];
      html += '<div class="card">' +
        '<div class="card-head"><h2>' + p.name + '</h2>' +
        (p.isPopular ? '<span class="badge-demo">PALING POPULER</span>' : '') + '</div>' +
        '<form class="stack-form pkg-form" data-id="' + p.id + '">' +
          '<label class="field-label"><span>Harga Paket (Rp)</span><input type="number" name="price" value="' + p.price + '" required /></label>' +
          '<label class="field-label"><span>Reward Misi Harian (Rp)</span><input type="number" name="dailyReward" value="' + p.dailyReward + '" required /></label>' +
          '<label class="field-label"><span>Target Tap Harian</span><input type="number" name="dailyTapTarget" value="' + p.dailyTapTarget + '" required /></label>' +
          '<label class="field-label"><span>Masa Aktif (Hari)</span><input type="number" name="durationDays" value="' + p.durationDays + '" required /></label>' +
          '<label class="field-label"><span>Jadwal Hari Withdraw</span>' +
            '<select name="withdrawDay">' +
              '<option value="2"' + (p.withdrawDay === 2 ? ' selected' : '') + '>Selasa</option>' +
              '<option value="3"' + (p.withdrawDay === 3 ? ' selected' : '') + '>Rabu</option>' +
              '<option value="4"' + (p.withdrawDay === 4 ? ' selected' : '') + '>Kamis</option>' +
              '<option value="5"' + (p.withdrawDay === 5 ? ' selected' : '') + '>Jumat</option>' +
            '</select>' +
          '</label>' +
          '<label style="display:flex;align-items:center;gap:8px;font-size:12.5px;font-weight:600;">' +
            '<input type="checkbox" name="isPopular" style="width:auto;"' + (p.isPopular ? ' checked' : '') + ' /> Tandai Paling Populer' +
          '</label>' +
          '<div class="mini-item" style="display:block;line-height:1.5;">' +
            '<strong>Estimasi Simulasi Reward:</strong><br>' +
            'Hari: ' + formatRp(p.dailyReward) + ' &bull; Minggu: ' + formatRp(p.dailyReward * 7) + '<br>' +
            'Bulan: ' + formatRp(p.dailyReward * 30) + ' &bull; Tahun: ' + formatRp(p.dailyReward * p.durationDays) +
          '</div>' +
          '<button type="submit" class="btn btn-primary btn-sm">Simpan Paket ' + p.name + '</button>' +
        '</form>' +
      '</div>';
    }
    document.getElementById('packagesGrid').innerHTML = html;
  }

  function renderWithdraws() {
    document.getElementById('cfgMinWithdraw').value = state.db.settings.minWithdraw;
    document.getElementById('cfgMaxWithdraw').value = state.db.settings.maxWithdraw;
    document.getElementById('cfgDiamondDay').value = state.db.settings.diamondDay;

    var status = document.getElementById('withdrawStatusFilter').value;
    var res = queryWithdraws(status, state.withdrawPage);
    var html = '';

    for (var i = 0; i < res.items.length; i++) {
      var w = res.items[i];
      var cls = 'status-' + w.status.toLowerCase();
      html += '<tr>' +
        '<td><strong>' + w.txCode + '</strong></td>' +
        '<td>' + w.userName + '<br><small>Paket: ' + w.packageName + '</small></td>' +
        '<td>' + formatRp(w.amount) + '</td>' +
        '<td>' + w.dest + '</td>' +
        '<td><span class="status-pill ' + cls + '">' + w.status + '</span></td>' +
        '<td><div class="toolbar">' +
          '<button class="btn btn-outline btn-sm btn-wd-action" data-code="' + w.txCode + '" data-status="Approved">Approve</button>' +
          '<button class="btn btn-primary btn-sm btn-wd-action" data-code="' + w.txCode + '" data-status="Completed">Complete</button>' +
          '<button class="btn btn-danger-soft btn-sm btn-wd-action" data-code="' + w.txCode + '" data-status="Rejected">Reject</button>' +
        '</div></td>' +
      '</tr>';
    }
    document.getElementById('withdrawTableBody').innerHTML = html || '<tr><td colspan="6">Tidak ada permintaan penarikan.</td></tr>';
    renderPagination('withdrawPagination', res.total, res.page, function (nextPage) {
      state.withdrawPage = nextPage;
      renderWithdraws();
    });
  }

  function renderTransactions() {
    var search = document.getElementById('txSearchInput').value;
    var cat = document.getElementById('txCategoryFilter').value;
    var res = queryTransactions(search, cat, state.txPage);
    var html = '';

    for (var i = 0; i < res.items.length; i++) {
      var t = res.items[i];
      var cls = 'status-' + t.status.toLowerCase();
      html += '<tr>' +
        '<td><strong>' + t.txCode + '</strong><br><small>' + t.time + '</small></td>' +
        '<td>' + t.userName + '</td>' +
        '<td>' + String(t.category).toUpperCase() + '</td>' +
        '<td>' + formatRp(t.amount) + '</td>' +
        '<td><span class="status-pill ' + cls + '">' + t.status + '</span></td>' +
        '<td>' + t.desc + '</td>' +
      '</tr>';
    }
    document.getElementById('txTableBody').innerHTML = html || '<tr><td colspan="6">Tidak ada transaksi.</td></tr>';
    renderPagination('txPagination', res.total, res.page, function (nextPage) {
      state.txPage = nextPage;
      renderTransactions();
    });
  }

  function renderCharity() {
    var tiers = state.db.eventTiers || {
      weekly: [{ min: 50000, percent: 5 }, { min: 250000, percent: 8 }, { min: 1000000, percent: 12 }],
      monthly: [{ min: 50000, percent: 12 }, { min: 250000, percent: 20 }, { min: 1000000, percent: 30 }]
    };
    document.getElementById('tierW1').value = (tiers.weekly[0] && tiers.weekly[0].percent) || 5;
    document.getElementById('tierW2').value = (tiers.weekly[1] && tiers.weekly[1].percent) || 8;
    document.getElementById('tierW3').value = (tiers.weekly[2] && tiers.weekly[2].percent) || 12;
    document.getElementById('tierM1').value = (tiers.monthly[0] && tiers.monthly[0].percent) || 12;
    document.getElementById('tierM2').value = (tiers.monthly[1] && tiers.monthly[1].percent) || 20;
    document.getElementById('tierM3').value = (tiers.monthly[2] && tiers.monthly[2].percent) || 30;

    var list = state.db.eventPrograms || [];
    var html = '';
    for (var i = 0; i < list.length; i++) {
      var e = list[i];
      html += '<div class="card">' +
        '<div class="card-head"><h2>' + e.title + '</h2><span class="badge-demo">' + (e.period === 'weekly' ? 'Mingguan (7h)' : '1 Bulan (30h)') + '</span></div>' +
        '<p class="hint-note" style="margin-top:0;margin-bottom:10px;">' + (e.description || '') + '</p>' +
        '<p style="font-size:13px;"><strong>Total Pool:</strong> ' + formatRp(e.totalPool) + ' &bull; Min Deposit: ' + formatRp(e.minDeposit) + '</p>' +
        '<p style="font-size:12px;color:#5d7072;margin:6px 0 12px;">Peserta: ' + e.participants + ' orang</p>' +
        '<div class="toolbar">' +
          '<button class="btn btn-danger-soft btn-sm btn-del-charity" data-id="' + e.id + '">Hapus Event</button>' +
        '</div>' +
      '</div>';
    }
    document.getElementById('charityAdminGrid').innerHTML = html || '<p>Belum ada program event.</p>';
  }

  function renderReferralAndAnnouncements() {
    document.getElementById('cfgReferralPercent').value = state.db.settings.referralPercent;

    var refHtml = '';
    for (var i = 0; i < state.db.referralLedger.length; i++) {
      var r = state.db.referralLedger[i];
      refHtml += '<div class="mini-item"><span><strong>' + r.referrer + '</strong> &larr; ' + r.referred + ' (' + r.pkg + ')</span><strong>+' + formatRp(r.bonus) + '</strong></div>';
    }
    document.getElementById('referralLedgerList').innerHTML = refHtml;

    var annHtml = '';
    for (var j = 0; j < state.db.announcements.length; j++) {
      var a = state.db.announcements[j];
      annHtml += '<div class="mini-item"><div><strong>' + a.title + '</strong><br><small>' + a.body + '</small></div>' +
        '<button class="btn btn-danger-soft btn-sm btn-del-ann" data-id="' + a.id + '">Hapus</button></div>';
    }
    document.getElementById('announcementsList').innerHTML = annHtml;
  }

  function renderPagination(containerId, total, currentPage, onChange) {
    var totalPages = Math.max(1, Math.ceil(total / PAGE_SIZE));
    var el = document.getElementById(containerId);
    el.innerHTML = '<span>Menampilkan halaman ' + currentPage + ' dari ' + totalPages + ' (' + total + ' data)</span>' +
      '<div class="toolbar">' +
        '<button class="btn btn-outline btn-sm" data-nav="prev"' + (currentPage <= 1 ? ' disabled' : '') + '>Sebelumnya</button>' +
        '<button class="btn btn-outline btn-sm" data-nav="next"' + (currentPage >= totalPages ? ' disabled' : '') + '>Berikutnya</button>' +
      '</div>';

    el.onclick = function (ev) {
      var btn = ev.target.closest('button[data-nav]');
      if (!btn || btn.disabled) return;
      onChange(btn.getAttribute('data-nav') === 'prev' ? currentPage - 1 : currentPage + 1);
    };
  }

  function switchSection(sectionKey) {
    state.activeSection = sectionKey;
    document.getElementById('pageHeading').textContent = SECTION_META[sectionKey] || 'Dashboard';

    var sections = document.querySelectorAll('.section-view');
    for (var i = 0; i < sections.length; i++) {
      sections[i].classList.add('hidden');
    }
    document.getElementById('sec-' + sectionKey).classList.remove('hidden');

    var navBtns = document.querySelectorAll('[data-section]');
    for (var j = 0; j < navBtns.length; j++) {
      if (navBtns[j].getAttribute('data-section') === sectionKey) {
        navBtns[j].classList.add('active');
      } else {
        navBtns[j].classList.remove('active');
      }
    }

    renderActiveSection();
  }

  function renderActiveSection() {
    switch (state.activeSection) {
      case 'overview': renderOverview(); break;
      case 'users': renderUsers(); break;
      case 'packages': renderPackages(); break;
      case 'withdraws': renderWithdraws(); break;
      case 'transactions': renderTransactions(); break;
      case 'charity': renderCharity(); break;
      case 'referral': renderReferralAndAnnouncements(); break;
    }
  }

  function downloadCsv(filename, rows, toastMsg) {
    var csv = rows.map(function (r) {
      return r.map(function (cell) {
        return '"' + String(cell).replace(/"/g, '""') + '"';
      }).join(',');
    }).join('\n');

    var blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
    var url = URL.createObjectURL(blob);
    var a = document.createElement('a');
    a.href = url;
    a.download = filename;
    a.click();
    URL.revokeObjectURL(url);
    showToast(toastMsg);
  }

  function exportTransactionsCsv() {
    var rows = [['Kode', 'Waktu', 'Pengguna', 'Kategori', 'Nominal', 'Status', 'Keterangan']];
    for (var i = 0; i < state.db.transactions.length; i++) {
      var t = state.db.transactions[i];
      rows.push([t.txCode, t.time, t.userName, t.category, t.amount, t.status, t.desc]);
    }
    downloadCsv('tapberkah-transaksi-demo.csv', rows, 'Laporan CSV transaksi berhasil diekspor.');
  }

  function exportUsersCsv() {
    var rows = [['ID', 'Nama', 'Nomor HP', 'Kode Referral', 'Paket', 'Saldo Reward', 'Saldo Referral', 'Status']];
    for (var i = 0; i < state.db.users.length; i++) {
      var u = state.db.users[i];
      rows.push([u.id, u.name, u.phone, u.referralCode, u.packageId, u.rewardBalance, u.referralBalance, u.active ? 'Aktif' : 'Nonaktif']);
    }
    downloadCsv('tapberkah-pengguna-demo.csv', rows, 'Laporan CSV pengguna berhasil diekspor.');
  }

  function exportWithdrawsCsv() {
    var rows = [['Kode', 'Pengguna', 'Paket', 'Nominal', 'Tujuan', 'Status']];
    for (var i = 0; i < state.db.withdraws.length; i++) {
      var w = state.db.withdraws[i];
      rows.push([w.txCode, w.userName, w.packageName, w.amount, w.dest, w.status]);
    }
    downloadCsv('tapberkah-withdraw-demo.csv', rows, 'Laporan CSV penarikan berhasil diekspor.');
  }

  function bindEvents() {
    document.getElementById('adminLoginForm').addEventListener('submit', function (e) {
      e.preventDefault();
      var idVal = document.getElementById('loginAdminId').value.trim();
      var passVal = document.getElementById('loginAdminPass').value;
      if (!idVal || passVal.length < 6) {
        showToast('Masukkan ID dan Password Admin minimal 6 karakter.', true);
        return;
      }

      apiFetch('auth/login', 'POST', { phone: idVal, password: passVal })
        .then(function (res) {
          state.server.token = res.token;
          saveServerConfig();
          return syncDashboardFromApi();
        })
        .catch(function () {
          state.liveConnected = false;
          document.getElementById('connectionBadge').textContent =
            'Mode Sandbox Lokal (API ' + state.server.apiBase + ' belum aktif / offline)';
        })
        .finally(function () {
          document.getElementById('adminLoginView').classList.add('hidden');
          document.getElementById('adminAppView').classList.remove('hidden');
          renderActiveSection();
          showToast(state.liveConnected ? 'Terhubung ke MySQL fmatourc_tapber!' : 'Masuk Mode DEMO Lokal.');
        });
    });

    document.getElementById('btnAdminLogout').addEventListener('click', function () {
      state.server.token = '';
      state.liveConnected = false;
      saveServerConfig();
      document.getElementById('adminAppView').classList.add('hidden');
      document.getElementById('adminLoginView').classList.remove('hidden');
    });

    document.getElementById('desktopNavList').addEventListener('click', function (e) {
      var btn = e.target.closest('button[data-section]');
      if (btn) switchSection(btn.getAttribute('data-section'));
    });

    document.getElementById('btnRefreshData').addEventListener('click', function () {
      syncDashboardFromApi().then(function (ok) {
        renderActiveSection();
        showToast(ok ? 'Data disinkronkan dari MySQL fmatourc_tapber.' : 'Data lokal disegarkan.');
      });
    });

    document.getElementById('btnExportCsv').addEventListener('click', exportTransactionsCsv);
    document.getElementById('btnExportUsersCsv').addEventListener('click', exportUsersCsv);
    document.getElementById('btnExportWithdrawsCsv').addEventListener('click', exportWithdrawsCsv);
    document.getElementById('modalCloseBtn').addEventListener('click', closeModal);
    document.getElementById('btnOpenServerModal').addEventListener('click', openServerModal);

    document.getElementById('userSearchInput').addEventListener('input', function () { state.userPage = 1; renderUsers(); });
    document.getElementById('userStatusFilter').addEventListener('change', function () { state.userPage = 1; renderUsers(); });
    document.getElementById('withdrawStatusFilter').addEventListener('change', function () { state.withdrawPage = 1; renderWithdraws(); });
    document.getElementById('txSearchInput').addEventListener('input', function () { state.txPage = 1; renderTransactions(); });
    document.getElementById('txCategoryFilter').addEventListener('change', function () { state.txPage = 1; renderTransactions(); });

    document.getElementById('usersTableBody').addEventListener('click', function (e) {
      var btn = e.target.closest('.btn-toggle-user');
      if (!btn) return;
      var uid = btn.getAttribute('data-id');
      for (var i = 0; i < state.db.users.length; i++) {
        if (state.db.users[i].id === uid) {
          state.db.users[i].active = !state.db.users[i].active;
          saveDb();
          renderUsers();
          if (state.liveConnected) apiFetch('admin/users/toggle', 'POST', { user_id: uid }).catch(function () {});
          showToast('Status pengguna diperbarui.');
          break;
        }
      }
    });

    document.getElementById('packagesGrid').addEventListener('submit', function (e) {
      e.preventDefault();
      var form = e.target.closest('.pkg-form');
      if (!form) return;
      var pid = form.getAttribute('data-id');
      var isPop = form.elements.isPopular.checked;
      var updatedPkg = null;

      for (var i = 0; i < state.db.packages.length; i++) {
        var pkg = state.db.packages[i];
        if (isPop) pkg.isPopular = false;
        if (pkg.id === pid) {
          pkg.price = parseInt(form.elements.price.value, 10) || pkg.price;
          pkg.dailyReward = parseInt(form.elements.dailyReward.value, 10) || pkg.dailyReward;
          pkg.dailyTapTarget = parseInt(form.elements.dailyTapTarget.value, 10) || pkg.dailyTapTarget;
          pkg.durationDays = parseInt(form.elements.durationDays.value, 10) || pkg.durationDays;
          pkg.withdrawDay = parseInt(form.elements.withdrawDay.value, 10) || pkg.withdrawDay;
          pkg.isPopular = isPop;
          updatedPkg = pkg;
        }
      }
      saveDb();
      renderPackages();
      if (state.liveConnected && updatedPkg) apiFetch('admin/packages/save', 'POST', updatedPkg).catch(function () {});
      showToast('Pengaturan paket berhasil diperbarui.');
    });

    document.getElementById('withdrawConfigForm').addEventListener('submit', function (e) {
      e.preventDefault();
      state.db.settings.minWithdraw = parseInt(document.getElementById('cfgMinWithdraw').value, 10) || 10000;
      state.db.settings.maxWithdraw = parseInt(document.getElementById('cfgMaxWithdraw').value, 10) || 500000;
      state.db.settings.diamondDay = document.getElementById('cfgDiamondDay').value;
      saveDb();
      if (state.liveConnected) apiFetch('admin/withdraws/config', 'POST', state.db.settings).catch(function () {});
      showToast('Aturan withdraw & jadwal Diamond disimpan (' + DAY_NAMES[state.db.settings.diamondDay] + ').');
    });

    document.getElementById('withdrawTableBody').addEventListener('click', function (e) {
      var btn = e.target.closest('.btn-wd-action');
      if (!btn) return;
      var code = btn.getAttribute('data-code');
      var nextStatus = btn.getAttribute('data-status');
      for (var i = 0; i < state.db.withdraws.length; i++) {
        if (state.db.withdraws[i].txCode === code) {
          state.db.withdraws[i].status = nextStatus;
          saveDb();
          renderWithdraws();
          if (state.liveConnected) apiFetch('admin/withdraws/process', 'POST', { txCode: code, status: nextStatus }).catch(function () {});
          showToast('Permintaan ' + code + ' diubah menjadi ' + nextStatus + '.');
          break;
        }
      }
    });

    document.getElementById('eventTierForm').addEventListener('submit', function (e) {
      e.preventDefault();
      var tiers = {
        weekly: [
          { min: 50000, percent: parseFloat(document.getElementById('tierW1').value) || 5 },
          { min: 250000, percent: parseFloat(document.getElementById('tierW2').value) || 8 },
          { min: 1000000, percent: parseFloat(document.getElementById('tierW3').value) || 12 }
        ],
        monthly: [
          { min: 50000, percent: parseFloat(document.getElementById('tierM1').value) || 12 },
          { min: 250000, percent: parseFloat(document.getElementById('tierM2').value) || 20 },
          { min: 1000000, percent: parseFloat(document.getElementById('tierM3').value) || 30 }
        ]
      };
      state.db.eventTiers = tiers;
      saveDb();
      if (state.liveConnected) apiFetch('admin/events/tiers', 'POST', { tiers: tiers }).catch(function () {});
      showToast('Persentase bonus tier event berhasil disimpan.');
    });

    document.getElementById('charityCreateForm').addEventListener('submit', function (e) {
      e.preventDefault();
      var period = document.getElementById('newEvtPeriod').value;
      var payload = {
        id: 'evt-' + Date.now(),
        title: document.getElementById('newEvtTitle').value.trim(),
        period: period,
        durationDays: period === 'monthly' ? 30 : 7,
        minDeposit: parseInt(document.getElementById('newEvtTarget').value, 10) || 50000,
        totalPool: 0,
        participants: 0,
        description: document.getElementById('newEvtPurpose').value.trim()
      };
      state.db.eventPrograms = state.db.eventPrograms || [];
      state.db.eventPrograms.unshift(payload);
      e.target.reset();
      saveDb();
      renderCharity();
      if (state.liveConnected) apiFetch('admin/events/create', 'POST', payload).catch(function () {});
      showToast('Program event baru berhasil dibuat.');
    });

    document.getElementById('charityAdminGrid').addEventListener('click', function (e) {
      var delBtn = e.target.closest('.btn-del-charity');
      if (delBtn) {
        var delId = delBtn.getAttribute('data-id');
        state.db.eventPrograms = (state.db.eventPrograms || []).filter(function (item) { return item.id !== delId; });
        saveDb();
        renderCharity();
        if (state.liveConnected) apiFetch('admin/events/delete', 'POST', { id: delId }).catch(function () {});
        showToast('Program event dihapus.');
      }
    });

    document.getElementById('referralConfigForm').addEventListener('submit', function (e) {
      e.preventDefault();
      state.db.settings.referralPercent = parseInt(document.getElementById('cfgReferralPercent').value, 10) || 30;
      saveDb();
      if (state.liveConnected) apiFetch('admin/referral/config', 'POST', { referralPercent: state.db.settings.referralPercent }).catch(function () {});
      showToast('Persentase referral disimpan: ' + state.db.settings.referralPercent + '%.');
    });

    document.getElementById('announcementForm').addEventListener('submit', function (e) {
      e.preventDefault();
      var payload = {
        id: 'ann-' + Date.now(),
        title: document.getElementById('annTitle').value.trim(),
        body: document.getElementById('annBody').value.trim(),
        active: true
      };
      state.db.announcements.unshift(payload);
      e.target.reset();
      saveDb();
      renderReferralAndAnnouncements();
      if (state.liveConnected) apiFetch('admin/announcements/create', 'POST', payload).catch(function () {});
      showToast('Pengumuman aplikasi diterbitkan.');
    });

    document.getElementById('announcementsList').addEventListener('click', function (e) {
      var btn = e.target.closest('.btn-del-ann');
      if (!btn) return;
      var id = btn.getAttribute('data-id');
      state.db.announcements = state.db.announcements.filter(function (a) { return a.id !== id; });
      saveDb();
      renderReferralAndAnnouncements();
      if (state.liveConnected) apiFetch('admin/announcements/delete', 'POST', { id: id }).catch(function () {});
      showToast('Pengumuman dihapus.');
    });
  }

  function openServerModal() {
    var html =
      '<form id="serverCfgForm" class="stack-form">' +
        '<p class="hint-note" style="margin-top:0;">Database MySQL target: <strong>fmatourc_tapber</strong> (user: <strong>fmatourc_tapber</strong>)</p>' +
        '<label class="field-label"><span>URL API Server Jagoan Hosting</span>' +
        '<input type="url" id="inpApiBase" value="' + (state.server.apiBase || '') + '" required /></label>' +
        '<div id="healthResultBox" class="mini-item">Klik Cek Koneksi untuk menguji API & MySQL.</div>' +
        '<div class="toolbar">' +
          '<button type="submit" class="btn btn-primary">Simpan URL API</button>' +
          '<button type="button" id="btnCheckHealth" class="btn btn-gold">Cek Koneksi MySQL</button>' +
          '<button type="button" id="btnResetDemoAdmin" class="btn btn-danger-soft">Reset Demo</button>' +
        '</div>' +
      '</form>';
    openModal('Koneksi Server & Database', html);

    document.getElementById('serverCfgForm').addEventListener('submit', function (e) {
      e.preventDefault();
      state.server.apiBase = document.getElementById('inpApiBase').value.trim();
      saveServerConfig();
      closeModal();
      showToast('URL API disimpan: ' + state.server.apiBase);
    });

    document.getElementById('btnCheckHealth').addEventListener('click', function () {
      var box = document.getElementById('healthResultBox');
      box.textContent = 'Memeriksa koneksi...';
      state.server.apiBase = document.getElementById('inpApiBase').value.trim();
      apiFetch('health', 'GET').then(function (res) {
        box.textContent = 'Domain: ' + res.domain + ' | DB ' + res.database + ': ' + (res.db_connected ? 'TERHUBUNG' : res.message);
      }).catch(function (err) {
        box.textContent = 'Belum terjangkau: ' + err.message;
      });
    });

    document.getElementById('btnResetDemoAdmin').addEventListener('click', function () {
      state.db = createSeedData();
      saveDb();
      closeModal();
      renderActiveSection();
      showToast('Data DEMO lokal dikembalikan ke kondisi awal.');
    });
  }

  document.addEventListener('DOMContentLoaded', function () {
    state.db = loadDb();
    bindEvents();
  });
})();
