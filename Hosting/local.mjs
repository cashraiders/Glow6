import server from "./netlify/server/index.mjs";

const host = "127.0.0.1";
const port = Number(process.env.PORT ?? 8888);

server.listen(port, host, () => {
  console.log(`CrisisLab Market Wire on ws://${host}:${server.address().port}/api/wire`);
});
