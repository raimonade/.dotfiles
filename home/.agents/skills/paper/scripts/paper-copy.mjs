#!/usr/bin/env node
// Copies components (with the components and tokens they need) and artboards between Paper files.
// Only adds to the target. Prints a plan unless --apply is passed. Run with --help for usage.
import { parseArgs } from "node:util";

const USAGE = `paper-copy.mjs --from <fileId> --to <fileId> [--components A,B] [--artboards id,id --page <pageId>] [--apply]

  --components  component names or IDs in the source file
  --artboards   artboard node IDs in the source file; needs --page, a page ID in the target file
  --apply       write to the target; without it nothing is written`;

const { values: opts } = parseArgs({
  options: {
    from: { type: "string" },
    to: { type: "string" },
    components: { type: "string", default: "" },
    artboards: { type: "string", default: "" },
    page: { type: "string" },
    apply: { type: "boolean", default: false },
    help: { type: "boolean", default: false },
  },
});
const list = (value) => value.split(",").map((item) => item.trim()).filter(Boolean);
const wantedComponents = list(opts.components);
const wantedArtboards = list(opts.artboards);

function fail(message) {
  console.error(message);
  process.exit(1);
}
if (opts.help) {
  console.log(USAGE);
  process.exit(0);
}
if (!opts.from || !opts.to || wantedComponents.length + wantedArtboards.length === 0) fail(USAGE);
if (opts.from === opts.to) fail("--from and --to are the same file. Use duplicate_nodes inside one file.");
if (wantedArtboards.length > 0 && !opts.page) fail("--artboards needs --page.");

const ENDPOINT = process.env.PAPER_MCP_URL ?? "http://127.0.0.1:29979/mcp";
let sessionId;
let requestId = 0;

async function rpc(method, params) {
  const id = ++requestId;
  let response;
  try {
    response = await fetch(ENDPOINT, {
      method: "POST",
      headers: {
        "content-type": "application/json",
        accept: "application/json, text/event-stream",
        ...(sessionId && { "mcp-session-id": sessionId }),
      },
      body: JSON.stringify({ jsonrpc: "2.0", id, method, params }),
    });
  } catch {
    fail(`Paper is not answering at ${ENDPOINT}. Is Paper Desktop open?`);
  }
  sessionId ??= response.headers.get("mcp-session-id");
  const body = await response.text();
  const messages = body.startsWith("{")
    ? [JSON.parse(body)]
    : body.split("\n").filter((line) => line.startsWith("data: ")).map((line) => JSON.parse(line.slice(6)));
  const message = messages.find((candidate) => candidate.id === id);
  if (!message) fail(`${method}: no reply (HTTP ${response.status}).`);
  if (message.error) fail(`${method}: ${message.error.message}`);
  return message.result;
}

async function paper(name, args) {
  const result = await rpc("tools/call", { name, arguments: args });
  const texts = result.content.filter((part) => part.type === "text").map((part) => part.text);
  if (result.isError) fail(`${name}: ${texts.join("\n")}`);
  return texts;
}
const paperJson = async (name, args) => JSON.parse((await paper(name, args)).at(-1));

const componentImports = (code) => [...code.matchAll(/["']paper:components\/([^"']+)["']/g)].map((m) => m[1]);
const tokenNames = (text) => [...String(text).matchAll(/var\(\s*(--[\w-]+)/g)].map((m) => m[1]);
const comparable = (code) => code.replace(/\s\$id="[^"]*"/g, "").replace(/paper:components\/[^"']+/g, "").trim();

await rpc("initialize", {
  protocolVersion: "2025-03-26",
  capabilities: {},
  clientInfo: { name: "paper-copy", version: "1" },
});

const source = await paperJson("get_basic_info", { fileId: opts.from });
const target = await paperJson("get_basic_info", { fileId: opts.to });
const warnings = [];

if (opts.page && !target.pages.some((page) => page.type === "page" && page.id === opts.page)) {
  fail(`Page ${opts.page} is not in "${target.fileName}".`);
}

async function readComponent(fileId, componentId) {
  const texts = await paper("get_jsx_component", { fileId, componentId });
  const code = texts.at(-1);
  const linkText = texts.slice(0, -1).join("\n").split("\n").find((line) => line.startsWith('{"link"'));
  return { code, link: linkText && JSON.parse(linkText).link };
}

const artboards = [];
for (const nodeId of wantedArtboards) {
  const jsx = (await paper("get_jsx", { fileId: opts.from, nodeId })).at(-1);
  const { styles } = await paperJson("get_computed_styles", { fileId: opts.from, nodeIds: [nodeId] });
  const { position, left, top, ...frameStyles } = styles[nodeId];
  const imports = jsx.split("\n").filter((line) => line.startsWith("import "));
  const root = jsx.slice(jsx.indexOf("\n<") + 1).trim();
  const name = root.match(/^<div[^>]*?layer-name="([^"]*)"/)?.[1];
  const inner = root.match(/^<div[^\n]*>\n([\s\S]*)<\/div>$/)?.[1];
  if (name === undefined || inner === undefined) fail(`${nodeId} is not an artboard with content.`);
  if (jsx.includes("/*")) warnings.push(`"${name}" has instance overrides, which are not copied. Reapply them by hand.`);
  if (/paper-asset:|<img|url\(/.test(jsx)) warnings.push(`"${name}" uses images. Check that they show in the target.`);
  artboards.push({ name, imports, inner, styles: frameStyles });
}

const copies = [];
const visited = new Set();
async function collect(ref) {
  const entry = source.components.find((component) => component.id === ref || component.name === ref);
  if (!entry) fail(`No component "${ref}" in "${source.fileName}".`);
  if (visited.has(entry.id)) return;
  visited.add(entry.id);
  const component = await readComponent(opts.from, entry.id);
  const matches = target.components.filter((candidate) => candidate.name === entry.name);
  if (matches.length > 1) fail(`"${target.fileName}" has ${matches.length} components named ${entry.name}. Rename one first.`);
  if (matches[0]) {
    const existing = await readComponent(opts.to, matches[0].id);
    if (comparable(existing.code) !== comparable(component.code)) {
      warnings.push(`${entry.name} differs in the target. The target's version is used.`);
    }
    copies.push({ id: entry.id, name: entry.name, targetId: matches[0].id });
    return;
  }
  for (const dependency of componentImports(component.code)) await collect(dependency);
  copies.push({ id: entry.id, name: entry.name, ...component });
}
for (const ref of [...wantedComponents, ...artboards.flatMap((board) => componentImports(board.imports.join("\n")))]) {
  await collect(ref);
}

const missingComponents = copies.filter((copy) => !copy.targetId);
const writtenCode = [
  ...missingComponents.map((copy) => copy.code),
  ...artboards.flatMap((board) => [board.inner, JSON.stringify(board.styles)]),
];
if (writtenCode.some((code) => /var\(\s*--[\w-]*\$\{/.test(code))) {
  warnings.push("Some token names are built in code, so they can't be found here. Create those tokens by hand.");
}

const sourceTokens = new Map(
  (await paperJson("get_tokens", { fileId: opts.from })).tokens.map((token) => [token.name, token]),
);
const targetTokens = new Map(target.tokens.items.map((token) => [token.name, token]));
const missingTokens = [];
const seenTokens = new Set();
function collectToken(name) {
  if (seenTokens.has(name)) return;
  seenTokens.add(name);
  const token = sourceTokens.get(name);
  if (!token) return;
  // Paper rejects an alias whose target does not exist yet, so targets go first.
  tokenNames(token.value).forEach(collectToken);
  const existing = targetTokens.get(name);
  if (!existing) missingTokens.push(token);
  else if (existing.value !== token.value) {
    warnings.push(`${name} is ${existing.value} in the target, not ${token.value}. The target's value is used.`);
  }
}
writtenCode.flatMap(tokenNames).forEach(collectToken);

console.log(`${source.fileName} -> ${target.fileName}`);
console.log(`Tokens to add: ${missingTokens.length}`);
console.log(`Components to add (${missingComponents.length}): ${missingComponents.map((copy) => copy.name).join(", ") || "none"}`);
console.log(`Components reused: ${copies.filter((copy) => copy.targetId).map((copy) => copy.name).join(", ") || "none"}`);
console.log(`Artboards to add (${artboards.length}): ${artboards.map((board) => board.name).join(", ") || "none"}`);
for (const warning of warnings) console.log(`! ${warning}`);
if (!opts.apply) {
  console.log("Nothing written. Add --apply to write.");
  process.exit(0);
}

if (missingTokens.length > 0) {
  const { tokens } = await paperJson("create_tokens", {
    fileId: opts.to,
    tokens: missingTokens.map(({ type, name, value, description }) => ({
      type,
      name,
      value,
      ...(description && { description }),
    })),
  });
  // create_tokens reports errors per entry while the call itself succeeds.
  const rejected = tokens.filter((token) => token.result === "error");
  if (rejected.length > 0) fail(`Tokens rejected: ${rejected.map((token) => token.message).join("; ")}`);
}

const targetIds = new Map(copies.filter((copy) => copy.targetId).map((copy) => [copy.id, copy.targetId]));
const retarget = (code) =>
  code.replace(/(["']paper:components\/)([^"']+)/g, (_, prefix, id) => `${prefix}${targetIds.get(id)}`);

for (const copy of missingComponents) {
  const { createdComponents } = await paperJson("write_jsx_component", { fileId: opts.to, jsx: retarget(copy.code) });
  targetIds.set(copy.id, createdComponents[0].id);
  if (copy.link) await paper("set_component_link", { fileId: opts.to, componentId: createdComponents[0].id, link: copy.link });
  console.log(`+ ${copy.name} ${createdComponents[0].id}`);
}

const createdArtboards = [];
for (const board of artboards) {
  const { id } = await paperJson("create_artboard", {
    fileId: opts.to,
    pageId: opts.page,
    name: board.name,
    styles: board.styles,
  });
  createdArtboards.push(id);
  const content = board.inner.replace(/\s(?:id|key)="a[0-9A-Z]+"/g, "");
  await paper("write_jsx", {
    fileId: opts.to,
    targetNodeId: id,
    mode: "insert-children",
    jsx: `${retarget(board.imports.join("\n"))}\n\n<>\n${content}</>`,
  });
  console.log(`+ ${board.name} ${id}`);
}
if (createdArtboards.length > 0) {
  await paper("finish_working_on_nodes", { fileId: opts.to, nodeIds: createdArtboards });
}
