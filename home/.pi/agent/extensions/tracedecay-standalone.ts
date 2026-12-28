/**
 * Standalone TraceDecay integration for Pi (v1.0.0-beta.142+).
 *
 * Discovers read-only operations from `tracedecay --list-operations` and
 * exposes the 4 code-intelligence tools directly in Pi, running each call
 * against `ctx.cwd` (no daemon, no project enrollment, no main-checkout
 * rerouting).
 */
import { execFile, execFileSync } from "node:child_process";

import type { ExtensionAPI, ToolDefinition } from "@earendil-works/pi-coding-agent";

const STANDALONE_TOOL_BY_FLAG: ReadonlyMap<string, string> = new Map([
  ["--project-code", "tracedecay_project_code"],
  ["--source", "tracedecay_code_source"],
  ["--source-range", "tracedecay_source_range"],
  ["--survey", "tracedecay_survey"],
]);

const DEFAULT_TIMEOUT_MS = 120_000;
const LIST_TIMEOUT_MS = 10_000;
const MAX_BUFFER_BYTES = 8 * 1024 * 1024;

export type TracedecayOperation = {
  readonly flag: string;
  readonly summary: string;
  readonly inputSchema: ToolDefinition["parameters"];
};

export type OperationParseResult =
  | { readonly ok: true; readonly operations: readonly TracedecayOperation[] }
  | { readonly ok: false; readonly reason: string };

export type TracedecayRunResult =
  | { readonly ok: true; readonly output: string }
  | { readonly ok: false; readonly message: string };

export type TracedecayStandaloneDeps = {
  readonly listOperationsRaw: () => string;
  readonly runOperation: (
    cwd: string,
    args: readonly string[],
    signal?: AbortSignal,
  ) => Promise<TracedecayRunResult>;
};

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

export function parseTracedecayOperations(rawJson: string): OperationParseResult {
  let parsed: unknown;
  try {
    parsed = JSON.parse(rawJson);
  } catch (error) {
    return {
      ok: false,
      reason: error instanceof Error ? error.message : "invalid JSON from tracedecay --list-operations",
    };
  }

  if (!isRecord(parsed) || !Array.isArray(parsed.operations)) {
    return { ok: false, reason: "tracedecay --list-operations payload is missing an operations array" };
  }

  const operations: TracedecayOperation[] = [];
  for (const entry of parsed.operations) {
    if (!isRecord(entry)) continue;
    if (typeof entry.flag !== "string" || typeof entry.summary !== "string") continue;
    if (!STANDALONE_TOOL_BY_FLAG.has(entry.flag)) continue;
    if (!isRecord(entry.inputSchema)) continue;
    operations.push({
      flag: entry.flag,
      summary: entry.summary,
      // SAFETY: standalone CLI emits JSON Schema objects compatible with Pi ToolDefinition parameters.
      inputSchema: entry.inputSchema as unknown as ToolDefinition["parameters"],
    });
  }

  return { ok: true, operations };
}

function defaultListOperationsRaw(): string {
  return execFileSync("tracedecay", ["--list-operations"], {
    encoding: "utf8",
    timeout: LIST_TIMEOUT_MS,
  });
}

function defaultRunOperation(
  cwd: string,
  args: readonly string[],
  signal?: AbortSignal,
): Promise<TracedecayRunResult> {
  return new Promise((resolve) => {
    execFile(
      "tracedecay",
      [cwd, ...args],
      { cwd, signal, timeout: DEFAULT_TIMEOUT_MS, maxBuffer: MAX_BUFFER_BYTES },
      (error, stdout, stderr) => {
        if (error) {
          const message = (stderr || stdout || error.message).trim() || "TraceDecay query failed";
          resolve({ ok: false, message });
          return;
        }
        resolve({ ok: true, output: stdout.trim() });
      },
    );
  });
}

export function registerTracedecayStandalone(
  pi: ExtensionAPI,
  deps: TracedecayStandaloneDeps = {
    listOperationsRaw: defaultListOperationsRaw,
    runOperation: defaultRunOperation,
  },
): void {
  let parsed: OperationParseResult;
  try {
    parsed = parseTracedecayOperations(deps.listOperationsRaw());
  } catch (error) {
    parsed = {
      ok: false,
      reason: error instanceof Error ? error.message : "tracedecay --list-operations failed",
    };
  }

  if (parsed.ok) {
    for (const operation of parsed.operations) {
      const toolName = STANDALONE_TOOL_BY_FLAG.get(operation.flag);
      if (toolName === undefined) continue;
      pi.registerTool({
        name: toolName,
        label: toolName.replaceAll("_", " "),
        description: operation.summary,
        parameters: operation.inputSchema,
        async execute(_id, params, signal, _onUpdate, ctx) {
          const result = await deps.runOperation(
            ctx.cwd,
            [operation.flag, JSON.stringify(params)],
            signal,
          );
          if (!result.ok) {
            throw new Error(result.message);
          }
          return {
            content: [{ type: "text" as const, text: result.output }],
            details: { tool: toolName },
          };
        },
      });
    }
  }

  pi.registerCommand("tracedecay", {
    description: "Show the current checkout's standalone TraceDecay code graph status",
    handler: async (_args, ctx) => {
      const result = await deps.runOperation(
        ctx.cwd,
        ["--project-code", '{"operation":"status"}'],
      );
      if (result.ok) {
        ctx.ui.notify(result.output, "info");
      } else {
        ctx.ui.notify(`TraceDecay unavailable: ${result.message}`, "warning");
      }
    },
  });
}

export default function tracedecayStandaloneExtension(pi: ExtensionAPI): void {
  registerTracedecayStandalone(pi);
}
