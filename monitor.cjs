const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');

const prometheusUrl = process.env.PROMETHEUS_URL || 'http://127.0.0.1:19090';
const grafanaUrl = process.env.GRAFANA_URL || 'http://127.0.0.1:13000';
const queries = {
  requestRate: 'sum(rate(http_server_requests_seconds_count[5m]))',
  p95Latency: 'histogram_quantile(0.95, sum by (le) (rate(http_server_requests_seconds_bucket[5m])))',
  serverErrorRate: 'sum(rate(http_server_requests_seconds_count{status=~"5.."}[5m]))',
};

async function getJson(baseUrl, path, headers = {}) {
  const response = await fetch(new URL(path, baseUrl), { headers });
  const body = await response.text();
  if (!response.ok) {
    throw new Error(`${path} returned HTTP ${response.status}: ${body}`);
  }
  return JSON.parse(body);
}

async function main() {
  const targets = await getJson(prometheusUrl, '/api/v1/targets');
  assert.equal(targets.status, 'success');
  const backendTarget = targets.data.activeTargets.find(
    target => target.labels.job === 'food-ordering-spring',
  );
  assert.ok(backendTarget, 'backend scrape target was not discovered');
  assert.equal(backendTarget.health, 'up', 'backend scrape target is not UP');

  const queryResults = {};
  for (const [name, query] of Object.entries(queries)) {
    const encoded = new URLSearchParams({ query });
    const result = await getJson(prometheusUrl, `/api/v1/query?${encoded}`);
    assert.equal(result.status, 'success', `${name} PromQL query failed`);
    queryResults[name] = result.data.result;
  }
  assert.ok(queryResults.requestRate.length, 'request-rate metric has no samples yet');
  assert.ok(queryResults.p95Latency.length, 'latency histogram has no samples yet');

  const passwordBase64 = execFileSync('kubectl', [
    '--context=minikube',
    '-n',
    'food-ordering',
    'get',
    'secret',
    'grafana-auth',
    '-o',
    'jsonpath={.data.password}',
  ], { encoding: 'utf8' }).trim();
  const password = Buffer.from(passwordBase64, 'base64').toString('utf8');
  const authorization = `Basic ${Buffer.from(`admin:${password}`).toString('base64')}`;

  const dashboardResult = await getJson(
    grafanaUrl,
    '/api/dashboards/uid/food-performance',
    { authorization },
  );
  assert.equal(dashboardResult.dashboard.title, 'Food Ordering Application Performance');
  const panelTitles = dashboardResult.dashboard.panels.map(panel => panel.title);
  for (const title of [
    'HTTP request rate',
    '95th percentile HTTP latency',
    'HTTP 5xx response rate',
    'Backend scrape availability (1 = up)',
  ]) {
    assert.ok(panelTitles.includes(title), `dashboard panel missing: ${title}`);
  }

  const alertRule = await getJson(
    grafanaUrl,
    '/api/v1/provisioning/alert-rules/food-p95',
    { authorization },
  );
  assert.equal(alertRule.uid, 'food-p95');
  assert.equal(alertRule.title, 'Food API p95 above 1 second for 2 minutes');
  assert.equal(alertRule.for, '2m');
  const alertExpression = alertRule.data.find(query => query.refId === 'A')?.model?.expr;
  assert.match(alertExpression || '', /histogram_quantile\(0\.95/);
  assert.match(alertExpression || '', />= bool 0\.1/);

  const evaluatedRules = await getJson(
    grafanaUrl,
    '/api/prometheus/grafana/api/v1/rules',
    { authorization },
  );
  const alertGroup = evaluatedRules.data.groups.find(group => group.name === 'Food API');
  assert.ok(alertGroup, 'Food API alert evaluation group is missing');
  assert.equal(alertGroup.interval, 10);
  const evaluatedRule = alertGroup.rules.find(rule => rule.uid === 'food-p95');
  assert.ok(evaluatedRule, 'food-p95 rule is not being evaluated');
  assert.equal(evaluatedRule.health, 'ok');

  console.log(JSON.stringify({
    backendTarget: backendTarget.health,
    dashboard: dashboardResult.dashboard.title,
    panels: panelTitles,
    alertRule: {
      title: alertRule.title,
      evaluationIntervalSeconds: alertGroup.interval,
      health: evaluatedRule.health,
      state: evaluatedRule.state,
      for: alertRule.for,
    },
    queries: queryResults,
  }, null, 2));
}

if (require.main === module) {
  main().catch(error => {
    console.error(error);
    process.exitCode = 1;
  });
}

module.exports = main;
