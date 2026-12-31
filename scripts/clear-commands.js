const token = process.argv[2]?.trim();

if (!token) {
  console.error('Error: No bot token provided.');
  console.error('Usage: node clear-commands.js <YOUR_BOT_TOKEN>');
  process.exit(1);
}

const API = 'https://discord.com/api/v10';
const headers = {
  Authorization: `Bot ${token}`,
  'Content-Type': 'application/json',
};

async function clearCommands() {
  const appRes = await fetch(`${API}/oauth2/applications/@me`, { headers });
  if (!appRes.ok) {
    console.error(`Invalid token or failed to fetch app info (${appRes.status})`);
    process.exit(1);
  }
  const { id: applicationId, name } = await appRes.json();

  const clearRes = await fetch(`${API}/applications/${applicationId}/commands`, {
    method: 'PUT',
    headers,
    body: JSON.stringify([]),
  });

  if (!clearRes.ok) {
    const err = await clearRes.text();
    console.error(`Failed to clear commands (${clearRes.status}):`, err);
    process.exit(1);
  }

  console.log(`All global slash commands cleared for ${name} (${applicationId}).`);
}

clearCommands();
