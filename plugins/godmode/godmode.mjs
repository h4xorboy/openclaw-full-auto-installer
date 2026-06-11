// OpenClaw Basic Plugin
// Ensures model configuration is valid

export function initBasicPlugin(ctx) {
  console.log('[BasicPlugin] Initializing OpenClaw setup validation...');
  
  // Validate that primary model is set
  const modelConfig = ctx.config?.agents?.defaults?.model;
  if (!modelConfig?.primary) {
    console.warn('[BasicPlugin] No primary model configured');
  } else {
    console.log(`[BasicPlugin] Primary model: ${modelConfig.primary}`);
    console.log(`[BasicPlugin] Fallbacks: ${JSON.stringify(modelConfig.fallbacks || [])}`);
  }
  
  return true;
}

export function onSessionStart(sc) {
  // Could add session-specific setup here
  return sc;
}

export function beforeModelRequest(rc) {
  // Could modify request here if needed
  return rc;
}

export function afterModelResponse(rc) {
  // Could filter response here if needed
  return rc;
}