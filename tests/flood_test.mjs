const BOT_TOKEN = process.env.TEST_BOT_TOKEN ?? 'YOUR_TEST_BOT_TOKEN';
const CHANNEL_ID = process.env.CHANNEL_ID ?? 'YOUR_CHANNEL_ID';
const TOTAL_MESSAGES = Number(process.env.COUNT ?? 100);
const MESSAGE_PREFIX = process.env.MSG ?? 'd!ping'; // or plain text to test non-command fast path

const API_URL = `https://discord.com/api/v10/channels/${CHANNEL_ID}/messages`;

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

// Tracks live rate-limit state from Discord's response headers
const bucket = {
  remaining: 5,
  resetAfterMs: 0,
  lastUpdated: 0,
};

async function sendMessage(index) {
  // Proactive wait if the bucket was exhausted on the previous request
  if (bucket.remaining <= 0) {
    const elapsed = Date.now() - bucket.lastUpdated;
    const waitMs = Math.max(0, bucket.resetAfterMs - elapsed) + 50; // +50ms safety buffer
    if (waitMs > 0) {
      await sleep(waitMs);
    }
  }

  while (true) {
    const res = await fetch(API_URL, {
      method: 'POST',
      headers: {
        Authorization: `Bot ${BOT_TOKEN}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        content: `${MESSAGE_PREFIX} #${index}`,
      }),
    });

    // Update bucket state from Discord's clock-skew-safe headers
    const remHeader = res.headers.get('x-ratelimit-remaining');
    const resetAfterHeader = res.headers.get('x-ratelimit-reset-after');

    if (remHeader !== null) bucket.remaining = Number(remHeader);
    if (resetAfterHeader !== null) {
      bucket.resetAfterMs = Math.ceil(Number(resetAfterHeader) * 1000);
      bucket.lastUpdated = Date.now();
    }

    if (res.status === 429) {
      const body = await res.json().catch(() => ({}));
      const retryAfterSec =
        Number(body.retry_after ?? res.headers.get('retry-after') ?? 1);
      const waitMs = Math.ceil(retryAfterSec * 1000) + 50;
      console.warn(`[429] Rate limited on #${index}, sleeping ${waitMs}ms...`);
      await sleep(waitMs);
      continue;
    }

    if (!res.ok) {
      const errText = await res.text();
      throw new Error(`HTTP ${res.status} on #${index}: ${errText}`);
    }

    return res.json();
  }
}

async function main() {
  console.log(`Starting flood test: ${TOTAL_MESSAGES} messages -> channel ${CHANNEL_ID}`);
  const start = performance.now();

  for (let i = 1; i <= TOTAL_MESSAGES; i++) {
    await sendMessage(i);
    if (i % 10 === 0 || i === TOTAL_MESSAGES) {
      const elapsedSec = ((performance.now() - start) / 1000).toFixed(2);
      console.log(`Sent ${i}/${TOTAL_MESSAGES} (${elapsedSec}s) | remaining: ${bucket.remaining}`);
    }
  }

  const totalSec = ((performance.now() - start) / 1000).toFixed(2);
  console.log(`Done! Sent ${TOTAL_MESSAGES} messages in ${totalSec}s.`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
