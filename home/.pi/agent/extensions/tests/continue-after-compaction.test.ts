import assert from "node:assert/strict";
import { mkdtemp, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import test from "node:test";

import { InMemoryCredentialStore } from "@earendil-works/pi-ai";
import {
	discoverAndLoadExtensions,
	ExtensionRunner,
	ModelRegistry,
	ModelRuntime,
	SessionManager,
} from "@earendil-works/pi-coding-agent";

const extensionPath = join(dirname(fileURLToPath(import.meta.url)), "..", "continue-after-compaction.ts");

const compactionEntry = {
	type: "compaction",
	id: "compaction-entry",
	parentId: "previous-entry",
	timestamp: new Date().toISOString(),
	summary: "Existing task summary",
	firstKeptEntryId: "first-kept-entry",
	tokensBefore: 100_000,
} as const;

const sleep = (ms: number) => new Promise<void>((resolve) => setTimeout(resolve, ms));

test("automatic compaction steers the continuation into the retried agent turn", async () => {
	const cwd = await mkdtemp(join(tmpdir(), "pi-continue-after-compaction-"));

	try {
		const modelRuntime = await ModelRuntime.create({
			credentials: new InMemoryCredentialStore(),
			modelsPath: null,
			allowModelNetwork: false,
		});
		const loaded = await discoverAndLoadExtensions([extensionPath], cwd, join(cwd, ".agent"));
		assert.deepEqual(loaded.errors, []);

		const sentMessages: Array<{
			readonly content: string;
			readonly deliverAs: "steer" | "followUp" | undefined;
		}> = [];
		loaded.runtime.sendUserMessage = (content, options) => {
			if (typeof content !== "string") {
				throw new Error("Continue after compaction test received unexpected image content");
			}
			sentMessages.push({ content, deliverAs: options?.deliverAs });
		};

		const runner = new ExtensionRunner(
			loaded.extensions,
			loaded.runtime,
			cwd,
			SessionManager.create(cwd),
			new ModelRegistry(modelRuntime),
		);
		runner.bindCore(loaded.runtime, {
			getModel: () => undefined,
			getScopedModels: () => [],
			isIdle: () => false,
			isProjectTrusted: () => true,
			getSignal: () => undefined,
			abort: () => undefined,
			hasPendingMessages: () => false,
			shutdown: () => undefined,
			getContextUsage: () => undefined,
			compact: () => undefined,
			getSystemPrompt: () => "",
		});

		await runner.emit({
			type: "session_compact",
			compactionEntry: {
				type: "compaction",
				id: "compaction-entry",
				parentId: "previous-entry",
				timestamp: new Date().toISOString(),
				summary: "Existing task summary",
				firstKeptEntryId: "first-kept-entry",
				tokensBefore: 100_000,
			},
			fromExtension: false,
			reason: "overflow",
			willRetry: true,
		});
		await new Promise<void>((resolve) => setTimeout(resolve, 0));

		assert.equal(sentMessages.length, 1);
		assert.equal(sentMessages[0]?.deliverAs, "steer");
		assert.match(sentMessages[0]?.content ?? "", /Resume the existing task/);
	} finally {
		await rm(cwd, { recursive: true, force: true });
	}
});

// Pi clears manual compaction state only after every session_compact handler settles, and rejects
// prompts until then ("Cannot submit a prompt while compaction is in progress"). A slower handler
// after ours keeps the session busy past a zero-delay timer.
test("manual compaction sends the continuation only once the session is idle", async () => {
	const cwd = await mkdtemp(join(tmpdir(), "pi-continue-after-compaction-"));

	try {
		const modelRuntime = await ModelRuntime.create({
			credentials: new InMemoryCredentialStore(),
			modelsPath: null,
			allowModelNetwork: false,
		});
		const loaded = await discoverAndLoadExtensions([extensionPath], cwd, join(cwd, ".agent"));
		assert.deepEqual(loaded.errors, []);

		let compactionInProgress = true;
		const sends: Array<{ readonly idleAtSend: boolean; readonly content: string }> = [];
		loaded.runtime.sendUserMessage = (content) => {
			if (typeof content !== "string") {
				throw new Error("Continue after compaction test received unexpected image content");
			}
			sends.push({ idleAtSend: !compactionInProgress, content });
		};

		const runner = new ExtensionRunner(
			loaded.extensions,
			loaded.runtime,
			cwd,
			SessionManager.create(cwd),
			new ModelRegistry(modelRuntime),
		);
		runner.bindCore(loaded.runtime, {
			getModel: () => undefined,
			getScopedModels: () => [],
			isIdle: () => !compactionInProgress,
			isProjectTrusted: () => true,
			getSignal: () => undefined,
			abort: () => undefined,
			hasPendingMessages: () => false,
			shutdown: () => undefined,
			getContextUsage: () => undefined,
			compact: () => undefined,
			getSystemPrompt: () => "",
		});

		await runner.emit({
			type: "session_compact",
			compactionEntry,
			fromExtension: false,
			reason: "manual",
			willRetry: false,
		});
		await sleep(150);
		assert.deepEqual(sends, [], "no prompt may be submitted while compaction is still in progress");

		compactionInProgress = false;
		await sleep(150);

		assert.equal(sends.length, 1);
		assert.equal(sends[0]?.idleAtSend, true);
		assert.match(sends[0]?.content ?? "", /Resume the existing task/);
	} finally {
		await rm(cwd, { recursive: true, force: true });
	}
});
