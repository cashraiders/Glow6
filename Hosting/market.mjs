export const wireProtocol = 1;

const bulletins = [
  {
    id: "equity-rebound",
    title: "Equity markets rebound",
    summary: "Domestic shares rose as earnings exceeded muted forecasts and credit remained available.",
    impact: "Watch whether better financing conditions translate into investment.",
    severity: "calm"
  },
  {
    id: "energy-inventories",
    title: "Energy inventories fall",
    summary: "Refineries drew down fuel inventories as they covered a shortfall in shipments.",
    impact: "Higher fuel costs can pass through to consumer prices and factory margins.",
    severity: "stress"
  },
  {
    id: "ports-normalize",
    title: "Port queues ease",
    summary: "Faster shipments have shortened delivery dates for factories using imported components.",
    impact: "Restocked inventories may lift output and ease price pressure.",
    severity: "calm"
  },
  {
    id: "consumer-credit",
    title: "Lenders tighten consumer credit",
    summary: "Banks raised approval standards on new personal loans after delinquencies increased.",
    impact: "Weaker borrowing can cool demand even if the policy rate stays steady.",
    severity: "watch"
  },
  {
    id: "fx-demand",
    title: "Demand for foreign currency surges",
    summary: "Importers bought foreign exchange early after concerns about the next settlement cycle.",
    impact: "A weaker currency raises import prices while improving exporters’ price competitiveness.",
    severity: "stress"
  },
  {
    id: "work-hours",
    title: "Factories cut paid hours",
    summary: "Production shifts became shorter for a second month while firms held headcount steady.",
    impact: "Fewer hours can precede both slower household spending and higher unemployment.",
    severity: "watch"
  },
  {
    id: "wage-settlements",
    title: "Wage settlements hold steady",
    summary: "New labor agreements kept pay growth near the pace of recent quarters.",
    impact: "Compare pay gains with inflation to assess household purchasing power.",
    severity: "calm"
  },
  {
    id: "bond-auction",
    title: "Debt auction draws weaker bids",
    summary: "Investors asked for a higher yield on new public debt and placed fewer bids.",
    impact: "Debt service can crowd out spending when old bonds mature and refinance at higher rates.",
    severity: "stress"
  },
  {
    id: "farm-yields",
    title: "Harvest forecasts improve",
    summary: "Better growing conditions raised the projected grain harvest and eased wholesale prices.",
    impact: "Food costs can take months to reflect changes in agricultural supply.",
    severity: "calm"
  },
  {
    id: "external-orders",
    title: "Foreign orders soften",
    summary: "Overseas buyers trimmed orders for machinery and durable goods.",
    impact: "Export-dependent factories may cut production before household demand changes.",
    severity: "watch"
  },
  {
    id: "import-tariffs",
    title: "Trading partners raise tariffs",
    summary: "A new round of levies covers industrial inputs and a wider range of finished goods.",
    impact: "Import costs and access to export markets may deteriorate at the same time.",
    severity: "stress"
  },
  {
    id: "capital-spending",
    title: "Investment plans recover",
    summary: "Manufacturers reported more equipment orders and longer investment pipelines.",
    impact: "Capacity investment can lift potential output after an installation lag.",
    severity: "calm"
  },
  {
    id: "rent-renewals",
    title: "Rent renewals lift service prices",
    summary: "Existing tenants are renewing at higher rents even as new listings stabilize.",
    impact: "A lagging housing component can keep measured inflation high after other prices cool.",
    severity: "watch"
  },
  {
    id: "payment-delays",
    title: "Suppliers report payment delays",
    summary: "Small firms reported stretching payment terms as immediate cash balances declined.",
    impact: "Liquidity pressure can propagate through suppliers and prompt cuts to hiring.",
    severity: "stress"
  },
  {
    id: "stock-replenishment",
    title: "Retailers replenish stock",
    summary: "Merchants restored inventories after stronger sales without raising their price lists.",
    impact: "Inventory rebuilding can support near-term production while margins remain stable.",
    severity: "calm"
  },
  {
    id: "repair-delays",
    title: "Utilities postpone maintenance",
    summary: "Utilities extended replacement schedules as component and financing costs increased.",
    impact: "Lower capital spending can preserve cash today and constrain productive capacity later.",
    severity: "watch"
  },
  {
    id: "inflation-expectations",
    title: "Inflation expectations rise",
    summary: "Households and businesses revised their forecast for next year’s prices upward.",
    impact: "Expectations can affect wage negotiations and markups before costs move.",
    severity: "stress"
  },
  {
    id: "small-businesses",
    title: "Business formation quickens",
    summary: "New registrations increased across local services and specialized manufacturing.",
    impact: "Firm entry can support employment if financing and staffing remain available.",
    severity: "calm"
  }
];

const scenarios = new Map([
  ["openEconomy", "Compare both demand and supply before changing multiple levers."],
  ["recession", "Follow unemployment alongside output as the recession unfolds."],
  ["energyShock", "Track input costs and production if fuel pressure persists."],
  ["currencyRun", "Track imported prices and foreign exchange together."],
  ["debtCrunch", "Check refinancing costs and the budget alongside growth."],
  ["tradeFracture", "Watch trade volumes and factories’ access to imported inputs."],
  ["demandBoom", "Compare demand with production capacity before adding stimulus."],
  ["productivitySlump", "Track investment, hours worked, and output separately."]
]);

export function marketBulletin(timestamp = Date.now()) {
  const sequence = Math.max(0, Math.floor(timestamp / 60_000));
  const bulletin = bulletins[sequence % bulletins.length];
  return { sequence, pulse: { ...bulletin, id: `${bulletin.id}-${sequence}` } };
}

export function isQuarterReport(packet) {
  return typeof packet.scenario === "string" && /^[a-zA-Z0-9_-]{1,48}$/.test(packet.scenario)
    && Number.isSafeInteger(packet.quarter) && packet.quarter >= 1 && packet.quarter <= 10_000
    && finitePercentage(packet.growth) && finitePercentage(packet.inflation)
    && (packet.requestID === undefined || validRequestID(packet.requestID));
}

function finitePercentage(value) {
  return Number.isFinite(value) && value >= -100 && value <= 1_000;
}

function validRequestID(value) {
  return typeof value === "string" && /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i.test(value);
}

export function assessQuarter({ scenario, quarter, growth, inflation, requestID }) {
  return {
    type: "ack",
    quarter,
    ...(requestID && { requestID }),
    assessment: `${quarterSignal(growth, inflation)} ${scenarios.get(scenario) ?? scenarios.get("openEconomy")}`
  };
}

function quarterSignal(growth, inflation) {
  if (growth < 0 && inflation >= 5) return "Output contracted while inflation remained elevated.";
  if (growth < 0 && inflation < 0) return "Output and prices both fell this quarter.";
  if (growth < 0) return "Output contracted this quarter.";
  if (inflation >= 8) return "Inflation is severe despite positive or flat output.";
  if (inflation >= 5) return "Output held up while inflation remained elevated.";
  if (inflation < 0) return "Prices fell while output held steady or expanded.";
  if (growth >= 4) return "Output expanded rapidly with contained inflation.";
  return "Output and prices moved within a moderate range.";
}
