import React, { useEffect, useMemo, useState } from 'react';
import { createRoot } from 'react-dom/client';
import {
  collection,
  deleteDoc,
  doc,
  getDoc,
  onSnapshot,
  orderBy,
  query,
  serverTimestamp,
  updateDoc,
  where,
  addDoc,
} from 'firebase/firestore';
import { httpsCallable } from 'firebase/functions';
import {
  BookOpen,
  Check,
  Clock,
  LogOut,
  Plus,
  Search,
  ShieldCheck,
  Trash2,
  Users,
  X,
} from 'lucide-react';
import { onAuthStateChanged, signInWithEmailAndPassword, signOut } from 'firebase/auth';

import { auth, db, functions } from './firebase';
import './styles.css';

function App() {
  const [user, setUser] = useState(null);
  const [profile, setProfile] = useState(null);
  const [loadingProfile, setLoadingProfile] = useState(true);

  useEffect(() => {
    return onAuthStateChanged(auth, async (nextUser) => {
      setUser(nextUser);
      setProfile(null);
      if (!nextUser) {
        setLoadingProfile(false);
        return;
      }
      setLoadingProfile(true);
      const snapshot = await getDoc(doc(db, 'users', nextUser.uid));
      setProfile(snapshot.data() ?? null);
      setLoadingProfile(false);
    });
  }, []);

  if (!user) return <LoginScreen />;
  if (loadingProfile) return <FullPageMessage title="Checking access" />;
  if (!['reviewer', 'admin'].includes(profile?.role)) {
    return (
      <FullPageMessage
        title="Access restricted"
        body="This dashboard is for Antiquities Department reviewers and system admins only."
        action={<button onClick={() => signOut(auth)}>Sign out</button>}
      />
    );
  }

  return <Dashboard user={user} profile={profile} />;
}

function LoginScreen() {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(false);

  async function submit(event) {
    event.preventDefault();
    setBusy(true);
    setError('');
    try {
      await signInWithEmailAndPassword(auth, email, password);
    } catch (err) {
      setError(err.message);
    } finally {
      setBusy(false);
    }
  }

  return (
    <main className="login">
      <form className="login-panel" onSubmit={submit}>
        <ShieldCheck size={42} />
        <h1>Heritage Review Dashboard</h1>
        <label>
          Email
          <input value={email} onChange={(event) => setEmail(event.target.value)} type="email" required />
        </label>
        <label>
          Password
          <input value={password} onChange={(event) => setPassword(event.target.value)} type="password" required />
        </label>
        {error && <p className="error">{error}</p>}
        <button disabled={busy}>{busy ? 'Signing in...' : 'Sign in'}</button>
      </form>
    </main>
  );
}

function Dashboard({ user, profile }) {
  const [resources, setResources] = useState([]);
  const [users, setUsers] = useState([]);
  const [status, setStatus] = useState('pending');
  const [search, setSearch] = useState('');

  useEffect(() => {
    const resourceQuery = query(
      collection(db, 'cultural_resources'),
      where('status', 'in', ['pending', 'approved', 'rejected', 'published']),
      orderBy('created_at', 'desc'),
    );
    return onSnapshot(resourceQuery, (snapshot) => {
      setResources(snapshot.docs.map((item) => ({ id: item.id, ...item.data() })));
    });
  }, []);

  useEffect(() => {
    if (profile.role !== 'admin') return undefined;
    return onSnapshot(collection(db, 'users'), (snapshot) => {
      setUsers(snapshot.docs.map((item) => ({ id: item.id, ...item.data() })));
    });
  }, [profile.role]);

  const filteredResources = useMemo(() => {
    const text = search.toLowerCase();
    return resources.filter((resource) => {
      const statusMatch = status === 'all' || resource.status === status;
      const textMatch =
        !text ||
        resource.title?.toLowerCase().includes(text) ||
        resource.description?.toLowerCase().includes(text) ||
        resource.region?.toLowerCase().includes(text);
      return statusMatch && textMatch;
    });
  }, [resources, search, status]);

  return (
    <main className="dashboard">
      <aside className="sidebar">
        <div>
          <ShieldCheck size={34} />
          <h1>Heritage Admin</h1>
          <p>{profile.role}</p>
        </div>
        <button className="ghost" onClick={() => signOut(auth)}>
          <LogOut size={18} /> Sign out
        </button>
      </aside>

      <section className="content">
        <header className="topbar">
          <div>
            <h2>Review queue</h2>
            <p>{user.email}</p>
          </div>
          <div className="search">
            <Search size={18} />
            <input placeholder="Search title, story, or region" value={search} onChange={(event) => setSearch(event.target.value)} />
          </div>
        </header>

        <StatusCards resources={resources} />

        <div className="tabs">
          {['pending', 'approved', 'rejected', 'published', 'all'].map((item) => (
            <button className={status === item ? 'active' : ''} key={item} onClick={() => setStatus(item)}>
              {item}
            </button>
          ))}
        </div>

        <section className="resource-list">
          {filteredResources.map((resource) => (
            <ResourceCard key={resource.id} resource={resource} reviewerId={user.uid} />
          ))}
        </section>

        {profile.role === 'admin' && <StaffManager users={users} />}
      </section>
    </main>
  );
}

function StatusCards({ resources }) {
  const statuses = [
    ['Pending', 'pending', Clock],
    ['Approved', 'approved', Check],
    ['Published', 'published', BookOpen],
    ['Rejected', 'rejected', X],
  ];

  return (
    <section className="status-grid">
      {statuses.map(([label, value, Icon]) => (
        <article className="metric" key={value}>
          <Icon size={22} />
          <span>{label}</span>
          <strong>{resources.filter((resource) => resource.status === value).length}</strong>
        </article>
      ))}
    </section>
  );
}

function ResourceCard({ resource, reviewerId }) {
  const [comments, setComments] = useState('');
  const [busy, setBusy] = useState(false);
  const [showRejectModal, setShowRejectModal] = useState(false);
  const [showDeleteModal, setShowDeleteModal] = useState(false);

  async function review(decision) {
    if (decision === 'rejected' && !comments.trim()) {
      alert('You must provide a reason in the comments box when rejecting a submission.');
      return;
    }

    setBusy(true);
    const nextStatus = decision === 'approved' ? 'published' : 'rejected';
    try {
      await addDoc(collection(db, 'reviews'), {
        resource_id: resource.id,
        reviewer_id: reviewerId,
        decision,
        comments,
        reviewed_at: serverTimestamp(),
      });
      await updateDoc(doc(db, 'cultural_resources', resource.id), {
        status: nextStatus,
        review_notes: comments || null,
        updated_at: serverTimestamp(),
      });
      setComments('');
      setShowRejectModal(false);
    } finally {
      setBusy(false);
    }
  }

  async function deleteResource() {
    setBusy(true);
    try {
      await deleteDoc(doc(db, 'cultural_resources', resource.id));
      setShowDeleteModal(false);
    } finally {
      setBusy(false);
    }
  }

  return (
    <article className="resource-card">
      <div>
        <span className={`badge ${resource.status}`}>{resource.status}</span>
        <h3>{resource.title}</h3>
        <p>{resource.description}</p>
        <div className="meta">
          <span>{resource.category}</span>
          <span>{resource.region}</span>
          <span>{resource.media_type}</span>
        </div>
        {resource.media_url && (
          <a href={resource.media_url} target="_blank" rel="noreferrer">
            Preview media
          </a>
        )}
        {resource.review_notes && (
          <p style={{ marginTop: 8, fontSize: 13, color: '#888' }}>
            <strong>Review note:</strong> {resource.review_notes}
          </p>
        )}
      </div>
      <div className="review-box">
        <div>
          <button disabled={busy} onClick={() => setShowRejectModal(true)} className="danger">
            Reject
          </button>
          <button disabled={busy} onClick={() => review('approved')} className="primary">
            Approve &amp; Publish
          </button>
          <button disabled={busy} onClick={() => setShowDeleteModal(true)} className="danger" title="Permanently delete">
            <Trash2 size={14} />
          </button>
        </div>
      </div>

      {showRejectModal && (
        <div className="modal-overlay">
          <div className="modal-content">
            <h3>Reject Submission</h3>
            <p>Please provide a reason for rejecting this submission.</p>
            <textarea 
              autoFocus
              placeholder="Reason for rejection..." 
              value={comments} 
              onChange={(event) => setComments(event.target.value)} 
            />
            <div className="modal-actions">
              <button disabled={busy} onClick={() => setShowRejectModal(false)} className="ghost">
                Cancel
              </button>
              <button disabled={busy} onClick={() => review('rejected')} className="danger">
                OK
              </button>
            </div>
          </div>
        </div>
      )}

      {showDeleteModal && (
        <div className="modal-overlay">
          <div className="modal-content">
            <h3>Delete Submission</h3>
            <p>
              Are you sure you want to <strong>permanently delete</strong> &ldquo;{resource.title}&rdquo;?
              This cannot be undone.
            </p>
            <div className="modal-actions">
              <button disabled={busy} onClick={() => setShowDeleteModal(false)} className="ghost">
                Cancel
              </button>
              <button disabled={busy} onClick={deleteResource} className="danger">
                Delete permanently
              </button>
            </div>
          </div>
        </div>
      )}
    </article>
  );
}

function StaffManager({ users }) {
  const [form, setForm] = useState({ fullName: '', email: '', password: '', role: 'reviewer' });
  const [message, setMessage] = useState('');

  async function createStaff(event) {
    event.preventDefault();
    setMessage('');
    const createStaffUser = httpsCallable(functions, 'createStaffUser');
    await createStaffUser(form);
    setForm({ fullName: '', email: '', password: '', role: 'reviewer' });
    setMessage('Staff account created.');
  }

  async function updateRole(userId, role) {
    const setUserRole = httpsCallable(functions, 'setUserRole');
    await setUserRole({ userId, role });
  }

  return (
    <section className="staff">
      <h2><Users size={22} /> Staff management</h2>
      <form className="staff-form" onSubmit={createStaff}>
        <input placeholder="Full name" value={form.fullName} onChange={(event) => setForm({ ...form, fullName: event.target.value })} required />
        <input placeholder="Email" type="email" value={form.email} onChange={(event) => setForm({ ...form, email: event.target.value })} required />
        <input placeholder="Temporary password" type="password" value={form.password} onChange={(event) => setForm({ ...form, password: event.target.value })} required />
        <select value={form.role} onChange={(event) => setForm({ ...form, role: event.target.value })}>
          <option value="reviewer">Reviewer</option>
          <option value="admin">Admin</option>
        </select>
        <button><Plus size={18} /> Create staff</button>
      </form>
      {message && <p className="success">{message}</p>}
      <div className="user-table">
        {users.map((item) => (
          <div key={item.id}>
            <span>{item.full_name || item.email}</span>
            <span>{item.email}</span>
            <select value={item.role} onChange={(event) => updateRole(item.id, event.target.value)}>
              <option value="user">User</option>
              <option value="reviewer">Reviewer</option>
              <option value="admin">Admin</option>
            </select>
          </div>
        ))}
      </div>
    </section>
  );
}

function FullPageMessage({ title, body, action }) {
  return (
    <main className="login">
      <section className="login-panel">
        <ShieldCheck size={42} />
        <h1>{title}</h1>
        {body && <p>{body}</p>}
        {action}
      </section>
    </main>
  );
}

createRoot(document.getElementById('root')).render(<App />);
