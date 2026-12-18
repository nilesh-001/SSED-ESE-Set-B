const assert = require('node:assert/strict');

const baseUrl = process.env.APP_URL || 'http://127.0.0.1:18081';

async function getJson(url, options) {
  const response = await fetch(url, options);
  const body = await response.text();
  if (!response.ok) {
    throw new Error(`${url} returned HTTP ${response.status}: ${body}`);
  }
  return JSON.parse(body);
}

async function verifyApplication() {
  const health = await getJson(`${baseUrl}/health`);
  assert.equal(health.status, 'ok');

  const menu = await getJson(`${baseUrl}/api/menu`);
  assert.ok(Array.isArray(menu) && menu.length > 0, 'menu should contain items');

  const order = await getJson(`${baseUrl}/api/orders`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ items: [menu[0]] }),
  });
  assert.match(order.orderId, /^FOOD-[0-9a-f-]{36}$/i);
  assert.deepEqual(order.items, [menu[0]]);

  console.log(JSON.stringify({
    health: 'ok',
    menuItems: menu.length,
    orderId: order.orderId,
    orderMessage: order.message,
  }, null, 2));
}

async function main() {
  if (process.argv[2] === 'monitor') {
    await require('./monitor.cjs')();
    return;
  }
  await verifyApplication();
}

main().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
