const express = require('express');
const cors = require('cors');

const app = express();
app.use(cors());
app.use(express.json());

const PORT = process.env.PORT || 8080;

// In-memory demo data only — production backend & Firestore rules are kept private.
const demoUsers = {
  u1: { id: 'u1', name: 'Keshav', email: 'keshav@example.com', avatar: 'panda', active: true },
  u2: { id: 'u2', name: 'Aarav', email: 'aarav@example.com', avatar: 'owl', active: true },
  u3: { id: 'u3', name: 'Riya', email: 'riya@example.com', avatar: 'fox', active: true },
};

const demoVilla = {
  id: 'villa-demo-1',
  name: 'Maple House',
  address: 'Koramangala, Bengaluru',
  ownerId: 'u1',
  memberCount: 3,
  ledgerVersion: 1,
  peopleVersion: 1,
  status: 'active',
};

const demoExpenses = [
  {
    id: 'exp-1',
    villaId: 'villa-demo-1',
    title: 'Groceries',
    amount: 900,
    paidBy: 'u1',
    createdBy: 'u1',
    splitType: 'equal',
    status: 'active',
    createdAt: new Date(Date.now() - 3600 * 1000).toISOString(),
  },
  {
    id: 'exp-2',
    villaId: 'villa-demo-1',
    title: 'Electricity Bill',
    amount: 1500,
    paidBy: 'u2',
    createdBy: 'u2',
    splitType: 'equal',
    status: 'active',
    createdAt: new Date(Date.now() - 86400 * 1000).toISOString(),
  },
];

app.get('/health', (_req, res) => res.json({ ok: true, mode: 'demo' }));

app.get('/api/app-config', (_req, res) => {
  res.json({
    readOnlyMode: false,
    maintenanceMessage: '',
    latestVersion: '1.0.0',
    latestBuildNumber: 1,
    minRequiredBuild: 1,
    apkUrl: '',
    releaseNotes: '',
  });
});

app.get('/api/me', (_req, res) => res.json({ user: demoUsers.u1 }));
app.get('/api/users/:id', (req, res) => res.json({ user: demoUsers[req.params.id] || demoUsers.u1 }));
app.get('/api/me/join-requests', (_req, res) => res.json({ joinRequests: [] }));
app.get('/api/villas', (_req, res) => res.json({ villas: [{ villa: demoVilla, role: 'owner' }] }));

app.get('/api/villas/:villaId/members', (_req, res) => {
  res.json({
    members: [
      { id: 'm1', villaId: demoVilla.id, userId: 'u1', role: 'owner', user: demoUsers.u1 },
      { id: 'm2', villaId: demoVilla.id, userId: 'u2', role: 'member', user: demoUsers.u2 },
      { id: 'm3', villaId: demoVilla.id, userId: 'u3', role: 'member', user: demoUsers.u3 },
    ],
  });
});

app.get('/api/villas/:villaId/home', (_req, res) => {
  res.json({
    villa: demoVilla,
    ledgerVersion: demoVilla.ledgerVersion,
    peopleVersion: demoVilla.peopleVersion,
    summary: { netBalance: 300, totalYouOwe: 0, totalOwedToYou: 300 },
    people: [
      { user: demoUsers.u2, netAmount: 200 },
      { user: demoUsers.u3, netAmount: 100 },
    ],
    activities: [],
  });
});

app.get('/api/villas/:villaId/expenses', (_req, res) => {
  res.json({ expenses: demoExpenses, nextCursor: null });
});

app.get('/api/villas/:villaId/activities', (_req, res) => {
  res.json({ activities: [], nextCursor: null });
});

app.listen(PORT, () => {
  console.log(`FlatLedger demo server listening on http://localhost:${PORT}`);
});
