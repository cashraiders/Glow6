# CrisisLab Market Wire

Market Wire streams simulated market bulletins over WebSocket and returns an assessment of each reported quarter. A new bulletin is available every minute. The self-contained Node server assesses reports in memory and discards them after responding.

## Deploy to Netlify

1. Sign in to Netlify with a team that can use Netlify Server and open [Netlify Drop](https://app.netlify.com/drop).
2. Drop the whole `Hosting` source folder into Netlify Drop. Keep `netlify.toml`, `package.json`, and `netlify/server/` in the upload. The included build configuration selects Node.js 24 and packages the WebSocket server.
3. Keep the site public and assign the production domain `economic.economiccrisislab.com`. The iPhone app uses this hostname by default. For a different deployment, set the Xcode User-Defined build setting `CRISIS_WIRE_HOST` to its hostname. The app adds `wss://` and `/api/wire`.
4. Open `https://economic.economiccrisislab.com/api/health` and confirm that it returns `{"status":"ok","service":"crisislab-market-wire","protocol":1}`. Run the WebSocket smoke check below against the production URL to test the upgrade and the message exchange.

On a signed-in upload Netlify can build the source project. The anonymous upload only publishes files. Netlify Server is available during Early Access on credit-based plans and Enterprise plans with credits enabled. [Netlify Drop build behavior](https://docs.netlify.com/deploy/create-deploys/#drag-and-drop) · [Netlify Server and plan availability](https://docs.netlify.com/build/server/#early-access)

For deployment through the CLI, run these commands from `Hosting` with Node.js 24 or later and Netlify CLI 27.17.0 or later. Replace `YOUR_TEAM` with your Netlify team slug.

```sh
npm ci
netlify login
netlify deploy --prod --site-name crisislab-wire --team YOUR_TEAM
```

## Run and test locally

From `Hosting`, run `npm ci` and `npm start`. The service listens on `127.0.0.1:8888`. To check the HTTP routes, subscription, push updates, reconnection, and quarter reports, run `npm test`.

To connect an iPhone Simulator debug build to this process, set `CRISIS_WIRE_URL` to the full WebSocket URL `ws://localhost:8888/api/wire` in the Xcode Run scheme environment. Update the URL if you start the service on a different port.

To check a running local or deployed instance, use either command below. Substitute the domain if needed.

```sh
npm run smoke
npm run smoke -- wss://economic.economiccrisislab.com/api/wire
```

## Protocol

| Route | Purpose |
| --- | --- |
| `GET /api/health` | JSON readiness and protocol version |
| `GET /api/market` | Current simulated bulletin |
| `GET /api/config` | Current `Glow6.json` document from Dropbox |
| `GET /api/wire` | WebSocket upgrade |

The config endpoint returns the document as `application/json` and fetches the latest version on each request. It returns `502` if Dropbox fails or sends invalid JSON, and `504` if the request times out.

A client sends `{"type":"subscribe","protocol":1}`. The server replies with `hello`, the current sequence, and a `pulse`. It sends a `market` packet when a newer bulletin is available. Pulse severity is `calm`, `watch`, or `stress`.

After subscription, a client can send a `quarter` message containing `scenario`, `quarter`, `growth`, `inflation`, and an optional UUID `requestID`. The `ack` response carries `quarter`, `assessment`, and the same `requestID` when supplied. A `ping` message receives `pong`. Invalid messages receive an `error` with a code and a message. Reconnect and subscribe again when the socket closes.
