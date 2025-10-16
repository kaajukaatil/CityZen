import React, { useState, useEffect, useCallback } from 'react';

// --- Configuration ---
// The web dashboard is now running on the SAME machine as the backend server.
// We can use 'localhost' (or 127.0.0.1), which is the standard address for "this same computer".
// This completely bypasses all network and firewall issues.
const API_URL = 'http://localhost:5000/api/issues'; // <<< THE FINAL, SIMPLIFIED URL

// --- Styles Component ---
// All CSS is now included here to prevent build errors with separate files.
const GlobalStyles = () => (
  <style>{`
    :root {
      --primary-color: #005A9C;
      --secondary-color: #00AEEF;
      --background-color: #f4f7fa;
      --panel-bg: #ffffff;
      --text-color: #333;
      --border-color: #e0e0e0;
      --shadow: 0 4px 6px rgba(0, 0, 0, 0.05);
      --border-radius: 8px;
      --status-pending: #f44336;
      --status-in-progress: #ff9800;
      --status-resolved: #4CAF50;
    }
    body {
      margin: 0;
      font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', 'Roboto', 'Oxygen',
        'Ubuntu', 'Cantarell', 'Fira Sans', 'Droid Sans', 'Helvetica Neue',
        sans-serif;
      -webkit-font-smoothing: antialiased;
      -moz-osx-font-smoothing: grayscale;
      background-color: var(--background-color);
      color: var(--text-color);
    }
    .app-container {
      display: flex;
      flex-direction: column;
      height: 100vh;
    }
    .app-header {
      background: var(--primary-color);
      color: white;
      padding: 1rem 2rem;
      box-shadow: 0 2px 4px rgba(0,0,0,0.1);
      text-align: center;
    }
    .app-header h1 { margin: 0; font-size: 1.8rem; }
    .app-header p { margin: 0.25rem 0 0; opacity: 0.9; }
    .dashboard-layout {
      display: grid;
      grid-template-columns: 2fr 1fr;
      gap: 1.5rem;
      padding: 1.5rem;
      flex-grow: 1;
      overflow: hidden;
    }
    .issue-list-panel, .issue-details-panel {
      background-color: var(--panel-bg);
      border-radius: var(--border-radius);
      box-shadow: var(--shadow);
      display: flex;
      flex-direction: column;
      overflow: hidden;
    }
    .panel-header {
      display: flex;
      justify-content: space-between;
      align-items: center;
      padding: 1rem 1.5rem;
      border-bottom: 1px solid var(--border-color);
    }
    .panel-header h2 { margin: 0; font-size: 1.4rem; }
    .table-container { overflow-y: auto; flex-grow: 1; }
    table { width: 100%; border-collapse: collapse; }
    th, td { padding: 0.8rem 1rem; text-align: left; border-bottom: 1px solid var(--border-color); font-size: 0.9rem; }
    th { background-color: #f9fafb; font-weight: 600; position: sticky; top: 0; }
    tbody tr { cursor: pointer; transition: background-color 0.2s ease; }
    tbody tr:hover { background-color: #f0f8ff; }
    .selected-row { background-color: #e6f7ff !important; font-weight: 500; }
    .status-chip, .category-chip {
      padding: 0.25rem 0.6rem;
      border-radius: 12px;
      font-size: 0.75rem;
      font-weight: 600;
      color: white;
      text-transform: uppercase;
      white-space: nowrap;
      display: inline-block;
    }
    .status-pending { background-color: var(--status-pending); }
    .status-in-progress { background-color: var(--status-in-progress); }
    .status-resolved { background-color: var(--status-resolved); }
    
    /* Category chip colors */
    .category-roads { background-color: #8E24AA; }
    .category-water { background-color: #1976D2; }
    .category-electricity { background-color: #F57C00; }
    .category-waste { background-color: #388E3C; }
    .category-traffic { background-color: #D32F2F; }
    .category-public-safety { background-color: #5D4037; }
    .category-parks { background-color: #689F38; }
    .category-other { background-color: #616161; }
    
    .issue-details-panel .placeholder {
      display: flex;
      align-items: center;
      justify-content: center;
      height: 100%;
      color: #000000ff;
      font-size: 1.2rem;
    }
    .details-content { padding: 1.5rem; overflow-y: auto; }
    .details-content h3 { margin-top: 0; border-bottom: 1px solid var(--border-color); padding-bottom: 0.75rem; margin-bottom: 1rem; }
    .detail-item { margin-bottom: 1.25rem; }
    .detail-item strong { display: block; margin-bottom: 0.25rem; color: #555; }
    .detail-item p { margin: 0; }
    .issue-image {
      width: 100%;
      max-width: 400px;
      height: auto;
      border-radius: var(--border-radius);
      margin-top: 0.5rem;
      border: 1px solid var(--border-color);
    }
    .map-link { display: inline-block; margin-top: 0.5rem; color: var(--primary-color); text-decoration: none; font-weight: 600; }
    .map-link:hover { text-decoration: underline; }
    .refresh-btn, .action-btn {
      padding: 0.5rem 1rem;
      border: none;
      border-radius: 6px;
      cursor: pointer;
      font-weight: 600;
      transition: all 0.2s ease;
    }
    .refresh-btn { background-color: var(--secondary-color); color: white; }
    .refresh-btn:disabled { background-color: #ccc; cursor: not-allowed; }
    .refresh-btn:hover:not(:disabled) { opacity: 0.9; }
    .actions { margin-top: 1.5rem; padding-top: 1rem; border-top: 1px solid var(--border-color); }
    .actions h4 { margin-top: 0; margin-bottom: 0.75rem; }
    .action-btn { margin-right: 0.5rem; color: white; }
    .action-btn.in-progress { background-color: var(--status-in-progress); }
    .action-btn.resolved { background-color: var(--status-resolved); }
    .action-btn:hover { transform: translateY(-1px); box-shadow: 0 2px 4px rgba(0,0,0,0.1); }
    .error-message {
      padding: 1rem;
      margin: 1rem 1.5rem;
      background-color: #ffebee;
      color: var(--status-pending);
      border: 1px solid var(--status-pending);
      border-radius: var(--border-radius);
      white-space: pre-wrap;
      font-family: monospace;
      font-size: 0.9rem;
    }
    
    /* Make table more compact to fit the category column */
    .table-container table {
      table-layout: fixed;
    }
    .table-container th:nth-child(1) { width: 60px; } /* ID */
    .table-container th:nth-child(2) { width: auto; } /* Title - flexible */
    .table-container th:nth-child(3) { width: 120px; } /* Category */
    .table-container th:nth-child(4) { width: 110px; } /* Status */
    .table-container th:nth-child(5) { width: 100px; } /* Date */
    
    /* Truncate long titles */
    .table-container td:nth-child(2) {
      overflow: hidden;
      text-overflow: ellipsis;
      white-space: nowrap;
    }
  `}</style>
);

// Helper function to format category for CSS class
const formatCategoryClass = (category) => {
  if (!category) return 'other';
  return category.toLowerCase().replace(/[^a-z0-9]/g, '-').replace(/-+/g, '-');
};

// --- Main App Component ---
function App() {
  const [issues, setIssues] = useState([]);
  const [selectedIssue, setSelectedIssue] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  const fetchIssues = useCallback(async () => {
    try {
      setLoading(true);
      setError(null);
      // We don't need the ngrok header anymore as we are connecting directly.
      const response = await fetch(API_URL);
      if (!response.ok) {
        throw new Error(`HTTP error! status: ${response.status}`);
      }
      const data = await response.json();
      setIssues(data);
    } catch (e) {
      console.error("Failed to fetch issues:", e);
      setError(
        `Network Error: Failed to connect to the backend at ${API_URL}.\n\n` +
        `TROUBLESHOOTING CHECKLIST:\n` +
        `1. Is the Flask backend server running on this machine?\n` +
        `2. Can you access ${API_URL} directly in your browser?`
      );
    } finally {
      setLoading(false);
    }
  }, []); // API_URL is now a constant, so it's not needed in the dependency array

  useEffect(() => {
    fetchIssues();
    const interval = setInterval(fetchIssues, 15000); // Refresh every 15 seconds
    return () => clearInterval(interval);
  }, [fetchIssues]);

  const handleSelectIssue = (issue) => {
    setSelectedIssue(issue);
  };

  const handleUpdateStatus = async (issueId, newStatus) => {
    alert(`In a real app, this would update issue #${issueId} to "${newStatus}". For the hackathon, we have focused on viewing the live data stream.`);
  };

  return (
    <>
      <GlobalStyles />
      <div className="app-container">
        <Header />
        <main className="dashboard-layout">
          <div className="issue-list-panel">
            <div className="panel-header">
              <h2>Reported Issues ({issues.length})</h2>
              <button onClick={fetchIssues} disabled={loading} className="refresh-btn">
                {loading ? 'Refreshing...' : 'Refresh'}
              </button>
            </div>
            {error && <div className="error-message">{error}</div>}
            <IssueTable issues={issues} onSelectIssue={handleSelectIssue} selectedIssue={selectedIssue} />
          </div>
          <div className="issue-details-panel">
            {selectedIssue ? (
              <IssueDetails issue={selectedIssue} onUpdateStatus={handleUpdateStatus} />
            ) : (
              <div className="placeholder">Select an issue to see details</div>
            )}
          </div>
        </main>
      </div>
    </>
  );
}

// --- Sub-Components ---

const Header = () => (
  <header className="app-header">
    <h1>CityZen Authority Dashboard</h1>
    <p>Live Civic Issue Monitoring for Chennai, Tamil Nadu - Monday, Sept 15, 2025</p>
  </header>
);

const IssueTable = ({ issues, onSelectIssue, selectedIssue }) => (
  <div className="table-container">
    <table>
      <thead>
        <tr>
          <th>ID</th>
          <th>Title</th>
          <th>Category</th>
          <th>Status</th>
          <th>Date</th>
        </tr>
      </thead>
      <tbody>
        {issues.length > 0 ? issues.map(issue => (
          <tr 
            key={issue.id} 
            onClick={() => onSelectIssue(issue)}
            className={selectedIssue?.id === issue.id ? 'selected-row' : ''}
          >
            <td>#{issue.id}</td>
            <td title={issue.title}>{issue.title}</td>
            <td>
              <span className={`category-chip category-${formatCategoryClass(issue.category)}`}>
                {issue.category || 'Other'}
              </span>
            </td>
            <td>
              <span className={`status-chip status-${issue.status.toLowerCase().replace(' ', '-')}`}>
                {issue.status}
              </span>
            </td>
            <td>{new Date(issue.created_at).toLocaleDateString()}</td>
          </tr>
        )) : (
          <tr>
            <td colSpan="5">No issues reported yet.</td>
          </tr>
        )}
      </tbody>
    </table>
  </div>
);

const IssueDetails = ({ issue, onUpdateStatus }) => (
  <div className="details-content">
    <h3>Issue #{issue.id} Details</h3>
    <div className="detail-item">
      <strong>Title:</strong>
      <p>{issue.title}</p>
    </div>
    <div className="detail-item">
      <strong>Category:</strong>
      <span className={`category-chip category-${formatCategoryClass(issue.category)}`}>
        {issue.category || 'Other'}
      </span>
    </div>
    <div className="detail-item">
      <strong>Description:</strong>
      <p>{issue.description}</p>
    </div>
    <div className="detail-item">
      <strong>Location:</strong>
      <p>Lat: {issue.latitude.toFixed(4)}, Lon: {issue.longitude.toFixed(4)}</p>
      <a 
        href={`https://www.google.com/maps?q=${issue.latitude},${issue.longitude}`} 
        target="_blank" 
        rel="noopener noreferrer"
        className="map-link"
      >
        View on Google Maps
      </a>
    </div>
    <div className="detail-item">
      <strong>Image:</strong>
      <img src={issue.image_url} alt={`Issue #${issue.id}`} className="issue-image" />
    </div>
    <div className="detail-item">
      <strong>Status:</strong>
      <span className={`status-chip status-${issue.status.toLowerCase().replace(' ', '-')}`}>
        {issue.status}
      </span>
    </div>
    <div className="actions">
      <h4>Update Status:</h4>
      <button onClick={() => onUpdateStatus(issue.id, 'In Progress')} className="action-btn in-progress">Mark as In Progress</button>
      <button onClick={() => onUpdateStatus(issue.id, 'Resolved')} className="action-btn resolved">Mark as Resolved</button>
    </div>
  </div>
);

export default App;