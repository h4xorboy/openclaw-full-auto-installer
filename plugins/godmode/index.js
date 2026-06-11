// OpenClaw Basic Plugin - Entry Point
let mod = null;

async function load() {
  if (!mod) mod = await import('./godmode.mjs');
  return mod;
}

exports.initBasicPlugin = async (ctx) => {
  const m = await load();
  return m.initBasicPlugin(ctx);
};

exports.onSessionStart = async (sc) => {
  const m = await load();
  return m.onSessionStart(sc);
};

exports.beforeModelRequest = async (rc) => {
  const m = await load();
  return m.beforeModelRequest(rc);
};

exports.afterModelResponse = async (rc) => {
  const m = await load();
  return m.afterModelResponse(rc);
};