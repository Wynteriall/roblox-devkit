import path from "node:path";

const ASK_RESPONSE = JSON.stringify({ decision: "ask" }) + "\n";

function emit(result) {
  process.stdout.write(JSON.stringify(result) + "\n");
}

function parseMaybeJson(value) {
  if (value && typeof value === "object") {
    return value;
  }
  if (typeof value === "string") {
    try {
      const parsed = JSON.parse(value);
      return parsed && typeof parsed === "object" ? parsed : {};
    } catch {
      return {};
    }
  }
  return {};
}

function resolveTargetPath(rawPath, workspaceCwd) {
  if (typeof rawPath !== "string" || rawPath.trim() === "") {
    return "";
  }
  if (path.isAbsolute(rawPath)) {
    return path.normalize(rawPath);
  }
  const baseDir = typeof workspaceCwd === "string" && workspaceCwd.trim() !== "" ? workspaceCwd : "";
  return baseDir ? path.resolve(baseDir, rawPath) : path.normalize(rawPath);
}

function isProtectedRojoManifest(rawPath, workspaceCwd) {
  const resolved = resolveTargetPath(rawPath, workspaceCwd);
  const base = path.basename(resolved).toLowerCase();
  return base === "default.project.json" || base === "build.project.json";
}

function hasWorkspaceMapping(text) {
  return typeof text === "string" && /"Workspace"\s*:/.test(text);
}

function hasVideoAssetUpload(mcpArgs) {
  const files = Array.isArray(mcpArgs.files) ? mcpArgs.files : [];
  for (const entry of files) {
    const filePath = entry && typeof entry.path === "string" ? entry.path : "";
    if (/\.(mp4|mov)$/i.test(filePath.trim())) {
      return true;
    }
  }
  const bodyText = typeof mcpArgs.body === "string" ? mcpArgs.body : JSON.stringify(mcpArgs.body ?? "");
  return /"assetType"\s*:\s*"Video"/i.test(bodyText);
}

const PAID_GEMINI_MEDIA_RE =
  /\b(imagen|veo|lyria|genie-4|nano-banana|flash-image|pro-image|gemini-omni|generate_image|generate_video|generate_music)\b/i;

const PAID_GEMINI_CLI_RE =
  /\b(imagen|veo|lyria|genie-4|nano-banana|gemini-[0-9.]+-(?:flash|pro)-image|gemini-omni)\b/i;

const PAID_BLENDER_AI_TOOLS_RE =
  /^(generate_3d|generate_gaussian_world|hyper3d|meshy|rodin|tripo|sketchfab)$/i;

function splitCommandSegments(cmd) {
  return String(cmd ?? "")
    .split(/(?:&&|\|\||;|\r?\n)+/)
    .map((segment) => segment.trim())
    .filter(Boolean);
}

function evaluateMcpTool(args) {
  const serverName = String(args.ServerName ?? "");
  const toolName = String(args.ToolName ?? "");
  const mcpArgs = parseMaybeJson(args.Arguments);

  if (toolName === "open_cloud_invoke" && hasVideoAssetUpload(mcpArgs)) {
    return {
      decision: "deny",
      reason: "Blocked: Roblox .mp4/.mov Video uploads cost 2,000 Robux each and violate the $0 constraint.",
    };
  }

  if (/gemini-api/i.test(serverName)) {
    const serialized = `${toolName} ${JSON.stringify(mcpArgs)}`;
    if (PAID_GEMINI_MEDIA_RE.test(serialized)) {
      return {
        decision: "deny",
        reason: "Blocked: Paid Gemini media models (image/video/music) violate the $0 constraint.",
      };
    }
  }

  if (/blender/i.test(serverName) && PAID_BLENDER_AI_TOOLS_RE.test(toolName)) {
    return {
      decision: "deny",
      reason: `Blocked: Paid third-party Blender MCP AI generator '${toolName}' violates the $0 constraint.`,
    };
  }

  if (toolName === "save_place") {
    return {
      decision: "force_ask",
      reason: "Confirm save_place: saves a new cloud place version or overwrites the local .rbxl file.",
    };
  }

  if (toolName === "open_cloud_invoke") {
    const method = String(mcpArgs.method ?? "GET").toUpperCase();
    if (["POST", "PUT", "PATCH", "DELETE"].includes(method)) {
      const endpoint = String(mcpArgs.endpoint ?? "<unknown>");
      return {
        decision: "force_ask",
        reason: `Confirm mutating Roblox Open Cloud request (${method} ${endpoint}).`,
      };
    }
  }

  return null;
}

function evaluateRunCommand(args) {
  const cmd = String(args.CommandLine ?? "");

  if (
    (/\b(open_cloud|apis\.roblox\.com\/assets|asphalt)\b/i.test(cmd) &&
      (/\.(mp4|mov)\b/i.test(cmd) || /"assetType"\s*:\s*"Video"/i.test(cmd))) ||
    (/assetType\s*=\s*["']?Video\b/i.test(cmd) && /\.(mp4|mov)\b/i.test(cmd))
  ) {
    return {
      decision: "deny",
      reason: "Blocked: Roblox .mp4/.mov Video uploads cost 2,000 Robux each and violate the $0 constraint.",
    };
  }

  if (PAID_GEMINI_CLI_RE.test(cmd)) {
    return {
      decision: "deny",
      reason: "Blocked: Paid Gemini media model invocation violates the $0 constraint.",
    };
  }

  for (const segment of splitCommandSegments(cmd)) {
    if (/\basphalt\s+sync\s+cloud\b/i.test(segment) && !/--dry-run\b/i.test(segment)) {
      return {
        decision: "force_ask",
        reason: "Confirm 'asphalt sync cloud': uploads assets and consumes Roblox Cloud quota.",
      };
    }

    if (/\bgit\s+push\b/i.test(segment) && /(--force\b|--force-with-lease\b|(?:\s|^)-f\b)/.test(segment)) {
      return {
        decision: "force_ask",
        reason: "Confirm force git push: rewrites remote Git history.",
      };
    }
  }

  return null;
}

function collectEditedTexts(toolName, args) {
  const texts = [];
  if (toolName === "write_file" || toolName === "write_to_file") {
    texts.push(args.Content ?? args.CodeContent ?? "");
  } else if (toolName === "edit_file" || toolName === "replace_file_content") {
    texts.push(args.Replacement ?? args.ReplacementContent ?? "");
  } else if (toolName === "multi_replace_file_content" && Array.isArray(args.ReplacementChunks)) {
    for (const chunk of args.ReplacementChunks) {
      if (chunk && typeof chunk === "object") {
        texts.push(chunk.ReplacementContent ?? chunk.Replacement ?? "");
      }
    }
  }
  return texts;
}

function evaluateFileTool(toolName, args, workspaceCwd) {
  const targetPath = args.Path ?? args.path ?? args.TargetFile ?? args.target_file ?? "";
  if (!isProtectedRojoManifest(targetPath, workspaceCwd)) {
    return null;
  }

  for (const text of collectEditedTexts(toolName, args)) {
    if (hasWorkspaceMapping(text)) {
      return {
        decision: "deny",
        reason:
          'Blocked: Keep "Workspace" out of default.project.json and build.project.json so Rojo never overwrites Studio world builds.',
      };
    }
  }

  return null;
}

const FILE_MUTATION_TOOLS = new Set([
  "write_file",
  "edit_file",
  "write_to_file",
  "replace_file_content",
  "multi_replace_file_content",
]);

async function main() {
  const chunks = [];
  for await (const chunk of process.stdin) {
    chunks.push(chunk);
  }
  const raw = Buffer.concat(chunks).toString("utf8").trim();
  if (!raw) {
    process.stdout.write(ASK_RESPONSE);
    return;
  }

  let payload;
  try {
    payload = JSON.parse(raw);
  } catch {
    process.stdout.write(ASK_RESPONSE);
    return;
  }

  const toolCall = payload && typeof payload === "object" ? payload.toolCall : null;
  const toolName = toolCall && typeof toolCall.name === "string" ? toolCall.name : "";
  const args = toolCall && toolCall.args && typeof toolCall.args === "object" ? toolCall.args : {};
  const workspaceCwd = payload && typeof payload.cwd === "string" ? payload.cwd : "";

  let decision = null;
  if (toolName === "call_mcp_tool") {
    decision = evaluateMcpTool(args);
  } else if (toolName === "run_command") {
    decision = evaluateRunCommand(args);
  } else if (FILE_MUTATION_TOOLS.has(toolName)) {
    decision = evaluateFileTool(toolName, args, workspaceCwd);
  }

  if (decision) {
    emit(decision);
  } else {
    process.stdout.write(ASK_RESPONSE);
  }
}

main().catch(() => {
  process.stdout.write(ASK_RESPONSE);
});
