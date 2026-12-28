import assert from "node:assert/strict";
import test from "node:test";

import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

import {
  parseTracedecayOperations,
  registerTracedecayStandalone,
  type TracedecayRunResult,
} from "../tracedecay-standalone.ts";

type RegisteredTool = Parameters<ExtensionAPI["registerTool"]>[0];
type RegisteredCommand = Parameters<ExtensionAPI["registerCommand"]>[1];

function createFakePi() {
  const tools = new Map<string, RegisteredTool>();
  const commands = new Map<string, RegisteredCommand>();
  const pi = {
    registerTool(tool: RegisteredTool) {
      tools.set(tool.name, tool);
    },
    registerCommand(name: string, command: RegisteredCommand) {
      commands.set(name, command);
    },
  } as unknown as ExtensionAPI;
  return { pi, tools, commands };
}

test("parseTracedecayOperations keeps only the 4 standalone code tools", () => {
  const raw = JSON.stringify({
    operations: [
      { flag: "--project-code", summary: "Query code graph", inputSchema: { type: "object" } },
      { flag: "--source", summary: "Read symbol source", inputSchema: { type: "object" } },
      { flag: "--source-range", summary: "Read line range", inputSchema: { type: "object" } },
      { flag: "--survey", summary: "Survey repo", inputSchema: { type: "object" } },
      { flag: "--hook", summary: "Ignored hook flag", inputSchema: { type: "object" } },
    ],
  });

  const result = parseTracedecayOperations(raw);
  assert.equal(result.ok, true);
  if (!result.ok) return;
  assert.deepEqual(
    result.operations.map((op) => op.flag),
    ["--project-code", "--source", "--source-range", "--survey"],
  );
});

test("parseTracedecayOperations returns typed failure on malformed input", () => {
  assert.equal(parseTracedecayOperations("{not json").ok, false);
  assert.equal(parseTracedecayOperations('{"operations":"nope"}').ok, false);
});

test("registerTracedecayStandalone executes tools against ctx.cwd and propagates errors", async () => {
  const { pi, tools, commands } = createFakePi();
  const calls: Array<{ cwd: string; args: readonly string[] }> = [];
  let nextResult: TracedecayRunResult = { ok: true, output: '{"matches":[]}' };

  registerTracedecayStandalone(pi, {
    listOperationsRaw: () =>
      JSON.stringify({
        operations: [
          { flag: "--project-code", summary: "Query code graph", inputSchema: { type: "object" } },
        ],
      }),
    runOperation: async (cwd, args) => {
      calls.push({ cwd, args });
      return nextResult;
    },
  });

  assert.equal(tools.size, 1);
  assert.equal(commands.has("tracedecay"), true);

  const tool = tools.get("tracedecay_project_code");
  assert.ok(tool);
  const res = await tool.execute(
    "call-1",
    { operation: "search", query: "foo" },
    undefined,
    undefined,
    { cwd: "/tmp/wt-branch" } as never,
  );
  assert.deepEqual(calls[0], {
    cwd: "/tmp/wt-branch",
    args: ["--project-code", '{"operation":"search","query":"foo"}'],
  });
  assert.equal(res.content[0]?.type, "text");
  if (res.content[0]?.type === "text") {
    assert.equal(res.content[0].text, '{"matches":[]}');
  }

  nextResult = { ok: false, message: "checkout unavailable" };
  await assert.rejects(
    () =>
      tool.execute(
        "call-2",
        { operation: "status" },
        undefined,
        undefined,
        { cwd: "/tmp/wt-branch" } as never,
      ),
    /checkout unavailable/,
  );
});

test("registerTracedecayStandalone degrades cleanly when tracedecay is missing", async () => {
  const { pi, tools, commands } = createFakePi();
  const notifications: Array<{ text: string; level: string }> = [];

  registerTracedecayStandalone(pi, {
    listOperationsRaw: () => {
      throw new Error("spawn tracedecay ENOENT");
    },
    runOperation: async () => ({ ok: false, message: "tracedecay not found" }),
  });

  assert.equal(tools.size, 0);
  const command = commands.get("tracedecay");
  assert.ok(command);
  await command.handler("", {
    cwd: "/tmp/repo",
    ui: {
      notify(text: string, level: string) {
        notifications.push({ text, level });
      },
    },
  } as never);
  assert.deepEqual(notifications, [
    { text: "TraceDecay unavailable: tracedecay not found", level: "warning" },
  ]);
});
